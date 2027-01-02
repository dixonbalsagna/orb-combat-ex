// The tile ground's vertex stage (RenderTileGround; terrain_tile.gdshader). A tile is an instance: its face's axes and its place on
// the face (s, t, size), its layer and the data's level, its morph (tile_read.gdshaderinc). A mesh finer than the data keeps the ground the
// sim will stand on. What lies on the ground today (craters, scorch, streets, a groove's heat) still comes from the strip's own rows, read at
// this vertex's place in the strip's frame.
#include "res://render/shaders/tile_read.gdshaderinc"
#include "res://render/shaders/ground_borders.gdshaderinc"
#include "res://render/shaders/town_paint.gdshaderinc"
varying vec2 v_uv;
varying float v_layer;   // with kind_edge on, the data's level rides on it in sixteenths: the fragment needs it, and it saves a varying
varying float v_rad;
varying float v_h0;      // the ground's height without the near bowls; with shore on, as it was before the fight dug it (raised ground counts as it stands)
varying vec2 v_pv;
varying float v_wet;     // a lake's or a river's depth here (RenderTileField.WET_STEP)
varying float v_dug;     // crater bands: how far under its old surface the ground here stands (the bowls, the marks), units
varying vec2 v_dg;       // a crater's own slope here, without the land's: which way its wall faces
uniform float crack_planet = 0.0;   // F5 (RenderTileGround.crack_planet): the paving cracks keyed to the planet, not the strip
varying vec3 v_q;        // the planet's direction, in nodes: what a border's wander is keyed to, so it stays with the land
uniform float street_laid = 0.0;   // RenderTileGround.street_laid (docs/rendering/pending/streets-laid): the streets painted on the line they were laid on,
uniform vec3 laid_p = vec3(1.0, 0.0, 0.0);   // ... World's read of that line (WorldLanes.laid, S.frame0): its point at x0, its heading, its side (z above 0
uniform vec3 laid_t = vec3(0.0, 1.0, 0.0);   // toward the camera), x0 and its radius; sent once a match: a turn sends nothing
uniform vec3 laid_n = vec3(0.0, 0.0, 1.0);
uniform float laid_x0 = 0.0;
uniform float laid_r = 1.0;
varying vec2 v_spx;      // ... this point's place along and across that line (the strip's frame, v_px, with the switch off)
varying float v_gs;      // the ground's own slope here, before the bowls, the marks and the hold: the street paint's test
varying float v_town;    // which list of towns reaches this tile (town_paint.gdshaderinc), the same at every corner; 0: none

// A straight-sided wave, -1 to 1: a border wanders in straight runs, as the flat look draws an edge.
float tile_tri(float x) {
	return abs(fract(x * 0.37) * 2.0 - 1.0) * 2.0 - 1.0;
}

void vertex() {
	vec3 dir;
	float skirt;
	float h;
	float wet_n;
	ivec2 ic;
	int layer;
	float dist;
	vec2 st;
	float dsize;
	float fl_l;
	float fl_d;
	vec3 n = MODEL_MATRIX[0].xyz;
	vec3 u = MODEL_MATRIX[1].xyz;
	vec3 wv = MODEL_MATRIX[2].xyz;
	vec2 own;
	int own_layer;
	if (tile_rims > 0.5) {
		tile_point(MODEL_MATRIX, INSTANCE_CUSTOM, UV, n, u, wv, own, own_layer, dir, skirt, h, wet_n, ic, layer, dist, st, dsize, fl_l, fl_d);
	} else {
		tile_node(MODEL_MATRIX, INSTANCE_CUSTOM, UV, dir, skirt, h, wet_n, ic, layer, dist, st, dsize, fl_l, fl_d);
		own = vec2(ic);
		own_layer = layer;
	}
	// The slope, by the strip frame's own axes, so its light stays with the land: a solid thing under a fixed sun.
	float cell = dsize / 25.0;
	vec2 c0 = tile_chart(dir, hdp, sdp, pvp);
	vec2 cs = tile_chart(tile_dir(n, u, wv, st + vec2(cell, 0.0)), hdp, sdp, pvp) - c0;
	vec2 ct = tile_chart(tile_dir(n, u, wv, st + vec2(0.0, cell)), hdp, sdp, pvp) - c0;
	// Over a canonical cell on the sub-node tiles: their nodes lie on its flat triangles, and a one-node slope would jump at each triangle's edge.
	int span = max(int(1.0 / (6.0 * dsize) + 0.5), 1);
	ivec2 sa = min(ivec2(span), ivec2(27) - ic);
	ivec2 sb = min(ivec2(span), ic);
	float hs = (tile_h(ic + ivec2(sa.x, 0), layer) - tile_h(ic - ivec2(sb.x, 0), layer)) / float(max(sa.x + sb.x, 1));
	float ht = (tile_h(ic + ivec2(0, sa.y), layer) - tile_h(ic - ivec2(0, sb.y), layer)) / float(max(sa.y + sb.y, 1));
	float det = cs.x * ct.y - cs.y * ct.x;
	if (fl_n > 0 && (tile_rims > 0.5 ? dsize * tile_l0 < 1.5 : INSTANCE_CUSTOM.a >= 16.0)) {
		// The new craters' level floors (tile_floor) in the slope as in the height, over the same nodes the tile's own slope is read over: it's lit as it will be once the tile has them.
		float fl_sp = float(span);
		float fl_ds = (tile_dug(ic + ivec2(sa.x, 0), layer) - tile_dug(ic - ivec2(sb.x, 0), layer)) / float(max(sa.x + sb.x, 1)) * fl_sp;
		float fl_dt = (tile_dug(ic + ivec2(0, sa.y), layer) - tile_dug(ic - ivec2(0, sb.y), layer)) / float(max(sa.y + sb.y, 1)) * fl_sp;
		float fl_g = tile_groove(ic, layer);
		float fl_gs = (tile_groove(ic + ivec2(sa.x, 0), layer) - tile_groove(ic - ivec2(sb.x, 0), layer)) / float(max(sa.x + sb.x, 1)) * fl_sp;
		float fl_gt = (tile_groove(ic + ivec2(0, sa.y), layer) - tile_groove(ic - ivec2(0, sb.y), layer)) / float(max(sa.y + sb.y, 1)) * fl_sp;
		vec2 fl_os = vec2(cell * fl_sp, 0.0);
		vec2 fl_ot = vec2(0.0, cell * fl_sp);
		float fl_h = h - fl_l;
		float fl_s = tile_floor(tile_dir(n, u, wv, st + fl_os), fl_h + hs * fl_sp, max(fl_d + fl_ds, 0.0), max(fl_g + fl_gs, 0.0)) - tile_floor(tile_dir(n, u, wv, st - fl_os), fl_h - hs * fl_sp, max(fl_d - fl_ds, 0.0), max(fl_g - fl_gs, 0.0));
		float fl_t = tile_floor(tile_dir(n, u, wv, st + fl_ot), fl_h + ht * fl_sp, max(fl_d + fl_dt, 0.0), max(fl_g + fl_gt, 0.0)) - tile_floor(tile_dir(n, u, wv, st - fl_ot), fl_h - ht * fl_sp, max(fl_d - fl_dt, 0.0), max(fl_g - fl_gt, 0.0));
		hs += fl_s / (2.0 * fl_sp);
		ht += fl_t / (2.0 * fl_sp);
	}
	v_grad = abs(det) > 1.0e-3 ? vec2(hs * ct.y - ht * cs.y, ht * cs.x - hs * ct.x) / det : vec2(0.0);
	v_gs = length(v_grad);
	// The bowls near the camera, and their slope by the same chart.
	float bw0 = 0.0;
	vec2 bg = vec2(0.0);
	if (cb_n > 0) {
		bw0 = tile_bowls(dir);
		float bs = tile_bowls(tile_dir(n, u, wv, st + vec2(cell, 0.0))) - bw0;
		float bt = tile_bowls(tile_dir(n, u, wv, st + vec2(0.0, cell))) - bw0;
		bg = abs(det) > 1.0e-3 ? vec2(bs * ct.y - bt * cs.y, bt * cs.x - bs * ct.x) / det : vec2(0.0);
		v_grad += bg;
	}
	float sl = far_weight(dist);
	int pid = tile_kind(ic, layer);
	if (shore > 0.0 && pid == KIND_SEA) {
		pid = KIND_SAND;   // the far land mixes its corners' colours over a triangle: a corner of sea floor hands over the sand's, or its own ran up the beach. Where it lies deep the fragment takes its own back
	}
	v_col = biome_tone(pid, 1);
	v_lad_n = biome_tone(pid, ladder_row);
	v_lad_f = biome_tone(pid, ladder_row + 2);
	v_desert = 0.0;
	v_base = h;
	v_s = sl;
	v_uv = own;
	v_layer = float(own_layer) + (kind_edge > 0 ? floor(INSTANCE_CUSTOM.a / 16.0) / 16.0 : 0.0);
	v_rad = dist;
	v_h0 = h;
	v_wet = wet_n;
	v_q = dir * globe_r / 128.0;
	// The strip's frame: this point's place along the line, and its depth, as the strip's rows have them.
	float z0 = asin(clamp(dot(dir, sd0), -1.0, 1.0)) * globe_r;
	float xr = atan(dot(dir, hd0), dot(dir, pv0)) * globe_r;
	float xw = strip_x + xr;
	xw -= world_w * floor(xw / world_w);
	int ci = int(xw / col_w) % nc;
	v_px = vec2(xw, z0);
	// The streets where World laid them (World's docs/world/road-paint.md): every district lies on the line at the match's start (WorldLanes.laid),
	// so the paint reads this point's place along and across that line, as World gives it: z = r asin(q . n), x = x0 + r atan2(q . t, q . p),
	// wrapped. In the strip's frame it stayed on the line while the turntable turned it: over new country, along the heading, sliding up to 9 units
	// a frame in a swing.
	v_spx = v_px;
	if (street_laid > 0.5) {
		float xl = laid_x0 + laid_r * atan(dot(dir, laid_t), dot(dir, laid_p));
		v_spx = vec2(xl - world_w * floor(xl / world_w), laid_r * asin(clamp(dot(dir, laid_n), -1.0, 1.0)));
	}
	v_dent = 0.0;
	v_dg = bg;
	v_scorch = 0.0;
	v_heat = 0.0;
	v_crack = 0.0;
	v_rubble = 0.0;
	v_new = 0.0;
	float z_abs = abs(z0);
	if (z_abs <= -z_band_back + 0.5) {
		// The marks' own offset and slope (craters, furrows, a groove, rubble). Not ground4's slope: that is the strip terrain's ground after
		// its own foreground cap (fore_fall), which in front of the line moved with the camera and changed column to column.
		float g_closed;
		vec3 go = ground_offset4(ci, xw, z0, g_closed);
		h += go.x;
		v_dent = go.x;
		v_grad += go.yz;
		v_dg += go.yz;
		float gw = groove_half_at(ci);
		float gt = clamp(1.0 - z0 * z0 / (gw * gw), 0.0, 1.0);
		v_scorch = gh(ci, 0) * gt;
		v_heat = gh(ci, 1) * gt;
		v_crack = gf(ci, 15) * gt;
		v_rubble = rubble_at(ci, z0);
		v_new = crater_new(ci, xw, z0, calm_ease > 0.0 ? crater_calm_s : crater_open_s);
	}
	// The rubble's colour from World's heap records (docs/rendering/pending/rubble-colour): the tiles carry its height (WorldStore.rubbleAt) in
	// the ids' fourth channel, down from 255 in RenderTileField.RUB_STEP (3) units; with the records on, S.rubble's strip is empty. Under 128 the
	// channel is what the marks dug instead, in DUG_STEP (4) units (crater bands).
	float ia = floor(tile_id(ic, layer).a * 255.0 + 0.5);
	v_rubble = max(v_rubble, ia >= 128.0 ? (255.0 - ia) * 3.0 : 0.0);
	if (cb_on > 1 && ia >= 128.0 && ia < 192.0) {
		v_rubble = (ia - 191.0) * 3.0;   // with RenderSlideHeap on: below 0, the loose earth a stopped body left (RenderTileField._mark_byte)
	}
	h += bw0;
	v_dent += bw0;
	v_dug = max(-v_dent, 0.0) + (ia < 128.0 ? (128.0 - ia) * 4.0 : 0.0) + max(-fl_l, 0.0);   // (a new level floor's share: the tile's byte will have it)
	if (shore > 0.0) {
		v_h0 += (ia < 128.0 ? (128.0 - ia) * 4.0 : 0.0) - min(fl_l, 0.0) + max(v_dent, 0.0);   // which ground lies here was settled before the fight: a trench in the sand isn't sea floor, however deep, and a rim or a heap over the water isn't either
	}
	if (cb_n > 0) {
		// A new bowl's colours come with its opening where it lies (the store's craters aren't in the strip's rows: GroundField.held).
		bool bany;
		float bk = bowl_new(dir, calm_ease > 0.0 ? crater_calm_s : crater_open_s, calm_ease, bany);
		if (bany) {
			v_new = v_new > 0.0 ? min(v_new, bk) : bk;
		}
	}
	v_street = street_n > 0 ? street_weight(v_spx.x) : 0.0;
	v_town = tp_n > 0 ? tp_list_of(MODEL_MATRIX[0].xyz, MODEL_MATRIX[3].xyz) : 0.0;
	vec2 p = tile_chart(dir, hd, sd, pv);
	v_pv = vec2(strip_x + p.x, p.y);
	v_back = clamp((z_front - p.y) / (z_front - z_band_back), 0.0, 1.0);
	float y = tile_held(h, p, dir);   // the real bed under the sea and a lake: the water sheet lies over it (water_tile.gdshader)
	if (fore_relief > 0.5) {
		v_grad *= 1.0 - clamp((h - y) / fore_flat_span, 0.0, 1.0);   // held under the sight line: lit flatter the more it is held, so no lit corner beside a flat one
	} else if (y < h - 0.5) {
		v_grad = vec2(0.0);   // held under the sight line: lit as the flat ground it is drawn as, not as the slope it was
	}
	v_h = y;
	y -= skirt * mod(INSTANCE_CUSTOM.a, 16.0) * 100.0;   // (RenderLook.TILE_SKIRT_UNIT)
	float rr = globe_r + y;
	vec4 bw = vec4(rr * dot(dir, hd), rr * dot(dir, pv) - globe_r, rr * dot(dir, sd), 1.0);
	v_view = bw.xyz - INV_VIEW_MATRIX[3].xyz;
	v_wz = bw.z;
	NORMAL = normalize(vec3(-v_grad.x, 1.0, -v_grad.y));
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * bw);
#ifdef RIM_READ
	vec3 rim_bits;
	POSITION = rim_pixel(bw.xyz, UV2, INSTANCE_ID, PROJECTION_MATRIX[1][1], rim_bits);
	POINT_SIZE = 1.0;
	v_bits = rim_bits;
#endif
}
