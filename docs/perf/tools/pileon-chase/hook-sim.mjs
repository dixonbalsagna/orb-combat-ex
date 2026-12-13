#!/usr/bin/env node
// SCRATCH HOOK (Performance and Platform, 2026-12-12): splits the sim step by part, a row a host tick. Scratch tree only, after hook-frame.mjs (ChaseT) and chase_frame.gd.
// Every top-level statement (or whole block) of the named functions is timed as one unit "x.<function>.<what it calls>@<line>"; a unit left by an early return is not counted
// and shows as the function's remainder. Each tick also keeps the feed lines and the counts of effect events, so a slow tick can be read for what happened on it.
// Written to <out>.sim.jsonl beside the frame CSV. Reading it: sim-split.mjs.   node hook-sim.mjs <scratch tree> [--fn file:name]...
import { readFileSync, writeFileSync } from 'node:fs';

const root = process.argv[2];
const argv = process.argv.slice(3);
const read = (f) => readFileSync(`${root}/${f}`, 'utf8').replace(/\r\n/g, '\n');
const write = (f, s) => writeFileSync(`${root}/${f}`, s);
const once = (s, anchor, to, f) => {
  if (s.split(anchor).length !== 2) throw new Error(`${f}: anchor not found once: ${JSON.stringify(anchor)}`);
  return s.replace(anchor, () => to);
};

const DEFAULT = [
  'sim/core/sim.gd:_fightTick',
  'sim/director/exchange.gd:dirUpdate',
  'sim/director/exchange.gd:_update',
  'sim/director/horde.gd:tick',
  'sim/director/horde.gd:shots',
  'sim/core/fighter.gd:stepFighter',
  'sim/input/control.gd:control',
  'sim/world/collateral.gd:tick',
];
const extra = argv.flatMap((x, i) => (x === '--fn' ? [argv[i + 1]] : []));

const instrument = (spec) => {
  const [file, name] = spec.split(':');
  const L = read(file).split('\n');
  const start = L.findIndex((l) => new RegExp(`^(static )?func ${name}\\(`).test(l));
  if (start < 0) throw new Error(`${spec}: no such function`);
  let end = start + 1;
  while (end < L.length && !/^(static func|func|var|const|static var|class|signal|enum|@|static func)\b/.test(L[end])) end++;
  const heads = [];
  for (let i = start + 1; i < end; i++) if (/^\t(?![\t#)\]}]|else\b|elif\b|\s)/.test(L[i])) heads.push(i);
  const out = L.slice(0, start + 1);
  out.push(`\tvar chm_: int = Time.get_ticks_usec()`);
  out.push(...L.slice(start + 1, heads[0]));
  let n = 0;
  heads.forEach((h, k) => {
    const next = k + 1 < heads.length ? heads[k + 1] : end;
    let last = h;
    for (let i = h; i < next; i++) if (/^\t+\S/.test(L[i]) && !/^\t+#/.test(L[i])) last = i;
    out.push(...L.slice(h, last + 1));
    const text = L.slice(h, last + 1).join(' ');
    const call = text.match(/\b([A-Z][A-Za-z]+\.[a-z_A-Z]+|_[a-zA-Z]+)\(/);
    const label = (call ? call[1] : L[h].trim().split('#')[0].slice(0, 28)).replace(/["\\]/g, "'");
    if (!/^\t(return|pass)\b/.test(L[h])) { out.push(`\tchm_ = ChaseT.add("x.${name}.${label}@${h + 1}", chm_)`); n++; }
    out.push(...L.slice(last + 1, next));
  });
  out.push(...L.slice(end));
  write(file, out.join('\n'));
  console.log(`hook-sim: ${spec} ${n} units`);
};
for (const spec of [...DEFAULT, ...extra]) instrument(spec);

let t = read('chase_t.gd');
if (!t.includes('static var ticks')) write('chase_t.gd', t + 'static var ticks: Array = []\n');

const host = 'render/core/sim_host.gd';
let h = read(host);
h = once(h, '\tvar t0: int = Time.get_ticks_usec()\n\trecorder.before_step(S, inputs)', '\tvar t0: int = Time.get_ticks_usec()\n\tvar chs_: int = t0\n\trecorder.before_step(S, inputs)', host);
// The bot's first press is pinned to match tick 128 (where the quiet runs start it): left to a count of warm-up frames, one slow frame under load moves it a tick and the fight
// goes another way.
h = once(h, '\tif Engine.has_meta("chase_pad"):\n\t\tvar cp = ', '\tif Engine.has_meta("chase_pad") and S.tick >= 128:\n\t\tvar cp = ', host);
h = once(h, '\tct = ChaseT.add("t_sim", ct)\n', [
  '\tct = ChaseT.add("t_sim", ct)',
  '\tvar chd_: Dictionary = {"tick": S.tick, "step": ct - chs_}',
  '\tfor chk_ in ChaseT.s.keys():',
  '\t\tif String(chk_).begins_with("x."):',
  '\t\t\tchd_[chk_] = ChaseT.s[chk_]',
  '\t\t\tChaseT.s.erase(chk_)',
  '\tif Engine.has_meta("chase_pad"):',
  '\t\tvar chf_: Array = []',
  '\t\tfor chl_ in S.out.feed:',
  '\t\t\tchf_.append(String(chl_.tag))',
  '\t\tvar chx_: Dictionary = {}',
  '\t\tfor che_ in S.out.fx:',
  '\t\t\tchx_[che_.type] = int(chx_.get(che_.type, 0)) + 1',
  '\t\tchd_["feed"] = chf_',
  '\t\tchd_["fx"] = chx_',
  '\t\tchd_["wave"] = S.horde.wave',
  '\t\tchd_["shots"] = 0',
  '\t\tchd_["lost"] = float(S.world.structuresLost)',
  '\t\tChaseT.ticks.append(chd_)',
  '',
].join('\n'), host);
write(host, h);

let d = read('chase_frame.gd');
d = once(d, '\t\t\tvar last_seen: Vector2 = get_viewport().get_visible_rect().size\n', [
  '\t\t\tvar chj_ := FileAccess.open(_out + ".sim.jsonl", FileAccess.WRITE)',
  '\t\t\tfor chr_ in ChaseT.ticks:',
  '\t\t\t\tchj_.store_line(JSON.stringify(chr_))',
  '\t\t\tchj_.close()',
  '\t\t\tvar last_seen: Vector2 = get_viewport().get_visible_rect().size',
  '',
].join('\n'), 'chase_frame.gd');
const pad = d.match(/^\t\tEngine\.set_meta\("chase_pad".*\n/m);
if (!pad) throw new Error('chase_frame.gd: the pad line');
d = d.replace(pad[0], () => '');
d = once(d, '\t\t_stage = 2\n', pad[0].replace(/^\t\t/, '\t\t') + '\t\t_stage = 2\n', 'chase_frame.gd');
write('chase_frame.gd', d);
console.log('hook-sim applied');
