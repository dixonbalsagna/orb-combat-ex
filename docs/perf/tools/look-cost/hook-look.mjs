// SCRATCH HOOK (Performance and Platform, 2026-11-29; Look Profile L13). Applied only to a scratch export (docs/perf/tools/look-cost/build.mjs), after scratch-hooks/hook-perf.mjs; never to the repo.
//   ?vfxq=0|1|2 on the capture page fixes VFX's quality level (Low, Medium, High) with the automatic step off (default 2), so a reading never changes level mid-run.
//   window.__flashcap.perf gets: q (the level in force), lookn (how many look rectangles are drawing, over every pane), looked (1 when the look switch reads on).
//   node hook-look.mjs <scratch tree>
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
const root = process.argv[2];
const p = root + '/render/tools/flash_capture.gd';
let s = readFileSync(p, 'utf8').replace(/\r\n/g, '\n');
const look = existsSync(root + '/render/vfx/look/energy_view.gd');   // the commit before L3 has no look: the same page words work, lookn stays 0
const a = '"rcpu": RenderingServer';
if (!s.includes(a)) throw new Error('anchor missing: run hook-perf.mjs first');
s = s.replace(a, '"q": main.host.vfx.quality, "lookn": _look_n(), "looked": _look_on(),\n\t\t' + a);
const b = 'func poll() -> void:\n';
if (!s.includes(b)) throw new Error('anchor poll');
s = s.replace(b, b + '\t_look_quality()\n');
s += `

## SCRATCH (Look Profile L13)
var _vfxq: int = -2


func _look_quality() -> void:
	if _vfxq == -2:
		var v: String = str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('vfxq') || ''", true))
		_vfxq = clampi(int(v), 0, 2) if v != "" else 2
	main.host.vfx.auto_quality = false
	main.host.vfx.quality = _vfxq


var _look_nodes: Array = []
var _look_scan: int = 0


func _look_n() -> int:
${look ? `	if _look_nodes.is_empty() and _look_scan < 600:
		_look_scan += 1
		for n in main.find_children("*", "Node3D", true, false):
			if n is VfxEnergyView:
				_look_nodes.append(n)
	var c: int = 0
	for n in _look_nodes:
		if is_instance_valid(n):
			for q in n._quads:
				if q.visible:
					c += 1
	return c` : '	return 0'}


func _look_on() -> int:
${look ? '	return 1 if VfxLookProfile.on() else 0' : '	return 0'}
`;
writeFileSync(p, s);
// the look's own script time: a stopwatch round its per-pane update (microseconds summed since boot, and the calls), published as perf.lookus and perf.lookc
if (look) {
  const ev = root + '/render/vfx/look/energy_view.gd', vl = root + '/render/vfx/vfx_layer.gd';
  let e = readFileSync(ev, 'utf8').replace(/\r\n/g, '\n');
  e += '\n\n## SCRATCH (Look Profile L13)\nstatic var scratch_us: int = 0\nstatic var scratch_calls: int = 0\n';
  writeFileSync(ev, e);
  let v = readFileSync(vl, 'utf8').replace(/\r\n/g, '\n');
  const call = /^(\t+)energy_view\.update\(host, a, get_parent\(\) as PaneWorld\)$/m;
  if (!call.test(v)) throw new Error('anchor energy_view.update');
  v = v.replace(call, (_, t) => `${t}var _lt: int = Time.get_ticks_usec()\n${t}energy_view.update(host, a, get_parent() as PaneWorld)\n${t}VfxEnergyView.scratch_us += Time.get_ticks_usec() - _lt\n${t}VfxEnergyView.scratch_calls += 1`);
  writeFileSync(vl, v);
  s = s.replace('"looked": _look_on(),', '"looked": _look_on(), "lookus": VfxEnergyView.scratch_us, "lookc": VfxEnergyView.scratch_calls,');
  writeFileSync(p, s);
}
// ?lookboot=1: keep the game's own staged boot (its compile of every mesh, hidden ones included) even under the capture hook, which otherwise skips it. That is the player's start; without the word it is the tool's start.
const mp = root + '/render/core/main.gd';
let m = readFileSync(mp, 'utf8').replace(/\r\n/g, '\n');
const c = '\tfor a in ["flashcap", "bench", "frames", "shot", "nobootstage"]:\n\t\tif args.has(a):\n\t\t\treturn false\n';
if (!m.includes(c)) throw new Error('anchor boot_staged');
m = m.replace(c, '\tvar _lb: bool = OS.has_feature("web") and bool(JavaScriptBridge.eval("location.search.indexOf(\'lookboot=1\') >= 0", true))\n\tfor a in ["flashcap", "bench", "frames", "shot", "nobootstage"]:\n\t\tif args.has(a) and not (a == "flashcap" and _lb):\n\t\t\treturn false\n');
// ?lookdemo=1 (with ?nonotice=1): the player's own start, then, once the boot is done, the menu's Start and a match with the computer on both slots (the Protagonist must fight for the aura to show);
// window.__ld = {t: ticks, lookn} every frame. For the first-use reading on the player's path (first-use.mjs). No capture hook in this mode.
const d = 'func _process(delta: float) -> void:\n';
if (!m.includes(d)) throw new Error('anchor _process');
m = m.replace(d, d + '\t_lookdemo()\n');
m += `

## SCRATCH (Look Profile L13)
var _ld_state: int = -1   # -1 unread, 0 off, 1 waiting for the boot, 2 playing
var _ld_nodes: Array = []


func _lookdemo() -> void:
	if _ld_state == 0 or not OS.has_feature("web"):
		return
	if _ld_state == -1:
		_ld_state = 1 if bool(JavaScriptBridge.eval("location.search.indexOf('lookdemo=1') >= 0", true)) else 0
		return
	if _ld_state == 1:
		if boot != null or host == null or host.loading() or ui_hud == null:
			return
		_ld_state = 2
		ui_hud.hide_howto()
		ui_hud._menu_start()
		start_match(12345, {"p1": true, "p2": true})
		return
	if ui_hud.is_howto_open():
		ui_hud.hide_howto()   # a first run's How to play card holds the match: closed here (only under ?lookdemo=1)
	var c: int = 0
${look ? `	if _ld_nodes.is_empty():
		for n in find_children("*", "Node3D", true, false):
			if n is VfxEnergyView:
				_ld_nodes.append(n)
	for n in _ld_nodes:
		if is_instance_valid(n):
			for q in n._quads:
				if q.visible:
					c += 1
` : ''}	JavaScriptBridge.eval("window.__ld = {t: %d, lookn: %d, hold: '%s'};" % [host.ticks, c, "%s%s%s%s%s" % ["notice " if ui_hud.is_notice_open() else "", "howto " if ui_hud.is_howto_open() else "", "menu " if ui_hud.is_start_menu_open() else "", "loading " if ui_hud.is_loading() or host.loading() else "", "paused " if host.paused else ""]], true)
`;
writeFileSync(mp, m);
console.log('look hook applied' + (look ? '' : ' (no look in this tree)'));
