// This PC's sign-in at the Pi: made once from a link of the page's "Sign in another device", kept in a file only its
// user may read, and ended with `roam logout` or in the page's settings. It may do all its person may.

import { chmodSync, mkdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { homedir } from "node:os";
import { dirname, join } from "node:path";

/** Where the Pi is, and what signs this PC in there. */
export type SignIn = { readonly origin: string; readonly token: string };

/** Where Pi Roam answers a link's sign-in, whether a sign-in still counts, and its end. */
const LINK_PATH = "/_pi-roam/sign-in/link/";
export const SIGNED_IN_PATH = "/_pi-roam/signed-in";
const SIGN_OUT_PATH = "/_pi-roam/sign-out";

const TIMEOUT_MS = 15_000;

function file(): string {
	return join(process.env["XDG_STATE_HOME"] || join(homedir(), ".local/state"), "roam-cli/sign-in.json");
}

/** The sign-in kept here; undefined without one. */
export function savedSignIn(): SignIn | undefined {
	let text: string;
	try {
		text = readFileSync(file(), "utf8");
	} catch {
		return undefined;
	}
	const { origin, token } = JSON.parse(text) as Partial<SignIn>;
	return typeof origin === "string" && typeof token === "string" ? { origin, token } : undefined;
}

function save(signIn: SignIn): void {
	mkdirSync(dirname(file()), { recursive: true, mode: 0o700 });
	writeFileSync(file(), `${JSON.stringify(signIn)}\n`, { mode: 0o600 });
	// A file there before keeps its mode.
	chmodSync(file(), 0o600);
}

/** Forgets the sign-in kept here. */
export function forgetSignIn(): void {
	rmSync(file(), { force: true });
}

/** A sign-in link's Pi and one-time token; a text says what is wrong with it. */
export function readLink(text: string): { readonly origin: string; readonly token: string } | string {
	if (!URL.canParse(text.trim())) return "That is no link.";
	const link = new URL(text.trim());
	const token = link.hash.slice(1);
	if (link.pathname !== LINK_PATH || token === "")
		return "That is no sign-in link. In Pi Roam: Your settings, Sign-ins and security, Sign in another device.";
	const here = ["127.0.0.1", "localhost", "[::1]"].includes(link.hostname);
	if (link.protocol !== "https:" && !(here && link.protocol === "http:"))
		return "That link would send the sign-in unprotected: open Pi Roam at its https address and make one there.";
	return { origin: link.origin, token };
}

/** Signs this PC in with a link's token, once, and keeps the sign-in; a text says why it didn't work. */
export async function signInWith(link: { readonly origin: string; readonly token: string }): Promise<SignIn | string> {
	const response = await fetch(link.origin + LINK_PATH, {
		method: "POST",
		headers: { "content-type": "application/json", "user-agent": "roam-cli (terminal)" },
		body: JSON.stringify({ token: link.token }),
		redirect: "error",
		signal: AbortSignal.timeout(TIMEOUT_MS),
	});
	const answer = (await response.json().catch(() => null)) as { readonly token?: unknown } | null;
	if (typeof answer?.token !== "string") return "Pi Roam didn't take that link: it works once, for a few minutes. Make a new one.";
	const signIn = { origin: link.origin, token: answer.token };
	save(signIn);
	return signIn;
}

/** Whether `signIn` still counts; undefined when the Pi can't be asked. */
export async function stillSignedIn(signIn: SignIn): Promise<boolean | undefined> {
	try {
		const { status } = await fetch(signIn.origin + SIGNED_IN_PATH, {
			headers: { authorization: `Bearer ${signIn.token}` },
			signal: AbortSignal.timeout(TIMEOUT_MS),
		});
		return status === 401 ? false : status < 400 ? true : undefined;
	} catch {
		return undefined;
	}
}

/** Ends the sign-in at the Pi; whether it could be told. */
export async function signOut(signIn: SignIn): Promise<boolean> {
	try {
		const response = await fetch(signIn.origin + SIGN_OUT_PATH, {
			method: "POST",
			headers: { authorization: `Bearer ${signIn.token}`, origin: signIn.origin },
			signal: AbortSignal.timeout(TIMEOUT_MS),
		});
		return response.ok || response.status === 401;
	} catch {
		return false;
	}
}
