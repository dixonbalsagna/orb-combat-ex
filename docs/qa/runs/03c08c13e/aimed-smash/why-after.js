// why.js for the aimed-smash park: diagnosis only, on a SCRATCH tree. Prints only; nothing the match reads changes.
const fs = require('fs');
const p = process.argv[2] + '/sim/director/launch.gd';
let t = fs.readFileSync(p, 'utf8').replace(/\r\n/g, '\n');
const sub = (a, b) => { if (!t.includes(a)) throw new Error('missing: ' + a.slice(0, 70)); t = t.replace(a, () => b); };
sub('\tvar all: Array = WorldBrunt.candidates(S, D, ahead) if ap.is_empty() else []', '\tif S.hordeOn and S.fighters.find(A) == 0:\n\t\tvar qh: Array = _aimedHouses(S, A, D, f, coneSlope, coneFr) if stickWay * f > 0.0 and aimedHousesOn(S) else []\n\t\tprint("Q aim stick=%d way=%.0f facing=%.0f list=%s got=%s short=%s" % [int(S.tick), stickWay, f, ",".join(qh.map(func(v): return str(v))) if not qh.is_empty() else "-", str(not ap.is_empty() and not ap.has("short")), str(ap.has("short"))])\n\tvar all: Array = WorldBrunt.candidates(S, D, ahead) if ap.is_empty() else []');
fs.writeFileSync(p, t);
console.log('patched');
