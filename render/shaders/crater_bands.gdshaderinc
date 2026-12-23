// Crater bands (docs/rendering/pending/crater-bands; Art's docs/art/crater-wall-bands.md): dug ground drawn as the ground's layers.
// RenderCraterBands builds the table and the uniforms; the tile ground's fragment (terrain.gdshaderinc) calls cb_layers where the ground
// stands more than cb_k.x below its old surface (v_dug), or heaped that much over it.

uniform int cb_on = 0;   // 1: the bands, 2: and a stopped body's heap told from rubble (RenderSlideHeap)
uniform sampler2D cb_tex : filter_nearest, repeat_disable;   // a row per palette column: topsoil, subsoil, rock A, rock B (the palette's own numbers), the two band depths
uniform vec4 cb_k = vec4(8.0, 60.0, 72.0, 6.0);   // dugMin, rockStep, the jitter's cell and its most
uniform vec4 cb_lit = vec4(1.0, 0.957, 0.863, 0.15);   // a facet toward the sun: mixed this far (w) toward this
uniform vec4 cb_shade = vec4(0.051, 0.059, 0.094, 0.3);   // a facet away from it
uniform vec2 cb_floor = vec2(0.2, 0.0299);   // the floor's mix toward the shade; the least relative luminance on the screen (Art's L* 20)

// The jitter of a planet cell: each band's edge steps up or down by at most cb_k.w units, in half steps, piece by piece along the wall.
// q: the planet point (v_q). Keyed to the planet, so it never moves with the camera.
float cb_jitter(vec3 q) {
	vec3 cell = floor(q * (128.0 / cb_k.z));
	float hsh = fract(sin(dot(cell, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	return (floor(hsh * 5.0) - 2.0) * 0.5 * cb_k.w;
}

// Band `band` of palette column col (0 topsoil, 1 subsoil, 2 and 3 rock), facing 0 toward the sun, 1 across, 2 away, flr 1 on a bowl's floor.
vec3 cb_tone(int col, int band, int facing, bool flr) {
	vec3 c = texelFetch(cb_tex, ivec2(band, col), 0).rgb;
	if (flr) {
		c = mix(c, cb_shade.rgb, cb_floor.x);
	} else if (facing == 0) {
		c = mix(c, cb_lit.rgb, cb_lit.w);
	} else if (facing == 2) {
		c = mix(c, cb_shade.rgb, cb_shade.w);
	}
	return c;
}

// The layers' colour at a point of palette column col: dug units under the old surface (or, negative, heaped over it), h the height over the
// sea, q the planet point, facing 0 toward the sun, 1 across, 2 away, flr 1 on a bowl's floor. Flat, hard edged, no texture.
vec3 cb_layers(int col, float dug, float h, vec3 q, int facing, bool flr) {
	vec4 bd = texelFetch(cb_tex, ivec2(4, col), 0);
	float e = cb_jitter(q);
	float d = abs(dug);
	int band;
	if (d < bd.x + e) {
		band = 0;
	} else if (d < bd.y + e || dug < 0.0) {
		band = 1;   // (a heap is loose earth: topsoil, then subsoil, never rock)
	} else {
		band = 2 + int(mod(floor((h + e) / cb_k.y), 2.0));
	}
	return cb_tone(col, band, facing, flr);
}

// Art's floor: nothing darker than L* 20 on the screen, after the world's light and before the haze (the fragment calls it there). c is the
// screen's own numbers: its luminance is taken in linear light, and a colour under the floor is raised to it, its hue kept.
vec3 cb_floor_lift(vec3 c) {
	vec3 cl = pow(max(c, vec3(0.0)), vec3(2.2));
	float y = dot(cl, vec3(0.2126, 0.7152, 0.0722));
	if (y >= cb_floor.y) {
		return c;
	}
	return y > 1.0e-5 ? pow(cl * (cb_floor.y / y), vec3(1.0 / 2.2)) : vec3(pow(cb_floor.y, 1.0 / 2.2));
}
