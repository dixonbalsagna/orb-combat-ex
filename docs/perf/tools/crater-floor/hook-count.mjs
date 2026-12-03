// Counts and times the extra work a flattened crater adds to a ground read, in a SCRATCH tree that already carries World's crater-flatten diffs. Never run it on the repo.
//   node docs/perf/tools/crater-floor/hook-count.mjs <scratch tree>
// WorldStore gets: pfCalls (store scans with any record), pfFlat (scans that took the level-floor block), pfUs (microseconds inside that block, outermost only: the block reads the field, which may read the store).
// SimHost, if present, adds the same deltas taken inside its sim steps to pfSimFlat / pfSimUs, so a view run can tell the sim's reads from the picture's.
import { readFileSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const REPO = resolve(fileURLToPath(new URL('../../../..', import.meta.url)));
const tree = resolve(process.argv[2] || '');
if (!process.argv[2] || tree === REPO) { console.error('give a scratch tree, not the repo'); process.exit(2); }

const edit = (rel, pairs) => {
  const f = join(tree, rel);
  let s = readFileSync(f, 'utf8');
  for (const [from, to] of pairs) {
    if (s.split(from).length !== 2) throw new Error(`${rel}: anchor not found once: ${from.slice(0, 70)}`);
    s = s.replace(from, () => to);
  }
  writeFileSync(f, s);
};

const HEAD = '\tif not fks.is_empty() and "planetRing" in S:';
edit('sim/world/store.gd', [
  ['static func _scan(', 'static var pfCalls: int = 0\nstatic var pfFlat: int = 0\nstatic var pfUs: int = 0\nstatic var pfDepth: int = 0\nstatic var pfSimFlat: int = 0\nstatic var pfSimUs: int = 0\n\n\nstatic func _scan('],
  ['\tif int(S.storeN) == 0:\n\t\treturn 0.0\n\tvar R: float = _R()\n\tvar ent: Dictionary = _index(S)\n\tvar key: int = _key(_box(qx * R), _box(qy * R), _box(qz * R))\n\tif not ent.grid.has(key):\n\t\treturn 0.0\n\tvar lst',
    '\tif int(S.storeN) == 0:\n\t\treturn 0.0\n\tpfCalls += 1\n\tvar R: float = _R()\n\tvar ent: Dictionary = _index(S)\n\tvar key: int = _key(_box(qx * R), _box(qy * R), _box(qz * R))\n\tif not ent.grid.has(key):\n\t\treturn 0.0\n\tvar lst'],
  [HEAD, '\tvar pfOn: bool = not fks.is_empty() and "planetRing" in S\n\tvar pfAt: int = 0\n\tif pfOn:\n\t\tpfFlat += 1\n\t\tpfDepth += 1\n\t\tpfAt = Time.get_ticks_usec()\n' + HEAD],
  ['\t\tsum += fw * (floorG - _fieldH(S, qx, qy, qz))\n', '\t\tsum += fw * (floorG - _fieldH(S, qx, qy, qz))\n\tif pfOn:\n\t\tpfDepth -= 1\n\t\tif pfDepth == 0:\n\t\t\tpfUs += Time.get_ticks_usec() - pfAt\n'],
]);
console.log('hooked sim/world/store.gd');

// --view: the game's own frame. Each frame's counts are kept (all of them, and the sim step's share), and --big=T digs the special crater before the step at tick T.
// Run the main scene headless with: -- --seed=N --planet=P --bench --frames=F [--big=60] --pfout=<abs json>
if (process.argv.includes('--view')) {
  edit('sim/world/store.gd', [['static var pfSimUs: int = 0\n', 'static var pfSimUs: int = 0\nstatic var pfBig: int = 0\nstatic var pfRows: Array = []\nstatic var pfLast: Array = [0, 0, 0, 0]\n']]);
  edit('render/core/sim_host.gd', [['\tif SimCore.step(S, inputs):\n', `\tif WorldStore.pfBig > 0 and S.tick == WorldStore.pfBig:
		WorldStore.pfBig = -1
		WorldCrater.dig(S, SimWrap.wrap(S.fighters[0].x + 0.5 * SimWrap.sdx(S.fighters[0].x, S.fighters[1].x)), 17.2, S.fighters[0], "impact", 0.0, 1.0, true)
	var pfF: int = WorldStore.pfFlat
	var pfU: int = WorldStore.pfUs
	var pfStepped: bool = SimCore.step(S, inputs)
	WorldStore.pfSimFlat += WorldStore.pfFlat - pfF
	WorldStore.pfSimUs += WorldStore.pfUs - pfU
	if pfStepped:
`]]);
  edit('render/core/main.gd', [
    ['\t_record(wall, n, (t1 - t0) / 1000.0, (t2 - t1) / 1000.0)\n', `\t_record(wall, n, (t1 - t0) / 1000.0, (t2 - t1) / 1000.0)
	if args.has("big") and WorldStore.pfBig == 0:
		WorldStore.pfBig = int(args["big"])
	var pfNow: Array = [WorldStore.pfFlat, WorldStore.pfUs, WorldStore.pfSimFlat, WorldStore.pfSimUs]
	WorldStore.pfRows.append([pfNow[0] - WorldStore.pfLast[0], pfNow[1] - WorldStore.pfLast[1], pfNow[2] - WorldStore.pfLast[2], pfNow[3] - WorldStore.pfLast[3], (t2 - t1), (t1 - t0), int(host.S.tick), int(host.S.storeN)])
	WorldStore.pfLast = pfNow
`],
    ['func _finish() -> void:\n', 'func _finish() -> void:\n\tif args.has("pfout"):\n\t\tvar pfF := FileAccess.open(str(args["pfout"]), FileAccess.WRITE)\n\t\tpfF.store_string(JSON.stringify({"flatten": WorldCraters.globeFlatten(), "cols": ["flat", "us", "simFlat", "simUs", "view_us", "sim_us", "tick", "store"], "rows": WorldStore.pfRows}))\n\t\tpfF.close()\n'],
  ]);
  // who reads: each of the picture's direct store reads goes through pfParts with a tag; everything else (the sim, and reads through SimField) is tag 0
  edit('sim/world/store.gd', [
    ['static var pfBig: int = 0\n', 'static var pfBig: int = 0\nstatic var pfTag: int = 0\nstatic var pfTagFlat: PackedInt64Array = PackedInt64Array([0, 0, 0, 0, 0, 0])\nstatic var pfTagUs: PackedInt64Array = PackedInt64Array([0, 0, 0, 0, 0, 0])\n'],
    ['static func _scan(', 'static func pfParts(tag: int, S, qx: float, qy: float, qz: float) -> PackedFloat64Array:\n\tpfTag = tag\n\tvar r: PackedFloat64Array = parts(S, qx, qy, qz)\n\tpfTag = 0\n\treturn r\n\n\nstatic func _scan('],
    ['\t\tpfFlat += 1\n', '\t\tpfFlat += 1\n\t\tif pfDepth == 0:\n\t\t\tpfTagFlat[pfTag] += 1\n'],
    ['\t\t\tpfUs += Time.get_ticks_usec() - pfAt\n', '\t\t\tvar pfD: int = Time.get_ticks_usec() - pfAt\n\t\t\tpfUs += pfD\n\t\t\tpfTagUs[pfTag] += pfD\n'],
  ]);
  // A tree with World's and Rendering's ground-read-nolift (2026-12-02) reads through bowlsAt and marksLessCarried at four of these places: they are tagged the same way, and the guard's own field samples
  // (_fieldBounds, outside the floor block) are timed with them, so pfUs holds all the new path pays for the field.
  const store = readFileSync(join(tree, 'sim', 'world', 'store.gd'), 'utf8');
  if (store.includes('static func marksLessCarried(')) {
    edit('sim/world/store.gd', [
      ['static func _scan(', 'static func pfBowlsAt(tag: int, S, qx: float, qy: float, qz: float) -> float:\n\tpfTag = tag\n\tvar r: float = bowlsAt(S, qx, qy, qz)\n\tpfTag = 0\n\treturn r\n\n\nstatic func pfMarks(tag: int, S, qx: float, qy: float, qz: float) -> float:\n\tpfTag = tag\n\tvar r: float = marksLessCarried(S, qx, qy, qz)\n\tpfTag = 0\n\treturn r\n\n\nstatic func _scan('],
      ['\t\t\tvar b: PackedFloat64Array = _fieldBounds(S, fk)\n', '\t\t\tvar pfB0: int = Time.get_ticks_usec()\n\t\t\tpfDepth += 1\n\t\t\tvar b: PackedFloat64Array = _fieldBounds(S, fk)\n\t\t\tpfDepth -= 1\n\t\t\tif pfDepth == 0:\n\t\t\t\tvar pfBd: int = Time.get_ticks_usec() - pfB0\n\t\t\t\tpfUs += pfBd\n\t\t\t\tpfTagUs[pfTag] += pfBd\n'],
    ]);
  }
  const tagged = [];
  const reads = (s, name) => s.split(`WorldStore.${name}(`).length - 1;
  const retag = (s, from, name, wrapper, t) => { tagged.push(`${name}:${t}`); return s.replace(from, () => from.replace(`WorldStore.${name}(`, `WorldStore.${wrapper}(${t}, `)); };
  {
    const rel = 'render/core/tile_field.gd', f = join(tree, rel);
    let s = readFileSync(f, 'utf8');
    const nolift = reads(s, 'bowlsAt');
    const stand = ['WorldStore.parts(_S, d.x, d.y, d.z)[3]   # less the bowls only: the tiles carry the rest', 'WorldStore.parts(_S, d.x, d.y, d.z)[3]   # less the bowls only: the tiles carry the grooves'];
    for (const [from, t] of [['WorldStore.parts(_S, dp[0]', 1], ['WorldStore.parts(_S, cd.x', 3], ...(nolift ? [] : stand.map((x) => [x, 2]))]) {
      if (s.split(from).length !== 2) throw new Error(`${rel}: read not found once: ${from}`);
      s = retag(s, from, 'parts', 'pfParts', t);
    }
    if (nolift) {
      if (nolift !== 2) throw new Error(`${rel}: expected 2 bowlsAt reads, found ${nolift}`);
      for (let i = 0; i < 2; i++) s = retag(s, 'WorldStore.bowlsAt(', 'bowlsAt', 'pfBowlsAt', 2);
    }
    if (reads(s, 'parts') || reads(s, 'bowlsAt') || reads(s, 'marksLessCarried')) throw new Error(`${rel}: a store read is left untagged`);
    writeFileSync(f, s);
  }
  for (const [rel, t] of [['render/core/tile_ground.gd', 4], ['render/core/ground_field.gd', 5]]) {
    const f = join(tree, rel);
    let s = readFileSync(f, 'utf8');
    const [p, m] = [reads(s, 'parts'), reads(s, 'marksLessCarried')];
    if (p + m !== 1) throw new Error(`${rel}: expected 1 read, found ${p} parts and ${m} marksLessCarried`);
    s = p ? retag(s, 'WorldStore.parts(', 'parts', 'pfParts', t) : retag(s, 'WorldStore.marksLessCarried(', 'marksLessCarried', 'pfMarks', t);
    writeFileSync(f, s);
  }
  console.log(`tagged ${tagged.join(' ')}`);
  edit('render/core/main.gd', [
    ['func _ready() -> void:\n\targs = parse_args()\n', 'func _ready() -> void:\n\targs = parse_args()\n\tif args.has("vpw"):\n\t\tget_window().size = Vector2i(int(args["vpw"]), int(args.get("vph", 720)))   # headless keeps a 64x64 window otherwise\n'],
    ['"cols": ["flat", "us", "simFlat", "simUs", "view_us", "sim_us", "tick", "store"], ', '"cols": ["flat", "us", "simFlat", "simUs", "view_us", "sim_us", "tick", "store"], "tags": ["other", "tile bake", "fighters stand", "cover reseat", "front line profile", "ground_at"], "tagFlat": Array(WorldStore.pfTagFlat), "tagUs": Array(WorldStore.pfTagUs), '],
  ]);
  console.log('hooked the view (render/core/main.gd, sim_host.gd)');
}
