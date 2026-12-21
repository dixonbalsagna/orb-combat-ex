// A player's aura in a menu (render/vfx/look/aura_preview.gd): the match's energy code and its limits (energy_core), on a flat rectangle round a standing figure.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

#include "res://render/vfx/look/shaders/energy_core.gdshaderinc"

uniform vec4 seg[10];                       // the figure's ten capsules, world units from between the feet, y up
uniform float rad[10];
uniform vec2 area = vec2(1.0);              // the rectangle, pixels
uniform vec2 feet = vec2(0.0);              // where between the feet lands in it, pixels
uniform float ppu = 1.0;                    // pixels to a world unit
uniform float layers_max = 5.0;
uniform vec3 halo_col = vec3(0.0);
uniform float halo_k = 0.0;
uniform float halo_px = 6.0;

const float UNIT = 65.6;
const float REACH = 80.0;
const float JOIN = 3.5;
const vec2 MIDDLE = vec2(0.0, 40.0);

float body_dist(vec2 p) {
	float d[10];
	float low = 1.0e9;
	for (int i = 0; i < 10; i++) {
		d[i] = seg_dist(p, seg[i].xy, seg[i].zw) - rad[i];
		low = min(low, d[i]);
	}
	float sum = 0.0;
	for (int i = 0; i < 10; i++) {
		sum += exp(-(d[i] - low) / JOIN);
	}
	return low - JOIN * log(sum);
}

void fragment() {
	vec2 px_at = UV * area;
	vec2 at = vec2(px_at.x - feet.x, feet.y - px_at.y) / ppu;
	float pixel = 1.0 / ppu;
	float d = body_dist(at);
	vec2 p = (at - MIDDLE) / UNIT + vec2(0.0, -0.14);
	vec4 e = energy_at(p, d / UNIT, d / UNIT, vec2(0.0), layers_max, 1.0, pixel / UNIT, uTime);
	float hfloor = 0.0;
	if (halo_k > 0.001) {
		hfloor = exp(-max(d, 0.0) / max(halo_px * pixel, 6.0)) * step(-1.0, d) * halo_k;
		e.rgb = max(e.rgb, halo_col * hfloor);
	}
	COLOR = aura_limits(e, 1.0, 1.0 - smoothstep(REACH * 0.75, REACH, d), hfloor, 0.8, 0.0);
}
