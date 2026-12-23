// The skid's slabs, sods and thrown chips (render/vfx/skid_view.gd): opaque, their own vertex colours, placed on the planet as the ground
// they stand on is (bend.gdshaderinc). Not tracked by RenderMats, on purpose: their heights are already the drawn ground's, so they take
// no lift.
shader_type spatial;
render_mode unshaded, cull_disabled;

#include "res://render/shaders/bend.gdshaderinc"

void vertex() {
	POSITION = globe_r > 0.0 ? PROJECTION_MATRIX * (VIEW_MATRIX * bent_world(MODEL_MATRIX, VERTEX)) : PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
}

void fragment() {
	ALBEDO = COLOR.rgb;
}
