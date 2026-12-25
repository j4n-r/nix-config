// The connection to Pi Roam, as its page makes it: one socket, opened again whenever it is lost, over which everything
// followed goes on by itself. These are the libraries the page and Pi's plugins use, so a Pi of another version may not
// answer: whatever is asked first gives up after a while and says so.

import {
	BACKGROUND_CONTEXT,
	type ConnectionState,
	type Host,
	LINK_PROTOCOL,
	type PiRoamPrincipal,
	startClient,
	TOKEN_PROTOCOL,
	webSocketLink,
} from "@earendil-works/pi-roam/v1";
import { WebSocket } from "ws";
import { type SignIn, stillSignedIn } from "./sign-in.ts";

export type { ConnectionState };

/** The connection: what holds Pi's objects, and its end. */
export type Pi = { readonly host: Host<PiRoamPrincipal>; stop(): Promise<void> };

/** The server pings every 15 s: a socket silent for longer than this is dead, though it looks open. */
const SILENT_MS = 40_000;
/** Between two looks at the clock; much more in between means the PC slept. */
const TICK_MS = 5_000;

/** What went wrong in words for the person. */
export class Problem extends Error {}

/** Connects with `signIn` and stays connected; `onState` hears how it stands, `onSignedOut` that the sign-in ended. */
export async function connect(
	signIn: SignIn,
	onState: (state: ConnectionState) => void,
	onSignedOut: () => void,
): Promise<Pi> {
	const address = `${signIn.origin.replace(/^http/, "ws")}/chord`;
	const client = await startClient<PiRoamPrincipal>({
		// A page also follows the plugins' scripts; a terminal has none.
		follow: false,
		scripts: undefined as never,
		base: "",
		initial: [],
		modules: {},
		core: [],
		fetchScript: () => Promise.reject(new Error("no scripts")),
		serverBase: async () => undefined,
		outdated: () => {},
		open: (events) => {
			const socket = new WebSocket(address, [LINK_PROTOCOL, `${TOKEN_PROTOCOL}${signIn.token}`]);
			let silence: NodeJS.Timeout | undefined;
			const heard = () => {
				events.received();
				clearTimeout(silence);
				silence = setTimeout(() => socket.terminate(), SILENT_MS);
			};
			socket.on("open", () => {
				events.opened();
				heard();
			});
			socket.on("message", heard);
			socket.on("ping", heard);
			// What failed shows as the connection's state; a close follows.
			socket.on("error", () => {});
			socket.on("close", () => clearTimeout(silence));
			return webSocketLink(socket as never);
		},
		canRetry: async () => {
			const counts = await stillSignedIn(signIn);
			if (counts === false) onSignedOut();
			return counts !== false;
		},
		onConnection: onState,
		onError: () => {},
		environment: {
			now: Date.now,
			after: (ms, callback) => {
				const timer = setTimeout(callback, ms);
				return () => clearTimeout(timer);
			},
			online: () => true,
			onWake: (listener) => {
				let last = Date.now();
				const timer = setInterval(() => {
					const now = Date.now();
					if (now - last > 3 * TICK_MS) listener();
					last = now;
				}, TICK_MS);
				return () => clearInterval(timer);
			},
		},
	});
	return { host: client.host, stop: () => client.stop(BACKGROUND_CONTEXT) };
}

/** `promise`, or a `Problem` saying `what` after `ms`. */
export function within<T>(promise: Promise<T>, ms: number, what: string): Promise<T> {
	const late = Promise.withResolvers<never>();
	const timer = setTimeout(() => late.reject(new Problem(what)), ms);
	return Promise.race([promise, late.promise]).finally(() => clearTimeout(timer));
}
