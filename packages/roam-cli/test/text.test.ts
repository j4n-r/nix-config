import assert from "node:assert/strict";
import { test } from "node:test";
import { readLink } from "../src/sign-in.ts";
import { ago, clean, cleanAll, oneLine } from "../src/text.ts";

test("what a terminal would obey is taken out, lines, tabs and letters stay", () => {
	assert.equal(clean("plain\ttext\n日本 grün 😀"), "plain\ttext\n日本 grün 😀");
	assert.equal(clean("\x1b[31mred\x1b[0m\x1b]0;title\x07 end\r\nnext"), "red end\nnext");
	assert.ok(!/[\x00-\x08\x0b-\x1f\x7f-\x9f]/.test(clean("a\x1b]52;c;ZXZpbA==\x07b\x1bPq\x1b\\\x9b31mc\x00\x08")));
	assert.deepEqual(cleanAll({ a: ["\x1b[1mx\x1b[0m", 1, null], b: true }), { a: ["x", 1, null], b: true });
	assert.equal(oneLine(" a\n\n  b\tc "), "a b c");
});

test("ages are one short word", () => {
	const minute = 60_000;
	assert.deepEqual([0, 59, 60, 60 * 24, 60 * 24 * 9].map((minutes) => ago(0, minutes * minute)), ["now", "59m", "1h", "1d", "9d"]);
});

test("only a sign-in link to a protected address, or to this PC, is taken", () => {
	const path = "/_pi-roam/sign-in/link/";
	assert.deepEqual(readLink(` https://pi.example:8799${path}#a.b \n`), { origin: "https://pi.example:8799", token: "a.b" });
	assert.deepEqual(readLink(`http://127.0.0.1:8799${path}#a.b`), { origin: "http://127.0.0.1:8799", token: "a.b" });
	for (const bad of ["", "a.b", `https://pi.example${path}`, "https://pi.example/#a.b", `http://pi.example${path}#a.b`])
		assert.equal(typeof readLink(bad), "string", bad);
});
