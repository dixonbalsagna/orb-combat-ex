// L3: the Look Profile's energy, wrapped round a fighter's body (docs/vfx/look-l3.md). The energy toy's layer pass (prototype/energy-toy/, the team's own page) written for the game: movement (where the pattern lives and travels),
// shape (how much energy is at a point), finish (what it is made of). The hash, the distances and the smooth join are this project's own code.
// Space: toy units (about the figure's height = 1.2), y up, the figure's middle at (0, -0.14).

uniform int uCount = 0;
// Loop lengths are uniforms ON PURPOSE: with a fixed length the web build's shader compiler (through D3D) unrolls every loop into one huge program and takes tens of seconds; with a length it only learns at run time it keeps them
// as loops. Nothing sets these: their values here are the shader's.
uniform int uOctaves = 4;
uniform int uNear = 1;       // a particle's grid neighbours looked at each side
uniform int uTwo = 2;
uniform int uThree = 3;
uniform int uFour = 4;
uniform vec4 uA[5];     // shape, movement, finish, seed
uniform vec4 uB[5];     // power, size, speed, amount
uniform vec4 uC[5];     // reach, erratic, vibrate, detail
uniform vec4 uD[5];     // form, spin, colour shift, colour range
uniform vec4 uE[5];     // colour drift, weight, twist, warp
uniform vec3 uPa[5];    // cosine palette: a + b * cos(2 pi (c t + d))
uniform vec3 uPb[5];
uniform vec3 uPc[5];
uniform vec3 uPd[5];
uniform float uTime = 0.0;     // the sim's clock, seconds: frozen when the sim is
uniform float uLinger = 0.0;   // the look's trail slider: streaks stretch (version 1 keeps no last frame)

// --------------------------------------------------------------------------------------------------- noise (our own)
float h21(vec2 p) {
	uvec2 q = floatBitsToUint(p);
	uint h = (q.x * 1597668379u) ^ (q.y * 2072850069u + 493827495u);
	h ^= h >> 15u;
	h *= 1285010147u;
	h ^= h >> 13u;
	h *= 711827271u;
	h ^= h >> 16u;
	return float(h >> 8u) / 16777216.0;
}

vec2 h22(vec2 p) {
	return vec2(h21(p), h21(p + vec2(37.25, 11.75)));
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	float a = h21(i);
	float b = h21(i + vec2(1.0, 0.0));
	float c = h21(i + vec2(0.0, 1.0));
	float d = h21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float amp = 0.5;
	float sum = 0.0;
	for (int i = 0; i < uOctaves; i++) {
		sum += amp * vnoise(p);
		p = vec2(p.x * 1.7 - p.y * 1.1, p.x * 1.1 + p.y * 1.7) + vec2(5.31, 2.17);
		amp *= 0.5;
	}
	return sum;
}

float n1(float x) {
	float i = floor(x);
	float f = x - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(h21(vec2(i, 0.5)), h21(vec2(i + 1.0, 0.5)), f);
}

float fbm1(float x) {
	return 0.5 * n1(x) + 0.25 * n1(x * 2.07 + 7.0) + 0.125 * n1(x * 4.11 + 3.0) + 0.0625 * n1(x * 8.3 + 1.0);
}

// the distance from p to the segment a to b
float seg_dist(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 1.0e-6), 0.0, 1.0);
	return length(p - a - ab * t);
}

vec3 pal(int i, float t) {
	return clamp(uPa[i] + uPb[i] * cos(6.2831853 * (uPc[i] * t + uPd[i])), vec3(0.0), vec3(1.0));
}

// --------------------------------------------------------------------------------------------------- what is wrapped
// The figure's geometry for the movements: g_d is the distance to the body's outline (toy units), the rest is the toy's aura panel.
const vec2 G_C = vec2(0.0, -0.1);
const vec2 G_TOP = vec2(0.0, 0.52);
const float G_R = 0.55;

float along_of(vec2 p) {
	float an = atan(p.x, p.y - G_C.y);
	return (abs(an) + 0.22 * sin(an)) * G_R;
}

// MOVEMENT: q where the pattern lives, mv which way it travels, env where it fades
void behave(int bh, vec2 p, float g_d, float al, float T, float reach, float seed, float spin, out vec2 q, out vec2 mv, out float env) {
	float d = g_d;
	float dd = max(g_d, 0.0);
	q = vec2(al, d);
	mv = vec2(0.0);
	env = 1.0;
	if (bh == 0) {            // jump off the body
		mv = vec2(0.0, -0.55);
		float gate = smoothstep(0.3, 0.7, vnoise(vec2(al * 2.5 + seed, T * 0.6)));
		env = exp(-dd / (0.2 * reach)) * step(-0.04, d) * (0.35 + 0.65 * gate);
	} else if (bh == 1) {     // arc between points
		q.y = d - 0.07 * reach * sin(al * 7.0 + T * 1.5 + seed);
		mv = vec2(-0.45, 0.0);
		env = (1.0 - smoothstep(0.0, 0.26 * reach, abs(q.y - 0.08 * reach))) * step(-0.06, d);
	} else if (bh == 2) {     // ripple out
		mv = vec2(0.0, -0.4);
		env = exp(-dd / (0.27 * reach)) * step(-0.02, d);
	} else if (bh == 3) {     // float above the head
		vec2 A = G_TOP + vec2(0.04 * sin(T * 0.6 + seed), 0.2 + 0.03 * sin(T * 0.9));
		q = p - A;
		mv = vec2(-0.08, 0.0);
		env = 1.0 - smoothstep(0.25, 1.0, length(q * vec2(1.0, 1.7)) / (0.42 * reach));
	} else if (bh == 4) {     // rain down from above the head
		q = p - G_TOP - vec2(0.0, 0.2);
		mv = vec2(0.0, 0.6);
		env = (1.0 - smoothstep(0.1 * reach, 0.5 * reach, abs(q.x))) * (1.0 - smoothstep(-0.1, 0.06, q.y)) * smoothstep(-1.7 * reach, -0.7 * reach, q.y);
	} else {                  // cling and vibrate (and any movement this version does not draw)
		env = 1.0 - smoothstep(0.0, 0.34 * reach, abs(d - 0.03));
	}
	mv.x += spin * 0.5;
}

// small moving bodies: sparks (streak > 0) and round motes (streak 0)
float parts(vec2 q, vec2 off, vec2 mv, float cs, float prob, float streak, float err, float T, float seed, float rad, out float hsh) {
	vec2 u = (q + off) / cs;
	vec2 id = floor(u);
	vec2 f = u - id;
	vec2 dir = length(mv) > 0.001 ? normalize(mv) : vec2(0.0, 1.0);
	float m = 0.0;
	hsh = 0.5;
	for (int y = -uNear; y <= uNear; y++) {
		for (int x = -uNear; x <= uNear; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 cid = id + o;
			vec2 h = h22(cid + vec2(seed * 17.0));
			if (h.x > prob) {
				continue;
			}
			vec2 c = o + vec2(0.5) + 0.4 * (h22(cid + vec2(3.1 + seed)) - vec2(0.5));
			c += err * 1.1 * vec2(vnoise(vec2(h.x * 40.0, T * 2.6)) - 0.5, vnoise(vec2(h.y * 40.0, T * 2.6 + 5.0)) - 0.5);
			vec2 r = f - c;
			float along = dot(r, dir);
			float side = dot(r, vec2(-dir.y, dir.x));
			float dl = length(vec2(max(abs(along) - streak, 0.0), side));
			float v = (1.0 - smoothstep(0.0, rad, dl)) * (0.55 + 0.45 * sin(h.y * 6.283 + T * (1.5 + h.x * 2.0)));
			if (v > m) {
				m = v;
				hsh = h.y;
			}
		}
	}
	return m;
}

// little forms: an atom with electrons, a crystal, a glyph
// pad: half a screen pixel in the form's own units, so its strokes never fall under what the screen can show
float glyph(vec2 r, float form, float h, float T, float pad) {
	float v = 0.0;
	if (form < 0.34) {
		v = 1.0 - smoothstep(0.03 + pad, 0.075 + pad, length(r));
		for (int k = 0; k < uThree; k++) {
			float a = float(k) * 1.0472 + h * 3.0;
			vec2 e = vec2(cos(a) * r.x + sin(a) * r.y, -sin(a) * r.x + cos(a) * r.y);
			v = max(v, (1.0 - smoothstep(pad, 0.04 + pad, abs(length(e * vec2(1.0, 2.8)) - 0.29))) * 0.65);
			float ea = T * (3.0 + float(k)) + h * 10.0;
			v = max(v, 1.0 - smoothstep(0.02 + pad, 0.07 + pad, length(e - vec2(cos(ea), sin(ea) / 2.8) * 0.29)));
		}
	} else if (form < 0.67) {
		float di = abs(r.x) * 1.4 + abs(r.y) - 0.3;
		v = 1.0 - smoothstep(pad, 0.04 + pad, abs(di));
		v = max(v, (1.0 - smoothstep(0.0, 0.025, abs(r.x))) * step(di, 0.0) * 0.6);
		v = max(v, (1.0 - smoothstep(0.0, 0.025, abs(r.y + 0.06))) * step(di, 0.0) * 0.6);
	} else {
		for (int k = 0; k < uThree; k++) {
			vec2 a = (floor(h22(vec2(h * 91.0 + float(k), 1.0)) * 3.0) - vec2(1.0)) * 0.2;
			vec2 b = (floor(h22(vec2(h * 57.0 + float(k), 2.0)) * 3.0) - vec2(1.0)) * 0.2;
			v = max(v, 1.0 - smoothstep(0.005 + pad, 0.04 + pad, seg_dist(r, a, b)));
		}
		v = max(v, 0.5 * (1.0 - smoothstep(0.0, 0.03, abs(length(r) - 0.36))));
	}
	return v;
}

float forms(vec2 q, vec2 off, float cs, float prob, float form, float err, float vib, float T, float seed, float px, out float hsh) {
	vec2 u = (q + off) / cs;
	vec2 id = floor(u);
	vec2 f = u - id;
	vec2 h = h22(id + vec2(seed * 13.0));
	hsh = h.y;
	if (h.x > prob) {
		return 0.0;
	}
	vec2 c = vec2(0.5) + 0.16 * (h22(id + vec2(7.7)) - vec2(0.5));
	c += err * 0.12 * vec2(vnoise(vec2(h.x * 40.0, T * 2.6)) - 0.5, vnoise(vec2(h.y * 40.0, T * 2.6 + 5.0)) - 0.5);
	c += vib * 0.035 * vec2(sin(T * 55.0 + h.x * 40.0), cos(T * 49.0 + h.y * 40.0));     // position only, about 9 a second
	vec2 r = f - c;
	float a = T * (h.x - 0.5);
	r = vec2(cos(a) * r.x + sin(a) * r.y, -sin(a) * r.x + cos(a) * r.y);
	return min(1.0, 1.35 * glyph(r, form, h.y, T, 0.35 * px / cs));      // a touch brighter than the toy's: each is a few pixels here
}

// lightning: a path with a fractal sideways wobble, redrawn at most twice a second with a cross-fade (never a hard blink)
float bolts(vec2 q, float T, float spd, float size, float reach, float dens, float det, float seed, bool leap, float err, out float hsh) {
	float st = T * min(1.2 + spd * 0.6, 2.0);
	float k0 = floor(st);
	float fr = st - k0;
	float m = 0.0;
	hsh = 0.5;
	for (int e = 0; e < uTwo; e++) {
		float kk = k0 + float(e);
		float w = (e == 0) ? cos(fr * 1.5708) : sin(fr * 1.5708);
		w *= w;
		for (int j = 0; j < uFour; j++) {
			vec2 h = h22(vec2(kk * 7.0 + float(j) * 13.0, seed * 31.0 + float(j)));
			if (float(j) > dens * 2.0) {
				continue;
			}
			float x0 = (h.x * 2.0 - 1.0) * 1.6;
			float t;
			float hgt;
			float envl;
			if (leap) {
				t = q.y / (reach * 0.9 * (0.5 + h.y));
				hgt = q.x - x0;
				envl = t * 1.2 + 0.1;
			} else {
				t = (q.x - x0) / ((0.35 + 0.5 * h.y) * size);
				hgt = q.y - reach * 0.45 * sin(3.14159 * clamp(t, 0.0, 1.0));
				envl = sin(3.14159 * clamp(t, 0.0, 1.0));
			}
			if (t < 0.0 || t > 1.0) {
				continue;
			}
			float disp = (fbm1(t * 5.0 + kk * 3.0 + float(j) * 9.0 + seed) - 0.47) * 0.5 * size * (0.4 + det) * envl;
			disp += err * 0.25 * (vnoise(vec2(t * 14.0, kk + T * 3.0)) - 0.5) * envl;
			float v = w * clamp(0.010 / (abs(hgt - disp) + 0.004), 0.0, 1.0) * (leap ? (1.0 - t) : 1.0);
			if (v > m) {
				m = v;
				hsh = h.y;
			}
		}
	}
	return m;
}

// SHAPE: how much energy is at this point, 0 to about 1
float shape_of(int sh, vec2 q, vec2 mv, float T, vec4 B, vec4 C, vec4 D, float seed, float g_d, int bh, float err, float vib, float px, out float hsh) {
	float size = B.y;
	float spd = B.z;
	float dens = B.w;
	float reach = C.x;
	float det = C.w;
	vec2 off = mv * T * spd;
	hsh = 0.5;
	bool body = !(bh == 3 || bh == 4);
	if (sh == 1) {
		return 1.5 * parts(q, off, mv, 0.06 * size, dens * 0.42, (0.14 + det * 0.22) * (1.0 + 2.0 * uLinger), err, T, seed, max(0.11, px / (0.06 * size)), hsh);     // never thinner than the screen can show
	}
	if (sh == 2) {
		bool leap = !(bh == 1 || bh == 6);
		vec2 qb = q;
		if (bh == 3 || bh == 4) {
			qb.y = -qb.y;
		}
		return bolts(qb, T, spd, size, reach, dens, det, seed, leap, err, hsh);
	}
	if (sh == 3) {
		float k = 6.0 * dens / size;                                   // bands per unit
		vec2 dn = abs(mv.y) >= abs(mv.x) ? vec2(0.0, 1.0) : vec2(0.45, 1.0);
		float wob = bh == 1 ? 0.105 * reach : 0.0;                      // what the arc movement's own wobble moves the pattern, units a second at its fastest
		float lim = max(0.0, 2.0 / k - wob);
		float vel = clamp(dot(mv, dn) * spd, -lim, lim);                // never more than 2 bands a second past one spot, the wobble counted
		float ph = (dot(q, dn) + vel * T) * k * 6.2831853 + err * 4.0 * vnoise(q * 3.0 + vec2(T * 0.5));
		hsh = fract(ph / 6.2831853);
		return pow(0.5 + 0.5 * sin(ph), 1.0 + det * 6.0) * (0.7 + 0.3 * sin(q.x * k * 4.0 + ph * 0.37));
	}
	if (sh == 4) {
		vec2 u = (q + off * 0.5) * 2.4 / size + vec2(seed);
		float f = fbm(u + 1.5 * vec2(fbm(u + vec2(0.0, T * 0.15)), fbm(u + vec2(5.2, -T * 0.12))));
		hsh = f;
		return smoothstep(0.42 - 0.16 * dens - (bh == 3 ? 0.14 : 0.0), 0.8, f) * 1.3;      // the cloud over the head is a fuller one: it is small, and must read as a cloud
	}
	if (sh == 6) {
		return forms(q, off, 0.2 * size, dens * 0.6, D.x, err, vib, T, seed, px, hsh);
	}
	if (sh == 7) {
		float k = 40.0 * dens / size;
		float wob = bh == 1 ? 0.25 * reach : 0.0;                              // lines a second the arc's wobble adds through the bending noise
		float lim = max(0.0, 2.0 - wob) * 3.14159265 / max(k, 0.001);
		vec2 slow = vec2(clamp(mv.x * spd, -lim, lim), clamp(mv.y * spd, -lim, lim)) * T;      // never more than 2 lines a second past one spot (spec section 5)
		float wv = fbm(vec2(q.x * 3.0, (q.y + slow.y) * 1.2) + slow * 0.3 + vec2(seed));
		hsh = wv;
		return pow(abs(sin(q.x * k + 4.0 * wv + slow.x * k)), 18.0 - det * 9.0) * (0.4 + 0.6 * fbm(vec2(q.x * 8.0, q.y * 2.0) + slow));
	}
	// shell (and any shape this version does not draw)
	float n = fbm((q + off) * vec2(3.0, 5.0) / size + vec2(seed));
	hsh = n;
	return (body ? exp(-max(g_d, 0.0) / (0.11 * size)) * step(-0.05, g_d) : 1.0) * (0.45 + 0.75 * n);
}

// All the layers at a point: light (rgb) and darkness (a), before the limits.
vec4 energy_at(vec2 p0, float g_d, float layers_max, float grain_all, float px_all, float now) {
	vec3 L = vec3(0.0);
	float Dk = 0.0;
	int layers = min(uCount, int(layers_max));
	for (int i = 0; i < layers; i++) {
		vec4 A = uA[i];
		vec4 B = uB[i];
		vec4 C = uC[i];
		vec4 D = uD[i];
		vec4 Ev = uE[i];
		int sh = int(A.x + 0.5);
		int bh = int(A.y + 0.5);
		int mt = int(A.z + 0.5);
		float seed = A.w;
		float pw = B.x * Ev.y;
		if (pw < 0.003) {
			continue;
		}
		float vib = max(C.z, bh == 6 ? 0.5 : 0.0);
		float err = C.y;
		vec2 p = p0 + vib * 0.010 * vec2(sin(now * 57.0 + seed * 3.0), cos(now * 51.0 + seed * 5.0));
		float al = along_of(p);
		float T = now;
		vec2 q;
		vec2 mv;
		float env;
		behave(bh, p, g_d, al, T, C.x, seed, D.y, q, mv, env);
		q.x += Ev.z * q.y * 4.0;                                                                       // twist
		q += Ev.w * 0.22 * (vec2(vnoise(q * 3.0 + vec2(T * 0.3)), vnoise(q * 3.0 + vec2(7.0 - T * 0.3))) - vec2(0.5));   // warp
		if (env < 0.004) {
			continue;
		}
		float hsh;
		// the fine shapes only: their features are made a little bigger on a small figure (sparks and forms least, or they thin out); clouds and bands are broad already
		float gk = sh == 1 ? 0.2 : (sh == 6 ? 0.06 : ((sh == 2 || sh == 7) ? 0.6 : 0.0));
		float grain = 1.0 + (grain_all - 1.0) * gk;
		float m = clamp(shape_of(sh, q / grain, mv / grain, T, B, C, D, seed, g_d, bh, err, vib, 1.4 * px_all / grain, hsh) * env, 0.0, 1.5);
		if (m < 0.004) {
			continue;
		}
		vec2 off = mv * T * B.z;
		q /= grain;
		off /= grain;
		float tc = D.z + D.w * (m * 0.6 + hsh * 0.4) + Ev.x * now * 0.05;
		vec3 col = pal(i, tc);
		// seen small, soft light is lifted a little so a thin cloud or a few forms still read (viewing only, LP9; the dark finishes are strong already)
		if (mt == 0 || mt == 1) {
			pw *= 1.0 + (mt == 1 ? 0.8 : 0.4) * (grain_all - 1.0);
		}
		// FINISH: what that energy is made of
		if (mt == 1) {            // smoky fluid
			float s = fbm((q + off * 0.6) * 3.2 + 1.3 * vec2(fbm(q * 2.0 + vec2(0.0, now * 0.12)), fbm(q * 2.0 + vec2(7.0))));
			float ms = m * smoothstep(0.2, 0.65, s);
			L += col * ms * 1.5 * pw;
			Dk = max(Dk, ms * 0.3 * pw);
		} else if (mt == 2) {     // plasma
			float r = 1.0 - abs(2.0 * fbm((q + off) * 4.0 + vec2(now * 0.1)) - 1.0);
			r *= r;
			L += (col * m * (0.35 + 1.1 * r) + vec3(0.84) * pow(m, 3.0) * 0.45 * r) * pw;      // a pale heart, never white
		} else if (mt == 4) {     // dark energy: takes light away, with a bright rim at one level of density
			Dk = max(Dk, smoothstep(0.15, 0.5, m) * 0.97 * pw);
			L += col * (1.0 - smoothstep(0.0, 0.22, abs(m - 0.3))) * 0.9 * pw;
		} else if (mt == 5) {     // prism
			vec3 irid = vec3(0.5) + 0.5 * cos(6.2831853 * (vec3(m * 1.5 + tc) + vec3(0.0, 0.33, 0.67)));
			L += mix(col, irid, 0.7) * m * pw;
		} else if (mt == 8) {     // inked
			L += col * (floor(m * 4.0 + 0.5) / 4.0) * 0.9 * pw;
			Dk = max(Dk, smoothstep(0.06, 0.12, m) * (1.0 - smoothstep(0.16, 0.24, m)) * 0.75 * pw);
		} else {                  // soft glow (and any finish this version does not draw)
			L += col * pow(m, 1.3) * pw;
		}
	}
	return vec4(L, Dk);
}
