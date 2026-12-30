// The sky: the horizon-anchored gradient (skycol.gdshaderinc), screen-fixed stars that come up high above the
// horizon and brighten as the camera climbs toward space, and a band of long clouds above the horizon. No painted
// planet: seen from high up, the planet is the real ground below, curving away (bend.gdshaderinc) under a thin rim of
// glow.
// The clouds are two octaves of value noise over (across, height above the horizon), stretched along the horizon. They
// move with the camera's place round the planet (cloud_shift, in cells; the pattern repeats every cloud_period cells,
// so it wraps with the planet) and a slow wind. None at the horizon line, where the ground's haze meets the sky, and
// none in space. cloud_on 0: no clouds (--noclouds).
// The pattern is read at the plain height above the horizon, not the height thinned with altitude: the thinning grows
// as the camera climbs, so a pattern read through it was squeezed toward the horizon by a different amount each frame
// the camera rose or fell, which crawled, and near space it was squeezed to streaks a few pixels tall, which
// flickered (QA's GB-002, the shimmer). Only the band's
// own limits and its lighting thin with altitude, so the band still narrows to the rim. A camera move now only slides
// the clouds.
// cloud_part 0: the clouds do not part. That is the default (pane_world.gd's sky_react_on, main's --skyreact), and
// always so with reduced motion, where they also stand still.
// With it on, from tier 3 the clouds part for a fighter (docs/design/rule-of-cool.md feature 12): sky_react gives the direction
// from the camera to him and a strength (tier 3 half, tier 4 full; 0 when he is off this pane's screen). A gap opens
// in the cloud band above him, wider than tall, and the clouds round it are lit in his colour. That is all of it:
// no cloud is made and nothing is drawn where there is none, the sky inside the gap is the sky as it was, and the
// gap stays inside the cloud band, clear of the horizon (it used to pale the sky in a tall opening down to the
// horizon, which read as a pillar from a high camera: QA's GB-002). It only ever lightens a cloud, and never to
// white: nothing darkens and there is no lightning (Legal's screen of the list). pane_world.gd sets both each frame.
shader_type sky;

#include "res://render/shaders/skycol.gdshaderinc"
#include "res://render/shaders/own_hash.gdshaderinc"

uniform float cloud_on = 1.0;
uniform float cloud_part = 1.0;
uniform float cloud_shift = 0.0;
uniform float cloud_period = 32.0;   // RenderLook.CLOUD_PERIOD
uniform float cloud_cover = 0.52;    // RenderLook.CLOUD_COVER
uniform vec2 react_r = vec2(0.7, 0.24);   // RenderLook.SKY_REACT_R: the gap's half width and half height, in half screen heights
uniform vec3 react_at = vec3(0.45, 0.46, 1.0);   // RenderLook.SKY_REACT_AT: how far above him the gap sits, and the lowest and highest its middle goes (heights above the horizon, as the cloud band's)
uniform vec4 sky_react[2];           // xyz: the direction from the camera to a fighter (world axes); w: the reaction, 0 to 1
uniform float sky_turn = 0.0;        // the slow drift (World's window 2): the angle the sky has turned about the fight, as the far land has; 0 off
uniform float star_turn = 0.0;       // how far the sky's sphere has turned (RenderLook.STAR_TURN times the place of the lap)
uniform float star_period = 6.0;     // RenderLook.STAR_TURN: the field repeats every turn
uniform vec2 star_floor = vec2(0.4, 0.8);   // RenderLook.STAR_FLOOR
uniform vec2 star_dark = vec2(0.02, 0.08);  // RenderLook.STAR_DARK
uniform float star_low = 0.25;       // the stars' strength seen from the ground: 0.25 at the sunset key, as it always was (pane_world.gd gives the place's)
uniform vec2 star_px = vec2(0.0);   // stars high up (SkyDrive.high_on): a star is whole to the first and gone at the second, in pixels of a picture 1200 high; 0: as they were
uniform vec4 sky_glow[2];            // a wrecked town in view: xyz the direction from the camera to it (world axes), w its glow, 0 to 1
uniform vec4 glow_col : source_color = vec4(0.851, 0.376, 0.235, 1.0);   // Art's ember
uniform float glow_mix = 0.35;       // RenderLook.SKY_GLOW_MIX
uniform vec3 glow_shape = vec3(0.39, 0.015, 0.04);   // RenderLook.SKY_GLOW_SHAPE
uniform vec4 sky_react_col[2] : source_color;

float hash21(vec2 p) {   // our own hash (own_hash.gdshaderinc; RL-292 to RL-296)
	return own_hash2(p);
}

// Value noise, 0 to 1, repeating every `period` cells across.
float cloud_noise(vec2 p, float period) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float x0 = mod(i.x, period);
	float x1 = mod(i.x + 1.0, period);
	return mix(mix(hash21(vec2(x0, i.y)), hash21(vec2(x1, i.y)), f.x), mix(hash21(vec2(x0, i.y + 1.0)), hash21(vec2(x1, i.y + 1.0)), f.x), f.y);
}

void sky() {
	float q = elevation(EYEDIR);
	vec3 c = sky_color(q);
	float h = sky_height(q);
	vec2 p = EYEDIR.xy / max(0.2, -EYEDIR.z);
	// A wrecked town's glow: ember low in the horizon band above it, wide and soft, nothing at the line itself (where
	// the ground's haze meets the sky) and nothing above the band. It only ever comes and goes over most of a minute.
	for (int k = 0; k < 2; k++) {
		float gw = sky_glow[k].w;
		if (gw > 0.0) {
			vec3 gd = sky_glow[k].xyz;
			float gx = 1.0 - smoothstep(0.5, 1.0, abs(p.x - gd.x / max(0.2, -gd.z)) / (glow_shape.x * sky_tan));
			float gy = smoothstep(0.0, glow_shape.y, h) * (1.0 - smoothstep(glow_shape.z, sky_lower_at, h));
			c = mix(c, glow_col.rgb, glow_mix * gw * gx * gy);
		}
	}
	// The stars: on the sky's sphere (turning with the lap), never lower than star_floor, only where the sky is dark.
	vec2 g = vec2(mod((p.x + star_turn + sky_turn) * 260.0, star_period * 260.0), p.y * 260.0);   // repeats every lap, so the wrap is seamless
	float hs = hash21(floor(g));
	float star = step(0.994, hs) * (1.0 - smoothstep(0.08, 0.2, length(fract(g) - 0.5)));
	if (star_px.y > 0.0 && space > 0.0 && hs >= 0.994) {   // as wide wherever the lens looks: on the plane above they're half as tall in a view that is tipped far down
		vec2 off = (fract(g) - 0.5) / 260.0;
		float along = dot(p, off);
		float pp = 1.0 + dot(p, p);
		float wide = sqrt(max(pp * dot(off, off) - along * along, 0.0)) / pp / sky_tan * 600.0;
		star = mix(star, 1.0 - smoothstep(star_px.x, star_px.y, wide), min(space * 20.0, 1.0));
	}
	float fade = smoothstep(star_floor.x, star_floor.y, h) * (1.0 - smoothstep(star_dark.x, star_dark.y, dot(c, vec3(0.2126, 0.7152, 0.0722))));
	c += vec3(star * fade * star_low * (0.6 + 0.4 * fract(hs * 97.0)));
	if (cloud_on > 0.5 && h > 0.0 && space < 0.98) {
		// The reaction: a gap in the cloud band above each fighter at tier 3 or more (see the header). gap: how far
		// the clouds are cleared here; rim: the bank round the gap; both fade out toward the band's lower edge.
		float gap = 0.0;
		float rim = 0.0;
		float tw = 0.0;
		vec3 tint = vec3(0.0);
		if (cloud_part > 0.5) {
			for (int k = 0; k < 2; k++) {
				float w = sky_react[k].w;
				if (w <= 0.0) {
					continue;
				}
				vec3 d = sky_react[k].xyz;
				float fx = d.x / max(0.2, -d.z);
				float hc = clamp(sky_height(elevation(d)) + react_at.x, react_at.y, react_at.z);
				float r = length(vec2((p.x - fx) / (react_r.x * sky_tan), (h - hc) / react_r.y)) / (0.7 + 0.3 * w);
				float low = smoothstep(0.14, 0.32, h);   // nothing parts in the last of the band above the horizon
				float inside = w * low * (1.0 - smoothstep(0.6, 1.0, r));
				float edge = w * low * smoothstep(0.6, 1.0, r) * (1.0 - smoothstep(1.0, 1.6, r));
				gap = max(gap, inside);
				rim = max(rim, edge);
				tint += sky_react_col[k].rgb * edge;
				tw += edge;
			}
			tint /= max(tw, 0.0001);   // where two gaps meet, their colours blend by weight: never their sum
		}
		vec2 cp = vec2((p.x + sky_turn) * 2.2 + cloud_shift, (q - horizon) / sky_tan * 5.0);   // the plain height: see the header
		float n = cloud_noise(cp, cloud_period) * 0.65 + cloud_noise(vec2(cp.x * 2.0, cp.y * 2.9 + 11.0), cloud_period * 2.0) * 0.35;
		float band = smoothstep(0.04, 0.3, h) * (1.0 - smoothstep(1.3, 2.3, h)) * (1.0 - space);
		// The clouds that are there open: none inside the gap. No cloud is made, so a clear sky shows nothing.
		float a = smoothstep(1.0 - cloud_cover, 1.0 - cloud_cover + 0.16, n) * band * (1.0 - gap);
		// Lit from the horizon: warm below, the sky's own darker tone above. The clouds round a gap take his colour,
		// lighter than they were and never white.
		vec3 cc = mix(c * 0.7, sky_horizon.rgb, clamp(1.0 - h * 0.8, 0.0, 1.0) * 0.75);
		cc = mix(cc, max(cc, mix(cc, tint, 0.5) + 0.06), rim * 0.9);
		c = mix(c, cc, min(1.0, a * (0.82 + 0.18 * rim)));
	}
	COLOR = c;
}
