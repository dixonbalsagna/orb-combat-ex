// node run.mjs <job>     shapes | count | pairing | arms | lengths | cost | picture <out.svg>
// The numbers in docs/research/more-than-four-bodies.md. Needs dump.json beside it (see dump.gd).
import fs from 'node:fs';
import { BASE, draw, dist, fk, outline, D } from './outline.mjs';
const job = process.argv[2], mk = o => ({ ...BASE, ...o }), G = (size, t, l) => mk({ size, torso: t, arms: l, legs: l, sh: 1 + (t - 1) * .4 });
const POSES = ['stance.defensive', 'idle.relaxed', 'stance.air'], mean = v => v.reduce((a, b) => a + b, 0) / v.length;
export const SIX = { Small: G(.9, .9, .9), Slim: G(1, .8, .8), Middle: G(1, 1, 1), Tall: G(1.1, .8, .8), Broad: G(1.05, 1.15, 1.2), Big: G(1.15, 1.15, 1.2) };
export const START = { Small: G(.95, .9, .9), Slim: G(1, .8, .8), Middle: G(1, 1, 1), Tall: G(1.05, .8, .8), Broad: G(1, 1.15, 1.2), Big: G(1.05, 1.15, 1.2) };   // the sizes to start with, all within ten percent

// Eleven rough looks: one heavy part and one long trailing one each, after the table in docs/art/weight-and-line.md. Blocks, not designs. Bolus is left out until Orb picks his shape.
const up = [0,1,0], dn = [0,-1,0], bk = [-1,0,0];
const box = (bone, off, ax, len, rx, rz) => [bone, off, ax, len, [[0,rx,rz],[1,rx,rz]], 8, 'gear'];
const ball = (bone, off, r) => [bone, [off[0], off[1]-r, off[2]], up, 2*r, [[0,r*.35,r*.35],[.2,r*.8,r*.8],[.5,r,r],[.8,r*.8,r*.8],[1,r*.35,r*.35]], 10, 'gear'];
const tail = (bone, off, ax, len, a, b) => [bone, off, ax, len, [[0,a,a],[1,b,b]], 6, 'accent'];
const WEAR = {
  fists:  [ball('hand_l',[0,-4,0],8), ball('hand_r',[0,-4,0],8), tail('spine_2',[-7,6,0],[-.35,-1,0],34,4,8)],
  hair:   [tail('head',[-5,8,0],[-1,-.25,0],34,5,2), box('foot_l',[-4,-2,0],[1,0,0],16,5,5), box('foot_r',[-4,-2,0],[1,0,0],16,5,5)],
  collar: [box('spine_2',[0,9,0],up,7,15,20), tail('spine_2',[-8,6,0],[-.5,-1,0],58,5,14)],
  shins:  [box('shin_l',[0,0,0],dn,17,7,7), box('shin_r',[0,0,0],dn,17,7,7), tail('neck',[-2,2,0],bk,44,3,3)],
  blade:  [box('forearm_r',[0,2,0],dn,36,3,7), tail('pelvis',[-5,2,0],[-1,.6,0],30,1.5,1.5)],
  yoke:   [ball('clavicle_l',[0,3,-6],11), ball('clavicle_r',[0,3,6],11), tail('pelvis',[-5,0,0],[-.2,-1,0],30,5,5)],
  banner: [tail('spine_2',[-8,4,0],[-.25,1,0],46,1.2,1.2), box('spine_2',[-20,34,0],up,18,11,1), box('thigh_l',[0,-4,0],dn,18,8,8), box('thigh_r',[0,-4,0],dn,18,8,8)],
  knees:  [ball('shin_l',[0,0,0],7), ball('shin_r',[0,0,0],7), tail('neck',[3,0,0],dn,40,4,5)],
  elbows: [ball('forearm_l',[0,0,0],7), ball('forearm_r',[0,0,0],7), tail('pelvis',[-6,2,0],[-1,-.12,0],32,3,6)],
  plate:  [box('spine_1',[1,2,0],up,22,10,13), tail('spine_2',[-6,8,0],[-1,-.15,0],46,1.4,1.4), tail('spine_2',[-6,4,0],[-1,-.8,0],46,1.4,1.4)],
  mane:   [ball('head',[-2,6,0],15), tail('forearm_l',[0,0,0],[-1,-.7,0],44,1.8,1.8)],
};
const L = Object.keys(WEAR), nL = L.length;

if (job === 'shapes') {          // what one change does to an outline, and what a change of stance does
  const four = [...POSES, 'move.dash'], pair = (a, b) => mean(four.map(p => dist(draw(p, a), draw(p, b)))).toFixed(2);
  const toy = { Slender:[.135,.19,.075,.092], Lean:[.15,.205,.082,.1], Medium:[.15,.23,.09,.11], 'Broad-shouldered':[.172,.245,.1,.114], Stocky:[.16,.27,.105,.125], Heavyset:[.165,.3,.11,.13] };   // the character toy's six (widths; one height)
  const T = Object.entries(toy).map(([n, [s, t, a, l]]) => [n, mk({ sh: s/.15, torso: t/.23, arms: a/.09, legs: l/.11 })]);
  console.log('the character toy\'s six shapes, one height, one stance'); for (const [n, a] of T) console.log(n.padEnd(18) + T.map(([, b]) => pair(a, b)).join('  '));
  console.log('one body, other stances'); for (const p of four) console.log(p.padEnd(18) + four.map(q => dist(draw(p, BASE), draw(q, BASE)).toFixed(2)).join('  '));
  console.log('size alone against 1.0:  ' + [.86,.9,.95,1.05,1.1,1.15,1.2].map(s => s + ' ' + pair(BASE, mk({ size: s }))).join('   '));
  console.log('thickness alone, all of it:  ' + [.75,.85,1.15,1.3,1.5].map(s => s + ' ' + pair(BASE, G(1, s, s))).join('   '));
}

if (job === 'count') {           // the best the closest two of them can be on at most K bodies: every set of K tried, every way of handing them out
  const sets = {
    'height and thickness (height 0.9 to 1.15, trunk 0.8 to 1.15, limbs 0.8 to 1.2)': [.9,1,1.08,1.15].flatMap(s => [[.8,.8],[1,1],[1.15,1.2]].map(([t,l]) => G(s,t,l))),
    'the same, heights within ten percent (0.95 to 1.05)': [.95,1,1.05].flatMap(s => [[.8,.8],[1,1],[1.15,1.2]].map(([t,l]) => G(s,t,l))),
    'height only': [.9,.95,1,1.05,1.1,1.15].map(s => G(s,1,1)),
    'thickness only': [[.8,.8],[.8,1],[1,.8],[1,1],[1,1.2],[1.15,1],[1.15,1.2]].map(([t,l]) => G(1,t,l)),
    'the six, starting sizes': Object.values(START), 'the six, later sizes': Object.values(SIX) };
  for (const [label, C] of Object.entries(sets)) {
    const nC = C.length, N = nL*nC, d = new Float64Array(N*N), im = L.map(n => C.map(b => POSES.map(p => draw(p, { ...b, wear: WEAR[n] }))));
    for (let i=0;i<nL;i++) for (let j=i+1;j<nL;j++) for (let a=0;a<nC;a++) for (let b=0;b<nC;b++) d[(i*nC+a)*N+j*nC+b] = d[(j*nC+b)*N+i*nC+a] = mean(POSES.map((_, p) => dist(im[i][a][p], im[j][b][p])));
    const fits = (t, pool) => { const go = (dom, left) => { if (!left.length) return true; left = left.slice().sort((a,b) => dom[a].length - dom[b].length); const i = left[0], rest = left.slice(1);
      for (const c of dom[i]) { const nd = dom.slice(); let ok = true; for (const j of rest) { nd[j] = dom[j].filter(x => d[(i*nC+c)*N+j*nC+x] >= t); if (!nd[j].length) { ok = false; break; } } if (ok && go(nd, rest)) return true; } return false; }; return go(L.map(() => pool), L.map((_, i) => i)); };
    const subsets = K => { const o = [], r = (s, c) => { if (c.length === K) { o.push(c); return; } for (let i=s;i<nC;i++) r(i+1, [...c, i]); }; r(0, []); return o; };
    let best = 0; const out = []; for (let K=1; K<=Math.min(nC, 8); K++) { for (const p of subsets(K)) while (fits(best+.0025, p)) best += .0025; out.push(K + ': ' + best.toFixed(2)); }
    while (fits(best+.0025, C.map((_, i) => i))) best += .0025; console.log(label + '\n   ' + out.join('   ') + '   all ' + nC + ': ' + best.toFixed(2));
  }
}

if (job === 'pairing') {         // the page's six handed out, the settled fighters held where Orb and Art have put them
  const NAME = { fists:'Grist', hair:'Loupe', collar:'Orza', shins:'speedster', blade:'stalker', yoke:'heavy', banner:'shaper', knees:'grappler', elbows:'zoner', plate:'puppeteer', mane:'showman' };
  const DOM = { fists:[4], hair:[1], collar:[3], shins:[0,1,2], blade:[0,1,3], yoke:[5], banner:[0,2,4], knees:[2,4,5], elbows:[1,2,3], plate:[0,1,2], mane:[0,2,3,4] };
  for (const [size, set] of [['starting sizes', START], ['later sizes', SIX]]) {
  const C = Object.values(set), im = L.map(k => C.map(b => POSES.map(p => draw(p, { ...b, wear: WEAR[k] })))), M = new Map();
  const dd = (i,a,j,b) => { const k = i*1e6+a*1e4+j*100+b; if (!M.has(k)) M.set(k, mean(POSES.map((_, p) => dist(im[i][a][p], im[j][b][p])))); return M.get(k); };
  let best = [-1]; const go = (i, as, m, s) => { if (m < best[0]-1e-9) return; if (i === nL) { if (m > best[0]+1e-9 || s > best[1]) best = [m, s, as]; return; } for (const c of DOM[L[i]]) { let mm = m, ss = s; for (let j=0;j<i;j++) { const v = dd(j, as[j], i, c); mm = Math.min(mm, v); ss += Math.min(v, .59); } go(i+1, [...as, c], mm, ss); } }; go(0, [], 1, 0);
  const all = f => { const v = []; for (let i=0;i<nL;i++) for (let j=0;j<i;j++) v.push([dd(j, f(j), i, f(i)), NAME[L[i]] + '/' + NAME[L[j]]]); v.sort((a,b) => a[0]-b[0]); return 'closest ' + v.slice(0,3).map(x => x[1] + ' ' + x[0].toFixed(2)).join(', ') + '; middle pair ' + v[v.length >> 1][0].toFixed(2) + '; under 0.59: ' + v.filter(x => x[0] < .59).length + ' of ' + v.length; };
  console.log(size + ', on the six: ' + all(i => best[2][i]) + '\n   all on Middle: ' + all(() => 2) + '\n   the page\'s own table: ' + all(i => ({ fists:4, hair:1, collar:3, shins:0, blade:3, yoke:5, banner:0, knees:2, elbows:1, plate:0, mane:3 })[L[i]]));
  console.log(Object.keys(SIX).map((n, c) => n + ': ' + L.filter((_, i) => best[2][i] === c).map(k => NAME[k]).join(', ')).join(' | '));
  }
}

const ix = Object.fromEntries(D.names.map((n, i) => [n, i])), key = Object.keys(D.poses).filter(i => /\.(chamber|contact|follow)$/.test(i) && !D.poses[i].add);
if (job === 'arms') {            // forearms and hands against a thicker trunk, on every key pose of every strike (Animation's table in docs/animation/forms-t0-caps.md, carried further)
  const qv = (q, v) => { const [x,y,z,w] = q, t = [2*(y*v[2]-z*v[1]), 2*(z*v[0]-x*v[2]), 2*(x*v[1]-y*v[0])]; return [v[0]+w*t[0]+y*t[2]-z*t[1], v[1]+w*t[1]+z*t[0]-x*t[2], v[2]+w*t[2]+x*t[1]-y*t[0]]; };
  const pt = (f, b, o) => { const i = ix[b], r = qv(f.gq[i], o); return [0,1,2].map(k => f.gp[i][k] + r[k]); };
  const deep = (id, t, arm) => { const f = fk(id, BASE), A = pt(f,'pelvis',[0,2,0]), B = pt(f,'spine_2',[0,7,0]), q = f.gq[ix.spine_1], inv = [-q[0],-q[1],-q[2],q[3]]; let worst = -99;
    for (const s of ['l','r']) { const a = pt(f,'forearm_'+s,[0,0,0]), b = pt(f,'fingers_'+s,[0,-3,0]);
      for (let u=.15;u<=1;u+=.05) for (let w=0;w<=1;w+=.05) { const l = qv(inv, a.map((v,k) => v+(b[k]-v)*u - (A[k]+(B[k]-A[k])*w))), r = Math.hypot(...l)||1e-6; worst = Math.max(worst, 1/Math.hypot(l[0]/r/(6.8*t), l[1]/r/(8*t), l[2]/r/(10.5*t)) + 3.2*arm - r); } } return worst; };
  const base = key.map(i => deep(i, 1, 1)); console.log(key.length + ' key poses; already overlapping by more than 1.5 units: ' + base.filter(v => v > 1.5).length);
  for (const [t, a] of [[1.05,1.05],[1.1,1.1],[1.15,1.15],[1.2,1.2],[1.3,1.2],[1.5,1.2],[1.75,1.2]]) { const v = key.map(i => deep(i, t, a)); console.log(`trunk x${t}, arms x${a}: ${v.filter((x, k) => x > 1.5 && base[k] <= 1.5).length} poses newly overlap, at most ${Math.max(...v.map((x, k) => x-base[k])).toFixed(1)} units deeper`); }
}

if (job === 'lengths') {         // longer or shorter limbs, the same turns: how far the striking hand or foot ends up from where it was authored
  const con = key.filter(i => /contact/.test(i)), at = (v, p) => v.sort((a,b) => a-b)[Math.floor(p*(v.length-1))].toFixed(1);
  for (const k of [.9, 1.1, 1.15, 1.25]) { const hand = [], foot = []; for (const id of con) { const a = fk(id, BASE), b = fk(id, { ...BASE, armLen: k, legLen: k }), lo = x => Math.min(x.gp[ix.foot_l][1], x.gp[ix.foot_r][1]), sh = lo(b)-lo(a);
      const far = ['hand_l','hand_r','foot_l','foot_r'].sort((x, y) => a.gp[ix[y]][0]-a.gp[ix[x]][0])[0], p = a.gp[ix[far]], r = b.gp[ix[far]]; (far[0] === 'h' ? hand : foot).push(Math.hypot(p[0]-r[0], p[1]-r[1]+sh, p[2]-r[2])); }
    console.log(`limbs x${k}: a fist lands ${at(hand,.5)} units off (worst ${at(hand,1)}, ${hand.length} blows), a kick ${at(foot,.5)} (worst ${at(foot,1)}, ${foot.length})`); }
}

if (job === 'cost') { const t = D.build_us.slice().sort((a,b) => a-b); console.log(`one body: ${D.tris} triangles, ${(t[0]/1000).toFixed(0)} to ${(t.at(-1)/1000).toFixed(0)} ms to build (${t.length} builds, a busy machine), its skeleton ${D.skeleton_us.toFixed(0)} microseconds; ${Object.keys(D.poses).length} poses in the game, ${key.length} of them key poses of strikes`); }

if (job === 'picture') {         // two rows: six bodies in one stance; one body in six stances
  const st = ['stance.defensive', 'idle.relaxed', 'stance.air', 'cue.guard_set', 'stance.aggressive', 'move.step_f'], w = 150, h = 190, k = 1.55;
  const fig = (pid, b, x, y) => `<path d="${outline(pid, b).map(p => 'M' + p.map(([a, c]) => (x + a*k*b.size).toFixed(1) + ' ' + (y - c*k*b.size).toFixed(1)).join('L') + 'Z').join('')}" stroke="#1d2229" stroke-width="2" stroke-linejoin="round"/>`;
  const names = Object.entries(SIX), txt = (x, y, s, t, a='middle', wgt=400) => `<text x="${x}" y="${y}" font-size="${s}" text-anchor="${a}" font-weight="${wgt}">${t}</text>`;
  const W = 6*w + 40; let s = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${W} 520" font-family="Segoe UI, Arial, sans-serif"><rect width="${W}" height="520" fill="#e9ecef"/><g fill="#1d2229">`;
  s += txt(20, 32, 18, 'Six bodies, one stance', 'start', 600) + txt(20, 282, 18, 'One body, six stances', 'start', 600);
  names.forEach(([n, b], i) => { const x = 20 + w*(i+.5); s += fig('stance.defensive', b, x, 220) + txt(x, 244, 14, n); s += fig(st[i], BASE, x, 470); });
  s += `<path d="M20 220.5H${W-20}M20 470.5H${W-20}" stroke="#1d2229" stroke-width="1" fill="none" opacity=".35"/>`;
  fs.writeFileSync(process.argv[3], s + txt(20, 503, 14, 'The game\'s plain stand-in, with nothing worn. A body\'s size shows best side by side; a stance shows on its own.', 'start') + '</g></svg>\n');
  const v = (list) => { const o = []; for (let i=0;i<list.length;i++) for (let j=0;j<i;j++) o.push(dist(list[i], list[j])); o.sort((a,b)=>a-b); return `closest ${o[0].toFixed(2)}, middle ${o[o.length>>1].toFixed(2)}`; };
  console.log('six bodies, one stance: ' + v(names.map(([, b]) => draw('stance.defensive', b))) + '\none body, six stances: ' + v(st.map(p => draw(p, BASE))));
}
