# Local setup notes (agent-written)

- Managed by Home Manager: edit the sources in `~/nix-config/home/linux/herdr-app/`
  (and `~/nix-private/herdr-custom-prs/` for `custom-prs`), not the symlinks under
  `~/.config/herdr-app/`. `settings.json` is seeded only if missing so Herdr can
  write zoom, theme, and layout option changes directly.
- Prefix keys: `keys.json` binds only `ctrl-b` to `mod.open:prefix`. The
  `prefix` mod (`mods/prefix/`) shows a "PREFIX" badge at the top of the
  window and runs the next key's action from `mods/prefix/bindings.js`.
  Add or change prefix bindings in `mods/prefix/bindings.js`, not as
  `ctrl-b <key>` chords in `keys.json` (a chord starting with `ctrl-b` would
  conflict with the single `ctrl-b` binding).
  If the space or tab changes while the badge is open (a global key like
  `ctrl-1` ran first), the popup closes itself and focuses the new pane; after
  a prefix key that switches space/tab it also runs `pane.focus`.
- Layout `custom` is a clone of the shipped `main` and is the one in use.
  It points at cloned mods: `custom-sheet-side` (top row shows only the Herdr icon:
  no search field, no sidebar toggle), `custom-sheet-tabs` (no window buttons,
  Files and PRs panel buttons, remembers open panel per tab), `custom-files`
  (renders `.md`/`.markdown`/`.mdx` with `TextView.markdown` at 16px, remembers
  open file and expanded folders per tab), `custom-prs` (PR triage panel, supplied
  by `nix-private`), `custom-sheet-pane` (pane headers without the hover
  split/zoom/close buttons). The Changes panel is removed and the `panel` column
  has no `max`. Edit these clones, not the shipped `main`, `sheet-*` or `files`.
