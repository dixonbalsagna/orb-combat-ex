// Ground B, G0 (docs/rendering/ground-b-plan.md): the plumbing the ground's own pixels draw damage and healthy ground from. Nothing draws
// from it yet; G1 (cracks) and G2 (depth) will.
// 1. The mark table (RenderGroundMarks): the store's marks near the camera, a row of GM_W texels each, read only (texelFetch, no filtering).
// 2. The place chart (gm_place): a planet direction's cube face and its place on that face in units, with no camera, frame or clock in it,
//    so a pattern keyed to it stays where it lies however the view moves or the course swings.
// 3. Whole-number hashes on Rendering's own mix (own_hash.gdshaderinc, RL-292): the same value on every GPU.
#ifndef GROUND_MARKS
#define GROUND_MARKS
#include "res://render/shaders/own_hash.gdshaderinc"

uniform sampler2D gm_tex : filter_nearest, repeat_disable;   // RenderGroundMarks.tex: a row per mark, texels 0 to 3 (see ground_marks.gd)
uniform int gm_n = 0;              // the rows in use (0: the switch is off, or no marks near)
uniform int gm_view = 0;           // a developer's look at the plumbing (page word gmarkview, local only): 1 the chart's cells, 2 the marks' reach

// Texel f (0 to 3) of mark k.
vec4 gm(int k, int f) {
	return texelFetch(gm_tex, ivec2(f, k), 0);
}

// A whole-number hash of a cell (three ints) and a seed, on own_mix: 32 bits.
uint gm_hash(ivec3 c, uint seed) {
	uint h = own_mix(uint(c.x) + 0xc0c2d6afu + seed);
	h = own_mix(h ^ uint(c.y));
	return own_mix(h ^ uint(c.z));
}

// A hash's top 24 bits, 0 to 1.
float gm_u01(uint h) {
	return float(h >> 8u) * (1.0 / 16777216.0);
}

// The place chart: the cube face a planet direction d (unit length) falls on, 0 to 5 for +x, -x, +y, -y, +z, -z, and its place on that face in
// units: the angle from the face's centre along each of the face's two axes, times the planet's radius (an equal-angle chart, as the tiles'
// own). A cell is its size at a face's middle and stretched by up to about two fifths one way near its corners (ground_marks_check row 7),
// over tens of thousands of units, so nearby cells always match. A cell cut by the face's edge (45 degrees) is cut, never shared with the
// next face. Returns (u, v, face).
vec3 gm_place(vec3 d) {
	vec3 a = abs(d);
	if (a.x >= a.y && a.x >= a.z) {
		return vec3(atan(d.y, a.x) * globe_r, atan(d.z, a.x) * globe_r, d.x > 0.0 ? 0.0 : 1.0);
	}
	if (a.y >= a.z) {
		return vec3(atan(d.z, a.y) * globe_r, atan(d.x, a.y) * globe_r, d.y > 0.0 ? 2.0 : 3.0);
	}
	return vec3(atan(d.x, a.z) * globe_r, atan(d.y, a.z) * globe_r, d.z > 0.0 ? 4.0 : 5.0);
}

// The cell of size `size` units a place falls in, with its face: what a fixed-size pattern hashes.
ivec3 gm_cell(vec3 place, float size) {
	return ivec3(int(floor(place.x / size)), int(floor(place.y / size)), int(place.z + 0.5));
}

// The developer's look (gm_view, page word gmarkview): 1, the chart's 60-unit cells in three tones; 2, each mark's reach (a crater's radius,
// a crack's half width) tinted, its edge dark. Neither is in any build Orb plays.
vec3 gm_debug(vec3 c, vec3 d) {
	if (gm_view == 1) {
		float t = floor(gm_u01(gm_hash(gm_cell(gm_place(d), 60.0), 0u)) * 3.0) / 2.0;
		return mix(c, vec3(0.25 + 0.5 * t), 0.7);
	}
	for (int k = 0; k < gm_n; k++) {
		vec4 a = gm(k, 0);
		vec4 b = gm(k, 1);
		float u;
		if (abs(gm(k, 2).x - 1.0) > 0.5) {
			u = length(d - a.xyz) * globe_r / max(a.w, 1.0);   // a crater (or a merged mark): 1 at its radius
		} else {
			vec3 ab = b.xyz - a.xyz;
			float s = clamp(dot(d - a.xyz, ab) / max(dot(ab, ab), 1.0e-12), 0.0, 1.0);
			u = length(d - a.xyz - ab * s) * globe_r / max(a.w, 1.0);   // a crack: 1 at its half width
		}
		if (u < 1.0) {
			float hue = gm_u01(own_mix(uint(gm(k, 2).y) + 0xc0c2d6afu));
			c = u > 0.92 ? vec3(0.05) : mix(c, vec3(hue, 1.0 - hue, 0.5), 0.5);
		}
	}
	return c;
}
#endif
