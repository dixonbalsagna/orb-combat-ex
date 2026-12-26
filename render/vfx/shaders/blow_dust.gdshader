// A blow's dust and pieces under Reduce flashing (shard_view.gd, blow_marks.gd; RL-529). It has no colour of its own: each pixel is what is behind it, darker by a small fixed step of relative luminance
// (COLOR.a, blow_marks.dim, 0.07 at most, and never more than half of what is there), so it reads on dark and light ground alike and is never a change that counts as a flash (0.10), however many pieces
// cross it: they all read the same frame behind, so they do not add up. Ground too dark to darken is lightened by the same step instead.
// Reads the screen: the Compatibility renderer copies the frame once while any is drawn (the node is hidden when there are none). Drawn first of the see-through things, so beams and rings go over it.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

#include "res://render/shaders/bend.gdshaderinc"

uniform sampler2D scr : hint_screen_texture, filter_nearest;

varying vec4 v_custom;

void vertex() {
	v_custom = INSTANCE_CUSTOM;
	POSITION = globe_r > 0.0 ? PROJECTION_MATRIX * (VIEW_MATRIX * bent_world(MODEL_MATRIX, VERTEX)) : PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float aa = max(fwidth(p.x), fwidth(p.y)) * 0.8 + 0.0005;
	float sd = v_custom.y;
	float a = 0.0;
	if (v_custom.x > 14.5) {
		// a puff: four uneven lumps run together, soft at the rim
		float j1 = fract(sd * 7.31) - 0.5;
		float j2 = fract(sd * 13.77) - 0.5;
		float d = length(p - vec2(j1 * 0.2, j2 * 0.2)) - 0.56;
		d = min(d, length(p - vec2(-0.46 + j2 * 0.2, -0.08 + j1 * 0.3)) - 0.36);
		d = min(d, length(p - vec2(0.44 + j1 * 0.2, 0.18 + j2 * 0.3)) - 0.40);
		d = min(d, length(p - vec2(0.08 + j2 * 0.4, -0.42)) - 0.30);
		a = 1.0 - smoothstep(-0.12, 0.04, d);
	} else {
		// a piece: a solid lopsided block
		float d = max(abs(p.x) * 0.92 + abs(p.y) * 0.3, abs(p.y) * 0.95 + p.x * (sd - 0.5) * 0.7) - 0.92;
		a = 1.0 - smoothstep(-aa, aa, d);
	}
	if (a < 0.004) {
		discard;
	}
	vec3 lin = pow(textureLod(scr, SCREEN_UV, 0.0).rgb, vec3(2.2));
	float lum = dot(lin, vec3(0.2126, 0.7152, 0.0722));
	vec3 out_lin = lum < 0.04 ? lin + vec3(COLOR.a * 0.6) : lin * (1.0 - min(COLOR.a / lum, 0.5));
	// and greyer than the ground at that same brightness, so it is seen on coloured ground too (sand): a change of colour, which does not count
	out_lin = mix(out_lin, vec3(dot(out_lin, vec3(0.2126, 0.7152, 0.0722))), 0.45);
	ALBEDO = pow(out_lin, vec3(1.0 / 2.2));
	ALPHA = a;
}
