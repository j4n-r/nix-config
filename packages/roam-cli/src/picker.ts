// The list of chats, live, narrowed by what is typed.

import { getSelectListTheme, type Theme } from "@earendil-works/pi-coding-agent";
import { type Component, type Focusable, fuzzyFilter, Input, matchesKey, type SelectItem, SelectList, truncateToWidth } from "@earendil-works/pi-tui";
import type { ChatRow } from "./chats.ts";
import { ago } from "./text.ts";

const STATE = { working: "● ", "needs-you": "? ", failed: "! ", none: "  " } as const;

/** The arrow keys as a terminal sends them. */
const UP = "\x1b[A";
const DOWN = "\x1b[B";

/** The chats to pick from. */
export class Picker implements Component, Focusable {
	/** Page keys move in the list, not the screen. */
	readonly capturesViewportInput = true;
	readonly #input = new Input();
	readonly #theme: Theme;
	readonly #height: () => number;
	#rows: readonly ChatRow[] = [];
	#list = new SelectList([], 1, getSelectListTheme());
	#picked: string | undefined;
	onPick: (chat: ChatRow) => void = () => {};
	onLeave: () => void = () => {};

	/** `height` answers how many rows the screen has. */
	constructor(theme: Theme, height: () => number) {
		this.#theme = theme;
		this.#height = height;
	}

	get focused(): boolean {
		return this.#input.focused;
	}

	set focused(focused: boolean) {
		this.#input.focused = focused;
	}

	/** Shows `rows`, the marked one staying marked. */
	setRows(rows: readonly ChatRow[]): void {
		this.#rows = rows;
		this.#narrow();
	}

	#narrow(): void {
		const typed = this.#input.getValue().trim();
		const rows = typed === "" ? [...this.#rows] : fuzzyFilter([...this.#rows], typed, ({ name, place }) => `${name} ${place}`);
		const now = Date.now();
		const items: SelectItem[] = rows.map(({ session, name, place, usedAt, state }) => ({
			value: session,
			label: STATE[state] + name,
			description: [ago(usedAt, now).padStart(4), place].join("  "),
		}));
		this.#list = new SelectList(items, Math.max(3, this.#height() - 6), getSelectListTheme(), { maxPrimaryColumnWidth: 60 });
		const at = items.findIndex(({ value }) => value === this.#picked);
		if (at > 0) this.#list.setSelectedIndex(at);
		this.#list.onSelectionChange = ({ value }) => {
			this.#picked = value;
		};
		this.#list.onSelect = ({ value }) => {
			const chat = this.#rows.find(({ session }) => session === value);
			if (chat !== undefined) this.onPick(chat);
		};
	}

	handleInput(data: string): void {
		if (matchesKey(data, "escape") || matchesKey(data, "ctrl+c")) return this.onLeave();
		if (matchesKey(data, "ctrl+n")) return this.#list.handleInput(DOWN);
		if (matchesKey(data, "ctrl+p")) return this.#list.handleInput(UP);
		if (["up", "down", "pageUp", "pageDown", "enter"].some((key) => matchesKey(data, key as "up"))) return this.#list.handleInput(data);
		const before = this.#input.getValue();
		this.#input.handleInput(data);
		if (this.#input.getValue() === before) return;
		this.#picked = undefined;
		this.#narrow();
	}

	render(width: number): readonly string[] {
		const { fg, bold } = { fg: this.#theme.fg.bind(this.#theme), bold: this.#theme.bold.bind(this.#theme) };
		const hint = "Enter opens, Esc leaves   ● working   ? waits for you   ! failed";
		return [
			"",
			truncateToWidth(` ${bold(fg("accent", "Chats"))}`, width),
			...this.#input.render(width - 1).map((line) => ` ${line}`),
			"",
			...this.#list.render(width),
			truncateToWidth(` ${fg("dim", hint)}`, width),
		];
	}

	invalidate(): void {
		this.#input.invalidate();
		this.#list.invalidate();
	}
}
