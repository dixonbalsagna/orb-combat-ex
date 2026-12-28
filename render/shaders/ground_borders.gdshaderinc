// Where two kinds of ground meet on a tile (docs/rendering/sand-triangles.md, docs/rendering/pending/shore-sand). RenderGroundBorders reads the two numbers (data/render/ground-borders.json).
// With both at 0 nothing here runs, and a border is the one terrain.gdshaderinc always drew. render/tools/shore_check.gd holds a twin of these lines and of those in terrain.gdshaderinc that
// use them: a change here is a change there.
uniform float shore = 0.0;    // the sea floor's ground starts this many units under the sea's level (0); over that, sand. 0: off
uniform int kind_edge = 0;    // 0: a border's band and its swing are counted in the tile's points, so they grow with the tile. 1: as wide on every tile as on the finest. 2: that, and the border runs across between the points, not along their squares
const int KIND_SEA = 0;       // RenderBiomeLook.FINE: ocean,
const int KIND_SAND = 12;     // ... and beach

int kb_kind(ivec2 a, int la) {
	return int(tile_id(a, la).r * 255.0 + 0.5);   // (tile_read.gdshaderinc: a kept tile's points lie in a block)
}

// Which of the four corners are of kind id: 1 for each that is.
vec4 kb_of(ivec4 k, int id) {
	return vec4(k.x == id ? 1.0 : 0.0, k.y == id ? 1.0 : 0.0, k.z == id ? 1.0 : 0.0, k.w == id ? 1.0 : 0.0);
}

// kind_edge 2. The kind that weighs most among the four points round the pixel, each point weighing as in a straight mix of the four: where two weigh the same the border runs, so it cuts across a
// square, and along the square's side it meets the next one's. The flat band is `reach` points to either side of it.
// u: the pixel's place in the tile's points. a and b: the two kinds, the same one off the band. f: 0.5 on the band, else 0.
void kb_contour(vec2 u, float reach, int la, out int a, out int b, out float f) {
	ivec2 n = clamp(ivec2(floor(u)), ivec2(0), ivec2(26));
	vec2 t = clamp(u - vec2(n), vec2(0.0), vec2(1.0));
	ivec4 k = ivec4(kb_kind(n, la), kb_kind(n + ivec2(1, 0), la), kb_kind(n + ivec2(0, 1), la), kb_kind(n + ivec2(1, 1), la));
	a = k.x;
	b = k.x;
	f = 0.0;
	if (k.y == k.x && k.z == k.x && k.w == k.x) {
		return;
	}
	vec4 w = vec4((1.0 - t.x) * (1.0 - t.y), t.x * (1.0 - t.y), (1.0 - t.x) * t.y, t.x * t.y);
	vec4 s = vec4(dot(w, kb_of(k, k.x)), dot(w, kb_of(k, k.y)), dot(w, kb_of(k, k.z)), dot(w, kb_of(k, k.w)));   // each corner's kind, by all its corners
	float most = s.x;
	if (s.y > most) {
		most = s.y;
		a = k.y;
	}
	if (s.z > most) {
		most = s.z;
		a = k.z;
	}
	if (s.w > most) {
		most = s.w;
		a = k.w;
	}
	b = a;
	float next = -1.0;
	if (k.x != a && s.x > next) {
		next = s.x;
		b = k.x;
	}
	if (k.y != a && s.y > next) {
		next = s.y;
		b = k.y;
	}
	if (k.z != a && s.z > next) {
		next = s.z;
		b = k.z;
	}
	if (k.w != a && s.w > next) {
		next = s.w;
		b = k.w;
	}
	// How far off the border is: the lead of the first over the second, by how fast that lead grows here.
	vec4 d = kb_of(k, a) - kb_of(k, b);
	vec2 g = vec2(mix(d.y - d.x, d.w - d.z, t.y), mix(d.z - d.x, d.w - d.y, t.x));
	if (most - next < reach * length(g)) {
		f = 0.5;
		int lo = min(a, b);   // one order over the whole band: what takes one kind of the two (the pattern, the layers) takes the same one on both sides of the border
		b = max(a, b);
		a = lo;
	} else {
		b = a;
	}
}
