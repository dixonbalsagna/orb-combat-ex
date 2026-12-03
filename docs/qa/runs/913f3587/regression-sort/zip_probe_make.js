// node zip_probe_make.js <records.gd> <out.gd>: a scratch copy of QA's collector that also prints, for flight strikes,
// the actual distance moved a tick on the way in and out, whether the zipper ends inside ground or a building, and
// every brawl_start counted as a zip violation. Prints only; the match plays the same.
const fs = require('fs');
const [src, out] = process.argv.slice(2);
let t = fs.readFileSync(src, 'utf8');
function after(anchor, add) {
  const parts = t.split(anchor);
  if (parts.length !== 2) throw new Error('anchor ' + (parts.length - 1) + ': ' + anchor);
  t = parts[0] + anchor + add + parts[1];
}
function before(anchor, add) {
  const parts = t.split(anchor);
  if (parts.length !== 2) throw new Error('anchor ' + (parts.length - 1) + ': ' + anchor);
  t = parts[0] + add + anchor + parts[1];
}
// positions before the step
before('\t\t\trec["_stepped"] = SimCore.step(S)', '\t\t\trec["_pp"] = [fs[0].x, fs[0].y, fs[1].x, fs[1].y]\n');
// the path word on the zip record
after('zopen[za] = rec.zips.size() - 1\n', '\t\t\t\t\t\trec.zips[zopen[za]]["path"] = str(e.get("text"))\n\t\t\t\t\t\trec.zips[zopen[za]]["mi"] = 0.0\n\t\t\t\t\t\trec.zips[zopen[za]]["mo"] = 0.0\n');
// the exit point at the zipper's own depth, ground or building
after('zz.inside = bool(wsb.call("blockedAt", S, ex_x, ex_y, 0.0, 0.0))   # inside the ground or a building (no margin)\n',
  '\t\t\t\t\t\t\tprint("PX out %s exitInZ0=%s exitInOwnZ=%s exitUnderGround=%s z=%.0f" % [str(zz.get("path")), str(zz.inside), str(wsb.call("blockedAt", S, ex_x, ex_y, float(fs[zo].z), 0.0)), str(ex_y < WorldTerrain.groundY(S, ex_x)), float(fs[zo].z)])\n');
// where he is when a flight strike ends
after('zq.endTicks = S.tick - int(zq.t)\n',
  '\t\t\t\t\t\tif zq.end == "done" and can_block:\n\t\t\t\t\t\t\tvar fz = fs[ze]\n\t\t\t\t\t\t\tvar gy: float = WorldTerrain.groundY(S, fz.x, float(fz.z))\n\t\t\t\t\t\t\tprint("PX end %s feetInside=%s midInside=%s underGround=%s" % [str(zq.get("path")), str(wsb.call("blockedAt", S, fz.x, fz.y + 1.0, float(fz.z), 0.0)), str(wsb.call("blockedAt", S, fz.x, fz.y + 37.5, float(fz.z), 0.0)), str(fz.y + 37.5 < gy)])\n\t\t\t\t\t\tprint("PX move %s %s in_ticks=%d d0=%.2f maxIn=%.2f maxOut=%.2f end=%s" % [str(zq.kind), str(zq.get("path")), int(zq["in"]), float(zq.d0), float(zq.get("mi", 0.0)), float(zq.get("mo", 0.0)), str(zq.end)])\n');
// a counted violation, with the open zips
after('rec.zipBrawlViol += 1   # a zip never starts an exchange unless the zipper is caught or countered\n',
  '\t\t\t\t\t\tfor k0 in zopen:\n\t\t\t\t\t\t\tvar zv = rec.zips[zopen[k0]]\n\t\t\t\t\t\t\tprint("PX brawl tick=%d text=%s actor=%d target=%d zipper=%d path=%s opened=%d out=%s state=%s fx=%s" % [S.tick, bst, int(e.actor), int(e.target), int(k0), str(zv.get("path")), S.tick - int(zv.t), str(zv.out), str(fs[k0].state), str(S.out.fx.filter(func(q): return q.type == "cue" and (str(q.kind).begins_with("zip") or str(q.kind).begins_with("brawl"))).map(func(q): return str(q.kind) + ":" + str(q.text) + ":" + str(q.actor)))])\n');
// the distance moved this tick, way in (before zip_out) and way out
after('prev_ki[zi] = fs[zi].ki\n',
  '\t\t\tif zopen.has(zi) and rec.has("_pp"):\n\t\t\t\tvar zm = rec.zips[zopen[zi]]\n\t\t\t\tvar pp: Array = rec["_pp"]\n\t\t\t\tvar mdx: float = SimWrap.sdx(float(pp[zi * 2]), fs[zi].x)\n\t\t\t\tvar mdy: float = fs[zi].y - float(pp[zi * 2 + 1])\n\t\t\t\tvar mv: float = sqrt(mdx * mdx + mdy * mdy) / 75.0\n\t\t\t\tvar key: String = "mi" if str(zm.out) == "" else "mo"\n\t\t\t\tif zm.has(key):\n\t\t\t\t\tzm[key] = maxf(float(zm[key]), mv)\n');
fs.writeFileSync(out, t);
console.log('ok');
