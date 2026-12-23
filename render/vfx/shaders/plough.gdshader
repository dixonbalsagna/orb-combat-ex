// The earth a ploughing body throws (render/vfx/plough_view.gd): opaque, two tones a piece (its top from the instance's custom data, its
// walls from the instance colour, each face's own shade in UV.y), placed on the planet as the ground is (bend.gdshaderinc).
shader_type spatial;
render_mode unshaded, cull_disabled;

#include "res://render/shaders/bend.gdshaderinc"

varying vec3 top_tone;

void vertex() {
	top_tone = INSTANCE_CUSTOM.rgb;
	POSITION = globe_r > 0.0 ? PROJECTION_MATRIX * (VIEW_MATRIX * bent_world(MODEL_MATRIX, VERTEX)) : PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
}

void fragment() {
	ALBEDO = mix(COLOR.rgb, top_tone, step(0.5, UV.x)) * UV.y;
}
