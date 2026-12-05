// node ledger_make.js <mood_ledger.gd.txt> <records.gd> <out.gd>: Simulation's mood ledger probe with two more arguments, the computer's level and
// "mash" (slot 0 is records.gd's scripted masher on the real input hub; its _human_step is copied word for word). Scratch only.
const fs = require('fs');
const [src, recs, out] = process.argv.slice(2);
const nl = s => s.split('\r\n').join('\n');
let t = nl(fs.readFileSync(src, 'utf8'));
const r = nl(fs.readFileSync(recs, 'utf8'));
const i = r.indexOf('func _human_step('), j = r.indexOf('\n\n\n', i);
if (i < 0 || j < 0) throw new Error('_human_step not found');
const human = r.slice(i, j);
function rep(a, b) { if (t.split(a).length !== 2) throw new Error('anchor ' + a.slice(0, 60)); t = t.split(a).join(b); }
rep('const CAPSEC: float = 900.0\n', 'const CAPSEC: float = 900.0\nvar _lv: String = "easy"\nvar _hum: String = ""\n');
rep('"intro": false, "aiLevel": "easy"}', '"intro": false, "aiLevel": _lv}');
rep('\tdai.set("level", "easy")\n', '\t_lv = a[2] if a.size() > 2 else "easy"\n\t_hum = a[3] if a.size() > 3 else ""\n\tdai.set("level", _lv)\n');
rep('\tSimCore.newMatch(S, seed, {}, _setup(seed))\n',
  '\tvar hub: SimInputHub = null\n\tvar setup: Dictionary = _setup(seed)\n\tvar ai0: Dictionary = {}\n' +
  '\tif _hum != "":\n\t\thub = SimInputHub.new()\n\t\tvar hbase: Dictionary = hub.setup().duplicate()\n\t\thbase.merge(setup, true)\n\t\tsetup = hbase\n\t\tai0 = {"p1": false, "p2": true}\n' +
  '\tSimCore.newMatch(S, seed, ai0, setup)\n\tif hub != null:\n\t\thub.set_pad_has_right_stick(0, true)\n' +
  '\tvar hs := {"x": false, "b": false, "bn": 0, "rb": false, "rbn": 0}\n');
rep('\t\tSimCore.step(S)\n', '\t\tif hub != null:\n\t\t\t_human_step(S, hub, _hum, ticks, hs)\n\t\telse:\n\t\t\tSimCore.step(S)\n');
t += '\n\n## ---- copied from qa/godot/records.gd\n' + human + '\n';
fs.writeFileSync(out, t);
console.log('ok');
