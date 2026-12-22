// Diagnosis only, on a SCRATCH tree: print why the launch planner offers each building, or not. Prints only; nothing the match reads changes.
const fs = require('fs');
const p = process.argv[2] + '/sim/director/launch.gd';
let t = fs.readFileSync(p, 'utf8').replace(/\r\n/g, '\n');
const sub = (a, b) => { if (!t.includes(a)) throw new Error('missing: ' + a.slice(0, 70)); t = t.replace(a, () => b); };
sub('static func chooseLaunch(', 'static var qaWhy: String = ""\n\nstatic func chooseLaunch(');
sub('\tvar coneSlope: float = _lineSlope(A, D)\n\tfor bi in cands:\n', '\tvar coneSlope: float = _lineSlope(A, D)\n\tvar qa: bool = S.hordeOn and S.fighters.find(A) == 0\n\tif qa:\n\t\tprint("Q why stick=%d body=%d face=%.0f ahead=%d all=%s cands=%s" % [int(S.tick), S.fighters.find(D), f, ahead, str(all), str(cands)])\n\tfor bi in cands:\n');
sub('\t\t\tcontinue   # outside the blow\'s cone, in the ground plane', '\t\t\tif qa:\n\t\t\t\tprint("Q whyb stick=%d b=%d cone" % [int(S.tick), bi])\n\t\t\tcontinue   # outside the blow\'s cone, in the ground plane');
sub('\t\tif plan != null and fwdOnly and float(plan.ux) * f < 0.0:\n', '\t\tvar qa0 = plan\n\t\tif plan != null and fwdOnly and float(plan.ux) * f < 0.0:\n');
sub('\t\tplan = _byMeet(S, A, D, plan)   #', '\t\tqaWhy = ""\n\t\tplan = _byMeet(S, A, D, plan)   #');
sub('\t\tif plan != null:\n\t\t\thadBrunt = true\n\t\t\tplan.s = bruntScore(S, A, plan)', '\t\tif qa:\n\t\t\tvar why: String = "noflight" if qa0 == null else ("launcher" if plan0 == null else ("meet-" + qaWhy if plan == null else "offered"))\n\t\t\tprint("Q whyb stick=%d b=%d %s" % [int(S.tick), bi, why])\n\t\tif plan != null:\n\t\t\thadBrunt = true\n\t\t\tplan.s = bruntScore(S, A, plan)');
sub('\t\tip = _byMeet(S, A, D, ip)\n', '\t\tvar qai = ip\n\t\tqaWhy = ""\n\t\tip = _byMeet(S, A, D, ip)\n\t\tif qa and qai != null:\n\t\t\tprint("Q whyb stick=%d b=%d %s" % [int(S.tick), bi, "offered" if ip != null and not (fwdOnly and float(ip.ux) * f < 0.0) else "inside-meet-" + qaWhy])\n');
sub('\tvar m: Dictionary = _smashFace(S, D, plan)\n', '\tvar m: Dictionary = _smashFace(S, D, plan)\n\tif S.meetOn:\n\t\tif m.is_empty():\n\t\t\tqaWhy = "noface"\n\t\telif bool(m.roof):\n\t\t\tqaWhy = "roof"\n');
sub('\tif not w.has(String(d.outcome)):\n\t\treturn null\n', '\tif not w.has(String(d.outcome)):\n\t\tqaWhy = String(d.outcome)\n\t\treturn null\n');
fs.writeFileSync(p, t);
console.log('patched');
