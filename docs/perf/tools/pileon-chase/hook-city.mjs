#!/usr/bin/env node
// SCRATCH HOOK (Performance and Platform, 2026-12-19): frame drops while the picture turns, in a city against open country. Scratch tree only, after hook-frame.mjs.
//  - chase_frame.gd: `--stage=city|open` moves the fight, on the first measured frame, to the densest block of buildings on the ring or to the widest stretch with none (a staging
//    write to the sim, scratch only), and asks for a swing of `--swing-deg` (90) every `--swing-every` (300) ticks, turning back each time, as the netcode checks ask.
//  - timers, whole-call, in microseconds a frame (columns c_*): the planet's refresh (re-posing and re-reading buildings), its culling, the see-through (occluder) search, the
//    ground's street pick, World's sight reads and the swing's own sim step.
//   node hook-city.mjs <scratch tree>
import { readFileSync, writeFileSync } from 'node:fs';

const root = process.argv[2];
const read = (f) => readFileSync(`${root}/${f}`, 'utf8').replace(/\r\n/g, '\n');
const write = (f, s) => writeFileSync(`${root}/${f}`, s);
const once = (s, anchor, to, f) => {
  if (s.split(anchor).length !== 2) throw new Error(`${f}: anchor not found once: ${JSON.stringify(anchor)}`);
  return s.replace(anchor, () => to);
};

const COLS = [];
// whole-call timer around a one-line `func` (static or not); adds to ChaseT.s[col]
const wrap = (file, name, col) => {
  const s = read(file);
  const m = s.match(new RegExp(`^(static )?func ${name}\\((.*)\\)( -> ([A-Za-z0-9_.\\[\\]]+))?:.*$`, 'm'));
  if (!m) throw new Error(`${file}:${name}: no one-line func header`);
  const [head, , args, , ret] = m;
  const names = []; let depth = 0, cur = '';
  for (const c of args + ',') {
    if (c === '(' || c === '[' || c === '{') depth++;
    if (c === ')' || c === ']' || c === '}') depth--;
    if (c === ',' && depth === 0) { if (cur.trim()) names.push(cur.trim().split(/[:= ]/)[0]); cur = ''; } else cur += c;
  }
  const call = `${name}_chw_(${names.join(', ')})`;
  const add = `\tChaseT.add("${col}", chw_)`;
  const body = ret === 'void' || !ret ? [`\t${call}`, add] : [`\tvar chr_ = ${call}`, add, '\treturn chr_'];
  write(file, s.replace(head, () => [head, '\tvar chw_: int = Time.get_ticks_usec()', ...body, '', '', head.replace(`func ${name}(`, `func ${name}_chw_(`)].join('\n')));
  if (!COLS.includes(col)) COLS.push(col);
};
const P = 'render/core/planet_view.gd';
wrap(P, 'refresh', 'c_refresh');
wrap(P, 'cull_to', 'c_cull');
wrap(P, 'occluder_candidates', 'c_occl');
wrap(P, 'occluders', 'c_occl');
wrap('render/core/tile_ground.gd', '_pick_streets', 'c_streets');
wrap('sim/world/landmarks.gd', 'inView', 'c_sight');
wrap('sim/world/landmarks.gd', 'sees', 'c_sight');
wrap('sim/core/swing.gd', 'tick', 'c_swingsim');

let d = read('chase_frame.gd');
d = once(d, 'const KEYS: Array = [', `const KEYS: Array = [${COLS.map((c) => `"${c}", `).join('')}`, 'chase_frame.gd');
d = once(d, 'var _held: int = 0', 'var _stg: String = ""\nvar _swing_every: int = 300\nvar _swing_deg: float = 90.0\nvar _swing_way: float = 1.0\nvar _asked: int = 0\nvar _held: int = 0', 'chase_frame.gd');
d = once(d, '\t\telif a == "--lan":\n', '\t\telif a.begins_with("--stage="):\n\t\t\t_stg = a.substr(8)\n\t\telif a.begins_with("--swing-every="):\n\t\t\t_swing_every = int(a.substr(14))\n\t\telif a.begins_with("--swing-deg="):\n\t\t\t_swing_deg = float(a.substr(12))\n\t\telif a == "--lan":\n', 'chase_frame.gd');
d = once(d, '\t\tvar S = _main.host.S\n', [
  '\t\tvar S = _main.host.S',
  '\t\tif _stg != "" and _n == 0:',
  '\t\t\t_stage_at(S)',
  '\t\tif _stg != "" and _n > 120 and int(S.tick) % _swing_every == 0:',
  '\t\t\tif SimSwing.ask(S, {"deg": _swing_deg * _swing_way, "cause": "launch"}):',
  '\t\t\t\t_swing_way = -_swing_way',
  '\t\t\t\t_asked += 1',
  '',
].join('\n'), 'chase_frame.gd');
d = once(d, 'func _built() -> bool:\n', [
  '# the densest block of standing buildings (bins of 2,000 units), or the middle of the longest run of empty bins; the bodies in the fight are moved there, keeping their places about player one',
  'func _stage_at(S) -> void:',
  '\tvar w: float = SimConst.PLANET_NC * SimConst.COL',
  '\tvar n: int = int(w / 2000.0)',
  '\tvar bins: PackedInt32Array = PackedInt32Array()',
  '\tbins.resize(n)',
  '\tfor b in S.buildings:',
  '\t\tif b.alive:',
  '\t\t\tbins[clampi(int(SimWrap.wrap(b.x) / 2000.0), 0, n - 1)] += 1',
  '\tvar best: int = -1',
  '\tvar score: int = -1',
  '\tfor i in range(n):   # three bins together: what a picture there holds',
  '\t\tvar sum: int = bins[(i + n - 1) % n] + bins[i] + bins[(i + 1) % n]',
  '\t\tif _stg == "city":',
  '\t\t\tif sum > score:',
  '\t\t\t\tscore = sum',
  '\t\t\t\tbest = i',
  '\t\telif WorldBiomes.biomeAt(i * 2000.0 + 1000.0) != "ocean" and (best < 0 or sum < score):',
  '\t\t\tscore = sum',
  '\t\t\tbest = i',
  '\tprint("chase_frame: %d buildings in the 6000 about the spot; %d in all" % [score, S.buildings.size()])',
  '\tvar cx: float = best * 2000.0 + 1000.0',
  '\tvar x0: float = S.fighters[0].x',
  '\tfor f in S.fighters:',
  '\t\tif f.hd != null and f.out:',
  '\t\t\tcontinue',
  '\t\tf.x = SimWrap.wrap(cx + SimWrap.sdx(x0, f.x))',
  '\t\tf.y = maxf(float(f.y), WorldTerrain.groundY(S, f.x) + 100.0)',
  '\tprint("chase_frame: staged %s at x %.0f (%d buildings in that 2000, biome %s)" % [_stg, cx, bins[best], WorldBiomes.biomeAt(cx)])',
  '',
  '',
  'func _built() -> bool:',
  '',
].join('\n'), 'chase_frame.gd');
d = once(d, '\t\t\tvar last_seen: Vector2 = get_viewport().get_visible_rect().size\n', '\t\t\tprint("chase_frame: swings asked %d" % _asked)\n\t\t\tvar last_seen: Vector2 = get_viewport().get_visible_rect().size\n', 'chase_frame.gd');
write('chase_frame.gd', d);
console.log(`hook-city applied (${COLS.join(', ')})`);
