#!/usr/bin/env node
// SCRATCH HOOK (Performance and Platform, 2026-12-15): a second player joining a one-player Pile-On, and what the pose bake does in the frames after. Scratch tree only, after hook-frame.mjs.
//  - chase_frame.gd: `--join` (with `--join-after=N`, default 90): player one is given the pad as the game does for a plugged-in one, and N frames after the first wave a button of a
//    second pad is pressed (as Q's smoke does); prints the frame and tick of the press and of the join. Without `--join` the run is the control.
//  - AnimData: the loads, list builds, on-demand finds and bakes, and the per-frame pump, each timed whole; any that takes 1 ms or more is written to <out>.notes.txt with the frame it
//    fell in (the frame number is chase_frame's row, so it lines up with the CSV).
//   node hook-join.mjs <scratch tree>
import { readFileSync, writeFileSync } from 'node:fs';

const root = process.argv[2];
const read = (f) => readFileSync(`${root}/${f}`, 'utf8').replace(/\r\n/g, '\n');
const write = (f, s) => writeFileSync(`${root}/${f}`, s);
const once = (s, anchor, to, f) => {
  if (s.split(anchor).length !== 2) throw new Error(`${f}: anchor not found once: ${JSON.stringify(anchor)}`);
  return s.replace(anchor, () => to);
};

const t = read('chase_t.gd');
write('chase_t.gd', t + [
  'static var notes: Array = []',
  'static var cur_n: int = 0',
  'static func note(label: String, t0: int) -> int:',
  '\tvar t: int = Time.get_ticks_usec()',
  '\tvar d: int = t - t0',
  '\tvar k: String = "a_" + label.get_slice(" ", 0)',
  '\ts[k] = int(s.get(k, 0)) + d',
  '\tif d >= 1000:',
  '\t\tnotes.append("f%d %s %d us" % [cur_n, label, d])',
  '\treturn t',
  'static var mx: Mutex = Mutex.new()',
  'static func note0(label: String, t0: int) -> int:',
  '\tvar t: int = Time.get_ticks_usec()',
  '\tmx.lock()',
  '\tnotes.append("f%d %s %d us" % [cur_n, label, t - t0])',
  '\tmx.unlock()',
  '\treturn t',
  '# every file call of UiPrefs goes through these: which thread made it, and how long it took',
  'static func fopen(p: String, mode: int) -> FileAccess:',
  '\tvar t0: int = Time.get_ticks_usec()',
  '\tvar f: FileAccess = FileAccess.open(p, mode)',
  '\tnote0("prefs_open %s %s" % ["write" if mode == FileAccess.WRITE else "read", "MAIN" if OS.get_thread_caller_id() == OS.get_main_thread_id() else "worker"], t0)',
  '\treturn f',
  'static func fexists(p: String) -> bool:',
  '\tvar t0: int = Time.get_ticks_usec()',
  '\tvar e: bool = FileAccess.file_exists(p)',
  '\tnote0("prefs_exists %s" % ("MAIN" if OS.get_thread_caller_id() == OS.get_main_thread_id() else "worker"), t0)',
  '\treturn e',
  '',
].join('\n'));

// whole-function timers for render-side functions (nothing here touches the sim); the wrapper keeps the function's own signature
const wrap = (file, name, label) => {
  const s = read(file);
  const m = s.match(new RegExp(`^static func ${name}\\((.*)\\)( -> ([A-Za-z0-9_.\\[\\]]+))?:.*$`, 'm'));
  if (!m) throw new Error(`${file}:${name}: no one-line static func header`);
  const [head, args, , ret] = m;
  const names = []; let depth = 0, cur = '';
  for (const c of args + ',') {
    if (c === '(' || c === '[' || c === '{') depth++;
    if (c === ')' || c === ']' || c === '}') depth--;
    if (c === ',' && depth === 0) { if (cur.trim()) names.push(cur.trim().split(/[:= ]/)[0]); cur = ''; } else cur += c;
  }
  const call = `${name}_chw_(${names.join(', ')})`;
  const note = `\tChaseT.note(${label}, chw_)`;
  const body = ret === 'void' || !ret ? [`\t${call}`, note] : [`\tvar chr_ = ${call}`, note, '\treturn chr_'];
  write(file, s.replace(head, () => [head, '\tvar chw_: int = Time.get_ticks_usec()', ...body, '', '', head.replace(`func ${name}(`, `func ${name}_chw_(`)].join('\n')));
};
const A = 'render/anim/anim_data.gd';
wrap(A, '_load_wave', '"wave " + wn');
wrap(A, '_build_lists', '"lists " + key');
wrap(A, '_find_queued', '"find " + id');
wrap(A, '_bake_one', '"bake1 " + id');
wrap(A, 'pair_ready', '"ready " + key');
wrap(A, 'bake_pending', '"pump"');

let d = read('chase_frame.gd');
d = once(d, 'const KEYS: Array = [', 'const KEYS: Array = ["a_wave", "a_lists", "a_find", "a_bake1", "a_ready", "a_pump", ', 'chase_frame.gd');
d = once(d, 'var _held: int = 0', 'var _join_on: bool = false\nvar _join_after: int = 90\nvar _join_w: int = 0\nvar _join_f: int = -1\nvar _joined: bool = false\nvar _held: int = 0', 'chase_frame.gd');
d = once(d, '\t\telif a == "--lan":\n', '\t\telif a == "--join":\n\t\t\t_join_on = true\n\t\telif a.begins_with("--join-after="):\n\t\t\t_join_after = int(a.substr(13))\n\t\telif a == "--lan":\n', 'chase_frame.gd');
d = once(d, '\t\t_stage = 2\n', [
  '\t\tif _join_on:   # the game gives a plugged-in pad to player one; headless there is none, and a first pad press would join as player two',
  '\t\t\t_main.host.hub.slot_device[0] = "pad"',
  '\t\t\t_main.host.hub.slot_pad[0] = 0',
  '\t\t\t_main.host.hub.claimed[0] = true',
  '\t\t_stage = 2',
  '',
].join('\n'), 'chase_frame.gd');
d = once(d, '\t\tvar S = _main.host.S\n', [
  '\t\tvar S = _main.host.S',
  '\t\tChaseT.cur_n = _n',
  '\t\tif _join_on:',
  '\t\t\tif _join_f < 0 and int(S.horde.wave) >= 1:',
  '\t\t\t\t_join_w += 1',
  '\t\t\t\tif _join_w >= _join_after:',
  '\t\t\t\t\t_join_f = _n',
  '\t\t\t\t\tvar chv := InputEventJoypadButton.new()',
  '\t\t\t\t\tchv.device = 1',
  '\t\t\t\t\tchv.button_index = JOY_BUTTON_A',
  '\t\t\t\t\tchv.pressed = true',
  '\t\t\t\t\tInput.parse_input_event(chv)',
  '\t\t\t\t\tprint("chase_frame: join pressed at frame %d tick %d T %.2f" % [_n, S.tick, float(S.T)])',
  '\t\t\telif _join_f >= 0 and _n == _join_f + 4:',
  '\t\t\t\tvar chu := InputEventJoypadButton.new()',
  '\t\t\t\tchu.device = 1',
  '\t\t\t\tchu.button_index = JOY_BUTTON_A',
  '\t\t\t\tchu.pressed = false',
  '\t\t\t\tInput.parse_input_event(chu)',
  '\t\t\tif _join_f >= 0 and not _joined and not S.fighters[1].out and S.fighters[1].ai == null:',
  '\t\t\t\t_joined = true',
  '\t\t\t\tprint("chase_frame: player two in at frame %d tick %d T %.2f" % [_n, S.tick, float(S.T)])',
  '',
].join('\n'), 'chase_frame.gd');
d = once(d, '\t\t\tvar last_seen: Vector2 = get_viewport().get_visible_rect().size\n', [
  '\t\t\tvar chn_ := FileAccess.open(_out + ".notes.txt", FileAccess.WRITE)',
  '\t\t\tchn_.store_string("join_frame %d\\n" % _join_f + "\\n".join(ChaseT.notes) + "\\n")',
  '\t\t\tchn_.close()',
  '\t\t\tvar last_seen: Vector2 = get_viewport().get_visible_rect().size',
  '',
].join('\n'), 'chase_frame.gd');
write('chase_frame.gd', d);

// where the HUD's part of the drain goes: each step of it, and each event the HUD reads (one that takes 1 ms or more is a note)
const M = 'render/core/main.gd';
let m = read(M);
m = once(m, '\tui_hud.consume_all(events)\n\tif barks != null:\n\t\tui_hud.consume_all(barks.step(host.S, events))\n\tcd = ChaseT.add("d_hud", cd)\n', [
  '\tvar chh_: int = Time.get_ticks_usec()',
  '\tui_hud.consume_all(events)',
  '\tchh_ = ChaseT.note("hud_consume", chh_)',
  '\tif barks != null:',
  '\t\tui_hud.consume_all(barks.step(host.S, events))',
  '\tChaseT.note("hud_barks", chh_)',
  '\tcd = ChaseT.add("d_hud", cd)',
  '',
].join('\n'), M);
write(M, m);
const H = 'ui/core/ui_event_hub.gd';
let h = read(H);
h = once(h, '\tfor e in events:\n\t\tconsume(e)\n\t_carried = false\n', '\tfor e in events:\n\t\tvar che_: int = Time.get_ticks_usec()\n\t\tconsume(e)\n\t\tChaseT.note("hudev " + str(e.get("type")) + " " + str(e.get("kind")) + " " + str(e.get("actor")), che_)\n\t_carried = false\n', H);
write(H, h);
// every file call of UiPrefs (before or after the memory patch): the thread, the time
const P = 'ui/core/ui_prefs.gd';
let p = read(P);
if (!p.includes('FileAccess.open(')) throw new Error(P + ': no FileAccess.open');
p = p.replaceAll('FileAccess.open(', 'ChaseT.fopen(').replaceAll('FileAccess.file_exists(', 'ChaseT.fexists(');
write(P, p);
console.log('hook-join applied');
