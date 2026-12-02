// The playback of a saved match inside the flash capture hook (Tools; docs/tools/match-flash-read.md). It is put into the capture hook of a SCRATCH export only (render/tools/flash_capture.gd, Rendering's file,
// is never changed in the repository): a scene "record" that starts the match from window.__record = { replay, checkTick } and gives each human slot its recorded intent for the tick, as
// tools/flash/stretch_causes.gd does. At checkTick it reports the sim's state hash, so a capture can be checked against the headless replay of the same file.

const SCENE = 'record';

const HOOK = `

# ---- playback of a saved match: put in by tools/flash/record-hook.mjs for one scratch export, never in the repository
var _rec: Dictionary = {}
var _rec_cur: Array = [null, null]
var _rec_ii: int = 0
var _rec_ti: int = 0


func _rec_load() -> void:
	_rec = JSON.parse_string(str(JavaScriptBridge.eval("window.__record || ''", true)))
	_rec_cur = [null, null]
	_rec_ii = 0
	_rec_ti = 0


func _rec_drive(t: int) -> void:
	var host: SimHost = main.host
	var rp: Dictionary = _rec.replay
	while _rec_ti < rp.toggles.size() and int(rp.toggles[_rec_ti][0]) <= t:
		host.toggle_ai(int(rp.toggles[_rec_ti][1]))
		_rec_ti += 1
	while _rec_ii < rp.inputs.size() and int(rp.inputs[_rec_ii][0]) <= t:
		var inp: Array = rp.inputs[_rec_ii]
		var p: int = SimReplay.join(inp[2], inp[3])
		var it = SimIntent.unpack(p) if p >= 0 else null
		if inp.size() == 5 and it != null:
			SimIntent.unpack2(int(inp[4]), it)
		_rec_cur[int(inp[1])] = it
		_rec_ii += 1
	for k in range(2):
		host.film_in[k] = _rec_cur[k] if host.S.fighters[k].ai == null else null


func _rec_check() -> void:
	if main.host.ticks == int(_rec.get("checkTick", -1)):
		JavaScriptBridge.eval("window.__flashcap.recordHash = '%s';" % SimHash.stateHash(main.host.S).gameplay, true)
`;

// [what, the hook's own text, what it becomes]: each must be found exactly once
const EDITS = [
  ['the scene is known', '\tif not SCENARIOS.has(sc) and not FILM_SCENES.has(sc):\n', `\tif not SCENARIOS.has(sc) and not FILM_SCENES.has(sc) and sc != "${SCENE}":\n`],
  ['no pad claims a slot', '\tvar ai: Array = AI_SLOTS[sc] if AI_SLOTS.has(sc) else FILM_SCENES[sc]\n', `\tvar ai: Array = [true, true] if sc == "${SCENE}" else (AI_SLOTS[sc] if AI_SLOTS.has(sc) else FILM_SCENES[sc])\n`],
  ['the match is the record\'s', '\tmain.start_match(seed if seed != 0 else SEED, ai_set, su)', `\tif sc == "${SCENE}":\n\t\t_rec_load()\n\t\tmain.start_match(int(_rec.replay.seed), _rec.replay.ai, _rec.replay.get("setup", {}))\n\telse:\n\t\tmain.start_match(seed if seed != 0 else SEED, ai_set, su)`],
  ['its inputs are the record\'s', 'func drive(sc: String, t: int, S: SimState) -> void:\n', `func drive(sc: String, t: int, S: SimState) -> void:\n\tif sc == "${SCENE}":\n\t\t_rec_drive(t)\n\t\treturn\n`],
  ['the state is reported at the check tick', '\tsteps += 1\n\t_log_events(host)\n', `\tsteps += 1\n\tif scenario == "${SCENE}":\n\t\t_rec_check()\n\t_log_events(host)\n`],
];

/** The capture hook's text with the playback in. Throws, naming the place, when the hook has moved. Keeps the file's line ends. Pure. */
export function patchCapture(text) {
  const crlf = text.includes('\r\n');
  let out = text.replace(/\r\n/g, '\n');
  if (out.includes('_rec_load')) throw new Error('the capture hook already has a playback in it');
  for (const [what, from, to] of EDITS) {
    const n = out.split(from).length - 1;
    if (n !== 1) throw new Error(`render/tools/flash_capture.gd: ${what}: expected the line once, found it ${n} times (tools/flash/record-hook.mjs is out of date for this commit)`);
    out = out.replace(from, () => to);
  }
  out = out.replace(/\s*$/, '\n') + HOOK;
  return crlf ? out.replace(/\n/g, '\r\n') : out;
}

/** The window to capture for ticks [from, to] with `lead` ticks before: { start, skip, ticks } for capture-web (frame 1 is tick start). Pure. */
export function captureWindow(from, to, lead) {
  if (!(Number.isInteger(from) && Number.isInteger(to) && Number.isInteger(lead) && from >= 1 && to >= from && lead >= 0)) throw new Error('a window is --from A --to B, whole ticks with 1 <= A <= B');
  const start = Math.max(1, from - lead);
  return { start, skip: start - 1, ticks: to - start + 1 };
}
