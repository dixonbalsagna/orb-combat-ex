// SCRATCH (Rendering, 2026-12-03): microsecond timers around every plain call statement of the named functions, summed per frame in PaneWorld.pv (ms),
// and appended to the perf row's event string as "<prefix><call>*<us>" (>= 150 us) so frame-bench's --save-rows keeps them. Apply after Performance's burst hooks.
//   node hook-rt.mjs <tree> [spec ...]   spec = <file>|<func start>|<prefix>; with none, the first-pass set below.
import { readFileSync, writeFileSync } from 'node:fs';
const root = process.argv[2];
const extra = process.argv.slice(3);
const rd = (f) => readFileSync(`${root}/${f}`, 'utf8').replace(/\r\n/g, '\n');
const wr = (f, s) => writeFileSync(`${root}/${f}`, s);
const re = /^((?:[A-Za-z_][A-Za-z_0-9]*\.)*[A-Za-z_][A-Za-z_0-9]*)\(.*\)\s*(#.*)?$/;
function wrap(file, fnStart, prefix) {
  const L = rd(file).split('\n');
  const i0 = L.findIndex((l) => l.startsWith(fnStart));
  if (i0 < 0) throw new Error(`anchor: ${fnStart} in ${file}`);
  let i1 = L.findIndex((l, i) => i > i0 && (l.startsWith('func ') || l.startsWith('static func ') || l.startsWith('## ')));
  if (i1 < 0) i1 = L.length;
  // the signature may span lines: the body starts after the line that ends with ':'
  let b0 = i0; while (!/:\s*(#.*)?$/.test(L[b0])) b0++;
  const out = L.slice(0, b0 + 1); out.push('\tvar _q: int = 0');
  let n = 0, depth = 0;
  for (const l of L.slice(b0 + 1, i1)) {
    const st = l.replace(/^\t+/, ''), ind = l.slice(0, l.length - st.length);
    const opens = (st.match(/[([{]/g) || []).length, closes = (st.match(/[)\]}]/g) || []).length;
    const m = re.exec(st);
    if (depth === 0 && m && !/^(if |elif |else|for |while |var |return|match |pass|await )/.test(st) && opens === closes && !/func\s*\(/.test(st)) {
      out.push(`${ind}_q = Time.get_ticks_usec()`, l, `${ind}PaneWorld.pv_add("${prefix}${m[1]}", _q)`); n++;
    } else out.push(l);
    depth += opens - closes;
    if (depth < 0) depth = 0;
  }
  out.push(...L.slice(i1));
  wr(file, out.join('\n'));
  return n;
}
let pw = rd('render/core/pane_world.gd');
if (!pw.includes('static func pv_add(')) {
  const a = '\nfunc render(host: SimHost,';
  if (!pw.includes(a)) throw new Error('anchor: PaneWorld.render');
  pw = pw.replace(a, '\nstatic var pv: Dictionary = {}\n\n\nstatic func pv_add(name: String, a: int) -> void:\n\tpv[name] = float(pv.get(name, 0.0)) + float(Time.get_ticks_usec() - a) / 1000.0\n\n\n## SCRATCH timers\nfunc render(host: SimHost,');
  wr('render/core/pane_world.gd', pw);
}
const FIRST = [
  'render/core/main.gd|func frame(|mf.',
  'render/core/main.gd|func render_view(|rv.',
  'render/core/main.gd|func _on_drained(|dr.',
  'render/core/sim_host.gd|func tick(|ht.',
  'render/vfx/vfx_hub.gd|func _consume(|vx.',
  'sim/core/view/fx.gd|func consume(|fv.',
  'render/core/impact_fx.gd|func consume(|im.',
  'render/core/planet_view.gd|func consume(|pc.',
  'render/core/pane_world.gd|func render(host: SimHost|pane.',
  'render/core/planet_view.gd|func update(S: SimState, cam_x: float|pu.',
  'render/core/planet_view.gd|func refresh(S: SimState, force: bool)|pr.',
  'render/core/ground_field.gd|func update(S: SimState, heat: PackedFloat32Array|gf.',
];
const specs = extra.length ? extra : FIRST;
for (const sp of specs) { const [f, fn, pre] = sp.split('|'); console.log(`${pre} ${wrap(f, fn, pre)} calls in ${f} ${fn}`); }
let fc = rd('render/tools/flash_capture.gd');
if (!fc.includes('func _pv_take(')) {
  const a = '"ev": _ev_last,';
  if (!fc.includes(a)) throw new Error('anchor: evlog in the perf json');
  fc = fc.replace(a, '"ev": _ev_last + _pv_take(),');
  fc += `

## SCRATCH (Rendering): this step's timers, appended to the event string, then cleared
func _pv_take() -> String:
	var parts: PackedStringArray = []
	for k in PaneWorld.pv:
		var us: int = int(float(PaneWorld.pv[k]) * 1000.0)
		if us >= 150:
			parts.append("%s*%d" % [k, us])
	PaneWorld.pv = {}
	return (" " + " ".join(parts)) if parts.size() > 0 else ""
`;
  wr('render/tools/flash_capture.gd', fc);
}
console.log('rt hook applied');
