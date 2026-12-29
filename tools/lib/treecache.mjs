// Reads of one tree that does not change are made once (the package self-test runs the routes check on the real tree some 35 times: 3,500 file reads a time, at ~9 ms an opening on a slow PC).
// Only paths under `root` are held. A caller never gets the held thing itself: a string cannot be changed, a Buffer or a folder listing is a fresh copy, so one mutation cannot reach the next.
// Returns the call that puts node:fs back.
import fs from 'node:fs';
import { syncBuiltinESMExports } from 'node:module';
import { resolve, sep } from 'node:path';
export function cacheTree(root) {
  const under = resolve(root) + sep, held = new Map(), was = { readFileSync: fs.readFileSync, readdirSync: fs.readdirSync, existsSync: fs.existsSync };
  const copy = (v) => (Buffer.isBuffer(v) ? Buffer.from(v) : Array.isArray(v) ? v.slice() : v);
  for (const [name, f] of Object.entries(was)) fs[name] = (path, options) => {
    if (typeof path !== 'string' || !resolve(path).startsWith(under)) return f(path, options);
    const key = `${name}|${JSON.stringify(options ?? null)}|${resolve(path)}`;
    if (!held.has(key)) held.set(key, f(path, options));   // a read that throws holds nothing
    return copy(held.get(key));
  };
  syncBuiltinESMExports();
  return () => { Object.assign(fs, was); syncBuiltinESMExports(); };
}
