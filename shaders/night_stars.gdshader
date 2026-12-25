shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled, shadows_disabled;
// A cold clear sky: stars in three sizes and the pale band of the Milky Way. `fade` brings them out.
uniform float fade : hint_range(0.0, 1.0) = 0.0;
varying vec3 dir;

void vertex() { dir = VERTEX; }

vec3 h3(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

float stars(vec3 d, float cells, float keep, float size, out vec3 tint) {
	vec3 q = d * cells;
	vec3 c = floor(q);
	vec3 r = h3(c + 7.0);
	vec3 at = normalize(c + 0.25 + 0.5 * h3(c + 91.0));
	float a = distance(at, d);
	float tw = 0.78 + 0.22 * sin(TIME * (1.5 + r.x * 4.0) + r.y * 40.0);
	tint = mix(vec3(0.70, 0.82, 1.0), vec3(1.0, 0.86, 0.68), r.z * r.z);
	return step(1.0 - keep, r.x) * smoothstep(size, size * 0.25, a) * (0.35 + 0.65 * r.y) * tw;
}

float noise(vec3 p) {
	vec3 i = floor(p); vec3 f = smoothstep(0.0, 1.0, fract(p));
	float s = 0.0;
	for (int k = 0; k < 8; k++) {
		vec3 o = vec3(float(k & 1), float((k >> 1) & 1), float((k >> 2) & 1));
		vec3 w = mix(1.0 - f, f, o);
		s += h3(i + o).x * w.x * w.y * w.z;
	}
	return s;
}

void fragment() {
	vec3 d = normalize(dir);
	vec3 ta; vec3 tb; vec3 tc;
	float a = stars(d, 90.0, 0.10, 0.0012, ta);
	float b = stars(d, 46.0, 0.06, 0.0017, tb);
	float c = stars(d, 17.0, 0.05, 0.0024, tc);
	vec3 axis = normalize(vec3(0.82, 0.34, 0.46));
	float band = exp(-pow(dot(d, axis) * 4.2, 2.0));
	float cloud = noise(d * 7.0) * 0.6 + noise(d * 19.0) * 0.4;
	vec3 col = ta * a * (1.0 + 2.0 * band) + tb * b * 2.4 + tc * c * 5.0;
	col += vec3(0.30, 0.36, 0.52) * band * smoothstep(0.30, 0.80, cloud) * 0.085;
	ALBEDO = col * fade * smoothstep(0.02, 0.32, d.y);
}
