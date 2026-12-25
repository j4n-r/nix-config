// The chats a person has in their Pi, live, the one used last first.

import { BACKGROUND_CONTEXT, PI_WORKSPACE, type RolePlaceRow, RolePlaces } from "@earendil-works/pi-roam/v1";
import { SessionWorkspace } from "@earendil-works/pi-roam/v1/sessions";
import { type Pi, within } from "./pi.ts";
import { oneLine } from "./text.ts";

/** One chat: a session of Pi Roam's. */
export type ChatRow = {
	readonly session: string;
	readonly name: string;
	/** The project or workspace it is in; empty for one right below the root. */
	readonly place: string;
	readonly usedAt: number;
	/** `working` while its agent runs, `needs-you` while it waits for an answer. */
	readonly state: "failed" | "needs-you" | "none" | "working";
};

/** What says that this Pi doesn't speak this program's version. */
const OTHER_VERSION =
	"Pi Roam doesn't answer. If its page works, roam is of another version than the server: update both, and restart Pi Roam.";

/** The chats as they are now, each change told to `listener`; resolves with the first. */
export async function followChats(pi: Pi, listener: (rows: readonly ChatRow[]) => void): Promise<readonly ChatRow[]> {
	const places = await within(
		pi.host.get(
			RolePlaces,
			{ under: PI_WORKSPACE, kind: SessionWorkspace.name, containers: false, makes: "", activity: true },
			BACKGROUND_CONTEXT,
		),
		20_000,
		OTHER_VERSION,
	);
	const watch = await within(places.list.watch(BACKGROUND_CONTEXT), 20_000, OTHER_VERSION);
	watch.start(async (call) => {
		if (call.kind === "value") listener(rowsOf(call.value.rows));
	});
	return rowsOf(watch.value.rows);
}

function rowsOf(rows: readonly RolePlaceRow[]): readonly ChatRow[] {
	return rows
		.map(({ workspace, name, path, activity }) => ({
			session: workspace as string,
			name: oneLine(name) || "Untitled",
			// Its path goes from the root down to itself.
			place: path.slice(1, -1).map((step) => oneLine(step.name)).join(" / "),
			usedAt: activity?.touchedAt ?? 0,
			state: activity?.attention ?? "none",
		}))
		.sort((a, b) => b.usedAt - a.usedAt);
}
