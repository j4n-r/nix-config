// roam: Pi Roam's chats in a terminal.

import { createInterface } from "node:readline/promises";
import { Writable } from "node:stream";
import { text } from "node:stream/consumers";
import { fuzzyFilter } from "@earendil-works/pi-tui";
import type { ChatRow } from "./chats.ts";
import { forgetSignIn, readLink, type SignIn, savedSignIn, signInWith, signOut } from "./sign-in.ts";
import { ago } from "./text.ts";

const HELP = `roam - Pi Roam's chats in the terminal, live

  roam              Pick a chat
  roam <words>      Open the chat whose name fits best
  roam ls           List the chats
  roam login        Sign this PC in, with a link from Pi Roam:
                    Your settings, Sign-ins and security, Sign in another device
  roam logout       Sign this PC out

In a chat: Enter sends (a working agent takes it at its next step), Alt+Enter queues it for
after, Shift+Enter is a new line, Esc stops the agent, Ctrl+S goes to the chats, Ctrl+O opens the
tool calls, Page Up and the wheel go back in the chat, Ctrl+D leaves.
In the chats: type to narrow them, Ctrl+N and Ctrl+P or the arrows move, Enter opens.
`;

async function main(args: readonly string[]): Promise<number> {
	const [command] = args;
	if (command === "--help" || command === "-h" || command === "help") {
		process.stdout.write(HELP);
		return 0;
	}
	if (command === "login") return login();
	const signIn = savedSignIn();
	if (command === "logout") return logout(signIn);
	if (signIn === undefined) return failed("This PC isn't signed in to Pi Roam yet. Run: roam login");
	return chats(signIn, args);
}

async function login(): Promise<number> {
	process.stdout.write("In Pi Roam: Your settings, Sign-ins and security, Sign in another device. Copy the link.\n");
	const link = readLink(await askHidden("Paste it here (it isn't shown): "));
	if (typeof link === "string") return failed(link);
	const before = savedSignIn();
	const signIn = await signInWith(link).catch(() => `Can't reach Pi Roam at ${link.origin}.`);
	if (typeof signIn === "string") return failed(signIn);
	// The one before would stay in Pi Roam's list, used by nobody.
	if (before !== undefined) await signOut(before);
	process.stdout.write(`Signed in at ${signIn.origin}. Run: roam\n`);
	return 0;
}

async function logout(signIn: SignIn | undefined): Promise<number> {
	if (signIn === undefined) return failed("This PC isn't signed in.");
	const told = await signOut(signIn);
	forgetSignIn();
	process.stdout.write(
		told ? "Signed out.\n" : "Forgotten here, but Pi Roam can't be reached: end this sign-in there too, under Sign-ins and security.\n",
	);
	return 0;
}

async function chats(signIn: SignIn, args: readonly string[]): Promise<number> {
	// Loaded only now: `roam login` and `--help` need none of it.
	const [{ connect }, { followChats }, { Screen }, { loadLook, theme }] = await Promise.all([
		import("./pi.ts"),
		import("./chats.ts"),
		import("./screen.ts"),
		import("./look.ts"),
	]);
	let screen: InstanceType<typeof Screen> | undefined;
	let ended = false;
	const over = Promise.withResolvers<never>();
	over.promise.catch(() => {});
	const pi = await connect(
		signIn,
		(state) => screen?.setConnection(state),
		() => {
			ended = true;
			screen?.leave();
			over.reject(new Error("signed out"));
		},
	);
	try {
		const rows = await Promise.race([followChats(pi, (next) => screen?.setChats(next)), over.promise]);
		if (args[0] === "ls") {
			process.stdout.write(rows.map(listed).join(""));
			return 0;
		}
		const words = args.join(" ");
		const first = words === "" ? undefined : fuzzyFilter([...rows], words, ({ name, place }) => `${name} ${place}`)[0];
		if (words !== "" && first === undefined) return failed(`No chat fits "${words}". See: roam ls`);
		screen = new Screen(pi, theme, loadLook());
		screen.setConnection("connected");
		await screen.run(rows, first);
	} catch (error) {
		if (!ended) return failed(error instanceof Error ? error.message : String(error));
	} finally {
		// A lost connection must not keep the program from ending.
		await Promise.race([pi.stop(), new Promise((resolve) => setTimeout(resolve, 1_000))]);
	}
	if (!ended) return 0;
	forgetSignIn();
	return failed("This PC's sign-in was ended in Pi Roam. Run: roam login");
}

function listed({ name, place, usedAt, state }: ChatRow): string {
	return `${ago(usedAt, Date.now()).padStart(4)}  ${name}${place === "" ? "" : `  (${place})`}${state === "none" ? "" : `  [${state}]`}\n`;
}

/** Asks for a line without showing it (empty when the person ends the input); without a terminal, what is piped in. */
async function askHidden(question: string): Promise<string> {
	if (!process.stdin.isTTY) return text(process.stdin);
	process.stdout.write(question);
	const silent = new Writable({ write: (_chunk, _encoding, done) => done() });
	const lines = createInterface({ input: process.stdin, output: silent, terminal: true });
	try {
		const ended = new Promise<string>((resolve) => lines.once("close", () => resolve("")));
		return await Promise.race([lines.question(""), ended]);
	} finally {
		lines.close();
		process.stdout.write("\n");
	}
}

function failed(why: string): number {
	process.stderr.write(`${why}\n`);
	return 1;
}

// What still runs (a socket closing) must not keep the terminal.
process.exit(await main(process.argv.slice(2)));
