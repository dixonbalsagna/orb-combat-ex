// Dust and steam (render/vfx/vapour.gd): each quad is a cloud of four round lobes with hard edges, two flat tones, no soft
// falloff. As it ages the lobes drift apart and shrink one after another, so the cloud thins into smaller pieces where it is.
// INSTANCE_CUSTOM: x = age as a share of its life, y = a seed, z = kind (0 dust, 1 steam), w = the shaded tone as a share of
// the lit one. COLOR is the lit tone, its alpha the puff's.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

#include "res://render/shaders/bend.gdshaderinc"

varying vec4 v_custom;

void vertex() {
	v_custom = INSTANCE_CUSTOM;
	POSITION = globe_r > 0.0 ? PROJECTION_MATRIX * (VIEW_MATRIX * bent_world(MODEL_MATRIX, VERTEX)) : PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);      // up is +
	float f = v_custom.x;
	float sd = v_custom.y;
	bool steam = v_custom.z > 0.5;
	float flip = sd > 0.5 ? -1.0 : 1.0;
	p.x *= flip;
	float aa = max(fwidth(p.x), fwidth(p.y)) * 0.75 + 0.0005;
	float best = 1.0;          // the nearest edge of any lobe, outside positive
	float lit = 0.0;
	for (int i = 0; i < 6; i++) {
		vec3 l;                 // centre and radius
		if (steam) {
			// a rising wisp: each billow overlaps the next, so it is one curling column
			l = i == 0 ? vec3(-0.04, -0.50, 0.38) : (i == 1 ? vec3(0.18, -0.24, 0.40) : (i == 2 ? vec3(-0.02, 0.02, 0.42) : (i == 3 ? vec3(-0.18, 0.26, 0.34) : (i == 4 ? vec3(0.02, 0.48, 0.30) : vec3(0.20, 0.62, 0.20)))));
		} else {
			// a heap of billows: three along the foot, the big one behind them and two on top
			l = i == 0 ? vec3(-0.10, 0.10, 0.50) : (i == 1 ? vec3(0.34, 0.10, 0.34) : (i == 2 ? vec3(-0.34, 0.20, 0.30) : (i == 3 ? vec3(-0.50, -0.26, 0.32) : (i == 4 ? vec3(0.50, -0.28, 0.30) : vec3(0.04, -0.30, 0.38)))));
		}
		float h = fract(sd * 7.31 + float(i) * 0.618);
		l.xy += (vec2(fract(h * 13.7), fract(h * 5.9)) - 0.5) * (steam ? 0.08 : 0.14);
		l.z *= 0.88 + 0.2 * h;
		// thinning: each lobe goes at its own time, and they stand a little further apart as it does
		// (steam goes from the foot up, as it lifts off what made it)
		float gone = steam ? smoothstep(0.35 + 0.09 * float(i), 0.68 + 0.064 * float(i), f) : smoothstep(0.38 + 0.34 * h, 0.8 + 0.2 * h, f);
		l.xy *= 1.0 + (steam ? 0.0 : 0.3) * smoothstep(0.3, 1.0, f);
		l.z *= 1.0 - gone;
		if (l.z <= 0.02) {
			continue;
		}
		vec2 q = p - l.xy;
		float d = length(q) - l.z;
		best = min(best, d);
		if (d < aa) {
			vec2 n = q / l.z;
			float here = step(-0.12, dot(n, vec2(-0.5 * flip, 0.87)));
			lit = mix(lit, here, 1.0 - smoothstep(-aa, aa, d));
		}
	}
	float a = 1.0 - smoothstep(-aa, aa, best);
	ALBEDO = COLOR.rgb * mix(v_custom.w, 1.0, lit);
	ALPHA = a * COLOR.a * (1.0 - 0.35 * smoothstep(0.7, 1.0, f));
	if (a <= 0.0) {
		discard;
	}
}
