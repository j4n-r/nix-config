// Prefix mode with a visible badge. keys.json binds ctrl-b to
// "mod.open:prefix", which opens this mod as a small popup at the top of
// the window. The popup takes the keyboard, shows "PREFIX", and the next
// key runs its action from ./bindings.js, then the popup closes.
// Esc or an unbound key just closes it.

import { View, div } from "gpui-kit";
import { h_flex } from "gpui-base";
import { run, props, closeOverlay, theme, commands, focused, notify } from "herdr";
import bindings from "./bindings.js";

// Keys that only change modifiers; wait for the real key.
const MODIFIER_KEYS = new Set(["shift", "control", "ctrl", "alt", "platform", "cmd", "super", "function", "fn", "capslock"]);

// Turn one character into a key in keys.json syntax, for terminal.send_key.
function keyForChar(ch) {
  const code = ch.charCodeAt(0);
  if (code >= 1 && code <= 26) return "ctrl-" + String.fromCharCode(code + 96);
  if (code === 27) return "escape";
  if (code === 13) return "enter";
  if (code === 9) return "tab";
  if (ch === " ") return "space";
  return ch;
}

export default class Prefix extends View {
  init(_props, cx) {
    // The terminal that had the keyboard before the popup took it.
    this.terminal = focused()?.terminal ?? null;
    // Where the window was when ctrl-b was pressed. If the space or tab
    // changes while the popup is open (a global binding such as ctrl-1 ran
    // before this popup saw the key), the popup closes itself.
    this.startSpace = focused()?.space ?? null;
    this.startTab = focused()?.tab ?? null;
    this.done = false;
    this.handle = cx.focus_handle();
    this.handle.focus();
  }

  // The binding for this key event, trying the spellings keys.json uses.
  lookup(e) {
    const m = e.modifiers ?? {};
    const candidates = [e.keystroke];
    // Shifted punctuation: "!" may arrive as "shift-1" or "shift-!".
    if (e.key_char && !m.control && !m.alt && !m.platform) candidates.push(e.key_char);
    if (e.keystroke.startsWith("shift-")) candidates.push(e.keystroke.slice(6));
    for (const k of candidates) if (k in bindings) return bindings[k];
    return undefined;
  }

  movedAway() {
    const f = focused();
    return !!f && (f.space !== this.startSpace || f.tab !== this.startTab);
  }

  // Give the keyboard to the focused pane of the space/tab now shown.
  focusPane() {
    const f = focused();
    if (f?.pane) run("pane.focus", { pane: f.pane });
    else if (f?.terminal) run("pane.focus", { terminal: f.terminal });
  }

  sendText(text) {
    for (const ch of text) {
      const args = { keys: keyForChar(ch) };
      if (this.terminal) args.terminal = this.terminal;
      run("terminal.send_key", args);
    }
  }

  perform(action, keystroke) {
    if (action && typeof action === "object") return run(action.command, action.args ?? {});
    if (action === "terminal") {
      const args = { keys: keystroke };
      if (this.terminal) args.terminal = this.terminal;
      return run("terminal.send_key", args);
    }
    if (action.startsWith("send:")) return this.sendText(action.slice(5));
    const i = action.indexOf(":");
    if (i < 0) return run(action, {});
    // "name:value": the value fills the command's first argument.
    const name = action.slice(0, i);
    const value = action.slice(i + 1);
    const arg = commands().find((c) => c.name === name)?.args[0]?.name;
    if (!arg) return run(name, {});
    run(name, { [arg]: /^\d+$/.test(value) ? Number(value) : value });
  }

  render(cx) {
    const t = theme();
    if (!this.done && this.movedAway()) {
      this.done = true;
      cx.timer.after(0, () => {
        closeOverlay(props().overlay);
        this.focusPane();
      });
    }
    return h_flex()
      .id("prefix")
      .track_focus(this.handle)
      .on_key_down((e, cx) => {
        if (this.done || MODIFIER_KEYS.has(e.key)) return;
        cx.stop_propagation();
        this.done = true;
        const action = e.key === "escape" ? undefined : this.lookup(e);
        closeOverlay(props().overlay);
        if (action === undefined) return;
        try {
          this.perform(action, e.keystroke);
          // Only after a space/tab switch: other actions may open a dialog
          // that should keep the keyboard.
          if (this.movedAway()) this.focusPane();
        } catch (err) {
          notify({ title: "Prefix key failed", body: `ctrl-b ${e.keystroke}: ${err}`, level: "error" });
        }
      })
      .size_full()
      .items_center()
      .justify_center()
      .rounded(6)
      .bg(t.accent)
      .text_color(t.accent_foreground)
      .text_size(12)
      .font_semibold()
      .child(div().child("PREFIX"));
  }
}
