// The streets, kerbs and pavement of every town the line the match started on doesn't run through (RenderTownPaint makes what is read here; World's
// docs/world/pending/town-streets/CONTRACT.md says what the table means). One texture of floats, made once a match: World's table as it stands (a town is four texels,
// a band entry two), then the lists of towns, then a number for every tile of the four widest sizes: where its list begins. All of it is the planet's own: nothing
// here knows the camera, the clock or what is in the picture, so no paint comes or goes. render/tools/town_paint_far_check.gd holds a twin: a change here is a change there.
uniform int tp_n = 0;                  // the towns in the table; 0: nothing here runs and the ground is as it was
uniform sampler2D tp_tex : filter_nearest, repeat_disable;
uniform ivec4 tp_at = ivec4(0);        // texels: the first town, the first band entry, the first list, the first tile's number
uniform float tp_r = 1.0;              // the planet's radius, units
uniform vec4 tp_street[3];             // the front, middle and back street in a band, as the lane table has them: zTop, zBottom, the middle, and how far from it no wall stands. A town's own are wider by its ex (World's CONTRACT-widths.md)
uniform float tp_least = 47.5;         // half the narrowest road
uniform vec2 tp_first = vec2(0.0);     // the same band on the line the match started on, its top and bottom: there its own paint is the only one
uniform vec4 tp_look[3];               // a town's look: half its road's width (Art's), its kerb line's width
uniform vec4 tp_walk[3] : source_color;
uniform vec4 tp_joint[3] : source_color;
uniform vec4 tp_road[3] : source_color;
uniform vec4 tp_kerb[3] : source_color;
uniform vec4 tp_line[3] : source_color;
const int TP_FINEST = 8;               // tiles this many to one of the widest have the finest lists (RenderTownPaint.FINEST); a narrower one takes its parent's

vec4 tp_texel(int i) {
	return texelFetch(tp_tex, ivec2(i & 255, i >> 8), 0);   // (RenderTownPaint.WIDE)
}

float tp_one(vec4 v, int i) {
	return i == 0 ? v.x : (i == 1 ? v.y : (i == 2 ? v.z : v.w));
}

// For the vertex stage: the number of the list of towns that reach a tile, 0 for none. n: its face, place: where it begins on the face and its width (its instance's matrix).
float tp_list_of(vec3 n, vec3 place) {
	int l0 = int(tile_l0 + 0.5);
	int q = int(floor(2.0 / place.z + 0.5)) / l0;
	ivec2 c = ivec2(floor((place.xy + vec2(1.0)) / place.z + vec2(0.5)));
	if (q > TP_FINEST) {
		c = c / (q / TP_FINEST);
		q = TP_FINEST;
	}
	int f = n.x > 0.5 ? 0 : (n.x < -0.5 ? 1 : (n.y > 0.5 ? 2 : (n.y < -0.5 ? 3 : (n.z > 0.5 ? 4 : 5))));   // RenderTileField.FACES
	int side = l0 * q;
	int k = 2 * l0 * l0 * (q * q - 1) + (f * side + c.y) * side + c.x;   // (the wider sizes' tiles come first: 6 l0 l0 of the widest, four times as many of each next)
	return tp_one(tp_texel(tp_at.w + k / 4), k & 3);
}

// What the towns of a list paint at planet direction d: its colour, and alpha 0 where they paint nothing. dx, dy: how far d goes from one pixel to the next, in units.
// Of all that lies there a road is drawn over a kerb's line and that over paving, and of two alike the first of the list: two towns' streets cross, and a band's
// paving runs under the next one's street.
vec4 tp_paint(vec3 d, int list, vec3 dx, vec3 dy) {
	vec4 got = vec4(0.0);
	int rank = 0;   // 1 paving, 2 a kerb's line, 3 a road
	int head = tp_at.z + list - 1;
	vec4 l = tp_texel(head);
	int many = int(l.x + 0.5);
	for (int i = 1; i <= many && rank < 3; i++) {
		if ((i & 3) == 0) {
			l = tp_texel(head + i / 4);
		}
		int t = tp_at.x + 4 * int(tp_one(l, i & 3) + 0.5);
		vec4 c = tp_texel(t);
		vec3 e = (d - c.xyz) * tp_r;   // from the town's middle, by the difference: the angle's cosine can't tell two places within some 15 units of it
		if (dot(e, e) > c.w * c.w) {
			continue;   // (the chord is never longer than the way round)
		}
		vec4 a = tp_texel(t + 1);
		vec4 w = tp_texel(t + 2);
		vec4 own = tp_texel(t + 3);
		vec2 p = vec2(dot(e, a.xyz), dot(e, w.xyz));   // along the streets and across: the part square to c, as long as the angle's sine,
		float s = dot(p, p) / (tp_r * tp_r);
		p *= 1.0 + s * (1.0 / 6.0 + s * (3.0 / 40.0 + s * (5.0 / 112.0 + s * (35.0 / 1152.0 + s * (63.0 / 2816.0)))));   // ... made the angle (a card's own asin is only roughly right)
		int look = clamp(int(a.w + 0.5), 0, 2);
		float fine = 1.0 - smoothstep(4.0, 12.0, abs(dot(dx, a.xyz)) + abs(dot(dy, a.xyz)));   // (street_paint's)
		int first = tp_at.y + 2 * int(own.x + 0.5);
		int bands = int(own.y + 0.5);
		for (int b = 0; b < bands && rank < 3; b++) {
			vec4 g = tp_texel(first + 2 * b);   // the band's offset, where the entry begins and ends along, its streets
			if (p.x < g.y || p.x > g.z) {
				continue;
			}
			vec4 h = tp_texel(first + 2 * b + 1);   // (z, w: where its paving begins and ends, from the offset)
			float v = p.y - g.x;
			if (v > h.z || v < h.w) {
				continue;
			}
			int mask = int(g.w + 0.5);
			int r = 1;
			vec3 col = tp_walk[look].rgb;
			for (int k = 0; k < 3; k++) {
				vec4 st = tp_street[k];
				float kf = float(k);
				if (((mask >> k) & 1) == 0 || v > st.x + (0.5 - kf) * own.w || v < st.y - (0.5 + kf) * own.w) {
					continue;
				}
				float off = v - st.z + kf * own.w;
				float free = st.w + 0.5 * own.w;
				float road = max(min(tp_look[look].x, free - tp_look[look].y), tp_least);   // Art's width where it fits, else what the kerbs leave between the walls (RenderTownPaint.street, its twin)
				float kerb = clamp(free - road, 0.0, tp_look[look].y);
				float over = abs(off) - road;
				if (k == 1 && off > 0.0 && (mask & 8) != 0) {
					over -= kerb;   // the row behind stands up to this side: no kerb, and the road goes as far as its line would
					kerb = 0.0;
				}
				if (over <= 0.0) {
					float on = step(0.5, fract(p.x / (2.0 * street_dash)));
					float mid = 1.0 - smoothstep(2.0, 5.0, abs(off));
					col = mix(tp_road[look].rgb, tp_line[look].rgb, 0.85 * on * mid * fine);
					r = 3;
				} else if (over <= kerb) {
					col = mix(col, tp_kerb[look].rgb, fine);
					r = 2;
				} else {
					float joint = 1.0 - smoothstep(0.0, 2.5, abs(fract(p.x / 75.0) - 0.5) * 75.0);
					col = mix(col, tp_joint[look].rgb, 0.5 * joint * fine);
				}
			}
			if (r > rank) {
				rank = r;
				got = vec4(col, 1.0);
			}
		}
	}
	return got;
}
