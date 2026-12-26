// What makes lying snow (and Saltwell's salt) read as snow up close: wind ripples, lumps, crystals.
float snow_height(sampler2D noise, vec2 p) {
	float c = 0.8776, s = 0.4794;
	vec2 w = vec2(c * p.x - s * p.y, s * p.x + c * p.y);
	return texture(noise, w * vec2(0.11, 0.40)).r * 0.60
		+ texture(noise, w * vec2(0.45, 1.30) + 0.3).r * 0.26
		+ texture(noise, p * 2.6).r * 0.10
		+ texture(noise, p * 6.5 + 0.7).r * 0.04;
}

// xy: slope of the surface, z: height 0..1
vec3 snow_relief(sampler2D noise, vec2 p) {
	float e = 0.035;
	float h = snow_height(noise, p);
	return vec3((snow_height(noise, p + vec2(e, 0.0)) - h) / e, (snow_height(noise, p + vec2(0.0, e)) - h) / e, h);
}

float snow_hash(vec2 p) { uvec2 q = uvec2(ivec2(floor(p + 0.5)) + 32768); q = q * uvec2(1597334673u, 3812015801u); uint v = (q.x ^ q.y) * 1597334673u; v ^= v >> 15u; return float(v & 0xffffffu) / float(0xffffff); }

// One crystal in a few hundred turns its face to the light as he walks.
float snow_glitter(vec2 p, vec3 view, float dist) {
	float g = snow_hash(floor(p * 95.0));
	float turn = fract(g * 7.0 + dot(view, vec3(5.0, 3.0, 4.0)));
	return step(0.988, g) * smoothstep(0.86, 1.0, turn) * smoothstep(11.0, 2.0, dist);
}
