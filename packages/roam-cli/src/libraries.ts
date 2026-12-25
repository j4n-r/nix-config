// Finds Pi Roam's own libraries in the installed Pi Roam (`PI_ROAM`, set by `bin/roam`): they have to be of the version
// the server runs, so they are no dependency of this program's own.

import { registerHooks } from "node:module";
import { pathToFileURL } from "node:url";

const PIS = /^@earendil-works\/(pi-roam|pi-durable)(\/|$)/;
/** This program's own files; Pi Roam's among themselves are found as ever. */
const OURS = new URL(".", import.meta.url).href;
/** Resolved as if asked for from a file in Pi Roam's folder. */
const from = pathToFileURL(`${process.env["PI_ROAM"]}/roam.js`).href;

registerHooks({
	resolve: (specifier, context, next) =>
		next(specifier, PIS.test(specifier) && context.parentURL?.startsWith(OURS) ? { ...context, parentURL: from } : context),
});
