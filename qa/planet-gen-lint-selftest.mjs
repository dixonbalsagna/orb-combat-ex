#!/usr/bin/env node
// Self-test of qa/planet-gen-lint.mjs: text in, places out. Writes nothing and starts nothing.
//   node qa/planet-gen-lint-selftest.mjs
import { scan, WANTED } from './planet-gen-lint.mjs';

let failed = 0;
const row = (name, src, want) => {
  const got = scan(src).map((h) => h.line);
  const ok = JSON.stringify(got) === JSON.stringify(want);
  if (!ok) failed++;
  console.log(`${ok ? 'ok   ' : 'FAIL '} ${name}${ok ? '' : `: wanted lines ${JSON.stringify(want)}, got ${JSON.stringify(got)}`}`);
};

row('a setup with no generation is found', 'var s = {"planet": 7, "touch": 3}\n', [1]);
row('one with it passes', 'var s = {"planet": 7, "planetGen": 3}\n', []);
row('over several lines', 'var s = {"planet": 7,\n\t"touch": 3,\n\t"planetGen": 3}\n', []);
row('a generation in a nested literal does not count', 'var s = {"planet": 7, "other": {"planetGen": 3}}\n', [1]);
row('a generation in the next literal does not count', 'var a = {"planet": 7}\nvar b = {"planet": 7, "planetGen": 3}\n', [1]);
row('a generation only in a comment does not count', 'var s = {"planet": 7}  # "planetGen": 3\n', [1]);
row('planetSize is not planetGen', 'var s = {"planet": 7, "planetSize": "big"}\n', [1]);
row('the excuse on the line', 'var s = {"planet": 7}  # planet-gen: the data default is what this tests\n', []);
row('the excuse on the line above', '# planet-gen: through main.start_match\nvar s = {"planet": 7}\n', []);
row('an excuse with no reason does not count', 'var s = {"planet": 7}  # planet-gen:\n', [1]);
row('a comment that names planet is not a setup', '# {"planet": 7}\nvar s = {}\n', []);
row('a # inside a string is not a comment', 'var t = "#"\nvar s = {"planet": 7}\n', [2]);
row('a brace inside a string is not a brace', 'var s = {"planet": 7, "word": "}", "planetGen": 3}\n', []);
row('a report record passes (its "gen")', 'var r = {"planet": 7, "gen": 3}\n', []);
row('command-line options pass (text)', 'var o := {"planet": "7", "seed": "1"}\n', []);
row('an answer list passes', 'return {"planet": [1, 2]}\n', []);
row('a later write with no generation is found', 'func f():\n\tvar su = {}\n\tsu["planet"] = 7\n', [3]);
row('a later write beside the generation passes', 'func f():\n\tsu["planet"] = 7\n\tsu["planetGen"] = 3\n', []);
row('a later write over the default world passes', 'func f():\n\tvar su = WorldDefault.apply({}, 1, true)\n\tsu["planet"] = 7\n', []);
row('the generation in another function does not count', 'func f():\n\tsu["planet"] = 7\n\nfunc g():\n\tsu["planetGen"] = 3\n', [2]);
row('a literal merged over the default world passes', 'func f():\n\tvar how = WorldDefault.apply({}, 1, true)\n\thow.merge({"planet": 4}, true)\n', []);
row('a literal merged over an unknown base is found', 'func f():\n\thow.merge({"planet": 4}, true)\n', [2]);
row('a copy of a base that names the generation passes', 'const P = {"planet": 7, "planetGen": 3}\nfunc f():\n\tvar su = P.duplicate()\n\tsu["planet"] = 4\n', []);
row('a copy of a base that names none is found', 'const P = {"intro": false}\nfunc f():\n\tvar su = P.duplicate()\n\tsu["planet"] = 4\n', [4]);
row('a size question is not a setup', 'var c = WorldPlanetSize.colsOf({"planet": 1, "planetSize": "big"})\n', []);
row('a read is not a write', 'if su["planet"] == 7:\n\tpass\n', []);
row('CRLF text is read the same', 'var s = {"planet": 7}\r\n', [1]);

for (const [path, want] of [['sim/world/tools/x_check.gd', true], ['render/camera/tests/y.gd', true], ['qa/godot/calm.gd', true], ['net/lan.gd', false], ['sim/core/sim.gd', false]]) {
  const ok = WANTED.test(path) === want;
  if (!ok) failed++;
  console.log(`${ok ? 'ok   ' : 'FAIL '} ${path} is ${want ? '' : 'not '}read`);
}

console.log(`planet-gen-lint-selftest: ${failed} check(s) failed`);
process.exit(failed ? 1 : 0);
