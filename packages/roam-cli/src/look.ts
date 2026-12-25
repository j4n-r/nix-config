// The Pi CLI's look and keys: the theme and the keybindings chosen there, its tints made from the terminal's own
// colours. The two modules below are the Pi CLI's inner ones, which it doesn't promise to keep; the version is pinned
// (`package.json`), so they change only with an update here.

import { readFileSync } from "node:fs";
import { join } from "node:path";
import { getAgentDir } from "@earendil-works/pi-coding-agent";
import { setKeybindings, type TUI } from "@earendil-works/pi-tui";
import { KeybindingsManager } from "../node_modules/@earendil-works/pi-coding-agent/dist/core/keybindings.js";
import {
	initTheme,
	markTerminalColorsPending,
	setTerminalColors,
	theme,
} from "../node_modules/@earendil-works/pi-coding-agent/dist/modes/interactive/theme/theme.js";

/** The theme as it is at each use. */
export { theme };

/** How long the terminal may take to tell its colours; what it tells later still counts. */
const COLORS_MS = 100;

/** Loads the keys and the theme, before anything is drawn; answers the keys. */
export function loadLook(): KeybindingsManager {
	const keys = KeybindingsManager.create(getAgentDir());
	setKeybindings(keys);
	markTerminalColorsPending();
	initTheme(chosen());
	return keys;
}

/** Takes the terminal's colours into the theme once `tui` runs. */
export async function takeTerminalColors(tui: TUI): Promise<void> {
	const take = (colors: Parameters<typeof setTerminalColors>[0]) => {
		setTerminalColors(colors);
		initTheme(chosen());
		tui.invalidate();
		tui.requestRender();
	};
	take(await tui.queryTerminalColors({ timeoutMs: COLORS_MS, onLateReply: take }).catch(() => ({})));
}

/** The theme's name in the Pi CLI's settings; undefined for its own choice, light or dark as the terminal is. */
function chosen(): string | undefined {
	try {
		const { theme } = JSON.parse(readFileSync(join(getAgentDir(), "settings.json"), "utf8")) as { readonly theme?: unknown };
		return typeof theme === "string" ? theme : undefined;
	} catch {
		return undefined;
	}
}
