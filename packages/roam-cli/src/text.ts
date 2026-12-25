// Text from elsewhere (an agent, a tool, a file) made safe and short for a terminal.

import { replaceControlCharacters, stripTerminalSequences } from "@earendil-works/pi-tui";

/** `text` without anything a terminal would obey: no colours, no moves, no clipboard; lines and tabs stay. */
export function clean(text: string): string {
	// Most text has none: only what has is taken apart.
	if (!/[\x00-\x08\x0b-\x1f\x7f-\x9f]/.test(text)) return text;
	return stripTerminalSequences(text.replaceAll("\r\n", "\n"))
		.split("\n")
		.map((line) => line.split("\t").map(replaceControlCharacters).join("\t"))
		.join("\n");
}

/** Any JSON with every text in it cleaned. */
export function cleanAll<T>(value: T): T {
	if (typeof value === "string") return clean(value) as T;
	if (Array.isArray(value)) return value.map(cleanAll) as T;
	if (typeof value !== "object" || value === null) return value;
	return Object.fromEntries(Object.entries(value).map(([key, inner]) => [key, cleanAll(inner)])) as T;
}

/** How long ago `then` was, in one short word. */
export function ago(then: number, now: number): string {
	const minutes = Math.floor((now - then) / 60_000);
	if (minutes < 1) return "now";
	if (minutes < 60) return `${minutes}m`;
	if (minutes < 60 * 24) return `${Math.floor(minutes / 60)}h`;
	return `${Math.floor(minutes / (60 * 24))}d`;
}

/** `text` on one line. */
export function oneLine(text: string): string {
	return clean(text).replace(/\s+/g, " ").trim();
}
