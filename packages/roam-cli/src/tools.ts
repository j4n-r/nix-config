// How tool calls are drawn. Pi's own tools are drawn as the Pi CLI draws them; Pi Roam's others, whose calls would show
// as raw JSON there, get a line with what they were called with, and a script its code.

import {
	createBashToolDefinition,
	createEditToolDefinition,
	createReadToolDefinition,
	createWriteToolDefinition,
	highlightCode,
} from "@earendil-works/pi-coding-agent";
import { type Component, Text, truncateToWidth } from "@earendil-works/pi-tui";
import { oneLine } from "./text.ts";

type Theme = { fg(color: "accent" | "dim" | "error" | "muted" | "toolOutput" | "toolTitle", text: string): string; bold(text: string): string };
type Context = { readonly expanded: boolean; readonly isError: boolean };
type Result = { readonly content: readonly { readonly type: string; readonly text?: string }[] };
/** What draws a tool's call and result (the Pi CLI's `ToolRenderers`). */
export type Drawn = {
	renderCall(args: unknown, theme: Theme, context: Context): Component;
	renderResult(result: Result, options: { readonly expanded: boolean }, theme: Theme, context: Context): Component;
};

/** Lines of a script, and of a result, shown until it is opened (Ctrl+O). */
const CODE_LINES = 8;
const RESULT_LINES = 8;

const cwd = "/";
const PIS_OWN: Readonly<Record<string, unknown>> = {
	bash: createBashToolDefinition(cwd),
	edit: createEditToolDefinition(cwd),
	read: createReadToolDefinition(cwd),
	write: createWriteToolDefinition(cwd),
};

/** What draws calls of tool `name`. */
export function drawnBy(name: string): unknown {
	return PIS_OWN[name] ?? (name === "codemode" ? script : other(name));
}

const script: Drawn = {
	renderCall(args, theme, { expanded }) {
		const code = textOf(args, "code");
		const lines = highlightCode(code, "javascript");
		return new Text(`${theme.fg("toolTitle", theme.bold("script"))}\n${shown(lines, expanded ? lines.length : CODE_LINES, theme)}`, 0, 0);
	},
	renderResult: result,
};

function other(name: string): Drawn {
	return {
		renderCall(args, theme, { expanded }) {
			const title = theme.fg("toolTitle", theme.bold(name));
			if (expanded) return new Text(`${title}\n${theme.fg("muted", JSON.stringify(args ?? {}, null, 2))}`, 0, 0);
			return new Lines(`${title} ${theme.fg("muted", inWords(args))}`);
		},
		renderResult: result,
	};
}

function result(value: Result, { expanded }: { readonly expanded: boolean }, theme: Theme, { isError }: Context): Component {
	const text = value.content.map((part) => (part.type === "text" ? (part.text ?? "") : `[${part.type}]`)).join("\n").trim();
	if (text === "") return new Text("", 0, 0);
	const lines = text.split("\n").map((line) => theme.fg(isError ? "error" : "toolOutput", line));
	return new Text(`\n${shown(lines, expanded ? lines.length : RESULT_LINES, theme)}`, 0, 0);
}

/** The first `most` lines, and how many more there are. */
function shown(lines: readonly string[], most: number, theme: Theme): string {
	const rest = lines.length - most;
	return rest <= 0 ? lines.join("\n") : `${lines.slice(0, most).join("\n")}\n${theme.fg("dim", `… ${rest} more lines (Ctrl+O)`)}`;
}

/** A call's arguments in one line: the values, the long ones cut. */
function inWords(args: unknown): string {
	if (typeof args !== "object" || args === null) return "";
	return Object.entries(args)
		.map(([key, value]) => `${key}: ${oneLine(typeof value === "string" ? value : JSON.stringify(value) ?? "").slice(0, 80)}`)
		.join("  ");
}

function textOf(args: unknown, key: string): string {
	const value = (args as Readonly<Record<string, unknown>> | undefined)?.[key];
	return typeof value === "string" ? value : "";
}

/** Lines, each cut at the terminal's width, a cell in from its edge. */
export class Lines implements Component {
	#lines: readonly string[];

	constructor(...lines: readonly string[]) {
		this.#lines = lines;
	}

	set(lines: readonly string[]): void {
		this.#lines = lines;
	}

	render(width: number): readonly string[] {
		return this.#lines.map((line) => ` ${truncateToWidth(line, width - 1)}`);
	}

	invalidate(): void {}
}
