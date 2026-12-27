
#include "res://render/shaders/color.gdshaderinc"
#include "res://render/shaders/bend.gdshaderinc"
#ifdef TILE_GROUND
uniform sampler2D biome_pal : source_color, filter_nearest, repeat_disable;
#else
#include "res://render/shaders/ground.gdshaderinc"
#endif
#include "res://render/shaders/skycol.gdshaderinc"

uniform vec3 wl_mul = vec3(1.0);   // the world's light, as the trees take it
uniform vec3 wl_add = vec3(0.0);
uniform float fog_far = 12000.0;
uniform float cover_cam_x = 0.0;   // this pane's camera x: a copy stands at k x the arena's length less it (planet_view.gd)
uniform int cover_row = 12;        // RenderBiomeLook.COVER_ROW
uniform int fixed_row = 31;        // RenderBiomeLook.FIXED_ROW: the fixed tones (a vertex's COLOR.b 1: Art's shell), the same in every biome
uniform vec4 tone_light : source_color = vec4(1.0, 0.965, 0.878, 1.0);   // RenderCoverMeshes.TONE_LIGHT and TONE_DARK (Art's lite() and dark())
uniform vec4 tone_dark : source_color = vec4(0.047, 0.039, 0.078, 1.0);
uniform vec4 char_col : source_color = vec4(0.173, 0.149, 0.133, 1.0);   // RenderCoverMeshes.CHAR_COLOUR: a burning crown
uniform float calm_snow = 0.0;   // B of the contrast knobs (RenderLook.CALM_SNOW, under Reduce flashing only): a white accent at most this over the lit vegetation
uniform vec3 calm_town = vec3(0.0);   // PlanetView._calm_cover, with Reduce flashing on while the view moves fast: how much what stands behind the fighters' line (x) and in front (y) comes down toward one tone: the ground's (z, before the world's light) low down, midway from there to the sky's high up, and never brighter than the ground's
uniform vec2 calm_tall = vec2(120.0, 400.0);   // RenderLook.CALM_TALL: ... low down, and high up
uniform float calm_cover = 0.045;   // RenderLook.CALM_COVER: ... to this over it in luminance at most
uniform vec2 calm_pace = vec2(0.0);   // run_calm: how far what is low goes toward its ground's middle tone, up or down; y: on sand (PlanetView.set_pace); of a tree only calm_wood
uniform vec2 calm_wood = vec2(0.75, 0.45);   // RenderLook.RUN_CALM_WOOD: the wood of RenderCoverMeshes.CALM_WOODS goes x of that way, and loses y of its colour on it
uniform float prop_sink = 0.0;     // RenderProps.FOOT_SINK: how far a prop's foot may sink on a slope, a share of its height

varying vec3 v_col;
varying vec3 v_view;
varying float v_wz;
varying float v_up;     // the shape's height share here (Art's frame: 0 at the foot, 1 at the top)
varying float v_calm;   // ... that tone
varying vec2 v_pace;   // calm_pace here: how far, and that tone
varying float v_wood;   // ... and how much of its colour it loses on the way: wood alone
varying float v_burn;   // a burning tree's burn step; 0 for the cover

void vertex() {
	v_up = VERTEX.y;
	v_burn = INSTANCE_CUSTOM.b;
#ifndef TILE_GROUND   // on the tile ground the foot is in the instance's place, and a crater takes a shape by the CPU (RenderTileField)
	// The foot's place on the band (any copy reads the same: the band repeats with the arena's length).
	float x = MODEL_MATRIX[3].x + cover_cam_x;
	float z = MODEL_MATRIX[3].z;
	float xm = x - world_w * floor(x / world_w);
	int i = int(xm / col_w) % nc;
	vec4 g = ground4(i, xm, z, false, 0.0);
	float foot = INSTANCE_CUSTOM.g > 0.5 ? max(g.x, 0.0) : g.x;
	if (INSTANCE_CUSTOM.a > 1.5 && INSTANCE_CUSTOM.g < 0.5) {
		// a match's prop on a slope: its foot (a less 1 each side, in units) goes down to the lowest ground under it, by at most prop_sink of its height
		float hw = INSTANCE_CUSTOM.a - 1.0;
		float xl = xm - hw;
		xl -= world_w * floor(xl / world_w);
		float xr = xm + hw;
		xr -= world_w * floor(xr / world_w);
		float lo = min(ground4(int(xl / col_w) % nc, xl, z, false, 0.0).x, ground4(int(xr / col_w) % nc, xr, z, false, 0.0).x);
		foot = max(min(foot, lo), foot - prop_sink * length(MODEL_MATRIX[1].xyz));
	}
	VERTEX.y += foot / length(MODEL_MATRIX[1].xyz);
	VERTEX = g.w < -dent_min && INSTANCE_CUSTOM.a < 0.5 ? vec3(0.0) : VERTEX;   // inside a crater: gone (all its corners meet); a match's prop (INSTANCE_CUSTOM.a 1, prop_view.gd) stands, as it does in the sim
#endif
	int b = int(INSTANCE_CUSTOM.r * 32.0);
	int slot = int(COLOR.r * 16.0);
	float tone = (COLOR.g - 0.5) * 2.0;
	vec3 c = texelFetch(biome_pal, ivec2(b, (COLOR.b > 0.5 ? fixed_row : cover_row) + slot), 0).rgb;
	v_col = tone >= 0.0 ? mix(c, tone_light.rgb, tone) : mix(c, tone_dark.rgb, -tone);
	if (calm_snow > 0.0 && slot == 10 && COLOR.b <= 0.5) {
		// B: the accent when it's white (spruce snow, snow patches, not a flower or the lava's glow), at most calm_snow over the lit vegetation
		// after the world's light; its hue kept.
		float calm_mx = max(v_col.r, max(v_col.g, v_col.b));
		if (calm_mx > 0.0 && (calm_mx - min(v_col.r, min(v_col.g, v_col.b))) / calm_mx < 0.25) {
			vec3 calm_lw = vec3(0.2126, 0.7152, 0.0722);
			float calm_top = dot(texelFetch(biome_pal, ivec2(b, cover_row), 0).rgb, calm_lw) + calm_snow / max(dot(wl_mul, calm_lw), 0.05);
			float calm_y = dot(v_col, calm_lw);
			v_col = calm_y > calm_top ? v_col * (calm_top / calm_y) : v_col;
		}
	}
	v_pace = vec2(0.0);
	v_wood = 0.0;
	bool wood = COLOR.a > 0.1 && COLOR.a < 0.5;   // RenderCoverMeshes.WOOD_MARK
	if (calm_pace.x > 0.0 && (COLOR.a > 0.5 || wood)) {   // no other tree, and none of it high up, against the sky
		v_pace = vec2(mix(calm_pace.x, calm_pace.y, texelFetch(biome_pal, ivec2(b, 11), 0).b) * (1.0 - smoothstep(calm_tall.x, calm_tall.y, v_up * length(MODEL_MATRIX[1].xyz))), dot(texelFetch(biome_pal, ivec2(b, 1), 0).rgb * wl_mul, vec3(0.2126, 0.7152, 0.0722)));
		v_wood = wood ? v_pace.x * calm_wood.y : 0.0;
		v_pace.x *= wood ? calm_wood.x : 1.0;
	}
	v_calm = 0.0;
	if (calm_town.x + calm_town.y > 0.0) {
		float calm_g = calm_town.z * max(dot(wl_mul, vec3(0.2126, 0.7152, 0.0722)), 0.05);
		// a rock, a bush and a tree's foot stand against the ground, a crown against the sky as well
		v_calm = min(calm_g, mix(calm_g, 0.5 * (calm_g + sky_tone()), smoothstep(calm_tall.x, calm_tall.y, v_up * length(MODEL_MATRIX[1].xyz))));
	}
	vec4 bw = bent_world(MODEL_MATRIX, VERTEX);
	v_view = bw.xyz - INV_VIEW_MATRIX[3].xyz;
	v_wz = bw.z;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * bw);
}

void fragment() {
	bool burnt = v_burn > 0.0 && v_up > 1.0 - v_burn;
	vec3 c = burnt ? char_col.rgb : v_col;   // a hard line: no gradient
	c = c * wl_mul + wl_add;
	float calm_k = mix(calm_town.x, calm_town.y, smoothstep(0.0, 250.0, v_wz));
	if (calm_k > 0.0) {   // light and dark closer together; the hue kept
		float calm_y = dot(c, vec3(0.2126, 0.7152, 0.0722));
		c *= mix(calm_y, calm_near(calm_y, v_calm, calm_cover), calm_k) / max(calm_y, 0.004);
	}
	if (v_pace.x > 0.0 && !burnt) {
		float calm_py = dot(c, vec3(0.2126, 0.7152, 0.0722));
		c *= mix(calm_py, mix(v_pace.y, v_calm, calm_k), v_pace.x) / max(calm_py, 0.004);   // (v_calm: the tone of a fast view's own calm)
		c = mix(c, vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), v_wood);
	}
	ALBEDO = haze_ground(c, v_view, -v_wz, fog_far);
}
