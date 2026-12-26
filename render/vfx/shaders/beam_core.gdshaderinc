// The beam's layer: uniforms, the noise and the fragment (render/vfx/beam_look.gd; docs/vfx/beam-look.md). Included by beam.gdshader (alpha-blended: the body and the core) and beam_glow.gdshader
// (additive: the sheath's soft glow, kept thin in alpha because three additive layers add up to white and this beam has no white core).
// A slow travelling ripple of HUE between two tints of the same luminance (so it flows while its brightness stays steady: Legal fx03, 2 Hz or slower, under a tenth of luminance), turbulence on the
// soft edge only (shape, never the middle), rounded ends and a swelling heel. The beam stays a plain straight line (e04, e07): nothing goes round the axis. UV.y runs along the prism.
#include "res://render/shaders/ortho.gdshaderinc"

uniform vec4 tint_a : source_color = vec4(0.5, 0.8, 1.0, 1.0);
uniform vec4 tint_b : source_color = vec4(0.5, 0.8, 1.0, 1.0);
uniform float strength = 1.0;       // the layer's alpha, with the beam's own rise and fall folded in
uniform float soft = 1.6;           // the edge's falloff, as the glow's
uniform float time = 0.0;           // the sim's clock in seconds (frozen with the sim)
uniform float len = 600.0;          // the beam's length in world units
uniform float flow = 90.0;          // units a second the turbulence slides toward the head (kept slow: a feature is about 80 units, so a point sees about 1 Hz)
uniform float wavelength = 120.0;   // units between two ripples
uniform float hz = 1.0;             // how often a point of the beam passes through its two tints (2 or slower: Legal fx03); the ripple travels at hz x wavelength
uniform float turb = 0.2;           // edge turbulence, 0 to 1
uniform float lum_amp = 0.06;       // the most the alpha moves with the shimmer
uniform float cap = 40.0;           // the rounded ends, in units
uniform float heel = 0.0;           // how much the firer's end swells (0 for a beam already detached)
uniform float seed = 0.0;
uniform float wob = 0.0;            // how much the width swells and thins along the beam (a share of the radius): the silhouette flows, the axis stays a straight line
uniform float fil = 0.5;            // the filaments: long thin streaks along the beam, in hue and saturation, within `lum_amp` in brightness
uniform float head_at_zero = 1.0;   // 1: the head is the cylinder's top (+y), as BeamView lays it
// The beam struggle's waves (render/vfx/beam_struggle.gd): up to two swells and the meeting point's knot, each (x its centre from the tail in world units, y its half length, z the width it adds as a
// share of the radius (negative pinches), w the alpha it adds as a share). All zero outside a struggle: a plain beam is as it was.
uniform vec4 wv0 = vec4(0.0, 1.0, 0.0, 0.0);
uniform vec4 wv1 = vec4(0.0, 1.0, 0.0, 0.0);
uniform vec4 wv2 = vec4(0.0, 1.0, 0.0, 0.0);
// The loser's buckling (render/vfx/beam_struggle.gd, Orb 2026-10-22: the losing beam bulges and quivers like it is buckling under pressure, instead of thinning). All GEOMETRY, no brightness:
// buck = (how much ground he has lost 0 to 1, the bow in world units, the quiver in world units, the bulge as a share of the radius), buck2 = (the bow's Hz, the quiver's Hz, the quiver's wavelength in
// world units, the side the bow leans: +1 up, -1 down). The beam stays anchored at the hand and at the meeting point; between them it bows, its width swells where the push lands, and two slow travelling waves
// shake its axis. A point of the beam moves at buck2.x or buck2.y Hz at most (data bounds: 2 Hz), so nothing flickers.
uniform vec4 buck = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec4 buck2 = vec4(0.7, 1.6, 160.0, 1.0);

// The beam as a stream (render/vfx/beam_stream.gd): with `bent` the prism is not placed by its transform but laid along `pts`, 26 points at equal steps along the chain from the hand end (x, y, depth in the
// view's units): its width `bent_w` and length `bent_len` are the straight prism's, and everything else (the swells, the press, the wobble, the coordinates the fragment reads) is the straight beam's.
uniform float bent = 0.0;
uniform vec3 pts[26];
uniform float bent_w = 1.0;
uniform float bent_len = 1.0;
uniform float bent_d = -1.0;        // its width in depth (below 0: the same as bent_w)
uniform float bent_ext = -1.0;      // how far its prism reaches past the chain's two ends together (below 0: half its width)

// A beam drawn by its hit (render/vfx/beam_width.gd): with `by_lat` the fragment reads its place across the beam from the mesh (0 the axis, 1 the silhouette), so the outline is exact whatever the prism's
// depth. `rim` is the crisp band on the body's edge (a share of the radius), `fill` the alpha inside it as a share, and `round_u` the radius the two ends are rounded by.
uniform float by_lat = 0.0;
uniform float rim = 0.0;
uniform float fill = 1.0;
uniform float round_u = 0.0;
varying float v_lat;
// What a layer leaves out where nobody would see it (the cost of a wide beam, 2026-12-01: three see-through layers lie over the same pixels). Only a beam drawn by its hit sets these (beam_look.gd); the defaults
// leave every other beam as it was.
uniform float skip_in = 0.0;      // inside this radius (a share of the layer's own) another layer covers it or washes it out: no noise and no pattern, only the two-tint ripple
uniform float use_fil = 1.0;      // 0: no filaments
uniform float use_enoise = 1.0;   // 0: no turbulence on the soft edge
uniform float use_cells = 1.0;    // 0: the pattern keeps its edge shape and loses the cells inside
uniform float streak = 0.0;       // 1: a calm beam (Reduce flashing): long streaks along it in place of the cells, and on the core a heart line; both change the hue far more than the brightness
uniform vec4 tint_s : source_color = vec4(0.5, 0.8, 1.0, 1.0);      // the streaks' tint, and the heart line's
uniform float gone = 0.0;         // 1: the layer fills no pixel (the sheath at low quality)
uniform float hollow = 0.0;       // 1 (Light): the layer fills nothing inside skip_in where the body covers it (a wide beam's glow, drawn only past the body: filling under it cost more than it showed)
uniform float under_r = 1.0;      // a hollow layer: the body's radius as a share of this layer's
uniform float under_round = 0.0;  // ... and the radius the body's two ends are rounded by (the body's round_u)
uniform float plain_facets = 0.0; // 1 (Light): the crystal with its cells left out takes its two tints' mix
// A beam and its carry-on (beam_carry.gd) are two prisms drawn as one beam: the ends where they meet are square, and the carry-on's pattern starts where the beam's stops.
uniform float flat_head = 0.0;    // the head end is not rounded
uniform float flat_tail = 0.0;    // the tail end is not rounded
uniform float phase_off = 0.0;    // the pattern's place along the beam at this prism's tail
// A place along the beam comes from the mesh (0 the tail, 1 the head), never from UV.y: CylinderMesh gives its side only the first half of UV.y (the caps take the other), so UV.y ran a beam's length from its middle
// to its head. Nothing is drawn on the two caps.
varying float v_along;
varying float v_cap;

float wbump(float s, vec4 w) {
	float u = (s - w.x) / max(w.y, 1.0);
	return exp(-2.0 * u * u);
}

uniform float pat = 0.0;            // the fighter's own beam pattern: 0 plain, 1 boil (rounded scallops along the edge, bubble rings inside), 2 facets (zigzag edge, crystal seams inside)
uniform float pat_k = 0.0;          // the pattern's brightness inside the beam, a share of the alpha (kept at 3% or under: Legal fx03's step under a tenth)
uniform float pat_a = 0.0;          // how deep the edge scallops or zigzags cut in, a share of the radius (shape, never a flicker)
uniform float pat_scale = 90.0;     // units between two scallops or cells
// The press (docs/vfx/clash-look.md, Orb 2026-11-01: the two beams "colliding and pressed against each other at the centre point ... flare out or erupt in eddies"). A clash beam's head, where it meets the other, flares and bells out into a
// flat sheet, and eddies shed off its rim and roll back along it. press = (the flare: the head's extra radius as a share, the eddies' depth as a share of the radius, their speed back along the beam in units a second, the sheet: how
// flat and wide the front lies, 0 to 1), press2 = (a seed, the eddies' wavelength in units, how far back from the head the press reaches in units, the eddies' hue share). Geometry and hue only: no brightness moves but `lum_amp`'s,
// and a point of the beam sees an eddy go by at press.z / press2.y Hz, held under 0.9 (data bound).
uniform vec4 press = vec4(0.0, 0.0, 110.0, 0.0);
uniform vec4 press2 = vec4(0.0, 170.0, 300.0, 0.5);

#include "res://render/shaders/own_hash.gdshaderinc"      // the project's one hash (it replaced a copied one: Legal RL-292)

float h21(vec2 p) {
	return own_hash2(p);
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

// A 2D cellular distance: x the nearest feature point, y the second nearest, z a hash of the nearest cell. A cell is hashed only if its nearest side is closer than what could still change the answer, so most of
// the nine never are; the picture is the same. `ring` (the boil) reads only x, and only below 0.4, so its search starts there.
vec3 worley2(vec2 p, bool ring) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = ring ? 0.1601 : 8.0;
	float d2 = 8.0;
	float id = 0.0;
	for (int k = 0; k < 9; k++) {
		int c = k == 0 ? 4 : (k <= 4 ? k - 1 : k);      // the middle cell first, then the rest
		vec2 g = vec2(float(c % 3 - 1), float(c / 3 - 1));
		vec2 near = max(max(g - f, f - g - 1.0), vec2(0.0));
		float reach = ring ? d1 : d2;
		if (dot(near, near) >= reach) {
			continue;
		}
		vec2 o = vec2(h21(i + g + seed), h21(i + g + seed + 17.0));
		vec2 r = g + o - f;
		float d = dot(r, r);
		if (d < d1) {
			d2 = d1;
			d1 = d;
			if (!ring) {
				id = h21(i + g + seed * 1.3);
			}
		} else if (d < d2) {
			d2 = d;
		}
	}
	return vec3(sqrt(d1), sqrt(d2), id);
}

void vertex() {
	vec3 v = VERTEX;
	v_lat = VERTEX.x * 2.0;
	v_cap = step(0.9, abs(NORMAL.y));
	vec3 lift = vec3(0.0);      // the buckling, for a bent prism: added after it is laid along the chain
	float s0 = (head_at_zero > 0.5 ? 0.5 + VERTEX.y : 0.5 - VERTEX.y) * len;
	float wsum = wv0.z * wbump(s0, wv0) + wv1.z * wbump(s0, wv1) + wv2.z * wbump(s0, wv2);
	float bu = clamp(s0 / max(len, 1.0), 0.0, 1.0);
	if (buck.x > 0.0) {
		float gb = (bu - 0.62) / 0.3;
		wsum += buck.w * buck.x * exp(-gb * gb);
	}
	if (press.x + press.y + press.w > 0.0) {
		// the prism has 24 rings along it, far too few where the beams meet: bunch them toward the head (the cylinder's top, y = +0.5) so the flare and the eddies are drawn with more than a handful of them
		float t0 = v.y + 0.5;
		float t2 = 1.0 - pow(1.0 - clamp(t0, 0.0, 1.0), 2.2);
		v.y = t2 - 0.5;
		float hd = max((1.0 - t2) * len, 0.0);                              // the distance back from the head, where the beams meet (by where this ring now sits)
		float tp = 1.0 - smoothstep(0.0, max(press2.z, 1.0), hd);           // 1 at the head, 0 at the press's reach
		float ew = max(press2.y, 20.0);
		float arg = (hd - press.z * time) / ew;                              // an eddy sits at a fixed arg, so it rolls away from the head at press.z units a second
		float lob = (vn(vec2(arg, press2.x)) - 0.5) + 0.5 * (vn(vec2(arg * 1.9 + 3.1, press2.x + 5.0)) - 0.5);
		wsum += press.x * pow(tp, 2.2) + press.w * smoothstep(0.86, 1.0, bu) * 0.9 + press.y * tp * lob * 2.0;
	}
	v_along = head_at_zero > 0.5 ? 0.5 + v.y : 0.5 - v.y;      // after the rings have been bunched toward a pressed head
	v.xz *= max(0.2, 1.0 + wsum);
	if (buck.x > 0.0) {
		float env = sin(3.14159265 * bu);
		float bow = buck.y * (0.72 + 0.28 * sin(6.2831853 * buck2.x * time + 1.3));
		float lam = max(buck2.z, 1.0);
		float q = buck.z * 0.625 * (sin(6.2831853 * (s0 / lam - buck2.y * time)) + 0.6 * sin(6.2831853 * (s0 / (0.57 * lam) + 0.7 * buck2.y * time) + 2.1));
		vec3 up_m = inverse(mat3(MODEL_MATRIX)) * vec3(0.0, 1.0, 0.0);
		if (bent > 0.5) {
			lift = vec3(0.0, buck2.w * buck.x * env * (bow + q), 0.0);
		} else {
			v += up_m * (buck2.w * buck.x * env * (bow + q));
		}
	}
	if (wob > 0.0) {
		float sw = (vn(vec2((s0 + phase_off) * 0.011 - time * flow * 0.012, seed + 3.0)) - 0.5) * 2.0;
		v.xz *= 1.0 + wob * sw;
	}
	if (bent > 0.5) {
		// where this ring sits along the chain (the straight prism reaches a quarter of its width past each end), and the chain's point and heading there
		float ext = bent_ext < 0.0 ? bent_w * 0.5 : bent_ext;
		float sb = (v.y + 0.5) * (bent_len + ext) - ext * 0.5;
		float fb = sb / max(bent_len, 0.001) * 25.0;
		int i = int(clamp(floor(fb), 0.0, 24.0));
		float u = fb - float(i);                        // under 0 or over 1 past an end: carried straight on
		vec3 at = pts[i] + (pts[i + 1] - pts[i]) * u;
		vec2 ta = pts[i + 1].xy - pts[max(i - 1, 0)].xy;
		vec2 tb = pts[min(i + 2, 25)].xy - pts[i].xy;
		vec2 head = mix(ta, tb, clamp(u, 0.0, 1.0));    // the heading, eased from point to point so the outline has no kinks
		head = dot(head, head) > 1e-8 ? normalize(head) : vec2(1.0, 0.0);
		vec2 side = vec2(head.y, -head.x);             // as the straight prism's x
		NORMAL = normalize(vec3(side * NORMAL.x + head * NORMAL.y, NORMAL.z));
		v = at + vec3(side * v.x * bent_w, v.z * (bent_d < 0.0 ? bent_w : bent_d)) + lift;
		VERTEX = v;                                     // the view's direction to this point (the fragment's edge) is from where it is drawn, not from the unit prism
	}
	if (ortho > 0.5) {
		POSITION = ortho_clip(MODEL_MATRIX, VIEW_MATRIX, PROJECTION_MATRIX, v);
	} else if (globe_r > 0.0) {
		POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * bent_world(MODEL_MATRIX, v));      // on the planet, as the fighters and the ground are: each ring follows the curve
	} else {
		POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(v, 1.0));
	}
	if (gone > 0.5) {
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);      // outside the view
	}
}

void fragment() {
	float facing = abs(dot(normalize(NORMAL), ortho > 0.5 ? vec3(0.0, 0.0, 1.0) : normalize(VIEW)));
	float lat_x = min(abs(v_lat), 1.0);
#ifdef SHEATH
	// compiled into the glow's shader alone: the body and the core would carry this code and its discard for nothing. Both Full and Light run this one program; `hollow` is a uniform
	if (hollow > 0.5 && by_lat > 0.5 && lat_x < skip_in) {
		// only where the body is really there: its ends are rounded by a smaller radius than this layer's, so past them the glow stays (Rendering, 2026-12-02)
		float lb = min(lat_x / max(under_r, 0.001), 1.0);
		float in_end = min(under_round, len * 0.2) * (1.0 - sqrt(max(1.0 - lb * lb, 0.0))) + 6.0;      // + 6: the body's end is soft over that much
		float at = v_along * len;
		bool past_tail = at > in_end || flat_tail > 0.5;
		bool past_head = len - at > in_end || press.w * 1.6 >= 1.0 || flat_head > 0.5;      // a pressed head is cut flat: the body goes to the end
		if (past_tail && past_head) {
			discard;      // not worked out and not blended
		}
	}
#endif
	if (by_lat > 0.5) {
		facing = sqrt(1.0 - lat_x * lat_x);
	}
	float from_tail = v_along * len;
	float lat = (UV.x < 0.5 ? UV.x : 1.0 - UV.x) * 2.0;           // across the prism, mirrored so there is no seam
	float tex_at = from_tail + phase_off;      // the place along the whole beam, for what travels in it
	float travel = tex_at - time * flow;
	float rip = sin((tex_at - time * hz * wavelength) * 6.2831853 / max(wavelength, 1.0) + seed);
	bool covered = by_lat > 0.5 && lat_x < skip_in;      // under another layer: the plain two-tint ripple, no noise
	float n1 = 0.5;
	float f1 = 0.5;      // long thin streaks along the beam
	if (!covered) {
		n1 = vn(vec2(travel * 0.012, lat * 1.7 + seed));
		if (use_fil > 0.5) {
			f1 = vn(vec2(travel * 0.0035 + 11.0, lat * 6.0 + seed * 2.3));
		}
	}
	float m = clamp(0.5 + 0.38 * rip + 0.5 * (n1 - 0.5) + fil * (f1 - 0.5), 0.0, 1.0);
	vec3 col = mix(tint_a.rgb, tint_b.rgb, m);
	// the edge: shape turbulence, strongest where the edge is
	float nn = 0.5;      // 0.5 turns nothing: mix(1.0, 1.0, ...)
	if (!covered && use_enoise > 0.5 && turb > 0.0) {
		nn = vn(vec2(travel * 0.02 + 7.0, lat * 2.3 + seed * 1.7));
	}
	float edge = pow(facing, soft) * mix(1.0, 0.35 + 1.3 * nn, turb * (1.0 - facing));
	float shim = 1.0 + lum_amp * (0.6 * rip + (n1 - 0.5) + 0.8 * (f1 - 0.5));
	float cap_e = min(cap, len * 0.14);     // the rounded ends never take more than a seventh of the beam each: a short beam (a point-blank one) stays solid in the middle, not a soft smear
	// the fighter's own pattern: a silhouette cut into the edge (the boil's rounded scallops, the facets' straight zigzag) and a quiet texture inside (bubble rings, crystal seams); both travel slowly
	// toward the head at a quarter of the flow, a point seeing about one a second or slower. The axis stays a straight line; nothing goes round it.
	float pat_edge = 1.0;
	float pat_tex = 1.0;
	float pat_ring = 0.0;
	float pat_cell = -1.0;
	if (pat > 0.5 && !covered) {
		float rad = sqrt(max(1.0 - facing * facing, 0.0));
		float ph = fract((tex_at - time * flow * 0.25) / max(pat_scale, 1.0) + seed * 0.17);
		float shape = pat < 1.5 ? sqrt(max(1.0 - pow(2.0 * ph - 1.0, 2.0), 0.0)) : 1.0 - abs(2.0 * ph - 1.0);
		float wmax = 1.0 - pat_a * (1.0 - shape);
		pat_edge = 1.0 - smoothstep(wmax - (pat < 1.5 ? 0.10 : 0.03), wmax, rad);
		if (use_cells > 0.5) {
			vec3 wc = worley2(vec2((tex_at - time * flow * 0.25) / max(pat_scale, 1.0) * 1.3, rad * 1.6 + seed), pat < 1.5);
			float feat = pat < 1.5 ? (1.0 - smoothstep(0.0, 0.1, abs(wc.x - 0.3))) - 0.25 : -(1.0 - smoothstep(0.015, 0.075, wc.y - wc.x)) * 1.3 + 0.15;
			pat_tex = 1.0 + pat_k * feat;
			pat_ring = pat < 1.5 ? (1.0 - smoothstep(0.0, 0.1, abs(wc.x - 0.3))) : 0.0;
			pat_cell = pat < 1.5 ? -1.0 : wc.z;
		}
	}
	// a pressed head is cut flat where it meets the other beam, not rounded off (press.w)
	float head_cap = mix(smoothstep(0.0, cap_e, len - from_tail), 1.0, clamp(press.w * 1.6 + flat_head, 0.0, 1.0));
	float ends = max(smoothstep(0.0, cap_e, from_tail), flat_tail) * head_cap;
	float swell = 1.0 + heel * exp(-from_tail / 70.0);
	float wl = 1.0 + wv0.w * wbump(from_tail, wv0) + wv1.w * wbump(from_tail, wv1);
	// the pattern is told apart by HUE, not brightness: the two tints have the same luminance, so a ring of the boil takes the second tint and a facet of the crystal takes its own flat mix of the two,
	// a mosaic of two close hues with no step in luminance at all (Legal fx03); the only brightness the pattern moves is `pat_k`, 6% at most
	if (pat > 1.5 && plain_facets > 0.5 && (covered || use_cells < 0.5)) {
		col = mix(tint_a.rgb, tint_b.rgb, 0.5);      // Light: the crystal with no cells: what its mosaic averages to (the ripple alone stood out as even stripes)
	}
	if (pat > 0.5 && !covered && use_cells > 0.5) {
		col = pat < 1.5 ? mix(col, tint_b.rgb, clamp(pat_ring * 0.9, 0.0, 1.0)) : mix(tint_a.rgb, tint_b.rgb, clamp(pat_cell * 0.9 + 0.05, 0.0, 1.0));
	}
	if (streak > 0.5 && !covered) {
		// long streaks that run from the muzzle to the tip: the place along the beam is folded so they are short and slow at the hand and longer and faster further out, while a fixed point still
		// sees them at one rate (about one and a half a second: Legal fx03)
		float q = 400.0 * log(1.0 + tex_at / 400.0) - time * 230.0;
		float across = v_lat * 5.0 + seed;
		float st = smoothstep(0.52, 0.68, vn(vec2(q * 0.0065, across)));
		col = mix(col, tint_s.rgb, st * 0.85);
		if (streak > 1.5) {
			col = mix(col, tint_s.rgb, 1.0 - smoothstep(0.10, 0.24, lat_x));      // the heart line
		}
	}
	if (press.y > 0.0) {
		// the eddies take the second tint where they swell (hue, at the tints' same luminance), strongest near the head
		float hd2 = max(len - from_tail, 0.0);
		float tp2 = 1.0 - smoothstep(0.0, max(press2.z, 1.0), hd2);
		float arg2 = (hd2 - press.z * time) / max(press2.y, 20.0);
		float lob2 = vn(vec2(arg2, press2.x)) + 0.5 * vn(vec2(arg2 * 1.9 + 3.1, press2.x + 5.0));
		col = mix(col, tint_b.rgb, clamp(press2.w * tp2 * smoothstep(0.55, 1.05, lob2), 0.0, 1.0));
	}
	if (press.w > 0.0) {
		// the pressed face: a thin bright line along the head where the two beams meet (the lane colour lightened, held under 0.92: never white)
		float line = smoothstep(0.955, 1.0, 1.0 - max(len - from_tail, 0.0) / max(len, 1.0)) * press.w;
		col = mix(col, min(col * 1.3 + 0.07, vec3(0.92)), clamp(line, 0.0, 1.0));
	}
	if (rim > 0.0) {
		// the crisp edge: a solid band ending on the silhouette, which is where the hit ends; inside it the body is thinner in alpha, so the core reads
		float aa = max(fwidth(v_lat), 1.0e-4);
		float band = smoothstep(1.0 - rim - aa, 1.0 - rim, lat_x);
		edge = mix(edge * fill, 1.0, band);
		pat_edge = mix(pat_edge, 1.0, band);
		col = mix(col, min(col * 1.2 + 0.05, vec3(0.92)), band * 0.6);
	}
	if (round_u > 0.0) {
		// rounded ends (a head pressed flat in a struggle keeps its flat face)
		float rr = min(round_u, len * 0.2);
		float in_by = rr * (1.0 - sqrt(max(1.0 - lat_x * lat_x, 0.0)));
		float head_in = mix(smoothstep(-6.0, 6.0, len - from_tail - in_by), 1.0, clamp(press.w * 1.6 + flat_head, 0.0, 1.0));
		ends = max(smoothstep(-6.0, 6.0, from_tail - in_by), flat_tail) * head_in;
	}
	if (v_cap > 0.5) {
		ends = 0.0;       // no disc at either end
	}
	ALBEDO = col;
	ALPHA = clamp(tint_a.a * strength * edge * shim * ends * swell * wl * pat_edge * pat_tex, 0.0, 1.0);
}
