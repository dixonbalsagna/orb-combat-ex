// The ground: one surface from well in front of the camera to the horizon. A grid of terrain columns by rows in depth,
// heights from the ground field (ground.gdshaderinc). The crater rows carry the round bowls, furrows, grooves and
// slide trenches; the row on the fighter plane reads the sim's deform directly (exact). Beyond them, behind and in
// front, the far terrain blends in: the same columns' base heights and biomes with relief, fading into the sky's own
// colour toward the far edge. In front of the fighter plane the foreground rule (fore_fall) keeps the land below the
// sight line to the fighter plane. Columns coarsen away from the fighter plane in runs (planet_view.gd); a run's
// boundary row snaps to the coarser stride.
// UV.x: terrain column (NC wraps to 0). UV2.y: 1 on the fighter-plane row, 2 or more a snapping boundary.
// The biome colour is each column's biome in the ground field's biome row (ground_field.gd), as the far land reads it,
// so a new world (World's turn) is a texture upload, never new meshes. Scorch chars the ground, heat glows, cracked pavement darkens (S.crack),
// rubble heaps (S.rubble, in depth as ground.gdshaderinc lays them) take the rubble colour, broken up in blocks.
// In a district the streets of the lane table are painted under all of that (sidewalks, kerb parking, carriageways),
// and the lane cue lies over it: a stripe at a fighter's depth, in his colour (ground.gdshaderinc).
// (The body of terrain.gdshader and terrain_far.gdshader; FAR_MAP: the planet's own far map.)

#include "res://render/shaders/color.gdshaderinc"
#include "res://render/shaders/bend.gdshaderinc"
#include "res://render/shaders/ground.gdshaderinc"
#include "res://render/shaders/skycol.gdshaderinc"

uniform vec3 wl_mul = vec3(1.0);   // the world's light (SkyDrive.world_at), this layer's multiply in linear light
uniform vec3 wl_add = vec3(0.0);   // ... and its night lift
uniform vec4 sea_floor : source_color;
uniform vec4 crater : source_color;
uniform vec4 crater_desert : source_color;
uniform vec4 ejecta : source_color;
uniform vec4 char_col : source_color;
uniform vec4 heat_lo : source_color;
uniform vec4 heat_hi : source_color;
uniform vec4 snow : source_color;
#ifdef TILE_GROUND
uniform float ice_cap = 0.68;   // RenderLook.TILE_ICE_CAP: the brightest channel ice's ground reaches, after the world's light
#endif
uniform vec4 cracked : source_color;
uniform vec4 rubble : source_color;
uniform float rubble_tint_h = 20.0;
uniform vec2 rubble_cell = vec2(16.0, 0.12);   // the tile ground's rubble: a stone's size in units, and its spread of value
uniform float snow_from = 560.0;
uniform float snow_full = 900.0;
uniform float z_front = 140.0;   // RenderLook.Z_TERRAIN_FRONT: the top brightens from the back of the band to here
uniform vec2 char_fresh = vec2(0.04, 0.2);   // RenderLook.CHAR_FRESH: a groove warmer than y is not charred yet; the char comes in as its heat falls to x
uniform float char_gain = 1.0;               // 1; under reduced flashing RenderLook.CHAR_CALM
uniform float heat_gain = 1.0;               // 1; under reduced flashing RenderLook.HEAT_CALM
uniform float fog_far = 12000.0;
uniform float facet_slope = 0.05;   // RenderLook.FACET_SUN, FACET_LIGHT, ROCK_SLOPE, ROCK_HIGH, DEPTH_STEP, STRATA_H, SCAR_BAND, TONE_K (biome rendering window 1)
uniform vec3 sun_dir = vec3(-0.5, 0.8, 0.33);
uniform vec2 rock_slope = vec2(0.45, 1.25);
uniform float rock_high = 0.3;
uniform vec2 depth_step = vec2(1.1, 0.94);
uniform float strata_h = 60.0;
uniform vec2 scar_band = vec2(1.5, 0.3);   // the scar's edge rim in pixels, and the burn where its band starts
uniform vec3 tone_k = vec3(1.06, 1.0, 0.86);
// The contrast knobs (RenderLook.CALM_*; docs/rendering/contrast-plan.md), set under Reduce flashing only (planet_view.gd _calm_knobs): each 0 (off)
// or its cap in relative luminance after the world's light. A: the ground's steps around its biome's own mid tone; B: the snow over the lit rock;
// C: a crater's colours around the ground's mid tone, and no lit lip.
uniform float calm_step = 0.0;
uniform float calm_part = 1.0;   // how much of A is on: 1 all of it; less while the split screen opens or closes (RenderLook.CALM_SPLIT_ON)
uniform vec2 calm_run = vec2(0.0);   // while a thrown fighter goes fast: how far every ground colour goes (x) toward this luminance (y), before the world's light (RenderLook.CALM_THROW)
uniform float calm_fall = 0.0;       // ... and how far that only brings down what is brighter, 0 to 1: in a view that moves fast nothing is brighter than in a still picture (RenderLook.CALM_FAST)
uniform vec2 calm_own = vec2(0.76, 0.5);   // ... each biome's ground toward x of its own middle tone, by y of the way from the stretch's, so a pale hill stays paler than the grass and doesn't go dark at every dart (RenderLook.CALM_EARTH, _OWN)
uniform vec2 calm_pace = vec2(0.0);   // run_calm: how far every ground colour, dug earth's too, goes toward its biome's own middle tone, up or down, in brightness alone; y: on sand (PlanetView.set_pace, RenderLook.RUN_CALM)
uniform float calm_snow = 0.0;
uniform float calm_crater = 0.0;
// Biome rendering window 3: the far land's ridges (RenderLook.FAR_LADDER_*; RenderBiomeLook rows ladder_row to + 2).
uniform bool ladder_on = true;
uniform int ladder_row = 28;
uniform float ladder_from = 0.5;
uniform vec2 ladder_z = vec2(22000.0, 36000.0);
uniform vec3 ladder_haze = vec3(0.0, 0.12, 0.25);
uniform vec3 ladder_tone = vec3(1.04, 1.0, 0.92);
uniform vec4 ladder_n[7] : source_color;   // the nearest and farthest ridge of each of GroundField.BIOME_ORDER (the far map's shares)
uniform vec4 ladder_f[7] : source_color;

varying float v_base;
varying vec3 v_col;
varying vec3 v_lad_n;         // the far land's nearest and farthest ridge colour (window 3); the middle is halfway
varying vec3 v_lad_f;
varying float v_desert;
varying float v_dent;
varying float v_h;
varying float v_scorch;
varying float v_heat;
varying float v_back;
varying vec3 v_view;
varying float v_crack;
varying float v_rubble;
varying vec2 v_px;
varying float v_wz;
varying float v_street;
varying float v_s;            // the far land's weight (far_weight): the band's facets below it, the far land's own colour above
varying vec2 v_grad;          // the ground's slope (d height / dx, / dz), smooth across the mesh: a facet's tone follows it
varying float v_new;          // how much of its own colour the ground keeps under a crater dug moments ago (ground.gdshaderinc crater_new; over CRATER_OPEN_S, over CRATER_CALM_S with reduced flashing)

#ifdef TILE_GROUND
#include "res://render/shaders/crater_bands.gdshaderinc"
#include "res://render/shaders/tile_vertex.gdshaderinc"
#include "res://render/shaders/ground_marks.gdshaderinc"
#include "res://render/shaders/ground_depth.gdshaderinc"
#include "res://render/shaders/ground_cracks.gdshaderinc"
#include "res://render/shaders/ground_scars.gdshaderinc"
#else
void vertex() {
	int i = int(UV.x + 0.5) % nc;
	float xw = UV.x * col_w;
	float z = VERTEX.z;
	float b = gf(i, 0);
	vec4 g = ground_vertex(UV.x, UV2.y, z, MODEL_MATRIX[3].x);
	float h = g.x;
	float s = far_weight(z);
	float bio = gf(i, 14);   // the column's biome, BIOME_ORDER (desert 5)
	v_col = biome_colors[int(bio + 0.5)].rgb;
	int pid = int(gf(i, 21) + 0.5);   // the column's palette id (zone A: its own biome outside a zone)
	v_lad_n = biome_tone(pid, ladder_row);
	v_lad_f = biome_tone(pid, ladder_row + 2);
	v_desert = abs(bio - 5.0) < 0.5 ? 1.0 : 0.0;
	v_base = b;
	v_s = s;
	v_grad = g.yz;
#ifdef FAR_MAP
	if (s > 0.0 && far_map_on) {
		// the planet's own far land (World's map beside the ring; ground.gdshaderinc far4), turned by the slow drift:
		// its colour from the biomes' shares at the row's level
		int L = far_lod(z);
		ivec2 i0;
		vec2 fr;
		far_cell(far_dir((xw - z * drift_tan * s) / col_w, z), L, i0, fr);
		vec4 w0 = far_fetch(far_bio0, i0, fr, L);
		vec4 w1 = far_fetch(far_bio1, i0, fr, L);
		vec3 fc = biome_colors[0].rgb * w0.x + biome_colors[1].rgb * w0.y + biome_colors[2].rgb * w0.z + biome_colors[3].rgb * w0.w
			+ biome_colors[4].rgb * w1.x + biome_colors[5].rgb * w1.y + biome_colors[6].rgb * w1.z;
		float wsum = max(dot(w0, vec4(1.0)) + w1.x + w1.y + w1.z, 0.001);
		v_col = mix(v_col, fc / wsum, s);
		vec3 ln = ladder_n[0].rgb * w0.x + ladder_n[1].rgb * w0.y + ladder_n[2].rgb * w0.z + ladder_n[3].rgb * w0.w
			+ ladder_n[4].rgb * w1.x + ladder_n[5].rgb * w1.y + ladder_n[6].rgb * w1.z;
		vec3 lf = ladder_f[0].rgb * w0.x + ladder_f[1].rgb * w0.y + ladder_f[2].rgb * w0.z + ladder_f[3].rgb * w0.w
			+ ladder_f[4].rgb * w1.x + ladder_f[5].rgb * w1.y + ladder_f[6].rgb * w1.z;
		v_lad_n = mix(v_lad_n, ln / wsum, s);
		v_lad_f = mix(v_lad_f, lf / wsum, s);
		v_desert = w1.y > 0.5 ? 1.0 : 0.0;
		v_base = mix(b, far_fetch(far_map, i0, fr, L).b, s);
	} else if (s > 0.0) {
#else
	if (s > 0.0) {
#endif
		float xs = far_x(xw, z, s);
		v_col = mix(v_col, biome_rgb(xs), s);
		float cf = xs / col_w;
		cf -= float(nc) * floor(cf / float(nc));
		int fid = int(gf(min(int(cf), nc - 1), 21) + 0.5);   // the far column's palette id
		v_lad_n = mix(v_lad_n, biome_tone(fid, ladder_row), s);
		v_lad_f = mix(v_lad_f, biome_tone(fid, ladder_row + 2), s);
		v_desert = abs(far_biome(xs) - 5.0) < 0.5 ? 1.0 : 0.0;
		v_base = mix(b, gfx(xs, 0), s);
	}
	VERTEX.y = h;
	NORMAL = normalize(vec3(-g.y, 1.0, -g.z));
	v_dent = g.w;
	v_h = h;
	float w = groove_half_at(i);
	float t = clamp(1.0 - z * z / (w * w), 0.0, 1.0);
	v_scorch = gh(i, 0) * t;
	v_heat = gh(i, 1) * t;
	v_crack = gf(i, 15) * t;
	v_rubble = abs(z) <= -z_band_back ? rubble_at(i, z) : 0.0;
	v_px = vec2(xw, z);
	v_street = street_n > 0 ? street_weight(xw) : 0.0;
	v_new = crater_new(i, xw, z, calm_ease > 0.0 ? crater_calm_s : crater_open_s);   // a new crater's colours come with its opening (more slowly with reduced flashing)
	v_back = clamp((z_front - z) / (z_front - z_band_back), 0.0, 1.0);
	vec4 bw = bent_world(MODEL_MATRIX, VERTEX);
	v_view = bw.xyz - INV_VIEW_MATRIX[3].xyz;   // from the camera, in world axes (the camera may be pitched)
	v_wz = bw.z;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * bw);
}
#endif

// A colour's relative luminance held within half_step of a reference's, its hue kept (the contrast knobs).
vec3 calm_hold(vec3 calm_c, vec3 calm_ref, float calm_half) {
	vec3 calm_w = vec3(0.2126, 0.7152, 0.0722);
	float calm_y = dot(calm_c, calm_w);
	float calm_t = clamp(calm_y, dot(calm_ref, calm_w) - calm_half, dot(calm_ref, calm_w) + calm_half);
	return calm_y > 0.0001 ? calm_c * (calm_t / calm_y) : calm_c + vec3(calm_t);
}

void fragment() {
#ifdef RIM_READ
	ALBEDO = v_bits;   // the reading (RenderGroundRead): a corner's own digits, a pixel a bit
#else
	// The ground's facet (Art's biome look, biome rendering window 1). Its light: the ground's normal against the sun
	// (upper left, a little toward the viewer), lit facing it, shade turned from it, mid on the flat (Art's rule along the
	// strip, and a slope in depth takes the light too). The normal is the ground's own, smooth across the mesh, so a tone's
	// edge follows the ground's shape as a clean contour, not the mesh's triangles. Its biome's colour steps across a
	// border's zone in five hard bands (10 to 90 percent).
	vec3 nrm = normalize(vec3(-v_grad.x, 1.0, -v_grad.y));
	float lt = dot(nrm, sun_dir) - sun_dir.y;
	int tone = lt > facet_slope ? 0 : (lt < -facet_slope ? 2 : 1);
#ifdef TILE_GROUND
	if (gd_on > 0) {
		float gd_f = dot(nrm, gd_light);   // G2a, Art's cue 2: the facing against one planet-fixed light, in three flat steps
		tone = gd_f > gd_slope.x ? 0 : (gd_f < gd_slope.y ? 2 : 1);
	}
	vec3 gd_place = (gd_on > 0 || gc_on > 0) ? gm_place(normalize(v_q)) : vec3(0.0);
	vec2 gd_fw = max(fwidth(gd_place.xy), vec2(1.0e-4));   // before any branch: derivatives need every pixel of the quad
	int tp_list = int(v_town + 0.5);   // the towns off the match's line that reach this tile (town_paint.gdshaderinc): 0 on most, and always with none sent
	vec3 tp_dx = vec3(0.0);
	vec3 tp_dy = vec3(0.0);
	if (tp_list > 0) {   // (the whole tile goes one way here, so the derivatives have their quad)
		tp_dx = dFdx(v_q) * (tp_r / length(v_q));
		tp_dy = dFdy(v_q) * (tp_r / length(v_q));
	}
#endif
	// The border zone (ground_field.gd zone_rows), read for this pixel's own column: the biomes either side (palette ids;
	// its own both sides outside one) and its place across the zone, stepped in five hard bands. Read here, not passed
	// from the vertices: a flat varying costs the old GPUs a rewrite of every draw's index buffer (ANGLE's D3D11), and a
	// vertex outside a zone carries none of it.
#ifdef TILE_GROUND
	// The node's own biome. A border wanders up to a third of a node, keyed to the planet (Art's look check), with one flat band between
	// the two biomes where the next node over is the other one. Hard edges only: no blend, no dither.
	vec2 u_t = vec2(tile_tri(v_q.y + 0.7 * v_q.z), tile_tri(v_q.x + 0.6 * v_q.z));
	vec2 u_w = v_uv + u_t * 0.33;
	float u_o = 0.95;
	float u_k = 1.0;
	int v_la = int(v_layer + 0.5);
	int u_lv = kind_edge > 0 ? int((v_layer - float(v_la)) * 16.0 + 0.5) : 4;   // the data's level (ground_borders.gdshaderinc)
	if (u_lv < 4) {
		// Points wider apart than 32 units: the swing and the band as wide in units as they are there. Counted in points they were up to 16 times that, and jumped as a tile changed size.
		u_k = exp2(float(u_lv - 4));
		u_w = v_uv + u_t * 0.33 * u_k;
		u_o = 0.5 + 0.45 * u_k;
	}
	int v_ba;
	int v_bb;
	float zf;
	if (kind_edge > 1 && u_lv < 4) {
		kb_contour(u_w, 0.225 * u_k, v_la, v_ba, v_bb, zf);
	} else {
		ivec2 u_a = clamp(ivec2(floor(u_w + 0.5)), ivec2(0), ivec2(27));
		ivec2 u_b = clamp(ivec2(floor(u_w + u_o)), ivec2(0), ivec2(27));
		v_ba = tile_kind(u_a, v_la);
		v_bb = tile_kind(u_b, v_la);
		zf = v_ba == v_bb ? 0.0 : 0.5;
	}
	if (shore > 0.0 && v_h0 > -shore) {
		// No sea floor on the beach, nor for the first of the way under the water: sand. By the pixel's own height, so the line where the sea floor starts is a contour of the ground on every tile.
		v_ba = v_ba == KIND_SEA ? KIND_SAND : v_ba;
		v_bb = v_bb == KIND_SEA ? KIND_SAND : v_bb;
		zf = v_ba == v_bb ? 0.0 : zf;
	}
#else
	float cx = v_px.x / col_w;
	int ci = int(cx - float(nc) * floor(cx / float(nc))) % nc;
	int v_ba = int(gf(ci, 21) + 0.5);
	int v_bb = int(gf(ci, 22) + 0.5);
	float jb = gf(ci, 23);
	float du = cx - jb;
	du -= float(nc) * floor(du / float(nc) + 0.5);
	float zt = (jb < -1.0e8 || v_ba == v_bb) ? 0.0 : clamp(0.5 + du * col_w / biome_zone, 0.0, 1.0);
	float zf = zt <= 0.0 ? 0.0 : (zt >= 1.0 ? 1.0 : (floor(zt * 5.0) + 0.5) / 5.0);
#endif
	vec3 rk = biome_tone(zf < 0.5 ? v_ba : v_bb, 11);   // r: the rock has strata; g: a rocky biome's height (/ 10,000) from which rock starts at gentler slopes
	// Rock by the ground's steepness, in Art's five hard bands from rock_slope.x to .y (so the green and the rock meet along
	// the slope's contour, stepped); in a rocky biome the rock starts at gentler slopes the higher it is, so the foot stays
	// green only where it is gentle.
	float above = rk.g * 10000.0;
	float g0 = rock_slope.x * (above > 0.0 ? mix(1.0, rock_high, clamp((v_h - above) / above, 0.0, 1.0)) : 1.0);
	float rr = clamp((length(v_grad) - g0) / max(rock_slope.y - g0, 0.01), 0.0, 1.0);
	float rs = rr <= 0.0 ? 0.0 : (rr >= 1.0 ? 1.0 : (floor(rr * 5.0) + 0.5) / 5.0);
	vec3 c = mix(mix(biome_tone(v_ba, tone), biome_tone(v_bb, tone), zf), mix(biome_tone(v_ba, 3 + tone), biome_tone(v_bb, 3 + tone), zf), rs);
	float tk = tone == 0 ? tone_k.x : (tone == 2 ? tone_k.z : tone_k.y);
#ifdef TILE_GROUND
	// crater bands (RenderCraterBands): ground dug more than cb_k.x under its old surface, or heaped that much over it, is its layers alone:
	// no pattern, paving, lane dashes, cracks, rock lines or snow on it (Art's crater-wall-bands.md, the one rule)
	bool cb_heap = cb_on > 1 && v_rubble < -cb_k.x - cb_jitter(v_q);   // the heap a stopped body left: loose earth to an edge as broken as the bands' own
	bool cb_dug = cb_on > 0 && (v_dug > cb_k.x || v_dent > cb_k.x || cb_heap);
#else
	bool cb_dug = false;
#endif
#ifdef TILE_GROUND
	float gb_fwh = fwidth(v_h);   // G2b's strata: before any branch
	bool gb_st = gb_on > 0 && gd_on > 0 && v_s < 0.5 && gb_strata_of(zf < 0.5 ? v_ba : v_bb);   // G2b's bands here: the old lines are left out
#else
	bool gb_st = false;
#endif
	if (rs > 0.5 && rk.r > 0.5 && !gb_st && !cb_dug) {
		// strata lines on the rock: thin dark lines every strata_h of height (antialiased edges only)
		float sb = v_h / strata_h;
		float fw = fwidth(sb);
		float ln = (1.0 - smoothstep(0.0, fw * 1.2, abs(fract(sb + 0.5) - 0.5))) * (1.0 - smoothstep(0.12, 0.3, fw));   // none where the lines would crowd closer than a few pixels
		c = mix(c, c * 0.62, ln);
	}
#ifdef TILE_GROUND
	if (gd_on > 0 && v_s < 0.5 && !cb_dug) {
		vec3 gd_top = mix(mix(biome_tone(v_ba, 0), biome_tone(v_bb, 0), zf), mix(biome_tone(v_ba, 3), biome_tone(v_bb, 3), zf), rs);
		c = gd_pattern(c, zf < 0.5 ? v_ba : v_bb, gd_place, gd_fw, length(v_view.xz), gd_top, tone != 1);   // G2a, Art's cue 1: the healthy ground's pattern
		if (gb_st) {
			c = gb_strata_on(c, zf < 0.5 ? v_ba : v_bb, v_h, gb_fwh);   // G2b, Art's cue 5: the mountains' strata
		}
	}
#endif
	c *= mix(depth_step.x, depth_step.y, floor(clamp(v_back, 0.0, 0.999) * 3.0) * 0.5);   // the band's value by depth, in three hard steps
	// The contrast knobs' measure: the world's light on luminance (a cap after it, as a cap before it), and the biome's own mid tone here.
	float calm_l = max(dot(wl_mul, vec3(0.2126, 0.7152, 0.0722)), 0.05);
	vec3 calm_mid = mix(mix(biome_tone(v_ba, 1), biome_tone(v_bb, 1), zf), mix(biome_tone(v_ba, 4), biome_tone(v_bb, 4), zf), rs);
	if (calm_step > 0.0) {
		c = mix(c, calm_hold(c, calm_mid, 0.5 * calm_step / calm_l), calm_part);   // A: the facets, the rock, its strata and the depth steps within the cap of the mid tone
	}
	// The far land (window 3, Art's value ladder): past ladder_from of the far blend, its biome's three ridges by depth
	// behind the fighter plane in hard steps, nearest the darkest, lit, mid and shade by the same light; hazed below by
	// the ridge's own step. Without the ladder, its own colour shaded as before.
	int lk = -1;
	if (ladder_on && v_s >= ladder_from) {
#ifdef TILE_GROUND
		float zb = v_rad;
#else
		float zb = -v_px.y;
#endif
		lk = zb < ladder_z.x ? 0 : (zb < ladder_z.y ? 1 : 2);
		vec3 ld_n = v_lad_n;
		vec3 ld_f = v_lad_f;
#ifdef TILE_GROUND
		if (shore > 0.0 && v_ba == KIND_SEA) {
			ld_n = biome_tone(KIND_SEA, ladder_row);   // still sea floor after the rule above: it lies deep. Its corners handed over the sand's colours (tile_vertex.gdshaderinc), and here it takes its own
			ld_f = biome_tone(KIND_SEA, ladder_row + 2);
		}
#endif
		c = (lk == 0 ? ld_n : (lk == 1 ? mix(ld_n, ld_f, 0.5) : ld_f)) * (tone == 0 ? ladder_tone.x : (tone == 2 ? ladder_tone.z : ladder_tone.y));
	} else if (!ladder_on) {
		vec3 ld_c = v_col;
#ifdef TILE_GROUND
		if (shore > 0.0 && v_ba == KIND_SEA) {
			ld_c = biome_tone(KIND_SEA, 1);
		}
#endif
		c = mix(c, flat_shade(ld_c, NORMAL, 0.55) * mix(1.2, 0.95, v_back), v_s);   // the far land: its own colour, shaded as before
	}
	float u_deep = max(v_base, v_h);
#ifdef TILE_GROUND
	u_deep = shore > 0.0 ? v_h0 : u_deep;   // (as it was before the fight, or a deep trench in the sand turned to sea floor)
#endif
	if (lk < 0 && u_deep < sea_base) {
		c = mix(sea_floor.rgb * tk, c, v_s);
#ifdef TILE_GROUND
	} else if (v_street > 0.001 && !cb_dug && (street_laid > 0.5 ? v_gs : length(v_grad)) < rock_slope.x && (street_dry < 0.5 || (v_base >= 0.0 && v_wet <= 0.0))) {   // no paint on a slope it would streak down, nor under the sea (TILE_STREET_DRY); laid: the ground's own slope, so a crater's wall or the held ground never uncovers a road
		// (and with street_dry, none on a lake or a river either: World's playtest-1219, a district's stretch ran its road into the water)
		vec2 spx = v_spx;
#else
	} else if (v_street > 0.001) {
		vec2 spx = v_px;
#endif
		vec4 st = street_paint(spx, fwidth(spx.x));
		if (st.a <= 0.0) {
			st = block_paint(spx, fwidth(spx.x));   // between the streets: an avenue, or the district's paved lot
		}
		c = mix(c, st.rgb * tk, st.a * v_street);
	}
#ifdef TILE_GROUND
	// The other towns' paint, by the same tests. Where the match's own line lies through a town, in the depth of its streets, that line's paint is the only one; v_street alone doesn't say so: it goes by the
	// place along the line, and is as strong half a planet to the side.
	if (tp_list > 0 && !cb_dug && v_gs < rock_slope.x && v_base >= 0.0 && v_wet <= 0.0 && (v_street <= 0.001 || v_spx.y > tp_first.x || v_spx.y <= tp_first.y)) {
		vec4 tp_c = tp_paint(normalize(v_q), tp_list, tp_dx, tp_dy);
		c = mix(c, tp_c.rgb * tk, tp_c.a);
	}
#endif
#ifdef TILE_GROUND
	if (cb_dug) {
		// crater bands: the layers, lit by which way the dug face looks (eight flat sides, as Art's crater), the floor darker with its stripes
		vec2 cg = length(v_dg) > 0.02 ? v_dg : v_grad;
		float cbf = floor(atan(cg.y, cg.x) / 0.7853982 + 0.5) * 0.7853982;
		float cbl = dot(-vec2(cos(cbf), sin(cbf)), normalize(sun_dir.xz));
		bool cb_flr = v_dug > cb_k.x && length(cg) < crater_rings.w;
		int cb_face = cbl > 0.35 ? 0 : (cbl < -0.35 ? 2 : 1);
		vec3 lay = cb_heap && v_dug <= cb_k.x ? cb_tone(zf < 0.5 ? v_ba : v_bb, 1, cb_face, false)
				: cb_layers(zf < 0.5 ? v_ba : v_bb, v_dug > cb_k.x ? v_dug : -v_dent, v_h, v_q, cb_face, cb_flr);
		if (cb_flr) {
			float cbz = dot(v_q.xz, vec2(0.83, 0.55)) + 0.35 * tile_tri(v_q.x * 0.31 - v_q.z * 0.17);
			lay *= 1.0 + crater_steps.z * (mod(floor(cbz / crater_steps.w), 3.0) - 1.0);
		}
		c = v_new > 0.0 ? mix(lay, c, v_new) : lay;
	} else
#endif
	if (v_dent < -dent_min) {
#ifdef TILE_GROUND
		vec3 earth;
		if (crater_look > 0.5) {
			// Art's crater: hard edges and flat colour. A wall's tone is which way it faces, in eight flat sides, against the biome's light.
			float cd = -v_dent;
			float cs = length(v_dg);
			float cf = floor(atan(v_dg.y, v_dg.x) / 0.7853982 + 0.5) * 0.7853982;
			float cl = dot(-vec2(cos(cf), sin(cf)), normalize(sun_dir.xz));
			int ct = cl > 0.35 ? 0 : (cl < -0.35 ? 2 : 1);
			earth = mix(biome_tone(v_ba, 6 + ct), biome_tone(v_bb, 6 + ct), zf);
			if (cs < crater_rings.w || cd >= crater_rings.z) {
				// The floor: warm, in flat stripes at slightly different slants.
				float cz = dot(v_q.xz, vec2(0.83, 0.55)) + 0.35 * tile_tri(v_q.x * 0.31 - v_q.z * 0.17);
				earth = mix(biome_tone(v_ba, 8), biome_tone(v_bb, 8), zf) * crater_steps.y * (1.0 + crater_steps.z * (mod(floor(cz / crater_steps.w), 3.0) - 1.0));
			} else if (cd >= crater_rings.y) {
				earth *= crater_steps.x;
			} else if (cd < crater_rings.x + dent_min && cl > 0.0 && calm_crater <= 0.0) {   // (C: no lit lip)
				earth = mix(biome_tone(v_ba, 6), biome_tone(v_bb, 6), zf);   // the lip: only on an edge facing the light
			}
		} else {
			earth = mix(biome_tone(v_ba, 6 + tone), biome_tone(v_bb, 6 + tone), zf);   // a crater's inside: the subsoil (Art), not the surface
		}
#else
		vec3 earth = mix(biome_tone(v_ba, 6 + tone), biome_tone(v_bb, 6 + tone), zf);   // a crater's inside: the subsoil (Art), not the surface
#endif
		if (calm_crater > 0.0) {
			earth = calm_hold(earth, calm_mid, 0.5 * calm_crater / calm_l);   // C: the inside, walls and floor within the cap of the ground's mid tone
		}
		c = v_new > 0.0 ? mix(earth, c, v_new) : earth;
	} else if (v_dent > 0.5 * dent_min) {
		c = mix(c, ejecta.rgb * tk, (v_dent > 2.5 * dent_min ? 0.5 : 0.25) * (1.0 - v_new));   // rubble on the rim, in two hard steps
		if (calm_crater > 0.0) {
			c = calm_hold(c, calm_mid, 0.5 * calm_crater / calm_l);   // C: the rubble too
		}
	}
	if (v_h > snow_from && !cb_dug) {
		c = snow.rgb * tk;   // snow on the peaks: a hard edge
		if (calm_snow > 0.0) {
			// B: at most calm_snow over the lit rock beside it, after the world's light; its hue kept
			vec3 calm_rl = mix(biome_tone(v_ba, 3), biome_tone(v_bb, 3), zf) * tone_k.x;
			float calm_sl = dot(c, vec3(0.2126, 0.7152, 0.0722));
			float calm_top = dot(calm_rl, vec3(0.2126, 0.7152, 0.0722)) + calm_snow / calm_l;
			c = calm_sl > calm_top ? c * (calm_top / calm_sl) : c;
		}
	}
	// The scorch, its glow and the slide cracks: the strip's columns, or with ground scars (gs_on) the store's records where they lie on the planet.
	float f_scorch = v_scorch;
	float f_heat = v_heat;
	float f_crack = v_crack;
#ifdef TILE_GROUND
	float gs_sz = 1.0e9;
	float gs_sb = 0.0;
	bool gs_mark = false;   // the scar's core, edge or fringe drawn here: spared the near ground's one tone, as a crater is by its dent
	bool gs_core = false;   // ... its core or edge: a crack there draws its throat only (Art, crack-tones.md section 6)
	if (gs_on > 0) {
		gs_eval(normalize(v_q), f_scorch, f_heat, f_crack, gs_sz, gs_sb);
	}
	float gs_zz = min(gs_sz, 4.0);
	float gs_fw = fwidth(gs_zz);   // before any branch: derivatives need every pixel of the quad
#endif
	if (f_crack > 0.01 && !cb_dug) {
		vec2 q = v_px / 70.0;
#ifdef TILE_GROUND
		if (crack_planet > 0.5 || gs_on > 0) {
			// F5: the pattern keyed to the planet, as the rubble's stones are: the planet direction (v_q, in 128s) on the cube face its
			// normal is nearest. v_px is the strip's frame, so in a swing the cracks slid across the pavement (Research, 2026-12-16).
			vec3 an = abs(v_q);
			vec3 p3 = v_q * (128.0 / 70.0);
			q = an.x >= an.y && an.x >= an.z ? p3.yz : (an.y >= an.z ? p3.xz : p3.xy);
		}
#endif
		vec2 cell = floor(q);
		vec2 f = fract(q);
		float h1 = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
		float edge = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
		float diag = abs(f.x - f.y * (0.4 + 0.6 * h1));
		float line = 1.0 - smoothstep(0.0, 0.05, min(edge, diag));
		c = mix(c, cracked.rgb, clamp(f_crack, 0.0, 1.0) * (0.3 + 0.7 * line));
	}
	if (v_rubble > 0.01) {
#ifdef TILE_GROUND
		// Stones keyed to the planet, small and close in value: the strip's 45-unit squares read as a checker on a hill face toward the camera.
		float n = floor(fract(sin(dot(floor(v_q * (128.0 / rubble_cell.x)), vec3(41.3, 289.1, 113.7))) * 43758.5453) * 3.0) * 0.5;   // three hard steps
		c = mix(c, rubble.rgb * (1.0 + rubble_cell.y * (n - 0.5)), clamp(v_rubble / rubble_tint_h, 0.0, 1.0) * 0.9);
#else
		vec2 q = v_px / 45.0;
		float n = fract(sin(dot(floor(q), vec2(41.3, 289.1))) * 43758.5453);
		c = mix(c, rubble.rgb * (0.8 + 0.4 * n), clamp(v_rubble / rubble_tint_h, 0.0, 1.0) * 0.9);
#endif
	}
	// A groove chars as it cools: under a fresh glow the ground keeps its own colour, so a beam's burn does not turn a
	// broad strip of ground dark in one tick.
	float fresh = smoothstep(char_fresh.x, char_fresh.y, f_heat);
	// A beam's scar (Art's damage language): a flat band in the biome's scar colour, a thin edge in its edge colour.
	float sc = clamp(f_scorch * 1.1, 0.0, 0.92) * char_gain * (1.0 - fresh) * (1.0 - v_new);
	// The band is where the burn passes scar_band.y; its edge a rim of scar_band.x pixels just inside the band's border, so a
	// faded scar narrows and goes, and never turns into a wide pale band.
#ifdef TILE_GROUND
	if (crater_look > 0.5) {
		if (gs_on > 0) {
			// ground scars: the nearest run's band, as below from the column, from where the run lies on the planet
			if (!cb_dug && gs_zz < 1.0 + scar_look.w && clamp(gs_sb * 1.1, 0.0, 0.92) * char_gain * (1.0 - fresh) * (1.0 - v_new) > scar_band.y) {
				gs_mark = true;
				gs_core = gs_zz < 1.0;
				if (gs_zz < 1.0) {
					if (gs_zz > 1.0 - gs_fw * scar_band.x) {
						c = mix(biome_tone(v_ba, 10), biome_tone(v_bb, 10), zf);
					} else {
						float gst = dot(v_q.xz, vec2(0.83, 0.55)) + 0.35 * tile_tri(v_q.x * 0.31 - v_q.z * 0.17);
						c = mix(biome_tone(v_ba, 9), biome_tone(v_bb, 9), zf) * (1.0 + crater_steps.z * (mod(floor(gst / crater_steps.w), 3.0) - 1.0));
					}
				} else {
					c *= scar_fringe;
				}
			}
		} else if (v_scorch > 0.0) {
		// Art's scar: read by the pixel from the column, so it's as narrow as the look wants and not as wide as the mesh's corners say.
		float scx = v_px.x / col_w;
		int sci = int(scx - float(nc) * floor(scx / float(nc))) % nc;
		float sleft = mix(texelFetch(scar_tex, ivec2(sci, 0), 0).r, texelFetch(scar_tex, ivec2((sci + 1) % nc, 0), 0).r, fract(scx));
		if (sleft > 0.0 && clamp(gh(sci, 0) * 1.1, 0.0, 0.92) * char_gain * (1.0 - fresh) * (1.0 - v_new) > scar_band.y) {
			float sside = v_px.y > 0.0 ? 13.0 : 0.0;   // each side its own outline
			// The burn's own width, without a slide's trench, which jumps from column to column.
			float sg0 = groove_w0 + groove_wp * clamp((gh(sci, 0) - groove_i0) / groove_ip, groove_pmin, groove_pmax);
			float sg1 = groove_w0 + groove_wp * clamp((gh((sci + 1) % nc, 0) - groove_i0) / groove_ip, groove_pmin, groove_pmax);
			// Stronger beams burn wider: the look's width is the strongest beam's, a weak one's a little over half of it.
			float spn = clamp((clamp((gh(sci, 0) - groove_i0) / groove_ip, groove_pmin, groove_pmax) - groove_pmin) / max(groove_pmax - groove_pmin, 0.001), 0.0, 1.0);
			float swid = mix(sg0, sg1, fract(scx)) * scar_look.x * (0.55 + 0.45 * spn) * sleft * (1.0 + scar_look.y * tile_tri((scx + sside) * scar_look.z));
			float sz = abs(v_px.y) / max(swid, 1.0);
			if (sz < 1.0) {
				if (sz > 1.0 - fwidth(sz) * scar_band.x) {
					c = mix(biome_tone(v_ba, 10), biome_tone(v_bb, 10), zf);
				} else {
					float sst = dot(v_q.xz, vec2(0.83, 0.55)) + 0.35 * tile_tri(v_q.x * 0.31 - v_q.z * 0.17);
					c = mix(biome_tone(v_ba, 9), biome_tone(v_bb, 9), zf) * (1.0 + crater_steps.z * (mod(floor(sst / crater_steps.w), 3.0) - 1.0));
				}
			} else if (sz < 1.0 + scar_look.w) {
				c *= scar_fringe;
			}
		}
		}
	} else if (sc > scar_band.y) {
		float rim = fwidth(sc) * scar_band.x;
		c = mix(biome_tone(v_ba, sc > scar_band.y + rim ? 9 : 10), biome_tone(v_bb, sc > scar_band.y + rim ? 9 : 10), zf);
	}
#else
	if (sc > scar_band.y) {
		float rim = fwidth(sc) * scar_band.x;
		c = mix(biome_tone(v_ba, sc > scar_band.y + rim ? 9 : 10), biome_tone(v_bb, sc > scar_band.y + rim ? 9 : 10), zf);
	}
#endif
#ifdef TILE_GROUND
	// One tone in front of the plane: its big facets, close to the lens, are a swing's flash (docs/camera/swing-view.md). Marks keep their colours.
	if (cb_dug) {
		// crater bands: dug ground keeps its layers (the one tone and the floor lift below ramp in by depth: a smooth fade, Art's look check)
	} else if (fore_relief > 0.5) {
		// Coming in over fore_tone_ramp of depth, at fore_tone_k of the colour, a mark's spare fading in: no line across a crater at the plane.
		if (fore_tone > 0.5 && v_pv.y > 0.0 && v_rubble <= 0.01 && f_crack <= 0.01 && !gs_mark) {
			float fore_w = fore_tone_k * smoothstep(0.0, fore_tone_ramp, v_pv.y) * (1.0 - smoothstep(0.5 * dent_min, dent_min, abs(v_dent)));
			c = mix(c, mix(biome_tone(v_ba, 2), biome_tone(v_bb, 2), zf), fore_w);
		}
	} else if (fore_tone > 0.5 && v_pv.y > 0.0 && abs(v_dent) < dent_min && v_rubble <= 0.01 && f_crack <= 0.01 && !gs_mark) {
		c = mix(biome_tone(v_ba, 2), biome_tone(v_bb, 2), zf);   // the biome's shade colour (Art: docs/art/tile-ground-look.md)
	}
#endif
#ifdef TILE_GROUND
	if (near_floor > 0.5 && !cb_dug) {
		// The near ground's darkest step lifted (RenderLook.NEAR_FLOOR): no darker than near_floor_k of its own mid tone's value, the
		// subsoil's inside a crater, hue kept. In front of the fighter plane, ramped out over near_floor_band behind it.
		float nf_w = smoothstep(-near_floor_band, 0.0, v_pv.y);
		if (nf_w > 0.0) {
			int nf_t = v_dent < -dent_min ? 7 : 1;
			vec3 nf_mid = mix(biome_tone(v_ba, nf_t), biome_tone(v_bb, nf_t), zf);
			float nf_lm = dot(nf_mid, vec3(0.2126, 0.7152, 0.0722)) * near_floor_k;
			float nf_lc = dot(c, vec3(0.2126, 0.7152, 0.0722));
			if (nf_lc < nf_lm) {
				c = mix(c, clamp(c * (nf_lm / max(nf_lc, 0.004)), vec3(0.0), vec3(1.0)), nf_w);
			}
		}
	}
#endif
#ifdef TILE_GROUND
	if (gc_on > 0 && v_s < 0.5 && !cb_dug) {
		// G1: cracks in the ground's own pixels; their tones by Art's formula from this ground's own rows (rock, ground or subsoil by its style)
		int gc_pid = zf < 0.5 ? v_ba : v_bb;
		int gc_st = gc_style_of(gc_pid);
		int gc_sh = gc_st <= 2 ? 5 : (gc_st <= 4 ? 2 : 8);
		int gc_li = gc_st <= 2 ? 3 : (gc_st <= 4 || gc_st == 8 ? 0 : 6);
		c = gc_apply(c, normalize(v_q), gd_place, gd_fw, max(gd_fw.x, gd_fw.y), gs_core ? 0.0 : v_pv.y, gc_pid, biome_tone(gc_pid, gc_sh), biome_tone(gc_pid, gc_li), biome_tone(gc_pid, 1), biome_tone(gc_pid, 7), biome_tone(gc_pid, 8), biome_tone(gc_pid, 0));
	}
#endif
	c = c * wl_mul + wl_add;   // the world's light; the lane cue, the pair's mark and a groove's glow below are never dimmed
#ifdef TILE_GROUND
	if (cb_dug) {
		c = cb_floor_lift(c);   // crater bands: Art's floor, measured after the light
	}
#endif
#ifdef TILE_GROUND
	// Ice above the water (World's fine ids 5 and 6): a low sun would clip Art's warm white to the brightest thing in the frame, above a beam. Its hue stays.
	if (v_h > sea_base && (v_ba == 5 || v_ba == 6 || v_bb == 5 || v_bb == 6)) {
		c *= min(1.0, ice_cap / max(max(c.r, c.g), max(c.b, 0.001)));
	}
#endif
	if (calm_run.x > 0.0 && lk < 0) {
		// a thrown fighter is going fast: the ground's light and dark closer together (RenderLook.CALM_THROW). Last, on the colour as it's drawn: the near ground's floor and the light have been
		float calm_ry = dot(c, vec3(0.2126, 0.7152, 0.0722));
		float calm_to = mix(calm_ry, mix(calm_run.y, calm_own.x * dot(calm_mid, vec3(0.2126, 0.7152, 0.0722)), calm_own.y * calm_fall) * calm_l, calm_run.x);
		c *= mix(calm_to, min(calm_to, calm_ry), calm_fall) / max(calm_ry, 0.004);   // its hue kept
	}
	if (calm_pace.x > 0.0 && lk < 0) {
		float calm_sand = mix(biome_tone(v_ba, 11).b, biome_tone(v_bb, 11).b, zf);   // over a border as the colours go
		float calm_far = mix(calm_pace.x, calm_pace.y, calm_sand);
		float calm_py = dot(c, vec3(0.2126, 0.7152, 0.0722));
		float calm_aim = dot(calm_mid, vec3(0.2126, 0.7152, 0.0722));
		calm_aim = mix(calm_aim, mix(calm_run.y, calm_own.x * calm_aim, calm_own.y * calm_fall), min(calm_run.x * 1.25, 1.0));   // under a throw's own calm: toward the tone that one goes to
		float calm_up = mix(calm_py, calm_aim * calm_l, calm_far) / max(calm_py, 0.004);
		c *= calm_up;
		if (calm_sand > 0.0 && calm_up > 1.0 && (cb_dug || v_dent < -dent_min)) {
			// dug earth in sand, lifted that far, came out as orange as the mesas: a duller brown, as bright as it was (squares stand in for light)
			float calm_was = dot(c * c, vec3(0.2126, 0.7152, 0.0722));
			c = mix(vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), c, 1.0 - 0.4 * calm_sand * min((calm_up - 1.0) * 2.0, 1.0));
			c *= sqrt(calm_was / max(dot(c * c, vec3(0.2126, 0.7152, 0.0722)), 0.0001));
		}
	}
#ifdef TILE_GROUND
	vec4 cue = lane_cue_at(v_pv, fwidth(v_pv.y));
#else
	vec4 cue = lane_cue_at(v_px, fwidth(v_px.y));
#endif
	c = mix(c, cue.rgb, cue.a);
#ifdef TILE_GROUND
	c = pair_mark_on(c, v_pv, fwidth(v_pv.y));
#else
	c = pair_mark_on(c, v_px, fwidth(v_px.y));
#endif
	float hh = clamp(f_heat, 0.0, 1.6);
	vec3 glow = mix(heat_lo.rgb, heat_hi.rgb, clamp(hh - 0.6, 0.0, 1.0));
	// The glow's tint comes in gently at low heat (a weak beam's groove is a faint red, not a dark one, at first).
	float opened = 1.0 - v_new;   // a new crater's glow comes with its opening too
	c = mix(c, glow, smoothstep(0.2, 1.0, hh) * 0.85 * heat_gain * opened) + glow * max(0.0, hh - 1.0) * 0.6 * heat_gain * heat_gain * opened;
#ifdef TILE_GROUND
	if (gm_view > 0) {
		c = gm_debug(c, normalize(v_q));   // G0's developer look (page word gmarkview, local only)
	}
#endif
	// Aerial perspective: hazing toward the horizon, the ground takes the sky's colour in its own direction.
#ifdef TILE_GROUND
	if (gb_on > 0 && lk < 0) {
		// G2b, Art's cue 3: the near land's haze in five hard steps by ground distance behind the fighters' plane, toward the horizon band (never
		// darker than the ground's own base tone in this light); the far edge still goes into the sky as before (haze_parts' y)
		vec3 gb_base = mix(biome_tone(v_ba, 1), biome_tone(v_bb, 1), zf) * wl_mul + wl_add;
		ALBEDO = mix(mix(c, gb_toward(sky_horizon.rgb, gb_base), gb_haze(-v_pv.y)), sky_color(elevation(v_view)), haze_parts(v_view, -v_wz, fog_far).y);
	} else {
		ALBEDO = lk >= 0 ? haze_step(c, v_view, -v_wz, fog_far, lk == 0 ? ladder_haze.x : (lk == 1 ? ladder_haze.y : ladder_haze.z)) : haze_ground(c, v_view, -v_wz, fog_far);   // the haze by depth (skycol.gdshaderinc); the far land's in its ridges' steps
	}
#else
	ALBEDO = lk >= 0 ? haze_step(c, v_view, -v_wz, fog_far, lk == 0 ? ladder_haze.x : (lk == 1 ? ladder_haze.y : ladder_haze.z)) : haze_ground(c, v_view, -v_wz, fog_far);   // the haze by depth (skycol.gdshaderinc); the far land's in its ridges' steps
#endif
#endif
}
