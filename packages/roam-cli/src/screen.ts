// The whole screen: the chats to pick from, or one chat with the editor under it. What is typed stays here until it is
// sent, so typing never waits for the network, and a message that couldn't be sent stays in the editor.

import { getSelectListTheme, type Theme } from "@earendil-works/pi-coding-agent";
import {
	Container,
	Editor,
	type KeybindingsManager,
	matchesKey,
	ProcessTerminal,
	ScrollView,
	Spacer,
	TuiAltScreen,
	VStack,
} from "@earendil-works/pi-tui";
import { Chat } from "./chat.ts";
import type { ChatRow } from "./chats.ts";
import { takeTerminalColors } from "./look.ts";
import { type ConnectionState, type Pi, Problem } from "./pi.ts";
import { Picker } from "./picker.ts";
import { queuedText, Rows } from "./rows.ts";
import { oneLine } from "./text.ts";
import { Lines } from "./tools.ts";

const CONNECTION = { connecting: "connecting…", waiting: "no connection, trying again…", connected: "" } as const;
const SPINNER = "⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏";
/** A second Ctrl+C within this long leaves. */
const TWICE_MS = 1_500;
/** Rows from the top of the transcript at which older messages load. */
const NEAR_TOP = 3;

/** An open chat with what shows it. */
type Open = { readonly row: ChatRow; readonly chat: Chat; readonly rows: Rows; readonly scroll: ScrollView };

/** The program's screen, from `start` until the person leaves. */
export class Screen {
	readonly #tui: TuiAltScreen;
	readonly #theme: Theme;
	readonly #keys: KeybindingsManager;
	readonly #pi: Pi;
	readonly #picker: Picker;
	readonly #editor: Editor;
	readonly #above = new Lines();
	readonly #below = new Lines();
	/** What was written to a chat and not sent, by its session. */
	readonly #drafts = new Map<string, string>();
	readonly #left = Promise.withResolvers<void>();
	#open: Open | undefined;
	/** The chat being opened, so a second pick or a way back leaves it. */
	#opening: string | undefined;
	#connection: ConnectionState = "connecting";
	#chats: readonly ChatRow[] = [];
	/** A line for the person, until their next key. */
	#notice = "";
	#turn = 0;
	/** Where the tool calls were opened from, to go back there on closing: the end, or `away` from any of them at `top`. */
	#openedFrom = { end: false, away: false, top: 0 };
	/** When Ctrl+C was last pressed in an empty editor. */
	#pressedAt = 0;

	constructor(pi: Pi, theme: Theme, keys: KeybindingsManager) {
		this.#pi = pi;
		this.#theme = theme;
		this.#keys = keys;
		this.#tui = new TuiAltScreen(new ProcessTerminal(), false, undefined, {
			scrollToEndIndicator: () => theme.fg("accent", " ↓ newest "),
		});
		this.#picker = new Picker(theme, () => this.#tui.terminal.rows);
		this.#picker.onPick = (row) => void this.open(row);
		this.#picker.onLeave = () => (this.#open === undefined ? this.leave() : this.#showChat());
		this.#editor = new Editor(this.#tui, {
			borderColor: (text) => theme.fg("borderMuted", text),
			selectList: getSelectListTheme(),
		});
		this.#editor.onSubmit = (text) => void this.#send(text, "steer");
		this.#tui.addInputListener((data) => this.#key(data));
	}

	/** Shows the chats, or `first` at once; resolves once the person left. */
	async run(chats: readonly ChatRow[], first: ChatRow | undefined): Promise<void> {
		this.setChats(chats);
		this.#showPicker();
		this.#tui.start();
		void takeTerminalColors(this.#tui);
		const spin = setInterval(() => {
			this.#turn++;
			if (this.#open?.chat.working === true) this.#status();
			// Asked here too: the wheel scrolls without a key.
			this.#older();
		}, 120);
		if (first !== undefined) void this.open(first);
		await this.#left.promise;
		clearInterval(spin);
		this.#open?.chat.close();
		// The chat is in Pi Roam: nothing of it is left on the terminal's own screen.
		this.#tui.setLayoutRoot(new Container());
		this.#tui.stop();
	}

	leave(): void {
		this.#left.resolve();
	}

	setChats(chats: readonly ChatRow[]): void {
		this.#chats = chats;
		this.#picker.setRows(chats);
		if (this.#open !== undefined) this.#status();
		this.#tui.requestRender();
	}

	setConnection(state: ConnectionState): void {
		this.#connection = state;
		this.#status();
	}

	/** Opens `row`'s chat in place of the one shown. */
	async open(row: ChatRow): Promise<void> {
		if (this.#open?.row.session === row.session) return this.#showChat();
		this.#opening = row.session;
		this.#say(`Opening ${row.name}…`);
		const rows = new Rows(this.#tui, this.#theme);
		let chat: Chat | undefined;
		try {
			chat = await Chat.open(this.#pi, row.session, () => {
				if (chat !== undefined && this.#open?.chat === chat) this.#changed();
			});
		} catch (error) {
			if (this.#opening === row.session) this.#say(wordsOf(error));
			return;
		}
		if (this.#opening !== row.session) return chat.close();
		this.#leaveChat();
		const scroll = new ScrollView(rows, { follow: "end", primary: true });
		this.#open = { row, chat, rows, scroll };
		this.#editor.setText(this.#drafts.get(row.session) ?? "");
		this.#notice = "";
		rows.show(chat.view);
		this.#showChat();
	}

	#leaveChat(): void {
		const open = this.#open;
		if (open === undefined) return;
		this.#drafts.set(open.row.session, this.#editor.getExpandedText());
		open.chat.close();
		this.#open = undefined;
	}

	#showPicker(): void {
		this.#tui.setLayoutRoot(
			new VStack([
				{ component: this.#picker, basis: 0, grow: 1, minSize: 1 },
				{ component: this.#below, basis: "auto", minSize: 1 },
			]),
		);
		this.#tui.setFocus(this.#picker);
		this.#status();
	}

	#showChat(): void {
		const { scroll } = this.#open!;
		const foot = new Container();
		for (const part of [new Spacer(1), this.#above, this.#editor, this.#below]) foot.addChild(part);
		this.#tui.setLayoutRoot(
			new VStack([
				{ component: scroll, basis: 0, grow: 1, minSize: 1 },
				{ component: foot, basis: "auto", shrink: 1, minSize: 4 },
			]),
		);
		this.#tui.setFocus(this.#editor);
		this.#status();
	}

	#changed(): void {
		const { chat, rows } = this.#open!;
		rows.show(chat.view);
		this.#status();
	}

	/** Keys of the chat's, before the editor gets them. */
	#key(data: string): { consume: true } | undefined {
		if (this.#notice !== "") {
			this.#notice = "";
			this.#status();
		}
		if (this.#tui.getFocusedComponent() !== this.#editor || this.#open === undefined) return undefined;
		const { chat } = this.#open;
		if (matchesKey(data, "escape")) {
			if (this.#editor.isShowingAutocomplete() || !chat.working) return undefined;
			void this.#stop();
		} else if (matchesKey(data, "alt+enter")) void this.#send(this.#editor.getExpandedText(), "followUp");
		else if (matchesKey(data, "ctrl+s")) this.#showPicker();
		else if (this.#keys.matches(data, "app.tools.expand" as never)) {
			this.#toggleTools();
		} else if (matchesKey(data, "ctrl+c")) {
			if (this.#editor.getText() !== "") this.#editor.setText("");
			else if (Date.now() - this.#pressedAt < TWICE_MS) this.leave();
			else {
				this.#pressedAt = Date.now();
				this.#say("Ctrl+C again leaves.");
			}
			this.#tui.requestRender();
		} else if (matchesKey(data, "ctrl+d") && this.#editor.getText() === "") this.leave();
		else return undefined;
		return { consume: true };
	}

	/**
	 * Opens or closes the tool calls, the one being looked at staying where it is on the screen: they open above the end,
	 * out of sight, else. With none in sight, the last one comes into it.
	 */
	#toggleTools(): void {
		const { rows, scroll } = this.#open!;
		const width = scroll.getContentWidth(this.#tui.terminal.columns);
		const [top, bottom] = [scroll.scrollTop, scroll.scrollTop + scroll.viewportHeight];
		const before = rows.toolsAt(width);
		// One that begins on the screen, before one cut off above.
		const seen =
			before.find(({ from }) => from >= top && from < bottom) ?? before.find(({ from, to }) => to > top && from < top);
		const looked = seen ?? before.at(-1);
		if (looked === undefined) return this.#say("There is no tool call to open.");
		const from = { end: scroll.isFollowingEnd, away: seen === undefined, top };
		rows.toggleTools();
		// Laid out anew first: the view can't go where its old height ended.
		this.#tui.renderNow();
		const now = rows.toolsAt(width).find(({ tool }) => tool === looked.tool)!;
		if (rows.toolsOpen) this.#openedFrom = from;
		if (!rows.toolsOpen && this.#openedFrom.end) scroll.scrollToEnd();
		else if (!rows.toolsOpen && this.#openedFrom.away) scroll.scrollTo(this.#openedFrom.top);
		else scroll.scrollTo(Math.max(0, now.from - (seen === undefined ? 1 : Math.max(0, seen.from - top))));
		this.#tui.requestRender();
	}

	async #send(text: string, whenBusy: "steer" | "followUp"): Promise<void> {
		const open = this.#open;
		const said = text.trim();
		if (open === undefined || said === "") return;
		this.#editor.setText("");
		if (this.#connection !== "connected") return this.#keep(open, text, "Not sent, there was no connection. It is still in the editor.");
		open.scroll.scrollToEnd();
		try {
			await open.chat.send(said, whenBusy);
			this.#editor.addToHistory(said);
		} catch (error) {
			this.#keep(open, text, `Not sent: ${wordsOf(error)}`);
		}
	}

	/** Puts `text` back where it was written, before what was written since. */
	#keep(open: Open, text: string, why: string): void {
		const { session } = open.row;
		if (this.#open === open) this.#editor.setText([text, this.#editor.getExpandedText()].filter((part) => part !== "").join("\n"));
		else this.#drafts.set(session, [text, this.#drafts.get(session) ?? ""].filter((part) => part !== "").join("\n"));
		this.#say(why);
	}

	async #stop(): Promise<void> {
		const open = this.#open!;
		try {
			const back = await open.chat.stop();
			if (back.length > 0) this.#keep(open, back.join("\n"), "Stopped. What was waiting is back in the editor.");
		} catch (error) {
			this.#say(`Not stopped: ${wordsOf(error)}`);
		}
	}

	/** Loads older messages once the person is near the top, keeping what they read in place. */
	#older(): void {
		const open = this.#open;
		if (open === undefined || !open.chat.hasOlder || open.scroll.isFollowingEnd || open.scroll.scrollTop > NEAR_TOP) return;
		const width = open.scroll.getContentWidth(this.#tui.terminal.columns);
		const before = open.rows.render(width).length;
		void open.chat.loadOlder().then(
			() => open.scroll.scrollBy(open.rows.render(width).length - before),
			() => {},
		);
	}

	#say(notice: string): void {
		this.#notice = notice;
		this.#status();
	}

	/** Writes the lines around the editor. */
	#status(): void {
		const fg = this.#theme.fg.bind(this.#theme);
		const said = [CONNECTION[this.#connection], this.#notice].filter((line) => line !== "").map((line) => fg("warning", line));
		this.#tui.requestRender();
		if (this.#open === undefined || this.#tui.getFocusedComponent() === this.#picker) {
			this.#below.set(said);
			return;
		}
		const { row, chat } = this.#open;
		const { live, queued } = chat.view;
		const now = this.#chats.find(({ session }) => session === row.session);
		const waiting = queued
			.filter(({ mode }) => mode !== "write")
			.map((message) => fg("dim", `${message.mode === "steer" ? "next:" : "then:"} ${queuedText(message)}`));
		const failure = live.runFailure;
		const failed =
			chat.working || failure === undefined || failure.reason === "aborted"
				? []
				: [fg("error", oneLine(`Failed: ${failure.detail ?? failure.reason.replaceAll("_", " ")}`))];
		const asks = now?.state === "needs-you" ? [fg("warning", "Pi waits for an answer: give it in the browser.")] : [];
		const doing = chat.working ? [fg("accent", `${SPINNER[this.#turn % SPINNER.length]} ${this.#doing()}`)] : [];
		this.#above.set([...waiting, ...failed, ...asks, ...doing, ...said]);
		const keys = chat.working ? "Enter steers  Alt+Enter queues  Esc stops" : "Enter sends  Ctrl+S chats  Ctrl+O tools  Ctrl+D leaves";
		this.#below.set([fg("dim", [now?.name ?? row.name, oneLine(chat.model), keys].filter((part) => part !== "").join("  ·  "))]);
	}

	#doing(): string {
		const { live } = this.#open!.chat.view;
		const retry = live.generation?.retry;
		if (retry !== undefined) return `Trying again: ${oneLine(retry.error).slice(0, 120)}`;
		if ((live.compactions ?? []).some(({ blocking }) => blocking)) return "Summarizing earlier messages…";
		return "Working…";
	}
}

function wordsOf(error: unknown): string {
	if (error instanceof Problem) return error.message;
	return oneLine(error instanceof Error ? error.message : String(error)).slice(0, 200);
}
