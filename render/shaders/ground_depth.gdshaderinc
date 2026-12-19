// Ground B, G2a (docs/rendering/ground-b-plan.md): depth on healthy ground, Art's cues 1 and 2 (docs/art/ground-depth.md), from
// data/render/ground-depth.json (RenderGroundDepth). Off unless gd_on (RenderLook.GROUND_DEPTH, page word gdepth).
// 1. A pattern of one fixed real size per kind of land, keyed to the planet by the place chart (gm_place): cells shrink and squash with
//    distance and their edges converge, which is what tells the eye the ground's angle. An octave up (twice the size) for each doubling of
//    the ground distance past gd_k.x, so a cell stays about 34 to 67 pixels across and never turns to dust.
// 2. The ground's facing against one planet-fixed light, in three flat steps (the fragment's tone, terrain.gdshaderinc).
#ifndef GROUND_DEPTH
#define GROUND_DEPTH

uniform sampler2D gd_tex : filter_nearest, repeat_disable;   // RenderGroundDepth.texture(): a row per palette column
uniform int gd_on = 0;
uniform vec4 gd_k = vec4(600.0, 0.26, 7.0, 0.9);   // the octave's start (units), the corners' jitter (of a cell), seams from this many px, the seam's shade
uniform vec3 gd_light = vec3(-0.5, 0.8, 0.3);       // the planet-fixed light, unit length, in the land's frame (x along the line, z toward the viewer)
uniform vec2 gd_slope = vec2(0.93, 0.68);           // facing above .x: lit; below .y: shade
uniform vec3 gd_mix = vec3(1.0, 1.0, 1.0e9);         // a patch's share toward its colour; on a lit or shaded slope step; the most two touching cells differ (L*)
uniform float gd_row = 0.0;                         // a whole row's sideways shift, up to this share of a cell, by a hash of the row
uniform int gd_dbg = 0;                             // a developer's look (page word gdepthdbg): each corner's jitter as grey
uniform int gb_on = 0;                              // G2b (RenderGroundDepth.on_b): Art's cues 3 and 5
uniform vec4 gb_at = vec4(1.0e9);                    // the haze's steps: ground distances from the point under the camera, units
uniform vec4 gb_mix = vec4(0.0);                     // ... the share toward the sky's horizon past each
uniform float gb_mix0 = 0.0;                         // ... and under the first
uniform vec4 gb_strata = vec4(20.0, 40.0, 6.0, 0.9); // strata: a step every .x units of height above .y, at least .z px tall, alternate bands at .w
uniform vec2 gb_tw = vec2(0.6, 0.7);                 // the haze's target: the horizon band at .x of its value and .y of its saturation (Art: the old haze's)
uniform vec2 gd_oct = vec2(0.0, 34.0);             // .x 1: the octave by the cell's size on screen, at least .y px across; 0: by the ground distance (gd_k.x)

// A cell's patch, 0 (the base) to 3, and its hash: by its own hash against the patches' shares, or by its row in turn.
int gd_patch_of(int ci, int j, int face, uint salt, int pid, bool by_row, out float u) {
	u = gm_u01(gm_hash(ivec3(ci, j, face), salt + 81u));
	if (by_row) {
		return j - 3 * int(floor(float(j) / 3.0));
	}
	for (int p = 1; p <= 3; p++) {
		if (u < texelFetch(gd_tex, ivec2(p, pid), 0).w) {
			return p;
		}
	}
	return 0;
}

// A patch's L* over the base (texel 5), 0 for the base.
float gd_dl(int p, int pid) {
	vec4 t5 = texelFetch(gd_tex, ivec2(5, pid), 0);
	return p == 1 ? t5.x : (p == 2 ? t5.y : (p == 3 ? t5.z : 0.0));
}

// Whether a cell with patch L* dl and hash u yields to its neighbour (nx, ny): the neighbour has a patch more than gd_mix.z away and a lower hash.
bool gd_yields(int nx, int ny, int face, uint salt, int pid, float dl, float u) {
	float un;
	int pn = gd_patch_of(nx, ny, face, salt, pid, false, un);
	return pn > 0 && abs(dl - gd_dl(pn, pid)) > gd_mix.z && un < u;
}

// A shared corner's move along its row, -1 to 1: one hash for the corner, so both cells beside it agree.
float gd_jit(int k, int j, int face, uint salt) {
	return gm_u01(gm_hash(ivec3(k, j, face), salt)) * 2.0 - 1.0;
}

// The edge between cell k-1 and cell k of row j, at ty (0 to 1) across the row, in cells: its foot and its head each moved along the row by
// their own corner's hash (a row's corners are its own: the row beside it is shifted).
float gd_edge(int k, int j, float ty, int face, uint salt) {
	return float(k) + gd_k.y * mix(gd_jit(k, 2 * j, face, salt), gd_jit(k, 2 * j + 1, face, salt), ty);
}

// Row j's sideways shift, in cells: 0 to gd_row, by a hash of the row.
float gd_shift(int j, int face, uint salt) {
	return gd_row * gm_u01(gm_hash(ivec3(-7, j, face), salt + 29u));
}

// The healthy ground's pattern (cue 1): c's tone in the cell this place falls in, and its seams. pid: the palette column; place: gm_place's;
// fw: fwidth of place.xy, taken before any branch; zd: the ground distance from under the camera, in units; top: the ground's lit tone
// here (a patch on a lit face is never drawn brighter than it or than the patch's own colour: a lit patch on a lit rock face would clip).
vec3 gd_pattern(vec3 c, int pid, vec3 place, vec2 fw, float zd, vec3 top, bool on_step) {
	vec4 t0 = texelFetch(gd_tex, ivec2(0, pid), 0);
	if (t0.z < 0.5) {
		return c;
	}
	float oct = gd_oct.x > 0.5 ? max(0.0, ceil(log2(gd_oct.y * min(fw.x, fw.y) / t0.x))) : max(0.0, floor(log2(max(zd, 1.0) / gd_k.x)));
	float s = t0.x * exp2(oct);
	float sx = s * t0.y;
	vec2 q = vec2(place.x / sx, place.y / s);
	float jr = floor(q.y);
	float ty = q.y - jr;
	int j = int(jr);
	int face = int(place.z + 0.5);
	uint salt = uint(pid) * 131u + uint(oct) * 7u + 1u;
	float x0 = q.x;
	q.x += gd_shift(j, face, salt);   // the row's own sideways shift: joints don't line up row to row
	int k0 = int(floor(q.x));
	float eL = gd_edge(k0, j, ty, face, salt);
	float eR = gd_edge(k0 + 1, j, ty, face, salt);
	int ci = k0;
	if (q.x < eL) {
		ci = k0 - 1;
		eR = eL;
		eL = gd_edge(k0 - 1, j, ty, face, salt);
	} else if (q.x >= eR) {
		ci = k0 + 1;
		eL = eR;
		eR = gd_edge(k0 + 2, j, ty, face, salt);
	}
	if (gd_dbg == 1) {
		return vec3(gd_jit(k0, 2 * j, face, salt) * 0.5 + 0.5);   // the developer's look: the corner's jitter
	}
	if (gd_dbg == 2) {
		return vec3(gm_u01(gm_hash(ivec3(ci, j, face), 999u)));   // ... 2: each cell, its corners moved, in its own grey
	}
	bool by_row = t0.w > 0.5;
	float u;
	int p = gd_patch_of(ci, j, face, salt, pid, by_row, u);
	if (p > 0 && !by_row) {
		// No two cells that share an edge differ by more than gd_mix.z in L*: where two would, the one with the higher hash keeps the base.
		float dl = gd_dl(p, pid);
		// the cells above and below: the ones over this place in their own shifted rows (their jitter left out)
		int ka = int(floor(x0 + gd_shift(j + 1, face, salt)));
		int kb = int(floor(x0 + gd_shift(j - 1, face, salt)));
		if (gd_yields(ci - 1, j, face, salt, pid, dl, u) || gd_yields(ci + 1, j, face, salt, pid, dl, u) || gd_yields(kb, j - 1, face, salt, pid, dl, u) || gd_yields(ka, j + 1, face, salt, pid, dl, u)) {
			p = 0;
		}
	}
	vec3 mul = vec3(1.0);
	if (p > 0) {
		float k = (on_step ? gd_mix.y : gd_mix.x) * texelFetch(gd_tex, ivec2(5, pid), 0).w;   // the share toward the patch (by row, scaled to keep neighbours within gd_mix.z)
		mul = mix(vec3(1.0), texelFetch(gd_tex, ivec2(p, pid), 0).rgb, k);
	}
	c = min(c * mul, max(c, max(top, texelFetch(gd_tex, ivec2(4, pid), 0).rgb * mul)));
	// The seams: the cell's edges as a line about one pixel wide, its edge over one pixel by coverage (Art, crack-tones.md section 2), only
	// where the cell is gd_k.z pixels or wider.
	if (min(sx / fw.x, s / fw.y) >= gd_k.z) {
		float dx = min(q.x - eL, eR - q.x) * sx / fw.x;
		float dy = min(ty, 1.0 - ty) * s / fw.y;
		c *= mix(1.0, gd_k.w, clamp(1.0 - min(dx, dy), 0.0, 1.0));
	}
	return c;
}
#endif


// G2b, Art's cue 3: the share of the haze's colour the ground takes, in five hard steps by its ground distance behind the fighters' plane (back:
// units into the screen from it; Art's G2b ruling, none in front, so the fighters and the ground they stand on are never hazed).
float gb_haze(float back) {
	float d = max(back, 0.0);
	return d < gb_at.x ? gb_mix0 : (d < gb_at.y ? gb_mix.x : (d < gb_at.z ? gb_mix.y : (d < gb_at.w ? gb_mix.z : gb_mix.w)));
}

// ... and its colour: the horizon band at gb_tw.x of its value and gb_tw.y of its saturation (the old haze's target), never darker than the near
// ground's own base tone (base, in the same light), so the haze only ever lifts the far ground.
vec3 gb_toward(vec3 band, vec3 base) {
	vec3 t = mix(vec3(dot(band, vec3(0.2126, 0.7152, 0.0722))), band, gb_tw.y) * gb_tw.x;
	float lt = dot(t, vec3(0.2126, 0.7152, 0.0722));
	float lb = dot(base, vec3(0.2126, 0.7152, 0.0722));
	return lt < lb ? t * (lb / max(lt, 1.0e-4)) : t;
}

// Whether a palette column takes G2b's strata (the seventh texel of its row).
bool gb_strata_of(int pid) {
	return texelFetch(gd_tex, ivec2(6, pid), 0).x > 0.5;
}

// G2b, Art's cue 5: strata on a family's ground: a tone step every gb_strata.x units of height above gb_strata.y, the step doubled until a band is
// at least gb_strata.z px tall on screen (fwh: the height's change across one pixel), so each coarser band's edges are the finer one's; hard edges.
vec3 gb_strata_on(vec3 c, int pid, float h, float fwh) {
	if (!gb_strata_of(pid) || h < gb_strata.y) {
		return c;
	}
	float k = max(0.0, ceil(log2(max(gb_strata.z * fwh / gb_strata.x, 1.0e-6))));
	float n = floor((h - gb_strata.y) / (gb_strata.x * exp2(k)));
	return mod(n, 2.0) > 0.5 ? c * gb_strata.w : c;
}
