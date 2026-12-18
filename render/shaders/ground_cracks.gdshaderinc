// Ground B, G1 (docs/rendering/ground-b-plan.md): cracks drawn in the ground's own pixels, from the store's marks near the camera (G0's
// table, gm_tex) and data/render/ground-cracks.json (RenderGroundCracks). Off unless gc_on (RenderLook.GROUND_CRACKS, page word gcracks).
// Every line is a pure function of the planet place, the mark's own numbers and its age by the bowls' clock: nothing slides, stretches or
// floats, and a line reaches out by its tip advancing, never by fading in. The stand-in's toy rules (prototype/ground-toy) as the EP
// approved them: spokes in the pixel's own angle cell and its two neighbours, their branches and the ring pieces between them; the
// healthy ground's own cells (G2a's, ground_depth.gdshaderinc) open as joints and tip as slabs where the damage reaches; no faults yet.
// Tones by Art's formula (docs/art/crack-tones.md): a throat 2 px or wider, a 1 px line in the seam tone, never thinner, its edge by
// coverage over one pixel; a lit lip on the wall that faces the planet-fixed light, none along the light, none in the fighters' band.
#ifndef GROUND_CRACKS
#define GROUND_CRACKS

uniform int gc_on = 0;
uniform sampler2D gc_tex : filter_nearest, repeat_disable;   // RenderGroundCracks.texture(): row 0 the palette's style; rows 1+ each style's numbers
uniform vec4 gc_grow = vec4(0.5, 1.9, 0.3, 0.14);   // head (radii), tip speed (radii a second), speed spread, the most a line starts late (s)
uniform vec4 gc_w = vec4(3.0, 2.6, 0.35, 0.6);      // width at the root: base + perRootE x root(E); the tip's share; a branch's share
uniform vec4 gc_w2 = vec4(0.4, 0.28, 0.5, 150.0);   // the lip's share of the width; the taper behind a tip (radii); eMin; no lip within this of the fighters' plane
uniform vec4 gc_reach = vec4(1.0, 4.3, 9.0, 0.0);   // energies of the three strengths
uniform vec4 gc_reach_r = vec4(1.25, 1.5, 1.8, 0.0);   // ... their reach in radii
uniform vec4 gc_lines = vec4(2.0, 1.0, 0.05, 0.6);  // throat from this many px; never under this many; dropped under this share of a pixel; a lip from this share
uniform vec4 gc_lip = vec4(0.15, 1.0, 1.0, 0.0);    // facing within this of the light: no lip; lip by the sun (1); coverage edge (1)
uniform vec4 gc_tone = vec4(0.55, 0.5, 14.0, 0.0);  // throat mix toward the ink; seam mix toward the throat; the throat's L* floor
uniform vec3 gc_ink = vec3(0.004, 0.005, 0.009);    // throatInk, linear
uniform vec3 gc_lipl = vec3(1.0, 0.91, 0.72);       // lipLight, linear
uniform vec3 gc_light = vec3(-0.5, 0.8, 0.3);       // the planet-fixed light in the land's frame (x along the line, y up, z toward the viewer)

const float GC_TAU = 6.2831853;
const int GC_SW = 12;   // texels a style row

// Component i (0 to 3) of v.
float gc_comp(vec4 v, int i) {
	return i == 0 ? v.x : (i == 1 ? v.y : (i == 2 ? v.z : v.w));
}

// The style of palette column pid (row 0), 0 for none.
int gc_style_of(int pid) {
	return int(gc_comp(texelFetch(gc_tex, ivec2(pid % GC_SW, 0), 0), pid / GC_SW) + 0.5);
}

// Style row texel f of style st (1-based rows).
vec4 gcs(int st, int f) {
	return texelFetch(gc_tex, ivec2(f, st), 0);
}

// A hash of (a, b) and a mark's seed, 0 to 1.
float gc_h(int a, int b, uint seed) {
	return gm_u01(gm_hash(ivec3(a, b, 0), seed));
}

// The line in hand for this pixel: the most coverage of any line, whether that line is a throat (2 px or wider), and a lip.
struct GcAcc {
	float cov;
	float wide;
	float lip;
};

// A line: dist from its middle (units), side of it (+1 / -1 along n), n its normal in planet space, w its true width (units), f the pixel's
// size on the ground (units), lit: the light's direction along the ground here (planet space, unit), lipw: the lip's share of the width.
void gc_line(inout GcAcc a, float dist, float side, vec3 n, float w, float f, vec3 lit, bool lip_ok) {
	if (w < f * gc_lines.z) {
		return;
	}
	float hw = max(w * 0.5, f * 0.5 * gc_lines.y);
	float cov = gc_lip.z > 0.5 ? clamp((hw - dist) / f + 0.5, 0.0, 1.0) : (dist <= hw ? 1.0 : 0.0);
	if (cov > a.cov) {
		a.cov = cov;
		a.wide = w >= f * gc_lines.x ? 1.0 : 0.0;
	}
	if (lip_ok && cov < 1.0 && w >= f * gc_lines.w && dist <= hw + max(w * gc_w2.x, f * 0.9)) {
		if (gc_lip.y < 0.5 || -side * dot(n, lit) > gc_lip.x) {
			a.lip = 1.0;   // the wall on this side faces the light (Art: the sun, fixed to the planet)
		}
	}
}

// The distance from p to the segment a..b (2D, units), and which side of it p is (+1 / -1).
vec2 gc_seg(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	float u = clamp(dot(p - a, ab) / max(dot(ab, ab), 1.0e-6), 0.0, 1.0);
	vec2 e = p - a - ab * u;
	return vec2(length(e), (ab.x * (p.y - a.y) - ab.y * (p.x - a.x)) >= 0.0 ? 1.0 : -1.0);
}

// A mark's strength: 0, 1 or 2 (the toy's light, strong and biggest), by the nearest of gc_reach's energies.
int gc_tier(float e) {
	return e < 0.5 * (gc_reach.x + gc_reach.y) ? 0 : (e < 0.5 * (gc_reach.y + gc_reach.z) ? 1 : 2);
}

// A mark's reach in radii by its energy, between the three strengths.
float gc_reach_of(float e) {
	if (e <= gc_reach.y) {
		return mix(gc_reach_r.x, gc_reach_r.y, clamp((e - gc_reach.x) / max(gc_reach.y - gc_reach.x, 1.0e-3), 0.0, 1.0));
	}
	return mix(gc_reach_r.y, gc_reach_r.z, clamp((e - gc_reach.y) / max(gc_reach.z - gc_reach.y, 1.0e-3), 0.0, 1.0));
}

// Spoke i's sideways wobble at rs radii out: hashed offsets every seg radii, joined straight (the toy's jagged spoke).
float gc_wob(int i, float rs, float seg, float wob, float R, uint seed) {
	float u = max(rs, 0.0) / seg;
	int j = int(floor(u));
	float a = (gc_h(i * 64 + j, 13, seed) - 0.5) * 2.0 * wob * R * min(1.0, float(j) * seg / 0.5);
	float b = (gc_h(i * 64 + j + 1, 13, seed) - 0.5) * 2.0 * wob * R * min(1.0, float(j + 1) * seg / 0.5);
	return mix(a, b, u - float(j));
}

// Spokes, their branches and the ring pieces between them (star, star_glowing, radial_rings). p: the pixel in the mark's frame (units);
// t1, t2: that frame's axes in planet space; tau: seconds since the mark was made.
void gc_star(inout GcAcc acc, int st, vec2 p, vec3 t1, vec3 t2, float R, float me, float tau, uint seed, float f, vec3 lit, bool lip_ok) {
	vec4 s0 = gcs(st, 0);   // spokes base, perRootE, len0, len1
	vec4 s1 = gcs(st, 1);   // from, wobble, seg, lipShare
	vec4 s2 = gcs(st, 2);   // branch chance by tier 0..2, deg0
	vec4 s3 = gcs(st, 3);   // deg1, len0, len1, at0
	vec4 s4 = gcs(st, 4);   // at1, rings at 0..2
	vec4 s5 = gcs(st, 5);   // ring chance, plates from, to, tilt0
	float re = sqrt(max(me, 0.0));
	int N = max(int(round(s0.x + s0.y * re)), 3);
	int tier = gc_tier(me);
	float w0 = gc_w.x + gc_w.y * re;
	float th = atan(p.y, p.x);
	th = th < 0.0 ? th + GC_TAU : th;
	int k0 = int(floor(th / (GC_TAU / float(N))));
	for (int q = -1; q <= 1; q++) {
		int i = (k0 + q + N) % N;
		float a = (float(i) + 0.5 + 0.7 * (gc_h(i, 11, seed) - 0.5)) * GC_TAU / float(N);
		float L = s0.z + (s0.w - s0.z) * gc_h(i, 12, seed);
		float dl = gc_grow.w * gc_h(i, 15, seed);
		float sp = 1.0 + gc_grow.z * (2.0 * gc_h(i, 16, seed) - 1.0);
		float front = tau - dl <= 0.0 ? 0.0 : gc_grow.x + (tau - dl) * gc_grow.y * sp;
		if (front <= 0.0) {
			continue;
		}
		vec2 dir = vec2(cos(a), sin(a));
		float rs = dot(p, dir) / R;
		float end = min(L, front);
		vec3 n3 = -dir.y * t1 + dir.x * t2;
		if (rs > s1.x && rs < end) {
			float lat = -p.x * dir.y + p.y * dir.x - gc_wob(i, rs, s1.z, s1.y, R, seed);
			float w = w0 * (1.0 - (1.0 - gc_w.z) * (rs - s1.x) / max(L - s1.x, 1.0e-3)) * clamp((front - rs) / gc_w2.y, 0.05, 1.0);
			gc_line(acc, abs(lat), lat >= 0.0 ? 1.0 : -1.0, n3, w, f, lit, lip_ok);
		}
		float bc = tier == 0 ? s2.x : (tier == 1 ? s2.y : s2.z);
		if (gc_h(i, 14, seed) < bc) {
			float rb = L * (s3.w + (s4.x - s3.w) * gc_h(i, 17, seed));
			float sg = gc_h(i, 18, seed) < 0.5 ? -1.0 : 1.0;
			float beta = (s2.w + (s3.x - s2.w) * gc_h(i, 19, seed)) * 0.0174533;
			float ob = gc_wob(i, rb, s1.z, s1.y, R, seed);
			vec2 bs = dir * rb * R + vec2(-dir.y, dir.x) * ob;
			vec2 bd = vec2(cos(a + sg * beta), sin(a + sg * beta));
			float bl = (L - rb) * R * (s3.y + (s3.z - s3.y) * gc_h(i, 20, seed));
			float bf = (front - rb) * R;
			if (bf > 0.0) {
				float u = clamp(dot(p - bs, bd), 0.0, min(bl, bf));
				vec2 e = p - bs - bd * u;
				float side = (-(p.x - bs.x) * bd.y + (p.y - bs.y) * bd.x) >= 0.0 ? 1.0 : -1.0;
				float wb = w0 * gc_w.w * (1.0 - (1.0 - gc_w.z) * u / max(bl, 1.0e-3)) * clamp((bf - u) / (gc_w2.y * R), 0.05, 1.0);
				gc_line(acc, length(e), side, -bd.y * t1 + bd.x * t2, wb, f, lit, lip_ok);
			}
		}
	}
	// the ring pieces: straight from spoke to spoke at a ring's radius, in this angle cell and the one before
	for (int g = 0; g < 2; g++) {
		int i = (k0 - 1 + g + N) % N;
		int i2 = (i + 1) % N;
		float a1 = (float(i) + 0.5 + 0.7 * (gc_h(i, 11, seed) - 0.5)) * GC_TAU / float(N);
		float a2 = (float(i2) + 0.5 + 0.7 * (gc_h(i2, 11, seed) - 0.5)) * GC_TAU / float(N);
		float L1 = s0.z + (s0.w - s0.z) * gc_h(i, 12, seed);
		float L2 = s0.z + (s0.w - s0.z) * gc_h(i2, 12, seed);
		for (int j = 0; j < 3; j++) {
			float rr = j == 0 ? s4.y : (j == 1 ? s4.z : s4.w);
			if (rr <= 0.0 || (tier < j && st != 3) || gc_h(i, 30 + j, seed) >= s5.x || L1 < rr || L2 < rr) {
				continue;   // star and its kin: a ring per strength; ice: every ring its strength reaches (data)
			}
			float cf = (tau - gc_grow.w * gc_h(i, 50 + j, seed) <= 0.0 ? 0.0 : gc_grow.x + (tau - gc_grow.w * gc_h(i, 50 + j, seed)) * gc_grow.y - rr) * R;
			if (cf <= 0.0) {
				continue;
			}
			vec2 A = vec2(cos(a1), sin(a1)) * rr * R;
			vec2 B = vec2(cos(a2), sin(a2)) * rr * R;
			vec2 ab = B - A;
			float cl = length(ab);
			float u = clamp(dot(p - A, ab / cl), 0.0, min(cl, cf));
			vec2 e = p - A - ab / cl * u;
			float side = (ab.x * (p.y - A.y) - ab.y * (p.x - A.x)) >= 0.0 ? 1.0 : -1.0;
			vec2 nn = vec2(-ab.y, ab.x) / cl;
			gc_line(acc, length(e), side, nn.x * t1 + nn.y * t2, w0 * 0.7 * clamp((cf - u) / (gc_w2.y * R), 0.05, 1.0), f, lit, lip_ok);
		}
	}
}

// G2a's cell at a place (the same cells as the healthy ground's pattern, so a break follows the seams: the toy's rule). Returns
// vec4(units to the nearest edge, that edge's hash, the cell's hash, the side of that edge the place is on: +-1); en: that edge's normal
// in planet space (a side edge: the chart's x axis; a row line: its y axis). pid: the palette column; fw: fwidth of place.xy.
vec4 gc_cells(int pid, vec3 place, vec2 fw, vec3 d, out vec3 en) {
	en = vec3(0.0);
	vec4 t0 = texelFetch(gd_tex, ivec2(0, pid), 0);
	if (t0.z < 0.5) {
		return vec4(1.0e9, 1.0, 1.0, 0.0);
	}
	float oct = max(0.0, ceil(log2(gd_oct.y * min(fw.x, fw.y) / t0.x)));
	float s = t0.x * exp2(oct);
	float sx = s * t0.y;
	vec2 q = vec2(place.x / sx, place.y / s);
	float jr = floor(q.y);
	float ty = q.y - jr;
	int j = int(jr);
	int face = int(place.z + 0.5);
	uint salt = uint(pid) * 131u + uint(oct) * 7u + 1u;
	q.x += gd_shift(j, face, salt);
	int k0 = int(floor(q.x));
	float eL = gd_edge(k0, j, ty, face, salt);
	float eR = gd_edge(k0 + 1, j, ty, face, salt);
	int ci = k0;
	int kl = k0;
	if (q.x < eL) {
		ci = k0 - 1;
		eR = eL;
		eL = gd_edge(k0 - 1, j, ty, face, salt);
		kl = k0 - 1;
	} else if (q.x >= eR) {
		ci = k0 + 1;
		eL = eR;
		eR = gd_edge(k0 + 2, j, ty, face, salt);
		kl = k0 + 1;
	}
	float dxl = (q.x - eL) * sx;
	float dxr = (eR - q.x) * sx;
	float dy = min(ty, 1.0 - ty) * s;
	// the chart's axes in planet space at this face (gm_place: +-x faces (y, z), +-y (z, x), +-z (x, y)), along the ground here
	vec3 ax = face < 2 ? vec3(0.0, 1.0, 0.0) : (face < 4 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0));
	vec3 ay = face < 2 ? vec3(0.0, 0.0, 1.0) : (face < 4 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0));
	ax = normalize(ax - d * dot(ax, d));
	ay = normalize(ay - d * dot(ay, d));
	float ch = gm_u01(gm_hash(ivec3(ci, j, face), salt + 81u));
	if (dy < min(dxl, dxr)) {
		en = ay;
		return vec4(dy, gm_u01(gm_hash(ivec3(ci, ty < 0.5 ? j : j + 1, face), salt + 401u)), ch, ty < 0.5 ? 1.0 : -1.0);
	}
	en = ax;
	return vec4(min(dxl, dxr), gm_u01(gm_hash(ivec3(dxl < dxr ? kl : kl + 1, j, face), salt + 307u)), ch, dxl < dxr ? 1.0 : -1.0);
}

// A field's edge at angle th: its base reach and n lobes in and out by up to lobe, joined straight (the toy's ragged edge), in radii.
float gc_lobe(float th, float base, float lobe, int n, uint seed) {
	float u = th / GC_TAU * float(n);
	int i = int(floor(u));
	float a = gc_h(i % n, 90, seed);
	float b = gc_h((i + 1) % n, 90, seed);
	return base + lobe * (2.0 * mix(a, b, u - float(i)) - 1.0);
}

// Soft ground (turned earth, smoothed sand): this mark's share of the field here (1 inside its ragged edge, falling over the join past it, so
// near fields add up into one shape), and whether a thrown wedge covers the place (.y 1).
vec2 gc_field(int st, vec2 p, float R, float me, float tau, uint seed) {
	vec4 f7 = gcs(st, 7);   // edge, lobe, join, ray half width
	vec4 f8 = gcs(st, 8);   // rays base, perRootE, len0, len1
	vec4 f9 = gcs(st, 9);   // rays from, lobes by strength
	int tier = gc_tier(me);
	float th = atan(p.y, p.x);
	th = th < 0.0 ? th + GC_TAU : th;
	float rho = length(p) / R;
	float front = tau <= 0.0 ? 0.0 : gc_grow.x + tau * gc_grow.y;
	float edge = min(gc_lobe(th, f7.x, f7.y, int(tier == 0 ? f9.y : (tier == 1 ? f9.z : f9.w)), seed), front);
	float share = rho <= edge ? 1.0 : max(0.0, 1.0 - (rho - edge) / max(f7.z, 1.0e-3));
	float thrown = 0.0;
	int N = max(int(round(f8.x + f8.y * sqrt(max(me, 0.0)))), 3);
	int k0 = int(floor(th / (GC_TAU / float(N))));
	for (int q = -1; q <= 1; q++) {
		int i = (k0 + q + N) % N;
		float a = (float(i) + 0.5 + 0.7 * (gc_h(i, 11, seed) - 0.5)) * GC_TAU / float(N);
		float L = f8.z + (f8.w - f8.z) * gc_h(i, 12, seed);
		float dl = gc_grow.w * gc_h(i, 15, seed);
		float fr = tau - dl <= 0.0 ? 0.0 : gc_grow.x + (tau - dl) * gc_grow.y * 1.6;
		vec2 dir = vec2(cos(a), sin(a));
		float rs = dot(p, dir) / R;
		if (rs <= f9.x || rs >= min(L, fr)) {
			continue;
		}
		float lat = abs(-p.x * dir.y + p.y * dir.x);
		if (lat <= f7.w * R * (1.0 - (rs - f9.x) / max(L - f9.x, 1.0e-3))) {
			thrown = 1.0;
		}
	}
	return vec2(share, thrown);
}

// The light along the ground at planet direction d: the land's frame (hdp, the local up, sdp) as the slope shading has it.
vec3 gc_lit(vec3 d) {
	vec3 L3 = gc_light.x * hdp + gc_light.y * d + gc_light.z * sdp;
	vec3 lt = L3 - d * dot(L3, d);
	return lt / max(length(lt), 1.0e-6);
}

// A mark's frame: two planet-fixed tangents at its centre (no camera, no frame in them).
void gc_frame(vec3 m, out vec3 t1, out vec3 t2) {
	vec3 up = abs(m.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);
	t1 = normalize(cross(up, m));
	t2 = cross(m, t1);
}

// The cracks at planet direction d: c the ground's colour here; f the pixel's size on the ground (units); pv_y the place's depth from the
// fighters' plane (units); pid the ground's palette column; cell: G2a's cell here (x: distance to its nearest edge in units, y: that edge's
// hash, z: the cell's hash, w: 1 when the nearest edge runs along the chart's x) and cn the edge's normal in planet space.
// Returns the colour.
vec3 gc_apply(vec3 c, vec3 d, vec3 place, vec2 fw, float f, float pv_y, int pid, vec3 throat_src, vec3 lit_src, vec3 base, vec3 sub_mid, vec3 sub_dark, vec3 ground_lit) {
	GcAcc acc = GcAcc(0.0, 0.0, 0.0);
	vec3 lit = gc_lit(d);
	bool lip_ok = abs(pv_y) > gc_w2.w;   // Art: no lip in the fighters' band
	float lip_share = 0.35;
	// the network: this pixel's own cell of the healthy ground's pattern, opened by the strongest damage any mark brings here
	vec3 en;
	vec4 cell = gc_cells(pid, place, fw, d, en);
	float net_dmg = 0.0;
	float net_w = 0.0;
	float net_open = 0.0;
	float tip_amp = 0.0;
	uint tip_seed = 0u;
	float soil = 0.0;      // turned earth: the fields' sum here
	float sand = 0.0;      // smoothed sand
	float thrown_soil = 0.0;
	float thrown_sand = 0.0;
	for (int k = 0; k < gm_n; k++) {
		vec4 m0 = gm(k, 0);
		vec4 m2 = gm(k, 2);
		if (abs(m2.x - 1.0) < 0.5) {
			continue;   // a slide's crack: drawn by its own rule (not in this park)
		}
		float R = max(m0.w, 1.0);
		float rho = length(d - m0.xyz) * globe_r / R;
		if (rho > 3.0) {
			continue;
		}
		vec4 m1 = gm(k, 1);
		float me = m1.z;
		if (me < gc_w2.z) {
			continue;   // VFX's floor: a light blow cracks nothing
		}
		float tau = cb_now - m1.w;
		if (tau <= 0.0) {
			continue;
		}
		int st = gc_style_of(int(m2.y + 0.5));
		if (st <= 0) {
			continue;
		}
		uint seed = uint(gm(k, 3).x);
		vec3 t1;
		vec3 t2;
		gc_frame(m0.xyz, t1, t2);
		vec2 p = vec2(dot(d - m0.xyz, t1), dot(d - m0.xyz, t2)) * globe_r;
		lip_share = gcs(st, 1).w;
		if (st <= 3) {
			gc_star(acc, st, p, t1, t2, R, me, tau, seed, f, lit, lip_ok);
		} else if (st == 7 || st == 8) {
			vec2 fl = gc_field(st, p, R, me, tau, seed);
			if (st == 7) {
				soil += fl.x;
				thrown_soil = max(thrown_soil, fl.y);
			} else {
				sand += fl.x;
				thrown_sand = max(thrown_sand, fl.y);
			}
		}
		// the healthy ground's joints open where the damage reaches (1 inside 0.4 radii, 0 at the reach), once the break's front has run there
		float reach = gc_reach_of(me);
		vec4 n1 = gcs(st, 6);   // tilt1, tilt2, opens from (radii), the opened joint's share of the width
		vec4 n0 = gcs(st, 5);   // ring chance, plates from, to, tilt0
		vec4 n2 = gcs(st, 10);  // shatter within by tier, opens only from this energy
		float dmg = clamp((reach - rho) / max(reach - 0.4, 1.0e-3), 0.0, 1.0);
		float front = tau - gc_grow.w * cell.y <= 0.0 ? 0.0 : gc_grow.x + (tau - gc_grow.w * cell.y) * gc_grow.y * (1.0 + gc_grow.z * (2.0 * cell.z - 1.0));
		bool opens = st >= 4 && st <= 7 && rho >= n1.z && front >= rho && me >= n2.w;
		if (opens && dmg > net_dmg) {
			net_dmg = dmg;
			net_w = (gc_w.x + gc_w.y * sqrt(me)) * (0.35 + 0.65 * dmg) * (n1.w > 0.0 ? n1.w : 1.0);
			net_open = 1.0;
		}
		if (st == 4 && rho >= n1.z && front >= rho && cell.z < dmg) {
			int tier = gc_tier(me);
			float amp = (tier == 0 ? n0.w : (tier == 1 ? n1.x : n1.y)) * clamp((1.5 - rho) / 0.6, 0.25, 1.0);
			if (amp > tip_amp) {
				tip_amp = amp;
				tip_seed = seed;
			}
		}
	}
	// soft ground first, under any line: turned earth where the fields add up to 1, thrown earth on its wedges; sand wiped smooth and thrown pale
	if (soil >= 1.0) {
		c = sub_mid;
	} else if (thrown_soil > 0.5) {
		c = sub_dark;
	}
	if (sand >= 1.0) {
		c = mix(c, ground_lit, 0.6);
	} else if (thrown_sand > 0.5) {
		c = mix(ground_lit, gc_lipl, 0.35);
	}
	if (net_open > 0.5 && cell.y < net_dmg) {
		gc_line(acc, cell.x, cell.w, en, net_w, f, lit, lip_ok);
	}
	if (tip_amp > 0.0) {
		// a tipped slab takes the tone of its tilt: a flat piece tipped by up to tip_amp units over its half length, facing the light in five steps
		float ang = gm_u01(gm_hash(ivec3(int(cell.z * 65536.0), 3, 0), tip_seed)) * GC_TAU;
		float sl = tip_amp / 45.0;
		vec3 nrm = normalize(d + sl * (cos(ang) * en + sin(ang) * cross(d, en)));
		float fc = dot(nrm, normalize(gc_light.x * hdp + gc_light.y * d + gc_light.z * sdp));
		float k = fc < 0.36 ? 0.62 : (fc < 0.56 ? 0.8 : (fc < 0.74 ? 1.0 : (fc < 0.86 ? 1.09 : 1.18)));
		c *= k;
	}
	if (acc.cov > 0.0) {
		vec3 throat = mix(throat_src, gc_ink, gc_tone.x);
		float tl = dot(throat, vec3(0.2126, 0.7152, 0.0722));
		float floor_y = pow((gc_tone.z + 16.0) / 116.0, 3.0);   // L* 14 as luminance
		throat = tl < floor_y ? throat * (floor_y / max(tl, 1.0e-4)) : throat;
		vec3 seam = mix(base, throat, gc_tone.y);
		c = mix(c, acc.wide > 0.5 ? throat : seam, acc.cov);
	} else if (acc.lip > 0.5) {
		c = mix(lit_src, gc_lipl, lip_share);
	}
	return c;
}
#endif
