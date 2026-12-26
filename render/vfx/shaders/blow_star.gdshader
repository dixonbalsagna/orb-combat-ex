// The star at the point of contact under Reduce flashing (shard_view.gd, blow_marks.gd; RL-529). It is mostly a change of COLOUR, which does not count as a flash: each pixel keeps the brightness
// of what is behind it, moved by at most blow_marks.star_lum (0.07), one direction for the whole burst (lighter on dark and middling ground, darker on bright), in the striker's own tone.
// Hard-edged, the same star every time, with each fighter's own number of points. Never a flat fill. A fixed size on the screen at most (25 x 25 at 640 x 360), smaller when the camera is far.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

#include "res://render/shaders/bend.gdshaderinc"

uniform sampler2D scr : hint_screen_texture, filter_nearest;
uniform float bright = 0.5;      // the ground around it brighter than this: the burst darkens instead

varying vec4 v_custom;           // points, size on the world, size on a 360-line screen, brightness step
varying vec3 v_tone;
varying float v_k;
varying float v_px;              // its size on this screen, in pixels

uniform float front = 70.0;

void vertex() {
	v_custom = INSTANCE_CUSTOM;
	v_tone = COLOR.rgb;
	v_k = COLOR.a;
	vec4 c = globe_r > 0.0 ? PROJECTION_MATRIX * (VIEW_MATRIX * bent_world(MODEL_MATRIX, vec3(0.0))) : PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0));
	// drawn where the fist is, with the depth of a place `front` nearer, so no body covers it and it does not slide off the fist away from the picture's middle
	vec4 n = globe_r > 0.0 ? PROJECTION_MATRIX * (VIEW_MATRIX * bent_world(MODEL_MATRIX, vec3(0.0, 0.0, front))) : PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(0.0, 0.0, front, 1.0));
	c.z = n.z / max(n.w, 0.001) * c.w;
	float px = min(INSTANCE_CUSTOM.z * VIEWPORT_SIZE.y / 360.0, INSTANCE_CUSTOM.y * abs(PROJECTION_MATRIX[1][1]) / max(c.w, 0.001) * VIEWPORT_SIZE.y * 0.5);
	v_px = px;
	c.xy += VERTEX.xy * px / VIEWPORT_SIZE * 2.0 * c.w;
	POSITION = c;
}

float lum_of(vec3 c) {
	return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

vec2 uv_of(vec3 c) {
	float x = dot(c, vec3(0.4124, 0.3576, 0.1805));
	float z = dot(c, vec3(0.0193, 0.1192, 0.9505));
	float d = x + 15.0 * lum_of(c) + 3.0 * z;
	return d > 0.0001 ? vec2(4.0 * x, 9.0 * lum_of(c)) / d : vec2(0.198, 0.468);
}

float red_of(vec3 c) {
	return c.r / max(c.r + c.g + c.b, 0.0001);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	// a star of n points, hard-edged: folded into one half point, inside the line from the tip to the notch
	float n = max(v_custom.x, 3.0);
	float half_a = PI / n;
	float a = mod(atan(p.x, -p.y) + half_a, 2.0 * half_a) - half_a;
	vec2 q = length(p) * vec2(cos(a), abs(sin(a)));
	vec2 tip = vec2(0.98, 0.0);
	vec2 notch = 0.46 * vec2(cos(half_a), sin(half_a));
	vec2 e = notch - tip;
	float sd = (e.x * (q.y - tip.y) - e.y * (q.x - tip.x)) / length(e);     // over 0 on the middle's side
	float aa = 1.4 / max(v_px, 1.0);
	float mask = smoothstep(-aa, aa, sd);
	if (mask < 0.004) {
		discard;
	}
	// which way, from the ground around the whole burst (not this pixel), so the burst goes one way
	vec2 mid = SCREEN_UV - vec2((UV.x - 0.5) * dFdx(SCREEN_UV.x) / dFdx(UV.x), (UV.y - 0.5) * dFdy(SCREEN_UV.y) / dFdy(UV.y));
	float around = 0.0;
	for (int i = 0; i < 8; i++) {
		float t = float(i) * PI / 4.0;
		around += lum_of(pow(textureLod(scr, mid + vec2(cos(t), sin(t)) * v_px * 0.75 / VIEWPORT_SIZE, 0.0).rgb, vec3(2.2)));
	}
	float dir = around / 8.0 > bright ? -1.0 : 1.0;
	vec3 behind = pow(textureLod(scr, SCREEN_UV, 0.0).rgb, vec3(2.2));
	// never red with anything: saturated red behind is left exactly as it is (brightening it, or colouring over it, is a red change)
	if (red_of(behind) > 0.65) {
		discard;
	}
	float l = lum_of(behind);
	float want = clamp(l + dir * v_custom.w, 0.0, 1.0);
	// the tone at that brightness, as much colour as it allows
	vec3 c = v_tone * (want / max(lum_of(v_tone), 0.001));
	float top = max(c.r, max(c.g, c.b));
	if (top > 1.0) {
		c = mix(c, vec3(want), (top - 1.0) / max(top - want, 0.0001));
	}
	vec3 same = l > 0.001 ? min(behind * (want / l), vec3(1.0)) : vec3(want);     // the same hue as behind, at that brightness
	// never more than 0.19 from what is behind it in u'v'
	float away = distance(uv_of(c), uv_of(behind));
	if (away > 0.19) {
		c = mix(c, same, 1.0 - 0.19 / away);
	}
	// no tone or blend of ours reaches red 0.75
	if (red_of(c) > 0.74) {
		c = mix(c, vec3(want), 0.2);
	}
	vec3 out_lin = mix(behind, c, v_k);     // it opens and closes by coming from and going back to exactly what is there
	ALBEDO = pow(out_lin, vec3(1.0 / 2.2));
	ALPHA = mask;
}
