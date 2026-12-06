// node runner_make.js <a tree's qa/godot/wave_read.gd> <out wave_runner.gd>
// Game Design's scripted runner (docs/design/rulings-2026-12-04.md, window 5 wave read (3)): "a side that flees on the brink, then fights". A copy of the wave collector
// with one more script for slot 0, "runner", against the computer: on the brink, with 60% of its wind or more, it flies away with LT held and the stick straight away until it
// is winded or off the brink; otherwise it walks at the rival and taps X every 8 ticks. No beams. Scratch only: nothing in qa/ changes.
const fs = require('fs');
const [src, out] = process.argv.slice(2);
let t = fs.readFileSync(src, 'utf8').split('\r\n').join('\n');
function rep(a, b) { const n = t.split(a).length - 1; if (n !== 1) throw new Error(`anchor found ${n} times: ${a.slice(0, 80)}`); t = t.split(a).join(b); }
rep('"hold", "pair", "chain"]', '"hold", "pair", "chain", "runner"]');
rep('\t\t# a stick beam every 120 ticks: RB, then the right stick toward him for 50 ticks, let go to fire, RB up (orbs_player.gd\'s beam)\n',
  '\t\tif script_mode == "runner":\n' +
  '\t\t\tvar fl = me.fle\n' +
  '\t\t\tvar go: bool = fl != null and bool(me.brink) and not bool(fl.winded) and (bool(st.get("flee", false)) or float(fl.wind) >= float(SimFlee.windMax) * 0.6)\n' +
  '\t\t\tif go and not bool(st.get("flee", false)):\n' +
  '\t\t\t\tr["runnerFlees"] = int(r.get("runnerFlees", 0)) + 1\n' +
  '\t\t\tst["flee"] = go\n' +
  '\t\t\tif go:\n' +
  '\t\t\t\thub.pad_stick(0, -side, 0.0)\n' +
  '\t\t\thub.pad_trigger(0, "lt", 1.0 if go else 0.0)\n' +
  '\t\t\t_btn(hub, held, "west", (not go) and (t % 8) < 3)\n' +
  '\t\t\tst.phase = 9\n' +
  '\t\t# a stick beam every 120 ticks: RB, then the right stick toward him for 50 ticks, let go to fire, RB up (orbs_player.gd\'s beam)\n');
fs.writeFileSync(out, t);
console.log('ok');
