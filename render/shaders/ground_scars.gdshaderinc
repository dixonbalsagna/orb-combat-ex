// The ground's scars where they lie on the planet (ground B step 3; RenderGroundScars; docs/rendering/pending/ground-scars): a beam's scorch,
// Art's scar along it, its glow, a beam crater's glow and a slide's paving cracks, from World's store records, not the strip's columns along the
// fight's line (a turn of the line carried those over new ground, and the sim laid them again from the store every few ticks).
uniform int gs_on = 0;
uniform sampler2D gs_tex : filter_nearest, repeat_disable;   // a row per item, four RGBAF texels: the runs (rows 0 to 15), cracks (16 to 31), hot craters (32 to 39)
uniform ivec3 gs_n = ivec3(0);     // the runs, cracks and hot craters in it
uniform float gs_r = 1.0;          // the planet's radius (SimField.R)
uniform float gs_now = 0.0;        // the sim's clock (S.T): the records' times are on it
uniform float gs_tau = 1.6;        // ImpactFx.HEAT_TAU: a glow falls to 1/e in this many seconds
uniform float gs_scar_min = 0.27;  // RenderLook.SCAR_MIN: where a run's burn ends, as the strip's scar runs did
uniform float gs_col = 32.0;       // the column's width: Art's outline wobbles at the strip's rate along a run

// The scars at planet direction q: the scorch's burn at the pixel (as the strip's v_scorch), its glow (v_heat), the slide cracks (v_crack), and
// for Art's scar the nearest run's |z| over the band's width (sz; 1e9 for none) with the burn along that run there (sb, for the band's threshold).
void gs_eval(vec3 q, out float burn, out float heat, out float crack, out float sz, out float sb) {
	burn = 0.0;
	heat = 0.0;
	crack = 0.0;
	sz = 1.0e9;
	sb = 0.0;
	for (int k = 0; k < gs_n.x; k++) {
		vec4 a0 = texelFetch(gs_tex, ivec2(0, k), 0);   // the side n, the half width
		float hw = max(a0.w, 1.0);
		float z = gs_r * asin(clamp(dot(q, a0.xyz), -1.0, 1.0));
		if (abs(z) >= hw) {
			continue;
		}
		vec4 a1 = texelFetch(gs_tex, ivec2(1, k), 0);   // the first sample p, the last's place along
		vec4 a2 = texelFetch(gs_tex, ivec2(2, k), 0);   // the heading t, the burn
		float s = gs_r * atan(dot(q, a2.xyz), dot(q, a1.xyz));
		float de = s < 0.0 ? -s : max(s - a1.w, 0.0);   // past the run's end samples
		if (de >= hw) {
			continue;
		}
		float fe = 1.0 - (de / hw) * (de / hw);
		float bs = a2.w * fe;                          // the burn along the run here, as the strip's column had it
		float across = 1.0 - (z / hw) * (z / hw);
		burn = max(burn, bs * across);
		vec4 a3 = texelFetch(gs_tex, ivec2(3, k), 0);   // the first and last samples' times, the glow's start
		float ts = mix(a3.x, a3.y, clamp(s / max(a1.w, 1.0), 0.0, 1.0));   // the beam's front passed here then
		heat = max(heat, a3.z * exp(-max(gs_now - ts, 0.0) / gs_tau) * across * fe);
		// Art's scar (as the strip drew it per column): a band along the run, its width the groove's share, tapered over the last quarter of the
		// run at both ends, its outline wobbling along it, each side its own.
		float ext = hw * sqrt(max(0.0, 1.0 - gs_scar_min / max(a2.w, 0.001)));
		float slo = -ext;
		float shi = a1.w + ext;
		float left = clamp(min(s - slo, shi - s) / max(0.25 * (shi - slo), gs_col), 0.0, 1.0);
		float pp = clamp((bs - groove_i0) / groove_ip, groove_pmin, groove_pmax);
		float spn = clamp((pp - groove_pmin) / max(groove_pmax - groove_pmin, 0.001), 0.0, 1.0);
		float swid = (groove_w0 + groove_wp * pp) * scar_look.x * (0.55 + 0.45 * spn) * left * (1.0 + scar_look.y * tile_tri((s / gs_col + (z > 0.0 ? 13.0 : 0.0)) * scar_look.z));
		float zz = abs(z) / max(swid, 1.0);
		if (zz < sz) {
			sz = zz;
			sb = bs;
		}
	}
	for (int k = 0; k < gs_n.y; k++) {
		vec4 c0 = texelFetch(gs_tex, ivec2(0, 16 + k), 0);   // a, the crack's intensity
		vec4 c1 = texelFetch(gs_tex, ivec2(1, 16 + k), 0);   // b, its half width
		vec3 e = c1.xyz - c0.xyz;
		float u = clamp(dot(q - c0.xyz, e) / max(dot(e, e), 1.0e-24), 0.0, 1.0);
		float d = length(q - (c0.xyz + e * u)) * gs_r;   // WorldStore.crackAt: its intensity within the half width, falling smoothly to none at twice it
		if (d >= 2.0 * c1.w) {
			continue;
		}
		float f = d <= c1.w ? 1.0 : 1.0 - (d - c1.w) / c1.w;
		crack = max(crack, f * f * (3.0 - 2.0 * f) * c0.w);
	}
	for (int k = 0; k < gs_n.z; k++) {
		vec4 h0 = texelFetch(gs_tex, ivec2(0, 32 + k), 0);   // a beam crater's centre, radius
		vec4 h1 = texelFetch(gs_tex, ivec2(1, 32 + k), 0);   // its glow's start, its time
		float u = length(q - h0.xyz) * gs_r / max(h0.w, 1.0);
		if (u < 1.0) {
			heat = max(heat, h1.x * exp(-max(gs_now - h1.y, 0.0) / gs_tau) * (1.0 - u * u));
		}
	}
}
