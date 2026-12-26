shader_type spatial;
// Grip panels in whatever Wren has cut them from. The material runs through the panel in the gun's
// own space; COLOR.r is how far in from the panel's edge a point is, so checkering stops at a border.
uniform int kind = 0;              // 0 walnut, 1 ivory, 2 black horn, 3 stag, 4 pearl, 5 chapel oak
uniform float checker = 0.0;
uniform sampler2D wood : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 p;
varying float inset;
float hash(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 q) { vec2 i = floor(q); vec2 f = fract(q); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 q) { float a = 0.5; float s = 0.0; for (int i = 0; i < 5; i++) { s += a * noise(q); q = q * 2.03 + 7.1; a *= 0.5; } return s; }
void vertex() { p = VERTEX; inset = COLOR.r; }
void fragment() {
	// Along the grip and across it.
	vec2 q = mat2(vec2(0.86, 0.5), vec2(-0.5, 0.86)) * vec2(p.z, p.y) * 100.0;   // cm
	float h = 0.0;
	vec3 c; float r = 0.45; float spec = 0.5; float coat = 0.35;
	if (kind == 1) {
		float g = fbm(q * vec2(9.0, 1.1)); float crack = smoothstep(0.035, 0.0, abs(fbm(q * vec2(3.5, 0.6) + 3.0) - 0.5)) * smoothstep(0.45, 0.7, noise(q * 0.8));
		c = mix(vec3(0.72, 0.62, 0.45), vec3(0.86, 0.80, 0.66), g); c = mix(c, vec3(0.30, 0.19, 0.09), crack * 0.75);
		c *= mix(0.62, 1.0, smoothstep(0.0, 0.5, inset + 0.12)); r = 0.30; coat = 0.6; h = -crack * 0.10;
	} else if (kind == 2) {
		float g = fbm(q * vec2(5.0, 0.7) + 11.0); c = mix(vec3(0.010, 0.009, 0.009), vec3(0.085, 0.055, 0.035), smoothstep(0.45, 0.8, g)); r = 0.22; coat = 0.8;
	} else if (kind == 3) {
		float g = fbm(q * vec2(2.6, 0.9) + 4.0); float v = abs(fbm(q * vec2(3.4, 1.1)) * 2.0 - 1.0);
		c = mix(vec3(0.62, 0.52, 0.36), vec3(0.17, 0.095, 0.045), smoothstep(0.15, 0.75, g + 0.25 - v)); h = (g - v * 0.5) * 0.9; r = 0.7; coat = 0.1;
	} else if (kind == 4) {
		float g = fbm(q * 1.7); float f = dot(normalize(NORMAL), normalize(VIEW)); float ph = g * 9.0 + f * 5.0 + p.y * 60.0;
		c = 0.62 + 0.20 * cos(ph + vec3(0.0, 2.1, 4.2)); c = mix(vec3(0.82, 0.82, 0.80), c, 0.55); r = 0.16; coat = 1.0; spec = 0.8;
	} else if (kind == 5) {
		c = texture(wood, q.yx * vec2(0.09, 0.22) + 0.37).rgb; c = mix(vec3(dot(c, vec3(0.33))), c, 0.4) * vec3(0.42, 0.37, 0.32); float g = fbm(q * vec2(16.0, 1.0)); c *= mix(0.5, 1.15, g); h = g * 0.22; r = 0.62;
	} else {
		c = texture(wood, q.yx * vec2(0.09, 0.22)).rgb * vec3(0.80, 0.62, 0.50); h = 0.0; r = 0.42;
	}
	float m = checker * smoothstep(0.30, 0.36, inset);
	if (m > 0.0) {
		vec2 d = vec2(q.x * 1.6 + q.y, q.x * 1.6 - q.y) * 4.6; float px = fwidth(d.x) + fwidth(d.y); float fade = 1.0 - smoothstep(0.35, 1.1, px);
		vec2 t = abs(fract(d) - 0.5) * 2.0; float dia = min(1.0 - t.x, 1.0 - t.y);
		h = mix(h, dia * 0.55 * fade, m); c *= mix(1.0, mix(0.62, mix(0.35, 1.1, dia), fade), m); r = mix(r, 0.62, m); coat *= 1.0 - 0.7 * m;
		float line = smoothstep(0.30, 0.32, inset) * smoothstep(0.42, 0.38, inset); c *= 1.0 - 0.6 * line * checker;
	}
	// Bump from the height, in view space.
	vec3 dx = dFdx(VERTEX); vec3 dy = dFdy(VERTEX); vec3 n = normalize(NORMAL);
	vec3 r1 = cross(dy, n); vec3 r2 = cross(n, dx); float det = dot(dx, r1); float k = 0.0006;
	vec3 g = sign(det) * (dFdx(h) * k * r1 + dFdy(h) * k * r2);
	NORMAL = normalize(abs(det) * n - g);
	ALBEDO = c; ROUGHNESS = r; SPECULAR = spec; CLEARCOAT = coat; CLEARCOAT_ROUGHNESS = 0.18;
}
