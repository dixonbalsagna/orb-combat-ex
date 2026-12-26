// The beam trial's struggle (render/vfx/struggle_trial_view.gd): flat bodies of energy over the two beams. UV: x along the beam from the hand, y across.
// Per instance: x the kind (0 knot, 1 bead, 2 stroke), y the side (0 A, 1 D), z the knot's lean (-1 to 1, toward D positive: A is ahead) or a count-in bead, w the knot's knock.
// Solid, steady light: only place and shape move. No white: a lifted tint is held under L* 86.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://render/shaders/bend.gdshaderinc"

uniform vec4 ca0 : source_color = vec4(0.4, 0.8, 1.0, 1.0);
uniform vec4 ca1 : source_color = vec4(0.4, 0.6, 1.0, 1.0);
uniform vec4 cd0 : source_color = vec4(0.8, 0.4, 1.0, 1.0);
uniform vec4 cd1 : source_color = vec4(1.0, 0.4, 0.8, 1.0);
uniform float time = 0.0;
uniform float churn = 1.0;
uniform float quiet = 0.0;       // Reduce flashing, the count-in (RL-529): 1 draws the beads and strokes as one see-through tint, no keyline, no pale core; same shapes and places
uniform float quiet_a = 0.65;
uniform float quiet_lift = 0.7;

varying flat vec4 data;

const vec3 KEY = vec3(0.003, 0.005, 0.009);      // Art's keyline (#0a0d14), linear: the dark edge that holds it against a bright sky

vec3 lift(vec3 c, float k) {
	vec3 o = mix(c, vec3(0.72, 0.76, 0.82), k);
	float y = dot(o, vec3(0.2126, 0.7152, 0.0722));
	return y > 0.68 ? o * (0.68 / y) : o;
}

void vertex() {
	data = INSTANCE_CUSTOM;
	// on the planet, as the two beams under it are
	POSITION = globe_r > 0.0 ? PROJECTION_MATRIX * (VIEW_MATRIX * bent_world(MODEL_MATRIX, VERTEX)) : PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float kind = data.x;
	bool d_side = data.y > 0.5;
	vec3 c0 = d_side ? cd0.rgb : ca0.rgb;
	vec3 c1 = d_side ? cd1.rgb : ca1.rgb;
	float t = time * churn;
	float aa = max(fwidth(p.y), 0.01);
	vec3 col;
	float a;
	if (kind < 0.5) {
		// the knot: a lumpy ball, pushed out toward the loser; the winner's colour holds more of it
		float lean = data.z;
		float r = length(p);
		float ang = atan(p.y, p.x);
		float toward = r > 0.001 ? max(p.x * sign(lean) / r, 0.0) : 0.0;
		float edge = 0.74 + 0.045 * sin(ang * 3.0 + t * 4.0) + 0.03 * sin(ang * 7.0 - t * 5.5) + 0.2 * abs(lean) * toward * toward * toward * toward;
		float seam = 0.62 * lean + 0.13 * sin(p.y * 6.0 + t * 5.0) + 0.07 * sin(p.y * 14.0 - t * 7.0);
		bool a_here = p.x < seam;
		vec3 base = a_here ? ca0.rgb : cd0.rgb;
		vec3 band = a_here ? ca1.rgb : cd1.rgb;
		float swirl = sin(ang * 2.0 + r * 9.0 - t * 6.0 * (a_here ? 1.0 : -1.0));
		col = mix(base, band, smoothstep(-0.3, 0.3, swirl));
		col = mix(col, lift(base, 0.62), 1.0 - smoothstep(0.2, 0.55, r));
		col = mix(col, lift(base, 0.85), 1.0 - smoothstep(0.025, 0.075, abs(p.x - seam)));      // the seam itself: the line the eye follows
		col = mix(col, KEY, smoothstep(edge - 0.11 - aa, edge - 0.11 + aa, r));
		a = 1.0 - smoothstep(edge - aa, edge + aa, r);
	} else if (kind < 1.5) {
		// a bead: a round head with a short tail behind it, running toward the knot
		vec2 q = vec2(p.x > 0.15 ? (p.x - 0.15) / 0.7 : (p.x - 0.15) / 1.05, p.y);
		float tail = p.x < 0.15 ? max(0.0, 1.0 + (p.x - 0.15) * 0.55) : 1.0;
		float r = length(vec2(q.x, q.y / max(tail, 0.05)));
		float edge = 0.86 + 0.05 * sin(atan(q.y, q.x) * 4.0 + t * 9.0);
		col = mix(lift(c0, 0.75), c0, smoothstep(0.25, 0.5, r));
		col = mix(col, c1, smoothstep(0.5, 0.62, r));
		col = mix(col, KEY, smoothstep(edge - 0.17 - aa, edge - 0.17 + aa, r));
		if (data.z > 0.5) {
			col = mix(col, KEY, 1.0 - smoothstep(0.2 - aa, 0.2 + aa, r));      // a count-in bead is hollow: this one teaches
		}
		a = 1.0 - smoothstep(edge - aa, edge + aa, r);
	} else {
		// a pushing stroke: a thin pointed sliver of lifted tint, thicker at its leading end
		float w = (1.0 - p.x * p.x) * (0.62 + 0.38 * smoothstep(-1.0, 0.8, p.x));
		col = mix(lift(c0, 0.7), KEY, smoothstep(w * 0.72 - aa, w * 0.72 + aa, abs(p.y)));      // a lit sliver with a dark edge: it reads on a pale core and a dark sky alike
		a = 1.0 - smoothstep(w - aa * 2.0, w, abs(p.y));
	}
	if (quiet > 0.0 && kind >= 0.5) {
		// a dark rim and a pale middle running along a beam change each point under them several times a pass; one quiet tint changes it on and off, a little
		float hollow = (kind < 1.5 && data.z > 0.5) ? smoothstep(0.34, 0.44, length(vec2((p.x - 0.15) / 0.7, p.y))) : 1.0;      // a count-in bead stays hollow: the beam shows through it
		col = mix(col, lift(c0, quiet_lift), quiet);
		a *= mix(1.0, quiet_a * hollow, quiet);
	}
	if (a < 0.004) {
		discard;
	}
	ALBEDO = col;
	ALPHA = a;
}
