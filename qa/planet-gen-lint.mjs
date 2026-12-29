#!/usr/bin/env node
// Planet-generation lint. A setup that names "planet" and no "planetGen" plays the data's generation
// (data/biomes/climate.json "gen"), not the one the game starts (data/biomes/world.json "fixed").
// docs/qa/planet-generation-in-checks.md has the list and the reason.
//
//   node qa/planet-gen-lint.mjs [--root=<folder>]     exit 0: nothing found. exit 1: each place printed.
//
// A place passes when:
//   - its {...} names "planetGen" itself (not only in a literal nested inside it);
//   - its {...} is a report record: it has a "gen" key, or its "planet" value is text, a list or a dictionary;
//   - it is a ["planet"] = write, or a literal handed to merge/merged, and the same function names planetGen,
//     setup_of( or WorldDefault.apply( , or copies a dictionary of the same file that names planetGen;
//   - its literal only asks a size (handed straight to colsOf);
//   - a comment on its line, or on the line above, has `planet-gen:` followed by the reason.
// It cannot see a setup that goes through the game (main.start_match adds the generation by itself, and
// replaces one the caller named). Write `planet-gen: through main.start_match` there.
import { readFileSync, readdirSync } from 'node:fs';
import { join, relative } from 'node:path';
import { fileURLToPath } from 'node:url';

export const WANTED = /(^qa\/|^tools\/|\/tools\/|\/tests?\/|_(check|probe|read|bench|test)\.gd$)/;
const SKIP = new Set(['.git', '.godot', '.private', 'docs', 'homework', 'node_modules', 'export', 'build', 'builds']);

// `code` is the text with comments blanked; `flat` also blanks what is inside strings. Both keep every position.
export function mask(text) {
  const code = text.split('');
  const flat = text.split('');
  const notes = new Map(); // line -> comment
  let line = 1;
  let quote = '';
  for (let i = 0; i < text.length; i++) {
    const c = text[i];
    if (c === '\n') { line++; continue; }
    if (quote) {
      if (c === '\\') { flat[i] = ' '; if (text[i + 1] !== '\n') flat[i + 1] = ' '; i++; continue; }
      if (text.startsWith(quote, i)) { i += quote.length - 1; quote = ''; continue; }
      flat[i] = ' ';
      continue;
    }
    if (c === '#') {
      let j = i;
      while (j < text.length && text[j] !== '\n') { code[j] = ' '; flat[j] = ' '; j++; }
      notes.set(line, text.slice(i, j));
      i = j - 1;
      continue;
    }
    if (c === '"' || c === "'") {
      quote = text.startsWith(c.repeat(3), i) ? c.repeat(3) : c;
      i += quote.length - 1;
    }
  }
  return { code: code.join(''), flat: flat.join(''), notes };
}

// every {...} as [open, close]
function braces(flat) {
  const out = [];
  const stack = [];
  for (let i = 0; i < flat.length; i++) {
    if (flat[i] === '{') stack.push(i);
    else if (flat[i] === '}' && stack.length) out.push([stack.pop(), i]);
  }
  return out;
}

// a literal's own text, with the literals nested in it blanked
function own(code, flat, open, close) {
  let depth = 0;
  let out = '';
  for (let i = open + 1; i < close; i++) {
    if (flat[i] === '{') depth++;
    out += depth ? ' ' : code[i];
    if (flat[i] === '}') depth--;
  }
  return out;
}

function functionAround(code, at) {
  const starts = [0];
  for (const m of code.matchAll(/^(static\s+)?func\s/gm)) starts.push(m.index);
  let from = 0;
  let to = code.length;
  for (const s of starts) {
    if (s <= at) from = s;
    else { to = s; break; }
  }
  return code.slice(from, to);
}

export function scan(text) {
  const { code, flat, notes } = mask(text.replace(/\r/g, ''));
  const all = braces(flat);
  const lineOf = (at) => code.slice(0, at).split('\n').length;
  const excused = (line) => [line, line - 1].some((n) => /planet-gen:\s*\S/.test(notes.get(n) || ''));
  const plain = /"planetGen"|setup_of\(|WorldDefault\.apply\(/;
  // dictionaries of this file that name the generation: a copy of one carries it
  const bases = [];
  for (const m of code.matchAll(/\b(?:const|var)\s+(\w+)[^=\n]*=\s*\{/g)) {
    const open = m.index + m[0].length - 1;
    const box = all.find(([o]) => o === open);
    if (box && /"planetGen"\s*:/.test(own(code, flat, box[0], box[1]))) bases.push(m[1]);
  }
  const named = { test: (body) => plain.test(body) || bases.some((b) => new RegExp(`\\b${b}\\.(duplicate|merged)\\(`).test(body)) };
  const hits = [];
  const add = (at, why) => {
    const line = lineOf(at);
    if (!excused(line)) hits.push({ line, why, text: text.split('\n')[line - 1].trim().slice(0, 140) });
  };

  for (const m of code.matchAll(/"planet"\s*:\s*/g)) {
    const after = code[m.index + m[0].length];
    if (after === '"' || after === '[' || after === '{') continue;
    let box = null;
    for (const [o, c] of all) if (o < m.index && c > m.index && (!box || o > box[0])) box = [o, c];
    if (!box) continue;
    const mine = own(code, flat, box[0], box[1]);
    if (/"planetGen"\s*:/.test(mine) || /"gen"\s*:/.test(mine)) continue;
    if (/colsOf\(\s*$/.test(code.slice(Math.max(0, box[0] - 40), box[0]))) continue;
    const merged = /\.merged?\(\s*$/.test(code.slice(Math.max(0, box[0] - 40), box[0]));
    if (merged && named.test(functionAround(code, m.index))) continue;
    add(m.index, 'a setup names "planet" and no "planetGen"');
  }

  for (const m of code.matchAll(/\["planet"\]\s*=(?!=)/g)) {
    if (named.test(functionAround(code, m.index))) continue;
    add(m.index, '["planet"] is written and the function never names the generation');
  }
  return hits.sort((a, b) => a.line - b.line);
}

// Places the lint flags and that need nothing: [file, a piece of the flagged line, why]. A new place in one of these files is still flagged.
export const ALLOW = [
  ['render/camera/tests/clip_digest.gd', 'setup = {"planet": 7', 'through the game, which adds generation 3'],
  ['render/camera/tests/juggle_look_read.gd', 'var o := {', 'the generation comes from a base the lint cannot follow'],
  ['render/camera/tests/slide_hold_check.gd', 'fly[k] = {', 'a record with a "planet" key, not a setup'],
  ['render/tools/boot_act_check.gd', 'main.start_match(', 'through the game'],
  ['render/tools/drawn_check.gd', 'main.start_match(', 'through the game'],
  ['render/tools/ground_gap_check.gd', 'main.start_match(', 'through the game'],
  ['render/tools/run_calm_check.gd', 'main.start_match(', 'through the game'],
  ['render/tools/ground_gap_check.gd', 'var setup: Dictionary = {"planet": planet', 'through the game'],
  ['render/tools/ground_rim_check.gd', 'main.start_match(', 'through the game'],
  ['render/tools/tile_store_check.gd', 'main.start_match(', 'through the game'],
  ['tools/preview/smoke_match.gd', '"planet"', 'through the game'],
  ['render/tools/two_player_read.gd', 'var o := {', 'the generation comes from a base the lint cannot follow'],
  ['sim/director/tools/horde_check.gd', '"planetSize": String(st[0])', 'the generation comes from a base the lint cannot follow'],
  ['net/tools/lan_check.gd', 'NetLan.', 'draw rules, no match is played'],
  ['ui/tools/hud_check.gd', '"planet"', 'menu settings, no match is played'],
  ['sim/world/tools/size_check.gd', 'WorldPlanetSize.isHeld', 'not a match'],
  ['sim/world/tools/world_default_check.gd', '"planet"', 'not a match'],
  ['sim/world/tools/ground_again_check.gd', '"planet"', 'not a match'],
  ['sim/world/tools/turn_ticks.gd', '"planet"', 'names generation 2 on a later line'],
  ['tools/flash/flash_worst.gd', '"planet"', 'not a match'],
];
export const allowed = (file, text) => ALLOW.some((a) => a[0] === file && text.includes(a[1]));

function walk(root, dir = root, out = []) {
  for (const e of readdirSync(dir, { withFileTypes: true })) {
    const p = join(dir, e.name);
    if (e.isDirectory()) { if (!SKIP.has(e.name)) walk(root, p, out); }
    else if (e.name.endsWith('.gd')) out.push(relative(root, p).replace(/\\/g, '/'));
  }
  return out;
}

if (process.argv[1] && fileURLToPath(import.meta.url) === join(process.argv[1])) {
  const arg = process.argv.slice(2).find((a) => a.startsWith('--root='));
  const root = arg ? arg.slice(7) : join(fileURLToPath(import.meta.url), '..', '..');
  const files = walk(root).filter((f) => WANTED.test(f)).sort();
  let places = 0;
  let bad = 0;
  for (const f of files) {
    const hits = scan(readFileSync(join(root, f), 'utf8')).filter((h) => !allowed(f, h.text));
    if (hits.length) bad++;
    places += hits.length;
    for (const h of hits) console.log(`${f}:${h.line}  ${h.why}\n    ${h.text}`);
  }
  console.log(`planet-gen-lint: ${places} place(s) in ${bad} file(s), of ${files.length} read`);
  if (!files.length) { console.log('planet-gen-lint: nothing to read, so nothing shown'); process.exit(2); }
  process.exit(places ? 1 : 0);
}
