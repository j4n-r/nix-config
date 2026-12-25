// One chat, followed live: what was said, what is being said, and sending, steering and stopping. The transcript is
// Pi Roam's own; this keeps a copy of the part shown, which goes on where it was after a lost connection.

import { randomUUID } from "node:crypto";
import { ConversationTranscript, type ConversationView, type TranscriptItem } from "@earendil-works/pi-durable";
import { BACKGROUND_CONTEXT, ThingsList, until, withTicks } from "@earendil-works/pi-roam/v1";
import { AgentConversation, AgentKind } from "@earendil-works/pi-roam/v1/sessions";
import type { LiveState } from "@earendil-works/pi-roam/v1/web";
import { type Pi, Problem, within } from "./pi.ts";

/** A message waiting in the chat's queue. */
export type Queued = {
	readonly id: number;
	readonly mode: "steer" | "followUp" | "write";
	readonly content?: unknown;
	readonly entry?: { readonly kind: string; readonly data?: unknown };
};

/** What a chat shows now. */
export type ChatView = {
	readonly items: readonly TranscriptItem[];
	readonly live: LiveState;
	readonly queued: readonly Queued[];
};

const NOTHING: ChatView = { items: [], live: {}, queued: [] };
/** Entries asked for at once, as many as Pi Roam answers. */
const PAGE = 100;
/** Pages of missed entries loaded by themselves after a lost connection; a longer absence leaves a gap to see. */
const GAP_PAGES = 5;

/** An open chat, until `close`. */
export class Chat {
	#view = NOTHING;
	#model = "";
	#loading = false;
	#filling = false;
	readonly #transcript: ConversationTranscript;
	readonly #ends: (() => void)[] = [];
	readonly #conversation: Opened["conversation"];
	readonly #onChange: () => void;

	private constructor({ conversation, agent }: Opened, onChange: () => void) {
		this.#conversation = conversation;
		this.#onChange = onChange;
		this.#ends.push(
			() => conversation.release(),
			() => agent.release(),
		);
		this.#transcript = new ConversationTranscript(
			async ({ minEntryId, maxEntryId, order }, limit, context) => {
				const page = await allowed(withTicks(conversation, "read")).entries(
					{
						...(minEntryId === undefined ? {} : { minEntry: minEntryId }),
						...(maxEntryId === undefined ? {} : { maxEntry: maxEntryId }),
						...(order === undefined ? {} : { order }),
						limit: Math.min(limit, PAGE),
					},
					context,
				);
				// Pi Roam's pages end with the newest; Durable asks for them in the order it named.
				const items = order === "ascending" ? page.items : page.items.toReversed();
				return { items: items as never, ...(page.more ? { next: {} as never } : {}) };
			},
			{ pageSize: PAGE },
		);
	}

	/** Opens the main conversation of `session`; `onChange` hears of every change of what it shows. */
	static async open(pi: Pi, session: string, onChange: () => void): Promise<Chat> {
		const opened = await within(conversationOf(pi, session), 20_000, "This chat doesn't open: Pi Roam didn't answer.");
		const chat = new Chat(opened, onChange);
		const views = await allowed(withTicks(opened.conversation, "read")).view.watch(BACKGROUND_CONTEXT);
		chat.#ends.push(() => void views.stop());
		chat.#take(views.value as ConversationView | null);
		views.start(async (call) => {
			if (call.kind === "value") chat.#take(call.value as ConversationView | null);
		});
		const models = await opened.agent.model.watch(BACKGROUND_CONTEXT);
		chat.#ends.push(() => void models.stop());
		chat.#model = models.value?.model ?? "";
		models.start(async (call) => {
			if (call.kind !== "value") return;
			chat.#model = call.value?.model ?? "";
			onChange();
		});
		return chat;
	}

	get view(): ChatView {
		return this.#view;
	}

	/** The model's id; empty while none is chosen. */
	get model(): string {
		return this.#model;
	}

	/** Whether its agent works now. */
	get working(): boolean {
		return this.#view.live.run !== undefined;
	}

	/** Whether older messages are left to load. */
	get hasOlder(): boolean {
		return this.#view.items[0]?.kind === "earlier";
	}

	/**
	 * Sends `text`: at once to an idle agent; a working one takes it at its next step (`steer`), or once it is done
	 * (`followUp`).
	 */
	async send(text: string, whenBusy: "steer" | "followUp"): Promise<void> {
		await allowed(withTicks(this.#conversation, "send")).submit(
			{ parts: [text], whenBusy, requestId: randomUUID() },
			BACKGROUND_CONTEXT,
		);
	}

	/** Stops the agent; answers the messages of this person it took out of the queue, given back. */
	async stop(): Promise<readonly string[]> {
		const queued = new Set(this.#view.queued.map(({ id }) => id));
		await allowed(withTicks(this.#conversation, "stop")).abort(BACKGROUND_CONTEXT);
		if (queued.size === 0) return [];
		const mine = allowed(withTicks(this.#conversation, "send"));
		const returned = await mine.returned.watch(BACKGROUND_CONTEXT);
		const back: string[] = [];
		for (const { item, said } of returned.value)
			// Taken once: another of this person's screens may have been first.
			if (queued.has(item) && (await mine.take({ item }, BACKGROUND_CONTEXT))) back.push(said);
		void returned.stop();
		return back;
	}

	/** Loads the messages before the oldest shown, unless that goes on already. */
	async loadOlder(): Promise<void> {
		if (this.#loading || !this.hasOlder) return;
		this.#loading = true;
		try {
			const { items } = await this.#transcript.loadEarlier(BACKGROUND_CONTEXT);
			this.#view = { ...this.#view, items };
			this.#onChange();
		} finally {
			this.#loading = false;
		}
	}

	close(): void {
		for (const end of this.#ends.splice(0)) end();
	}

	#take(view: ConversationView | null): void {
		if (view === null) return;
		const { items } = this.#transcript.merge(view);
		// Their documents' own types: Durable names them by these kinds.
		const live = (view.docs["pi.live"] ?? {}) as LiveState;
		const inbox = view.docs["pi.inbox"] as { readonly items?: readonly Queued[] } | undefined;
		this.#view = { items, live, queued: inbox?.items ?? [] };
		this.#onChange();
		void this.#fill();
	}

	/** Loads what a lost connection missed. */
	async #fill(): Promise<void> {
		if (this.#filling) return;
		this.#filling = true;
		try {
			for (let page = 0; page < GAP_PAGES; page++) {
				const gap = this.#view.items.findLast((item) => item.kind === "gap");
				if (gap === undefined) return;
				const { items } = await this.#transcript.fillGap(gap, BACKGROUND_CONTEXT);
				this.#view = { ...this.#view, items };
				this.#onChange();
			}
		} catch {
			// The connection went again: the next value of the view tries once more.
		} finally {
			this.#filling = false;
		}
	}
}

/** What the person's role in the chat gives. */
function allowed<T>(part: T | undefined): T {
	if (part === undefined) throw new Problem("Your role in this chat doesn't allow that.");
	return part;
}

type Opened = Awaited<ReturnType<typeof conversationOf>>;

/** The main conversation of `session`, and the session's agent. */
async function conversationOf(pi: Pi, session: string) {
	const { host } = pi;
	const workspace = session as never;
	const things = await host.get(ThingsList, { workspace, kind: AgentKind.name, from: "here" }, BACKGROUND_CONTEXT);
	const { rows } = await until(things.list, (list) => list.rows.length > 0, BACKGROUND_CONTEXT);
	things.release();
	const agent = await host.get(AgentKind.contract, { workspace, thing: rows[0]!.thing as never }, BACKGROUND_CONTEXT);
	const main = await until(agent.main, (conversation) => conversation !== null, BACKGROUND_CONTEXT);
	const conversation = await host.get(AgentConversation, { session: workspace, conversation: main! }, BACKGROUND_CONTEXT);
	return { agent, conversation };
}
