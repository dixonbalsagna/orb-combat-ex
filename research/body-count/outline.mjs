// The game's own body (dump.json), at any size and thickness and with rough blocks worn on it, drawn flat black at fight size; and how far apart two outlines are.
// distance = 1 - overlap, feet on one line, best sideways match within 14 pixels, either way round (docs/art/fighter-picks-round1.md). 86 pixels tall.
import fs from 'node:fs';
const D = JSON.parse(fs.readFileSync(new URL('./dump.json', import.meta.url)));
const ix = Object.fromEntries(D.names.map((n, i) => [n, i]));
const qm = (a, b) => [a[3]*b[0]+a[0]*b[3]+a[1]*b[2]-a[2]*b[1], a[3]*b[1]-a[0]*b[2]+a[1]*b[3]+a[2]*b[0], a[3]*b[2]+a[0]*b[1]-a[1]*b[0]+a[2]*b[3], a[3]*b[3]-a[0]*b[0]-a[1]*b[1]-a[2]*b[2]];
const qv = (q, v) => { const [x,y,z,w]=q, t=[2*(y*v[2]-z*v[1]),2*(z*v[0]-x*v[2]),2*(x*v[1]-y*v[0])]; return [v[0]+w*t[0]+y*t[2]-z*t[1], v[1]+w*t[1]+z*t[0]-x*t[2], v[2]+w*t[2]+x*t[1]-y*t[0]]; };
const add = (a, b) => [a[0]+b[0],a[1]+b[1],a[2]+b[2]], mul = (a, k) => [a[0]*k,a[1]*k,a[2]*k];
const cross = (a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]], norm=a=>mul(a,1/Math.hypot(...a));
// a body: size (uniform), torso (its girth), arms, legs (thickness), sh (shoulder width); len: limb lengths
export const BASE = { size: 1, torso: 1, arms: 1, legs: 1, sh: 1, head: 1, armLen: 1, legLen: 1, wear: [] };
export function fk(pid, b = BASE) {
  const p = D.poses[pid], gq = [], gp = [];
  D.names.forEach((n, i) => {
    const q = p.q.slice(i*4, i*4+4), pa = D.parent[i];
    if (pa < 0) { gq[i] = q; gp[i] = [0,0,0]; return; }
    let r = D.rest[i].slice();
    if (/^upper_arm/.test(n) || /^clavicle/.test(n)) r[2] *= b.sh;
    if (/^(forearm|hand)_/.test(n)) r = mul(r, b.armLen);
    if (/^(shin|foot)_/.test(n)) r = mul(r, b.legLen);
    gq[i] = qm(gq[pa], q); gp[i] = add(gp[pa], qv(gq[pa], r)); if (i === 1) gp[i] = add(gp[i], p.hips);
  });
  return { gq, gp };
}
const COS = Math.cos(Math.PI/6), SIN = Math.sin(Math.PI/6);     // the game turns a fighter 30 degrees toward the camera (RenderLook.TURN_DEFAULT)
const girth = (bone, b) => /^(pelvis|spine)/.test(bone) ? b.torso : /arm|hand|fingers|clavicle/.test(bone) ? b.arms : /thigh|shin|foot/.test(bone) ? b.legs : bone === 'neck' ? Math.sqrt(b.torso) : b.head;
function hull(p) { p.sort((a,b)=>a[0]-b[0]||a[1]-b[1]); const h=[]; for (const pass of [p, p.slice().reverse()]) { const s=h.length; for (const q of pass) { while (h.length>=s+2 && (h.at(-1)[0]-h.at(-2)[0])*(q[1]-h.at(-2)[1])-(h.at(-1)[1]-h.at(-2)[1])*(q[0]-h.at(-2)[0])<=0) h.pop(); h.push(q);} h.pop(); } return h; }
const W = 200, H = 150, OX = 100, FLOOR = 135;
export function outline(pid, b) {                // the body as flat pieces, in the game's units, the feet at 0
  const { gq, gp } = fk(pid, b), polys = []; let low = Infinity;
  const parts = D.parts.filter(p => !p[0].startsWith('x_')).concat(b.wear || []);
  for (const [bone, off, ax, len, prof, sides] of parts) {
    const i = ix[bone], worn = (b.wear || []).some(w => w[0] === bone && w[4] === prof), g = worn ? 1 : girth(bone, b);
    let o = add([0,0,0], off); const L = len * (/^(upper_arm|forearm)/.test(bone) ? b.armLen : /^(thigh|shin)/.test(bone) ? b.legLen : 1);
    const dir = norm(ax), ref = Math.abs(dir[2]) < .9 ? [0,0,1] : [1,0,0], u = norm(cross(dir, ref)), w = norm(cross(dir, u));
    const rings = prof.map(r => Array.from({length: Math.max(8, sides)}, (_, s) => { const th = 2*Math.PI*(s+.5)/Math.max(8, sides);
      const v = add(add(o, mul(dir, r[0]*L)), add(mul(u, r[1]*g*Math.cos(th)), mul(w, r[2]*g*Math.sin(th))));
      const P = add(gp[i], qv(gq[i], v)); return [P[0]*COS - P[2]*SIN, P[1]]; }));
    for (let r = 0; r < rings.length-1; r++) polys.push(hull(rings[r].concat(rings[r+1]).map(p=>p.slice())));
    if (!worn) for (const r of rings) for (const p of r) low = Math.min(low, p[1]);
  }
  return polys.map(h => h.map(([x, y]) => [x, y - low]));
}
export function draw(pid, b, px = 86) {
  const k = px / 85 * b.size, m = new Uint8Array(W*H);
  for (const h of outline(pid, b)) {
    const q = h.map(([x,y]) => [OX + x*k, FLOOR - y*k]);
    const y0 = Math.max(0, Math.floor(Math.min(...q.map(p=>p[1])))), y1 = Math.min(H-1, Math.ceil(Math.max(...q.map(p=>p[1]))));
    for (let y=y0; y<=y1; y++) { const yc=y+.5, xs=[]; for (let i=0;i<q.length;i++){ const a=q[i], c=q[(i+1)%q.length]; if ((a[1]<=yc)!==(c[1]<=yc)) xs.push(a[0]+(yc-a[1])*(c[0]-a[0])/(c[1]-a[1])); }
      if (xs.length<2) continue; const x0=Math.max(0,Math.round(Math.min(...xs))), x1=Math.min(W,Math.round(Math.max(...xs))); for (let x=x0;x<x1;x++) m[y*W+x]=1; }
  }
  return m;
}
export function dist(a, b, px = 86) {              // 1 - overlap, feet on one line, best within 14 px, either way round
  let best = 0; const R = 14;
  for (const flip of [false, true]) for (let s = -R; s <= R; s++) {
    let i = 0, u = 0;
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const xb = (flip ? W-1-x : x) + s, B = xb>=0&&xb<W ? b[y*W+xb] : 0, A = a[y*W+x]; i += A&B; u += A|B; }
    if (i/u > best) best = i/u;
  }
  return 1 - best;
}
export { D };
