// Diagnosis only, on a SCRATCH tree: why _aimedHouses refuses each house. Prints only.
const fs = require('fs');
const p = process.argv[2] + '/sim/director/launch.gd';
let t = fs.readFileSync(p, 'utf8').replace(/\r\n/g, '\n');
const sub = (a, b) => { if (!t.includes(a)) throw new Error('missing: ' + a.slice(0, 70)); t = t.replace(a, () => b); };
sub('\tvar l: Array = []\n\tfor bi in WorldStructures.near(S, A.x, float(c.bh) * BH):\n', '\tvar l: Array = []\n\tif S.fighters.find(A) == 0:\n\t\tvar qa: PackedStringArray = PackedStringArray()\n\t\tfor qbi in WorldStructures.near(S, A.x, float(c.bh) * BH):\n\t\t\tvar h = S.buildings[qbi]\n\t\t\tvar r: String = "listed"\n\t\t\tvar wl: float = SimWrap.sdx(A.x, WorldBrunt.nearEdge(h, f, WorldBrunt.faceZ(h))) * f\n\t\t\tvar roofY: float = WorldStructures.baseY(S, h) + WorldStructures.curH(h)\n\t\t\tif not h.alive:\n\t\t\t\tr = "down"\n\t\t\telif WorldSettle.noTarget(h.landmark):\n\t\t\t\tr = "no-target"\n\t\t\telif SimWrap.sdx(A.x, h.x) * f <= -float(h.w):\n\t\t\t\tr = "behind"\n\t\t\telif h.z - D.z > WorldBrunt.BR_Z_FRONT or D.z - h.z > WorldBrunt.BR_Z_BACK:\n\t\t\t\tr = "depth"\n\t\t\telif wl <= 0.0:\n\t\t\t\tr = "beside-sender"\n\t\t\telif wl > float(c.bh) * BH:\n\t\t\t\tr = "too-far"\n\t\t\telif D.y > roofY + 40.0:\n\t\t\t\tr = "enemy-above-roof"\n\t\t\telse:\n\t\t\t\tvar at0: PackedFloat64Array = _coneAt(S, D, qbi, f, slope, fr)\n\t\t\t\tif at0[0] <= 0.0:\n\t\t\t\t\tr = "behind-enemy"\n\t\t\t\telif not _inConeDeg(near20, at0):\n\t\t\t\t\tif not WorldBrunt.isHouse(h):\n\t\t\t\t\t\tr = "not-a-house-off-line"\n\t\t\t\t\telif not _inConeDeg(float(c.coneDeg), at0):\n\t\t\t\t\t\tr = "outside-45"\n\t\t\tqa.append("%d:%s@wall%.1f/over%.1f" % [qbi, r, wl / BH, (D.y - roofY) / BH])\n\t\tprint("Q houses stick=%d n=%d %s" % [int(S.tick), qa.size(), ",".join(qa)])\n\t\tprint("Q enemy stick=%d state=%s phase=%d broken=%s up_bh=%.1f mx=%.2f my=%.2f" % [int(S.tick), String(D.state), int(D.hd.phase), str(DirHorde.broken(D)), (D.y - WorldTerrain.groundY(S, D.x)) / BH, A.input.mx if A.input != null else 9.0, A.input.my if A.input != null else 9.0])\n\tfor bi in WorldStructures.near(S, A.x, float(c.bh) * BH):\n');
  sub('\tSimField.near()\n\tif got != null:\n', '\tSimField.near()\n\tif S.fighters.find(A) == 0:\n\t\tprint("Q arc stick=%d listed=%d got=%s" % [int(S.tick), l.size(), str(int(got[0].idx)) if got != null else "none"])\n\tif got != null:\n');
fs.writeFileSync(p, t);
console.log('patched');
// ... and why the hold's stop does or doesn't apply (printed when it changes).
{
  const h = process.argv[2] + '/sim/director/horde.gd';
  let u = fs.readFileSync(h, 'utf8').replace(/\r\n/g, '\n');
  const s2 = (a, b) => { if (!u.includes(a)) throw new Error('missing: ' + a.slice(0, 70)); u = u.replace(a, () => b); };
  s2('static func holdStop(S: SimState, f, dt: float) -> void:\n', 'static var qaStop: String = ""\nstatic func holdStop(S: SimState, f, dt: float) -> void:\n\tif S.fighters.find(f) == 0 and f.input != null:\n\t\tvar why: String = "apply"\n\t\tif not DirLaunch.aimedOn() or not chargeOn():\n\t\t\twhy = "switch-off"\n\t\telif _tg(f, T_CH) == 0:\n\t\t\twhy = "not-charging"\n\t\telse:\n\t\t\tvar qk: int = S.horde.mark[0]\n\t\t\tvar qM = S.fighters[qk]\n\t\t\tvar qdx: float = SimWrap.sdx(f.x, qM.x)\n\t\t\tvar qdy: float = qM.y - f.y\n\t\t\tvar qst: float = SimDetMath.hypot(f.input.mx, f.input.my)\n\t\t\tif targetOn() and not hasTarget(f):\n\t\t\t\twhy = "no-picked-target"\n\t\t\telif _gone(qM) or broken(qM) or qM.state in ["launched", "juggled", "dropped", "down"]:\n\t\t\t\twhy = "enemy-" + String(qM.state)\n\t\t\telif _tg(f, T_CM) < 0:\n\t\t\t\twhy = "over-for-this-hold"\n\t\t\telif _tg(f, T_CM) > 0 and _tg(f, T_CM) != qk + 1:\n\t\t\t\twhy = "mark-moved"\n\t\t\telif f.input.dash:\n\t\t\t\twhy = "dash"\n\t\t\telif qst < 0.1:\n\t\t\t\twhy = "no-stick"\n\t\t\telif f.input.mx * qdx + f.input.my * qdy < 0.7071 * qst * SimDetMath.hypot(qdx, qdy):\n\t\t\t\twhy = "over45"\n\t\tif why != qaStop:\n\t\t\tqaStop = why\n\t\t\tprint("Q holdstop stick=%d why=%s state=%s" % [int(S.tick), why, String(f.state)])\n');
  fs.writeFileSync(h, u);
  console.log('patched horde');
}
{
  const h = process.argv[2] + '/sim/director/horde.gd';
  let u = fs.readFileSync(h, 'utf8').replace(/\r\n/g, '\n');
  const a = 'static func _wayHeld(A, rs: int) -> int:\n';
  if (!u.includes(a)) throw new Error('missing wayHeld');
  u = u.replace(a, () => a + '\tif A.input != null:\n\t\tprint("Q way rs=%d rsDir=%d mx=%.2f my=%.2f" % [rs, int(A.input.rsDir), A.input.mx, A.input.my])\n');
  fs.writeFileSync(h, u);
  console.log('patched wayHeld');
}
