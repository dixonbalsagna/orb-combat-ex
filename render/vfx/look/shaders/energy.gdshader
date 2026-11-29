// L3: one rectangle round a looked fighter, behind the body (render/vfx/look/energy_view.gd; docs/vfx/look-l3.md). Light and darkness leave together: premultiplied alpha, so a pixel is light + scene * (1 - darkness).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://render/shaders/bend.gdshaderinc"
#include "res://render/vfx/look/shaders/energy_core.gdshaderinc"

uniform vec3 anchor = vec3(0.0);            // the body's projection anchor (AnimCapsules)
uniform vec4 box = vec4(0.0);               // the rectangle, in offsets from the anchor: x, y, width, height
uniform vec4 seg[10];                       // the body's ten capsules, offsets from the anchor
uniform float rad[10];
uniform vec2 middle = vec2(0.0);            // the middle of the body's box, offsets
uniform float unit = 65.6;                  // world units to one of the toy's
uniform float reach_limit = 80.0;           // nothing further than this from the body (one body height)
uniform float join_k = 3.5;                 // how softly the capsules join, world units
uniform float level = 1.0;                  // how much of the aura shows: the game's signal (charging, attacking, a transformation), with its flicker
uniform float layers_max = 5.0;             // the quality level's layers
uniform float grain_px = 130.0;            // pixels to a toy unit under which the pattern's features are made bigger, so a small figure's energy does not fall below a pixel
uniform float grain_max = 3.0;
uniform float cover = 0.8;                  // how much of the scene the brightest light hides
uniform float uEcho = 0.0;                  // how strong the one earlier moment is (0: none)
uniform float uEchoS = 0.18;                // how long before now it is, seconds
uniform int uMoments = 1;                   // 1, or 2 with the earlier moment
uniform float uCut = 0.0;                   // 1: another body stands deeper than this aura, and is cut out of it
uniform vec3 anchor2 = vec3(0.0);
uniform vec4 seg2[10];
uniform float rad2[10];
uniform float grow = 1.0;                   // the tier's and a struggle's swelling: the pattern is drawn this much bigger

varying vec2 at;
varying vec2 at2;     // the same point as an offset from the other body's anchor, for the cut

void vertex() {
	at = box.xy + (VERTEX.xy + vec2(0.5)) * box.zw;
	vec4 place = (globe_r > 0.0) ? globe_place(anchor) : vec4(anchor, 1.0);
	vec4 ca = PROJECTION_MATRIX * (VIEW_MATRIX * place);
	vec4 cb = PROJECTION_MATRIX * (VIEW_MATRIX * (place + vec4(0.0, 0.0, -14.0, 0.0)));      // a little behind the body, so the body is in front of it
	POSITION = ca + vec4(PROJECTION_MATRIX[0][0] * at.x, PROJECTION_MATRIX[1][1] * at.y, 0.0, 0.0);
	POSITION.z = cb.z / cb.w * ca.w;
	vec4 place2 = (globe_r > 0.0) ? globe_place(anchor2) : vec4(anchor2, 1.0);
	vec4 ca2 = PROJECTION_MATRIX * (VIEW_MATRIX * place2);
	vec2 scale = vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1]);
	at2 = (ca.xy / ca.w + scale * at / ca.w - ca2.xy / ca2.w) * ca2.w / scale;
}

// the signed distance to the body, world units: the nearest capsules joined softly (an exponential smooth minimum)
float body_dist(vec2 p) {
	float d[10];
	float low = 1.0e9;
	for (int i = 0; i < 10; i++) {
		d[i] = seg_dist(p, seg[i].xy, seg[i].zw) - rad[i];
		low = min(low, d[i]);
	}
	float sum = 0.0;
	for (int i = 0; i < 10; i++) {
		sum += exp(-(d[i] - low) / join_k);
	}
	return low - join_k * log(sum);
}

void fragment() {
	float pixel = fwidth(at.y);      // world units to a pixel, read before any pixel is dropped
	float d = body_dist(at);
	if (d > reach_limit || level < 0.004) {
		discard;
	}
	if (uCut > 0.5) {
		for (int i = 0; i < 10; i++) {
			if (seg_dist(at2, seg2[i].xy, seg2[i].zw) < rad2[i]) {
				discard;
			}
		}
	}
	vec2 p = (at - middle) / unit / grow + vec2(0.0, -0.14);
	float px = pixel / unit / grow;
	float grain = clamp(grain_px * px, 1.0, grain_max);
	// now, and for a look with trails one earlier moment: faint and a little lower (the toy's lingering light drifts upward). One call in one loop, so the program holds it once.
	vec4 e = vec4(0.0);
	for (int m = 0; m < uMoments; m++) {
		float back = uEchoS * float(m);
		vec4 v = energy_at(p - vec2(0.0, 0.2 * back), d / unit / grow, layers_max, grain, px, uTime - back);
		e = m == 0 ? v : max(e, v * uEcho);
	}
	// the limits (spec section 5), after the look: light compressed and capped, no red, darkness short of black, fading out before the reach limit
	vec3 L = e.rgb * level * (1.0 - smoothstep(reach_limit * 0.75, reach_limit, d));
	L.r = min(L.r, (L.g + L.b) * 3.4);
	vec3 c = min(L / (vec3(1.0) + L), vec3(0.94));
	float a = clamp(e.a, 0.0, 1.0) * 0.93 * level * (1.0 - smoothstep(reach_limit * 0.75, reach_limit, d));
	a = max(a, cover * max(c.r, max(c.g, c.b)));      // strong light also hides some of what is behind it, so a look reads over a bright wall as it does over night
	if (a < 0.004 && max(c.r, max(c.g, c.b)) < 0.004) {
		discard;
	}
	ALBEDO = c;      // the toy's own numbers: this unshaded premultiplied material is written to the screen as it is (checked in the web build)
	ALPHA = a;
}
