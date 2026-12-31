// What the tile ground's two vertex stages share (terrain_tile.gdshader, water_tile.gdshader): the frame, the field's arrays, and a tile
// vertex's node. The heights are the field's nodes, read as the mesh's own two triangles.
uniform sampler2DArray hts : filter_nearest, repeat_disable;
uniform sampler2DArray ids : filter_nearest, repeat_disable;
uniform sampler2DArray kept_h : filter_nearest, repeat_disable;   // the planet's own points, a layer a block (RenderTileStore): the ground's height,
uniform sampler2DArray kept_c : filter_nearest, repeat_disable;   // ... and the four bytes ids has
uniform float tile_kept = 0.0;    // 1: the second and third size of tile read them there (data/render/still-ground.json kept)
uniform vec3 pv = vec3(1.0, 0.0, 0.0);
uniform vec3 hd = vec3(0.0, 1.0, 0.0);
uniform vec3 sd = vec3(0.0, 0.0, 1.0);
uniform vec3 pv0 = vec3(1.0, 0.0, 0.0);
uniform vec3 hd0 = vec3(0.0, 1.0, 0.0);
uniform vec3 sd0 = vec3(0.0, 0.0, 1.0);
uniform vec3 pvp = vec3(1.0, 0.0, 0.0);   // the plan's frame at the camera: the land's light stays with the land through a swing
uniform vec3 hdp = vec3(0.0, 1.0, 0.0);
uniform vec3 sdp = vec3(0.0, 0.0, 1.0);
uniform float strip_x = 0.0;
uniform sampler2D plane_tex : filter_nearest, repeat_disable;
uniform float plane_span = 3000.0;
uniform float plane_o = 0.0;      // F2 (RenderTileGround.planet_line): the first point's place along the line from the camera, and the spacing; 0: about the camera over plane_span
uniform float plane_d = 0.0;
uniform float plane_k = 0.0;      // F2: log2 of today's spacing over this one: the window row a point reads is picked by distance, as before
uniform sampler2D plane_old_tex : filter_nearest, repeat_disable;   // swing-line's ease (RenderTileGround._ease): the line before its points changed,
uniform float plane_mix = 1.0;    // ... the new line's share of the height (1: the new line alone),
uniform float plane_old_o = 0.0;  // ... and the old line's first point from the camera, its spacing and its row offset, as plane_o, plane_d and plane_k
uniform float plane_old_d = 1.0;
uniform float plane_old_k = 0.0;
uniform float tile_l0 = 3.0;      // level 0's tiles to a face edge (RenderTileField.LEVEL0: by the planet's size, 3 at medium)
uniform int cb_n = 0;              // the bowls near the camera, from World's store (RenderTileGround._bowls)
uniform vec4 cb_a[48];             // its planet direction, its radius
uniform vec4 cb_b[48];             // its depth, its rim, when it was made
uniform vec2 cb_rim = vec2(0.2, 0.5);   // WorldCrater.RIM_IN, RIM_OUT
uniform float cb_now = 0.0;
uniform float cb_open = 0.25;      // the seconds a new bowl takes to open
uniform int fl_n = 0;              // the new craters whose level floor the tiles don't have yet (RenderTileField.floors), drawn here till they all do: a tile that had it beside one that hadn't was a hole
uniform vec4 fl_a[12];             // its planet direction, the planet's own radius over its radius (not globe_r: the tiles' floors lie by the match's planet, whatever the view's width)
uniform vec4 fl_b[12];             // the ground's height at its middle, how far it has opened (0 to 1: with its bowl), its radius, 1 where it's held to the hill's slope (RenderTileField.floor_most)
uniform vec4 fl_e1[12];            // ... held: two directions across its middle,
uniform vec4 fl_e2[12];
uniform vec4 fl_h0[12];            // ... and the hill's slope round it on eight bearings from the first, an eighth of a turn apart
uniform vec4 fl_h1[12];
uniform vec2 fl_slope = vec2(1.25, 0.35);   // WorldCraters.globeRepose, globeFlattenSpare
uniform float fl_ease = 1.0;       // 1 / (WorldCraters.globeFlattenFade() - 1)
uniform vec4 fl_rc[12];            // its depth, its rim, the first of the older bowls its rim reaches into (fl_ro), how many
uniform vec4 fl_ro[24];            // such a bowl: its planet direction, the planet's radius over its radius
uniform vec3 fl_rw = vec3(0.5, 1.0, 0.0);   // WorldCrater.RIM_IN, RIM_OUT; 1: the rim falls away inwards (craters.json globe.rimEase)
uniform float fl_pts = 0.0;        // 1: worked out at the ground's own points and straight between them, as the tiles will have it (RenderTileField.floor_at_points)
uniform float fl_cut = 0.0;        // 1: a floor only cuts (WorldCraters.globeCutOnly)
uniform float crater_look = 0.0;   // Art's crater (RenderTileGround.crater_look): the rest of its numbers are RenderLook.CRATER_*
uniform vec4 crater_rings = vec4(6.0, 40.0, 120.0, 0.12);   // depth of the lip, the outer wall's end, the inner wall's end; below .w of slope it's floor
uniform vec4 crater_steps = vec4(0.74, 0.88, 0.08, 1.6);   // the inner ring's step, the floor's, a floor stripe's half-step, its width in nodes
uniform sampler2D scar_tex : filter_nearest, repeat_enable;   // per column: how much of a scar's width is left, 0 at its ends (RenderTileGround._scar_slice)
uniform vec4 scar_look = vec4(0.27, 0.1, 1.0, 0.33);   // RenderLook.SCAR_LOOK: the width as a share of the burn alone, the outline's variation, its rate along the line, the fringe past the core
uniform float scar_fringe = 0.72;   // RenderLook.SCAR_FRINGE: the ground under the singe, by multiply
uniform float fore_soft = 0.0;         // the hold comes in over so many units in front of the fighters' line (RenderTileGround.soft_line); 0: all at once at the line
uniform float fore_relief = 1.0;       // the near ground keeps its relief (RenderLook.FORE_RELIEF): the cap's rows blended, held ground lit by how far, the tone ramped
uniform float fore_tone_k = 0.55;      // RenderLook.FORE_TONE_K: the share of the one tone in front of the plane
uniform float fore_tone_ramp = 240.0;  // RenderLook.FORE_TONE_RAMP: the depth over which it comes in
uniform float near_floor = 1.0;        // the near ground's darkest step lifted (RenderLook.NEAR_FLOOR)
uniform float near_floor_k = 0.7;      // RenderLook.NEAR_FLOOR_K: the floor, as a share of the pixel's own mid tone's value
uniform float near_floor_band = 400.0; // RenderLook.NEAR_FLOOR_BAND: how far behind the fighter plane it reaches, ramped
uniform float street_dry = 1.0;   // RenderLook.TILE_STREET_DRY: no street paint on ground under the sea
uniform float fore_flat_span = 60.0;   // RenderLook.FORE_FLAT_SPAN: held this far under its own height, the ground is lit flat
uniform float fore_tone = 1.0;   // one tone in front of the plane (RenderTileGround.fore_tone)

vec2 tile_chart(vec3 d, vec3 h, vec3 s, vec3 p) {
	float x = dot(d, h);
	float z = dot(d, s);
	float q = sqrt(x * x + z * z);
	float k = q > 1.0e-5 ? atan(q, dot(d, p)) / q : 1.0;
	return vec2(x, z) * k * globe_r;
}

// KEPT POINTS (RenderTileStore; docs/rendering/kept-points.md). A layer's number from 32768 on names a block of them and the tile's place in it: bit 14 its points lie two steps apart, not one; bits 12 and 13,
// 10 and 11 which quarter of the block's side it begins at, along b and along a; the rest the block. The number is worked out here, from the tile's place: what a tile carries is cut to half precision.
int tile_kept_layer(vec3 n, vec2 cell, float across) {
	float q = floor(across / tile_l0 + 0.5);
	if (tile_kept < 0.5 || q < 1.5 || q > 4.5) {
		return -1;
	}
	int l0 = int(tile_l0 + 0.5);
	int m = int(q);
	int by = q < 2.5 ? 2 : 1;
	ivec2 c = ivec2(cell + vec2(0.5));
	ivec2 b = c / m;
	ivec2 o = (c - b * m) * by;
	int f = n.x > 0.5 ? 0 : (n.x < -0.5 ? 1 : (n.y > 0.5 ? 2 : (n.y < -0.5 ? 3 : (n.z > 0.5 ? 4 : 5))));
	return 32768 + ((by - 1) << 14) + (o.y << 12) + (o.x << 10) + (f * l0 + b.y) * l0 + b.x;
}

ivec3 tile_place(ivec2 a, int layer) {
	return ivec3(ivec2((layer >> 10) & 3, (layer >> 12) & 3) * 25 + ivec2(2) + (a - ivec2(1)) * (1 + ((layer >> 14) & 1)), layer & 1023);
}

float tile_h(ivec2 p, int layer) {
	ivec2 a = clamp(p, ivec2(0), ivec2(27));
	return layer < 32768 ? texelFetch(hts, ivec3(a, layer), 0).r : texelFetch(kept_h, tile_place(a, layer), 0).r;
}

// The four bytes beside a point's height: its kind of ground, the water over it (two), what its marks did (RenderTileField.ids).
vec4 tile_id(ivec2 p, int layer) {
	ivec2 a = clamp(p, ivec2(0), ivec2(27));
	return layer < 32768 ? texelFetch(ids, ivec3(a, layer), 0) : texelFetch(kept_c, tile_place(a, layer), 0);
}

vec3 tile_dir(vec3 n, vec3 u, vec3 w, vec2 st) {
	return normalize(n + u * tan(st.x * 0.7853982) + w * tan(st.y * 0.7853982));
}

// ... the kind alone: the byte's upper three bits are tile_dug's.
int tile_kind(ivec2 a, int layer) {
	return int(tile_id(a, layer).r * 255.0 + 0.5) & 31;
}

// How deep the marks a tile has dug its node (the ids' fourth channel, and the finer rest in the first one's upper bits: RenderTileField.dug_of is its twin).
float tile_dug(ivec2 a, int layer) {
	vec4 v = floor(tile_id(a, layer) * 255.0 + 0.5);
	float f = floor(v.r / 32.0);
	return v.a < 128.0 ? (128.0 - v.a) * 4.0 + (f > 3.0 ? f - 8.0 : f) * 0.5625 : f * 0.28125;
}

// How much of that is a trench's or a burn's: the second channel beside the height, 0 where the texture has none (RenderTileField._two).
float tile_groove(ivec2 p, int layer) {
	ivec2 a = clamp(p, ivec2(0), ivec2(27));
	return layer < 32768 ? texelFetch(hts, ivec3(a, layer), 0).g : 0.0;
}

// The most new crater k's level floor may move the ground at v from its middle, u of its radii out (RenderTileField.floor_most is its twin).
float tile_floor_most(int k, vec3 v, float u) {
	float a = dot(v, fl_e1[k].xyz) * fl_a[k].w;
	float b = dot(v, fl_e2[k].xyz) * fl_a[k].w;
	vec4 on = vec4(a, (a + b) * 0.70710678, b, (b - a) * 0.70710678);
	vec4 w0 = max(on, 0.0);
	vec4 w1 = max(-on, 0.0);
	w0 *= w0;
	w0 *= w0;
	w1 *= w1;
	w1 *= w1;
	float all = dot(w0 + w1, vec4(1.0));
	float hill = all > 0.0 ? (dot(w0, fl_h0[k]) + dot(w1, fl_h1[k])) / all : 0.0;
	return max(fl_slope.y, fl_slope.x - hill) * max(1.0 + 1.0 / fl_ease - u, 0.0) * fl_b[k].z;
}

// How much too high tile_bowls draws the ground for the new craters' rims inside older bowls: where craters only cut, a rim isn't laid there. The tiles carry it once they have the crater.
// RenderTileField._rim_over is its twin.
float tile_rim_over(vec3 d) {
	float over = 0.0;
	for (int k = 0; k < fl_n; k++) {
		if (fl_rc[k].w < 0.5) {
			continue;
		}
		float u = length(d - fl_a[k].xyz) * fl_a[k].w;
		if (u >= 1.0 + fl_rw.y) {
			continue;
		}
		float p = 0.0;
		if (u < 1.0) {
			float t = 1.0 - u * u;
			float a = max(u - 1.0 + fl_rw.x, 0.0) / fl_rw.x;
			p = fl_rc[k].y * a * a * (3.0 - 2.0 * a) - fl_rc[k].x * t * t;
		} else {
			float b = (u - 1.0) / fl_rw.y;
			p = fl_rc[k].y * (1.0 - b * b * (3.0 - 2.0 * b));
		}
		if (p <= 0.0) {
			continue;
		}
		float deep_in = -1.0;
		float mid_in = 0.0;
		int first = int(fl_rc[k].z + 0.5);
		int past = min(first + int(fl_rc[k].w + 0.5), 24);
		for (int j = first; j < past; j++) {
			float v = length(d - fl_ro[j].xyz) * fl_ro[j].w;
			if (v < 1.0) {
				deep_in = max(deep_in, (1.0 - v) * fl_a[k].w * fl_b[k].z / fl_ro[j].w);   // (R / its radius, times its radius: R)
				mid_in = max(mid_in, min(1.0, 2.0 * (1.0 - v)));
			}
		}
		if (deep_in >= 0.0) {
			float kept_p = fl_rw.z > 0.5 ? max(0.0, min(p - fl_slope.x * deep_in, p * (1.0 - mid_in))) : 0.0;
			over += fl_b[k].y * (p - kept_p);
		}
	}
	return over;
}

// What the new craters' level floors move the ground by at a planet direction: the store's own rule (WorldStore.combine), on the tile's height there (h) and how deep its older marks
// dug it (dug). Where floors only cut, the ground is the lower of what the tile has and the new floor worked out from the ground with no mark on it: what the tile will have when it's read again.
// RenderTileField.floor_lift is its twin.
// groove: how much of dug is a trench's; the floor adds to it, as in the match. Without one (0) the sums are the same, bit for bit.
float tile_floor(vec3 d, float h, float dug, float groove) {
	float old = groove > 0.0 ? (dug - groove >= 0.6 ? dug - groove : 0.0) : dug;   // (RenderTileField.NOTE_ROOM)
	float deep = groove > 0.0 ? old + groove : dug;
	float cut = 0.0;
	float most = 0.0;
	float all = 0.0;
	float lev = 0.0;
	float held = 0.0;
	for (int k = 0; k < fl_n; k++) {
		float u = length(d - fl_a[k].xyz) * fl_a[k].w;
		float w = 1.0 - clamp((u - 1.0) * fl_ease, 0.0, 1.0);
		if (w > 0.0) {
			float may = fl_b[k].w > 0.5 ? tile_floor_most(k, d - fl_a[k].xyz, u) : 1.0e9;
			held = max(held, may);
			w *= w * (3.0 - 2.0 * w);
			cut = min(cut, fl_b[k].y * max(w * min(0.0, fl_b[k].x - h - deep), -may));
			w *= fl_b[k].y;
			most = max(most, w);
			all += w;
			lev += w * fl_b[k].x;
		}
	}
	if (fl_cut > 0.5) {
		return min(0.0, old + cut) - tile_rim_over(d);
	}
	return all > 0.0 ? clamp(most * (lev / all - h), -held, held) : 0.0;
}

uniform float wet_step = 4.0;   // the water depth's step (RenderTileField.wet_step)

// A tile vertex: its direction on the planet, whether it's the skirt, the ground's height, a lake's or a river's depth at its node, and where
// it reads from. m: the instance's matrix (the face's axes, its place on the face); c: its custom data (layer and data level, morph, width).
// fl_l: what of the height is new craters' level floors (tile_floor), fl_d: how deep the tile's own marks are there (read only while there is such a floor).
void tile_node(mat4 m, vec4 c, vec2 uv, out vec3 dir, out float skirt, out float h, out float wet, out ivec2 ic, out int layer, out float dist, out vec2 st, out float dsize, out float fl_l, out float fl_d) {
	vec3 n = m[0].xyz;
	vec3 u = m[1].xyz;
	vec3 wv = m[2].xyz;
	vec3 place = m[3].xyz;
	vec2 uvc = clamp(uv, vec2(0.0), vec2(1.0));
	skirt = (uv.x != uvc.x || uv.y != uvc.y) ? 1.0 : 0.0;
	vec2 g = uvc * 25.0;
	vec2 st0 = place.xy + uvc * place.z;
	vec3 d0 = tile_dir(n, u, wv, st0);
	dist = atan(length(cross(d0, pv)), dot(d0, pv)) * globe_r;
	float mk = smoothstep(c.g * 1000.0, c.b * 1000.0, dist);
	// To the parent's lattice: every other node of this level's own grid across the face (25 is odd, so a tile's parity is its place's).
	vec2 cellxy = floor((place.xy + 1.0) / place.z + 0.5);
	vec2 odd = mod(cellxy, 2.0);
	vec2 gm = g - mod(g + odd, 2.0) * mk;
	st = place.xy + gm / 25.0 * place.z;
	dir = tile_dir(n, u, wv, st);
	layer = int(c.r + 0.01);
	float dl = floor(c.a / 16.0);
	dsize = 2.0 / (tile_l0 * pow(2.0, dl));
	vec2 d0xy = floor((place.xy + vec2(1.0)) / dsize + 0.001) * dsize - vec2(1.0);
	vec2 dg = (st - d0xy) / dsize * 25.0 + vec2(1.0);   // on the layer: the ring outside the tile is its first row
	ivec2 i0 = ivec2(floor(dg));
	vec2 f = dg - vec2(i0);
	float h00 = tile_h(i0, layer);
	float h10 = tile_h(i0 + ivec2(1, 0), layer);
	float h01 = tile_h(i0 + ivec2(0, 1), layer);
	float h11 = tile_h(i0 + ivec2(1, 1), layer);
	h = f.x + f.y <= 1.0 ? h00 + f.x * (h10 - h00) + f.y * (h01 - h00) : h11 + (1.0 - f.x) * (h01 - h11) + (1.0 - f.y) * (h10 - h11);
	ic = ivec2(floor(dg + 0.5));
	vec2 wq = floor(tile_id(ic, layer).gb * 255.0 + 0.5);
	wet = wq.x + 256.0 * wq.y;   // two bytes, RenderTileField.WET_STEP steps (the high byte is 0 under 1,020, and with --nowetdeep)
	wet = (wet < 32768.0 ? wet : 32768.0 - wet) * wet_step;   // (from 32768 steps up: below the node's ground, RenderTileField.wet_code)
	fl_l = 0.0;
	fl_d = 0.0;
	if (fl_n > 0 && dl > 0.5) {   // (level 0's tiles take no marks)
		float e00 = tile_dug(i0, layer);
		float e10 = tile_dug(i0 + ivec2(1, 0), layer);
		float e01 = tile_dug(i0 + ivec2(0, 1), layer);
		float e11 = tile_dug(i0 + ivec2(1, 1), layer);
		fl_d = f.x + f.y <= 1.0 ? e00 + f.x * (e10 - e00) + f.y * (e01 - e00) : e11 + (1.0 - f.x) * (e01 - e11) + (1.0 - f.y) * (e10 - e11);
		float t00 = tile_groove(i0, layer);
		float t10 = tile_groove(i0 + ivec2(1, 0), layer);
		float t01 = tile_groove(i0 + ivec2(0, 1), layer);
		float t11 = tile_groove(i0 + ivec2(1, 1), layer);
		if (fl_pts > 0.5 && (abs(f.x - floor(f.x + 0.5)) > 0.001 || abs(f.y - floor(f.y + 0.5)) > 0.001)) {   // between the ground's points: RenderTileField._floor_at
			bool fl_far = f.x + f.y > 1.0;
			float fl_c = dsize / 25.0;
			vec2 fl_p = d0xy + (vec2(i0) - vec2(1.0)) * fl_c;
			fl_l = fl_far ? (f.x + f.y - 1.0) * tile_floor(tile_dir(n, u, wv, fl_p + vec2(fl_c)), h11, e11, t11) + (1.0 - f.y) * tile_floor(tile_dir(n, u, wv, fl_p + vec2(fl_c, 0.0)), h10, e10, t10)
					+ (1.0 - f.x) * tile_floor(tile_dir(n, u, wv, fl_p + vec2(0.0, fl_c)), h01, e01, t01)
				: (1.0 - f.x - f.y) * tile_floor(tile_dir(n, u, wv, fl_p), h00, e00, t00) + f.x * tile_floor(tile_dir(n, u, wv, fl_p + vec2(fl_c, 0.0)), h10, e10, t10)
					+ f.y * tile_floor(tile_dir(n, u, wv, fl_p + vec2(0.0, fl_c)), h01, e01, t01);
		} else {
			fl_l = tile_floor(dir, h, fl_d, f.x + f.y <= 1.0 ? t00 + f.x * (t10 - t00) + f.y * (t01 - t00) : t11 + (1.0 - f.x) * (t01 - t11) + (1.0 - f.y) * (t10 - t11));
		}
		h += fl_l;
		wet = wet > 0.0 ? max(wet - fl_l, 0.0) : (wet < 0.0 ? wet - fl_l : 0.0);   // (a lake's level stays where it is; a pool under the ground keeps its sign)
	}
}

// CLOSED RIMS (RenderTileRims; docs/rendering/still-ground-build.md, part 1). A point on a tile's edge that touches a wider tile is that tile's own point there: everything below is worked out as
// the wider tile works it out, from its layer and by its numbers, so the two can't differ. No point slides between sizes, and none lies between two stored ones.
uniform float tile_rims = 0.0;
const vec3 TILE_N[6] = vec3[6](vec3(1.0, 0.0, 0.0), vec3(-1.0, 0.0, 0.0), vec3(0.0, 1.0, 0.0), vec3(0.0, -1.0, 0.0), vec3(0.0, 0.0, 1.0), vec3(0.0, 0.0, -1.0));   // RenderTileField.FACES: a face's middle and its first axis;
const vec3 TILE_U[6] = vec3[6](vec3(0.0, 1.0, 0.0), vec3(0.0, 0.0, 1.0), vec3(0.0, 0.0, 1.0), vec3(1.0, 0.0, 0.0), vec3(1.0, 0.0, 0.0), vec3(0.0, 1.0, 0.0));    // the second is the first two's cross

// Along a face's side: exactly -1 and 1 at its ends, where the tangent of an eighth of a turn is a digit off and two faces would part.
float tile_side(float a, float full) {
	return a <= 0.0 ? -1.0 : (a >= full ? 1.0 : tan((-1.0 + 2.0 * a / full) * 0.7853982));
}

// tile_node with closed rims, and the axes the answer is in (n, u, w), which are the wider tile's on such an edge. own, own_layer: the point on the tile itself, for what's painted by the pixel.
// The matrix's third column holds what the tile was told (RenderTileRims.words): the wider tile beside its outer side along b, along a, and at the corner between, or -1.
void tile_point(mat4 m, vec4 c, vec2 uv, out vec3 n, out vec3 u, out vec3 w, out vec2 own, out int own_layer, out vec3 dir, out float skirt, out float h, out float wet, out ivec2 ic, out int layer, out float dist, out vec2 st, out float dsize, out float fl_l, out float fl_d) {
	n = m[0].xyz;
	u = m[1].xyz;
	w = cross(n, u);
	vec3 place = m[3].xyz;
	vec2 uvc = clamp(uv, vec2(0.0), vec2(1.0));
	skirt = (uv.x != uvc.x || uv.y != uvc.y) ? 1.0 : 0.0;
	float across = floor(2.0 / place.z + 0.5);                    // tiles of its size to the face's side
	vec2 cell = floor((place.xy + 1.0) / place.z + 0.5);
	vec2 g = floor(uvc * 25.0 + 0.5);                             // its point on the tile,
	vec2 a = cell * 25.0 + g;                                     // ... and on the face: whole numbers, so two tiles that touch name a place alike
	layer = int(c.r + 0.01);
	int kept = tile_kept_layer(n, cell, across);
	if (kept >= 0) {
		layer = kept;
	}
	own_layer = layer;
	own = g + vec2(1.0);
	vec2 outer = mod(cell, 2.0) * 25.0;                           // (its other two sides are its own parent's other quarters')
	bool on_a = g.x == outer.x;
	bool on_b = g.y == outer.y;
	float word = on_a && on_b ? m[2].z : (on_a ? m[2].x : (on_b ? m[2].y : -1.0));
	if (word >= 0.0 && on_a != on_b) {                            // one that goes down to the tile's own corner goes where the corner goes: an even wider tile may touch it there
		float by = float(1 << ((int(word + 0.5) >> 13) & 7));
		float along = on_a ? a.y : a.x;
		if (along - mod(along, by) == (on_a ? cell.y * 25.0 + outer.y : cell.x * 25.0 + outer.x)) {
			g = outer;
			a = cell * 25.0 + outer;
			own = outer + vec2(1.0);
			on_a = true;
			on_b = true;
			word = m[2].z;
		}
	}
	if (word >= 0.0) {
		int k = int(word + 0.5);
		float full = across * 25.0;
		float s = float(1 << ((k >> 13) & 7));
		int ea = (k >> 16) & 3;
		int eb = (k >> 18) & 3;
		if (ea == 2 || eb == 2) {                                 // down the edge to the wider tile's nearest point
			own -= on_a ? vec2(0.0, mod(a.y, s)) : vec2(mod(a.x, s), 0.0);
		}
		vec3 p = n * full + u * (2.0 * a.x - full) + w * (2.0 * a.y - full);
		int f = (k >> 10) & 7;
		n = TILE_N[f];
		u = TILE_U[f];
		w = cross(n, u);
		a = floor((vec2(dot(p, u), dot(p, w)) + vec2(full)) * 0.5 / s);
		float from = floor((on_a ? cell.y : cell.x) / s) * 25.0;
		g = vec2(ea == 2 ? a.x - from : float(ea) * 25.0, eb == 2 ? a.y - from : float(eb) * 25.0);
		across /= s;
		layer = k & 1023;
		kept = tile_kept_layer(n, floor((a - g) / 25.0 + 0.5), across);
		if (kept >= 0) {
			layer = kept;
		}
	}
	float all = tile_l0 * 400.0;                                  // the finest size's points to a side: a place has one number whichever size asks
	vec2 whole = a * floor(tile_l0 * 16.0 / across + 0.5);
	dir = normalize(n + u * tile_side(whole.x, all) + w * tile_side(whole.y, all));
	dist = atan(length(cross(dir, pv)), dot(dir, pv)) * globe_r;
	st = a / (across * 25.0) * 2.0 - vec2(1.0);
	dsize = 2.0 / across;
	ic = ivec2(g + vec2(1.5));                                    // on the layer: the ring outside the tile is its first row
	h = tile_h(ic, layer);
	vec2 wq = floor(tile_id(ic, layer).gb * 255.0 + 0.5);
	wet = wq.x + 256.0 * wq.y;
	wet = (wet < 32768.0 ? wet : 32768.0 - wet) * wet_step;   // (from 32768 steps up: below the node's ground, RenderTileField.wet_code)
	fl_l = 0.0;
	fl_d = 0.0;
	if (fl_n > 0 && across > tile_l0 + 0.5) {                     // (level 0's tiles take no marks)
		fl_d = tile_dug(ic, layer);
		fl_l = tile_floor(dir, h, fl_d, tile_groove(ic, layer));
		h += fl_l;
		wet = wet > 0.0 ? max(wet - fl_l, 0.0) : (wet < 0.0 ? wet - fl_l : 0.0);   // (as tile_node)
	}
}

// The ground's change from the bowls at a planet direction: WorldCrater.profile, the sim's own shape.
float tile_bowls(vec3 d) {
	float s = 0.0;
	for (int k = 0; k < cb_n; k++) {
		float u = length(d - cb_a[k].xyz) * globe_r / cb_a[k].w;
		if (u < 1.0 + cb_rim.y) {
			float h = 0.0;
			if (u < 1.0) {
				float t = 1.0 - u * u;
				h = -cb_b[k].x * t * t;
				float lo = 1.0 - cb_rim.x;
				if (u > lo) {
					float a = (u - lo) / cb_rim.x;
					h += cb_b[k].y * a * a * (3.0 - 2.0 * a);
				}
			} else {
				float b = (u - 1.0) / cb_rim.y;
				h = cb_b[k].y * (1.0 - b * b * (3.0 - 2.0 * b));
			}
			float o = clamp((cb_now - cb_b[k].z) / cb_open, 0.0, 1.0);
			s += h * o * o * (3.0 - 2.0 * o);
		}
	}
	return s;
}

// A new bowl's colours, where it lies: how much of its own colour the ground keeps at a planet direction, 1 all of it, 0 none, as
// crater_new (ground.gdshaderinc) has it for the strip's records, which no longer hold the store's craters (GroundField.held). Its
// age by cb_now (set every frame), over dur; calm: reduced flashing's even fade over the whole bowl. any: a bowl younger than dur
// reaches here.
float bowl_new(vec3 d, float dur, float calm, out bool any) {
	float keep = 1.0;
	any = false;
	for (int k = 0; k < cb_n; k++) {
		float rho = length(d - cb_a[k].xyz) * globe_r / (cb_a[k].w * (1.0 + cb_rim.y));   // 1 at the edge of its apron
		if (rho >= 1.15) {
			continue;
		}
		float u = (cb_now - cb_b[k].z) / dur;
		float kk = 0.0;   // an older bowl: its colours are all there
		if (u >= 0.0 && u < 1.0) {
			kk = calm > 0.0 ? 1.0 - u : smoothstep(u - 0.08, u + 0.08, rho);
			any = true;
		}
		keep = min(keep, mix(kk, 1.0, smoothstep(1.0, 1.15, rho)));
	}
	return keep;
}

// The foreground rule: in front of the plane nothing stands above the sight line to the line's own ground behind it. At the line itself that is the line's ground where it is
// read, not the lowest round it (plane_k's window comes in over FORE_AT_LINE units of depth, RenderLook.FORE_AT_LINE): the lowest took in the trench a sliding body leaves
// behind him, and the ground dropped under his feet.
const float FORE_AT_LINE = 128.0;
float tile_fore(float y, vec2 p) {
	if (p.y <= 0.0) {
		return y;
	}
	float t = min(p.y / fore_cam.z, 0.95);
	int um = plane_d > 0.0 ? textureSize(plane_tex, 0).x - 1 : 63;   // F2: 128 points
	float pu = plane_d > 0.0 ? clamp((p.x / (1.0 - t) - plane_o) / plane_d, 0.0, float(um)) : clamp((p.x / (1.0 - t) + plane_span) / (2.0 * plane_span), 0.0, 1.0) * 63.0;
	int ua = int(pu);
	// near the lens a vertex's step spans many of the profile's points (the read is at p.x / (1 - t)): read the lowest within a window that
	// grows with that spread (rows 1 to 4: 1, 2, 4, 8 points either side; RenderTileGround._profile), so neighbours agree and nothing folds
	int rm = plane_d > 0.0 ? 5 : 4;   // F2: a fifth window row
	float at_line = min(p.y / FORE_AT_LINE, 1.0);
	float lk = plane_d > 0.0 ? plane_k * at_line : 0.0;
	int pr = clamp(int(floor(log2(1.0 / (1.0 - t)) + lk + 0.5)), 0, rm);
	float pl = mix(texelFetch(plane_tex, ivec2(ua, pr), 0).r, texelFetch(plane_tex, ivec2(min(ua + 1, um), pr), 0).r, pu - float(ua));
	if (fore_relief > 0.5) {
		// the window rows blended by depth, not one chosen: a mesh row and the next read one line, and the cap's edge doesn't fold into teeth
		float lv = clamp(log2(1.0 / (1.0 - t)) + lk, 0.0, float(rm));
		int r0 = int(floor(lv));
		int r1 = min(r0 + 1, rm);
		float a0 = mix(texelFetch(plane_tex, ivec2(ua, r0), 0).r, texelFetch(plane_tex, ivec2(min(ua + 1, um), r0), 0).r, pu - float(ua));
		float a1 = mix(texelFetch(plane_tex, ivec2(ua, r1), 0).r, texelFetch(plane_tex, ivec2(min(ua + 1, um), r1), 0).r, pu - float(ua));
		pl = mix(a0, a1, lv - float(r0));
	}
	// the last row: how deep a trench or a beam's scar is on the line there. The near ground opens by as much again over FORE_AT_LINE units, so the view looks down into it: held at the
	// sight line to its floor, the untouched ground in front stood as a flat wall up to the feet of whoever lay in it.
	float dg = mix(texelFetch(plane_tex, ivec2(ua, rm + 1), 0).r, texelFetch(plane_tex, ivec2(min(ua + 1, um), rm + 1), 0).r, pu - float(ua));
	if (plane_mix < 1.0) {
		// swing-line's ease: the old line's height read the same way, its share falling to none over RenderLook.LINE_EASE_FRAMES
		ivec2 osz = textureSize(plane_old_tex, 0);
		float ou = clamp((p.x / (1.0 - t) - plane_old_o) / plane_old_d, 0.0, float(osz.x - 1));
		int oa = int(ou);
		int ob = min(oa + 1, osz.x - 1);
		float ov = log2(1.0 / (1.0 - t)) + plane_old_k * at_line;
		if (fore_relief <= 0.5) {
			ov = floor(ov + 0.5);
		}
		ov = clamp(ov, 0.0, float(osz.y - 2));
		int o0 = int(floor(ov));
		int o1 = min(o0 + 1, osz.y - 2);
		float b0 = mix(texelFetch(plane_old_tex, ivec2(oa, o0), 0).r, texelFetch(plane_old_tex, ivec2(ob, o0), 0).r, ou - float(oa));
		float b1 = mix(texelFetch(plane_old_tex, ivec2(oa, o1), 0).r, texelFetch(plane_old_tex, ivec2(ob, o1), 0).r, ou - float(oa));
		pl = mix(mix(b0, b1, ov - float(o0)), pl, plane_mix);
		dg = mix(mix(texelFetch(plane_old_tex, ivec2(oa, osz.y - 1), 0).r, texelFetch(plane_old_tex, ivec2(ob, osz.y - 1), 0).r, ou - float(oa)), dg, plane_mix);
	}
	// past where t stops (0.95 of the way to the lens) the line stops dropping too: the mesh runs on past the camera, and a vertex there held ever
	// lower pulled the triangles reaching it into steep teeth along the frame's bottom edge
	float held = mix(pl - dg * at_line, fore_cam.y, t) - fore_drop * min(p.y, 0.95 * fore_cam.z);
	// The line's own ground is known at points 64 units apart and runs straight between them. Real ground on the line that stands above that was held down by the whole difference as soon as it
	// lay a hair in front, and let go a hair behind: with a line that sways by a hair it went up and down from picture to picture.
	if (fore_soft > 0.0 && p.y < fore_soft && plane_d > 0.0) {
		held = mix(y, held, p.y / fore_soft);
	}
	return min(y, held);
}

#ifdef RIM_READ
// THE READING (RenderGroundRead; never in play): where the card itself puts a corner, written out bit by bit: along, up and toward in red, green and blue, a pixel a bit, each fully on or off, so no
// conversion on the way out can change what's read. A crack a last digit wide shows in no picture. what: the bit, and the corner's number on its tile.
varying flat vec3 v_bits;
uniform vec2 rim_sheet = vec2(1664.0, 1024.0);
uniform int rim_plant = 0;                                        // the test of the test: the last digit of every other tile's height, turned over

vec4 rim_pixel(vec3 at, vec2 what, int tile, float way, out vec3 bits) {
	uint bit = uint(what.x + 0.5);
	uint tall = floatBitsToUint(at.y);
	if (rim_plant > 0 && (tile & 1) == 1) {
		tall ^= 1u;
	}
	bits = vec3(float((floatBitsToUint(at.x) >> bit) & 1u), float((tall >> bit) & 1u), float((floatBitsToUint(at.z) >> bit) & 1u));
	float corner = floor(what.y + 0.5);
	float col = mod(corner, 52.0) * 32.0 + floor(what.x + 0.5);
	float row = float(tile) * 2.0 + floor(corner / 52.0);
	float over = way < 0.0 ? -1.0 : 1.0;                          // the renderer may draw its pictures upside down and turn them over in the projection: a place given by hand turns with it
	return vec4((col + 0.5) / rim_sheet.x * 2.0 - 1.0, over * (1.0 - (row + 0.5) / rim_sheet.y * 2.0), 0.5, 1.0);
}
#endif

// The near ground held by place (RenderNearRamp; its twin is RenderNearRamp.hold): in front of the fight's line nothing stands over a ramp from the line's own ground, at one fixed slope. Nothing about the lens is in it.
uniform int ramp_n = 0;                  // 0: the sight line (tile_fore), as before; else 1 and the lines a turn left that are still held
uniform float ramp_r = 1.0;              // the planet's radius, units
uniform vec4 ramp_k = vec4(0.10, 3000.0, 1.0, 0.43);    // slope, reach, beyond, side
uniform vec4 ramp_dig = vec4(0.10, 0.5, 1.0, 67.5);     // dig, digBack, letGo; how high over the line the slope climbs at most
uniform float ramp_settle = 0.0;         // 1: an opened place is one slope from its floor up to the ramp (RenderNearRamp.share, settles)
uniform vec2 ramp_lift = vec2(8.0, 200.0);                // how far a hit's lift of the line reaches out in front of it: this many times its height, so many units at most
uniform float ramp_u = 0.0;              // the camera's place along the line, folded to the texture's length
// plane_tex holds the ramp's lines while it's on: 512 points 32 units apart; for the line now and each held one 8 rows of its ground, then 8 of the same ground as it's dug
uniform vec3 ramp_p1 = vec3(0.0, 1.0, 0.0);
uniform vec3 ramp_h1 = vec3(1.0, 0.0, 0.0);
uniform vec3 ramp_s1 = vec3(0.0, 0.0, 1.0);
uniform float ramp_u1 = 0.0;
uniform vec3 ramp_p2 = vec3(0.0, 1.0, 0.0);
uniform vec3 ramp_h2 = vec3(1.0, 0.0, 0.0);
uniform vec3 ramp_s2 = vec3(0.0, 0.0, 1.0);
uniform float ramp_u2 = 0.0;
const float RAMP_STEP = 32.0;
const vec2 RAMP_FADE = vec2(4800.0, 5300.0);

float ramp_row(int r, float x) {
	float q = x / RAMP_STEP;
	float a = floor(q);
	int k = int(a);
	return mix(texelFetch(plane_tex, ivec2(k & 511, r), 0).r, texelFetch(plane_tex, ivec2((k + 1) & 511, r), 0).r, q - a);
}

float ramp_limit(int o, float x, float du, float z) {
	if (abs(du) >= RAMP_FADE.y) {
		return 1.0e6;
	}
	float lv = clamp(log2(max(ramp_k.w * z / RAMP_STEP, 0.5)) + 1.0, 0.0, 7.0);
	int r0 = int(lv);
	int r1 = min(r0 + 1, 7);
	float f = lv - float(r0);
	float e = mix(ramp_row(o + r0, x), ramp_row(o + r1, x), f);
	float dg = e - mix(ramp_row(o + 8 + r0, x), ramp_row(o + 8 + r1, x), f);   // under 0: a hit lifted the line
	float far = dg / ramp_dig.x;
	float open = dg > 0.0 ? max(dg + (ramp_k.x - ramp_dig.x) * min(z, far) - ramp_dig.y * max(z - far, 0.0), 0.0) : 0.0;
	if (ramp_settle > 0.5) {
		open = dg > 0.0 ? max(dg + min(ramp_k.x * min(z, ramp_k.y), ramp_dig.w) - ramp_dig.x * z, 0.0) : 0.0;
	}
	return e + min(ramp_k.x * min(z, ramp_k.y), ramp_dig.w) + ramp_k.z * (max(z - ramp_k.y, 0.0) + max(abs(du) - RAMP_FADE.x, 0.0)) - open + (dg < 0.0 ? max(-dg + z * dg / max(-dg, min(-dg * ramp_lift.x, ramp_lift.y)), 0.0) : 0.0);   // (RenderNearRamp._raised)
}

// A line a turn left: what it held stays held, but for the land within letGo's slope of the line now.
float ramp_held(int o, float lim, float own, float z, vec3 d, vec3 p, vec3 h, vec3 s, float u) {
	float za = asin(clamp(dot(d, s), -1.0, 1.0)) * ramp_r;
	if (za <= 0.0) {
		return lim;
	}
	float du = atan(dot(d, h), dot(d, p)) * ramp_r;
	return min(lim, max(ramp_limit(o, u + du, du, za), own - ramp_dig.z * z));
}

float tile_ramp(float y, vec3 d) {
	float z = asin(clamp(dot(d, sd), -1.0, 1.0)) * ramp_r;
	if (z <= 0.0) {
		return y;
	}
	float du = atan(dot(d, hd), dot(d, pv)) * ramp_r;
	float x = ramp_u + du;
	float lim = ramp_limit(0, x, du, z);
	if (ramp_n > 1) {
		float own = ramp_row(8, x);
		lim = ramp_held(16, lim, own, z, d, ramp_p1, ramp_h1, ramp_s1, ramp_u1);
		if (ramp_n > 2) {
			lim = ramp_held(32, lim, own, z, d, ramp_p2, ramp_h2, ramp_s2, ramp_u2);
		}
	}
	return min(y, lim);
}

// Near ground at height y, held down: by place (the ramp), or under this frame's sight line. p its place in the chart, d its direction.
float tile_held(float y, vec2 p, vec3 d) {
	return ramp_n > 0 ? tile_ramp(y, d) : tile_fore(y, p);
}
