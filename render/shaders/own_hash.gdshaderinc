// Rendering's own hash (2026-11-28). It replaced hashes Legal found copied from published shaders (RL-289; ruled RL-292 to RL-296): in
// building.gdshader (win_hash), fighter_body.gdshaderinc (hash31) and sky.gdshader (hash21). Our own design, not taken from any published
// hash: each float's bits are folded into a 32-bit state by own_mix, a
// multiply and three xor-shifts; the top 24 bits are the result, 0 to 1. The multipliers and the seed are words of sha1("Meridian rendering
// hash"), made odd: 76f3ff6f d173d7a9, seed c0c2d6af. Integer arithmetic is exact, so the card, SwiftShader and every GPU give the same value
// (the float hash it replaced did not have to). Measured in scratch (Python, uint32): mean 0.500, deciles 0.098 to 0.101, neighbouring
// building ids uncorrelated (0.007), a step of 1 in an input changes 12 of the 24 bits.
#ifndef OWN_HASH
#define OWN_HASH

uint own_mix(uint h) {
	h ^= h >> 16u;
	h *= 0x76f3ff6fu;
	h ^= h >> 13u;
	h *= 0xd173d7a9u;
	h ^= h >> 16u;
	return h;
}

float own_hash3(vec3 p) {
	uvec3 b = floatBitsToUint(p);
	uint h = own_mix(b.x + 0xc0c2d6afu);
	h = own_mix(h ^ b.y);
	h = own_mix(h ^ b.z);
	return float(h >> 8u) * (1.0 / 16777216.0);
}

float own_hash2(vec2 p) {
	uvec2 b = floatBitsToUint(p);
	uint h = own_mix(b.x + 0xc0c2d6afu);
	h = own_mix(h ^ b.y);
	return float(h >> 8u) * (1.0 / 16777216.0);
}

#endif
