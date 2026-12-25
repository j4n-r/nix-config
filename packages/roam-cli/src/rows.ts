// A chat's transcript as a terminal shows it, in the Pi CLI's own parts: messages, thinking, tool calls with their
// output as it comes. What is committed never changes, so each entry is drawn once; only what is being said now is
// drawn again.

import {
	AssistantMessageComponent,
	CompactionSummaryMessageComponent,
	type Theme,
	ToolExecutionComponent,
	UserMessageComponent,
} from "@earendil-works/pi-coding-agent";
import { type Component, Container, Spacer, Text, type TUI } from "@earendil-works/pi-tui";
import { inputAuthor, saidParts } from "@earendil-works/pi-roam/v1/harness";
import type { ChatView, Queued } from "./chat.ts";
import { clean, cleanAll, oneLine } from "./text.ts";
import { drawnBy, Lines } from "./tools.ts";

type Part = { readonly type: string; readonly text?: string; readonly width?: number | null; readonly height?: number | null };
type Message = {
	readonly role: string;
	readonly content: string | readonly Part[];
	readonly toolCallId?: string;
	readonly toolName?: string;
	readonly isError?: boolean;
	readonly details?: unknown;
	readonly durationMs?: number;
};
type Entry = { readonly id: number; readonly kind: string; readonly data?: unknown; readonly model?: readonly Message[] };
type Call = { readonly type: string; readonly id: string; readonly name: string; readonly arguments: unknown };

/** Running calls of a script shown under it. */
const NESTED = 5;

/** The transcript of one chat. */
export class Rows extends Container {
	readonly #tui: TUI;
	readonly #theme: Theme;
	/** What each committed entry shows; an empty list for one that shows nothing. */
	readonly #entries = new Map<number, readonly Component[]>();
	readonly #tools = new Map<string, ToolExecutionComponent>();
	/** Calls whose result came: what still runs of them is old. */
	readonly #settled = new Set<string>();
	#expanded = false;
	/** The answer being written. */
	#answer: AssistantMessageComponent | undefined;

	constructor(tui: TUI, theme: Theme) {
		super();
		this.#tui = tui;
		this.#theme = theme;
	}

	/** Whether the tool calls are open. */
	get toolsOpen(): boolean {
		return this.#expanded;
	}

	/** Opens or closes every tool call. */
	toggleTools(): void {
		this.#expanded = !this.#expanded;
		for (const tool of this.#tools.values()) tool.setExpanded(this.#expanded);
	}

	/** Where each tool call shown is, at `width`: its first line and the one after its last. */
	toolsAt(width: number): readonly { readonly tool: Component; readonly from: number; readonly to: number }[] {
		let line = 0;
		return this.children.flatMap((child) => {
			const from = line;
			line += child.render(width).length;
			return child instanceof ToolExecutionComponent ? [{ tool: child, from, to: line }] : [];
		});
	}

	/** Shows `view`. */
	show(view: ChatView): void {
		const shown: Component[] = [];
		for (const item of view.items) {
			if (item.kind === "earlier") shown.push(this.#note("↑ older messages"));
			else if (item.kind === "gap") shown.push(this.#note("… messages missed while disconnected"));
			else {
				const entry = item.entry as unknown as Entry;
				let parts = this.#entries.get(entry.id);
				if (parts === undefined) {
					parts = this.#drawn(entry);
					this.#entries.set(entry.id, parts);
				}
				shown.push(...parts);
			}
		}
		shown.push(...this.#now(view));
		this.clear();
		for (const component of shown) this.addChild(component);
	}

	#drawn(entry: Entry): readonly Component[] {
		const messages = entry.model ?? [];
		if (entry.kind === "pi.compaction") {
			const summary = messages.map((message) => textOf(message.content)).join("\n");
			const message = { role: "compactionSummary", summary: clean(summary), tokensBefore: 0, timestamp: 0 };
			return [new Spacer(1), new CompactionSummaryMessageComponent(message as never)];
		}
		if (entry.kind === "pi.sessions.chat") {
			const { author, said } = entry.data as { readonly author: { readonly name: string }; readonly said: string };
			return [new Spacer(1), this.#note(`${oneLine(author.name)} to the people here:`), new Text(clean(said), 1, 0)];
		}
		return messages.flatMap((message): readonly Component[] => {
			if (message.role === "user") return this.#said(entry, message.content);
			if (message.role === "toolResult") {
				this.#result(message);
				return [];
			}
			if (message.role !== "assistant") return [];
			const answer = cleanAll(message);
			const calls = callsOf(answer).map((call) => {
				const tool = this.#tool(call.id, call.name, call.arguments);
				// Drawn while it was still being written, it has only the beginning.
				tool.updateArgs(call.arguments);
				tool.setArgsComplete();
				return tool;
			});
			return [new AssistantMessageComponent(answer as never), ...calls];
		});
	}

	/** A message of a person, another agent or a subagent. */
	#said(input: { readonly kind: string; readonly data?: unknown }, content: Message["content"]): readonly Component[] {
		const author = inputAuthor(input);
		const parts = typeof content === "string" || author === undefined ? content : saidParts(content, input);
		const text = clean(textOf(parts));
		if (text.trim() === "") return [];
		const from =
			author === undefined || author.kind === "person"
				? []
				: [this.#note(`from ${oneLine("name" in author && typeof author.name === "string" ? author.name : author.kind)}`)];
		return [new Spacer(1), ...from, new UserMessageComponent(text)];
	}

	#result(message: Message): void {
		const id = message.toolCallId ?? "";
		this.#settled.add(id);
		const content = typeof message.content === "string" ? [{ type: "text", text: message.content }] : message.content;
		this.#tool(id, message.toolName ?? "tool", {}).updateResult(
			{
				// An image is a reference here, not its bytes.
				content: cleanAll(content).map((part) => ({
					type: "text",
					text: part.type === "text" ? withoutTags(part.text ?? "") : imageText(part),
				})),
				details: cleanAll(message.details),
				isError: message.isError === true,
				...(message.durationMs === undefined ? {} : { durationMs: message.durationMs }),
			},
			false,
		);
	}

	#tool(id: string, name: string, args: unknown): ToolExecutionComponent {
		let tool = this.#tools.get(id);
		if (tool === undefined) {
			tool = new ToolExecutionComponent(name, id, args, {}, drawnBy(name) as never, this.#tui, "/");
			tool.setExpanded(this.#expanded);
			this.#tools.set(id, tool);
		}
		return tool;
	}

	/** What is being said and done now. */
	#now({ live }: ChatView): readonly Component[] {
		const shown: Component[] = [];
		const message = live.generation?.message;
		if (message === undefined) this.#answer = undefined;
		else {
			this.#answer ??= new AssistantMessageComponent();
			const answer = cleanAll(message);
			this.#answer.updateContent(answer as never, true);
			shown.push(this.#answer);
			for (const call of callsOf(answer as unknown as Message)) {
				const tool = this.#tool(call.id, call.name, call.arguments);
				tool.updateArgs(call.arguments);
				shown.push(tool);
			}
		}
		for (const slot of live.tools ?? []) {
			const tool = this.#tools.get(slot.callId);
			if (tool === undefined || this.#settled.has(slot.callId) || slot.status === "pending") continue;
			tool.markExecutionStarted();
			if (slot.output !== undefined)
				tool.updateResult({ content: [{ type: "text", text: clean(slot.output) }], isError: false }, true);
		}
		const nested = live.nestedTools ?? [];
		if (nested.length > NESTED) shown.push(this.#note(`  … ${nested.length - NESTED} calls before`));
		for (const { name, status, arguments: args, summary } of nested.slice(-NESTED)) {
			const mark = status !== "done" ? "◦" : summary?.isError === true ? "✗" : "✓";
			shown.push(this.#note(`  ${mark} ${oneLine(name)} ${oneLine(JSON.stringify(args)).slice(0, 200)}`));
		}
		return shown;
	}

	#note(text: string): Component {
		return new Lines(this.#theme.fg("dim", text));
	}
}

/** A result's text without the tags that tell the agent which part is Pi's own. */
function withoutTags(text: string): string {
	return text.replaceAll(/<harness>\n?([\s\S]*?)\n?<\/harness>/g, "$1");
}

/** What a queued message says, on one line. */
export function queuedText({ content, entry }: Queued): string {
	const parts = (content ?? "") as Message["content"];
	return oneLine(textOf(typeof parts === "string" || inputAuthor(entry) === undefined ? parts : saidParts(parts, entry)));
}

function callsOf({ content }: Message): readonly Call[] {
	return typeof content === "string" ? [] : (content.filter(({ type }) => type === "toolCall") as unknown as readonly Call[]);
}

function textOf(content: Message["content"]): string {
	if (typeof content === "string") return content;
	return content.map((part) => (part.type === "text" ? (part.text ?? "") : imageText(part))).join("\n");
}

function imageText({ type, width, height }: Part): string {
	return width == null || height == null ? `[${type}]` : `[${type}, ${width} × ${height}]`;
}
