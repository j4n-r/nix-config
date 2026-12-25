# roam

Pi Roam's chats in a terminal, live. The chats stay in Pi Roam: this is a second window into them, so the browser and the
terminal always show the same, also in the middle of an answer. What you type stays on this PC until you send it, so typing
never waits for the network.

## Use

```sh
roam login        # once per PC: Your settings, Sign-ins and security, Sign in another device, in Pi Roam
roam              # pick a chat
roam nvim lag     # the chat whose name fits best
roam ls           # list them
roam logout
```

| Key | Does |
| --- | --- |
| Enter | Sends; a working agent takes it at its next step |
| Alt+Enter | Queues it for when the agent is done |
| Shift+Enter | New line |
| Esc | Stops the agent; what was queued comes back into the editor |
| Ctrl+S | The chats, and Esc back; what you were writing waits in its chat |
| Ctrl+N, Ctrl+P | Down and up in the chats, as the arrows |
| Ctrl+O | Opens and closes the tool calls |
| Page Up, Page Down, wheel | Go through the chat; older messages load at the top |
| Ctrl+D, twice Ctrl+C | Leaves; the agent goes on |

The theme and the editor's keys are the Pi CLI's (`~/.pi/agent`).

## Good to know

- **The sign-in can do all you can in Pi Roam**, not only read chats. It is in `~/.local/state/roam-cli/sign-in.json`, for you
  alone to read. `roam logout` ends it, or Sign-ins and security in Pi Roam.
- **Questions of the agent** are answered in the browser; the terminal says when one waits. Images, widgets and other things
  show there too. New chats are made there.
- **A link needs https**, but on the Pi's own PC: make it on the page's Tailscale address for another PC.

## Versions

It speaks Pi Roam's own protocol, which Pi Roam promises to its plugins, not to other programs, so roam and the server have
to be of one version. `default.nix` builds it with the libraries of `packages/pi-roam.nix`, the server's own package. After
an update there, rebuild both laptops and restart Pi Roam's server; if roam then says that Pi Roam doesn't answer, something
in it changed and roam has to follow. A change of `package-lock.json` needs a new `npmDepsHash` (`prefetch-npm-deps`).

The screen is made of the Pi CLI's parts (`@earendil-works/pi-tui`, `@earendil-works/pi-coding-agent`), pinned in
`package.json`; `src/look.ts` uses two of its inner modules.

## Files

- `src/main.ts`: the commands. `src/sign-in.ts`: the link, the saved sign-in, its end.
- `src/pi.ts`: the connection. `src/chats.ts`: the list. `src/chat.ts`: one chat, followed, and what is sent to it.
- `src/screen.ts`: the screen and its keys. `src/picker.ts`: the list on it. `src/rows.ts`: a transcript.
  `src/tools.ts`: tool calls. `src/look.ts`: theme and keys. `src/text.ts`: text made safe for a terminal.
- `default.nix`: the package. `bin/roam`: runs the sources here instead, with the Pi Roam installed on this PC, whose
  libraries `src/libraries.ts` finds.

`npm install --ignore-scripts`, then `npm run check` and `npm test`.
