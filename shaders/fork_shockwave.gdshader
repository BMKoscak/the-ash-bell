shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The Cantor's note: a ring of heat-bright sound racing out across the ash, with a fainter
// echo ring behind it and noisy, broken edges. Drive `progress` 0..1.
uniform float progress = 0.0;
uniform vec3 color = vec3(1.0, 0.5, 0.18);

float hash(vec2 p) { uvec2 q = uvec2(ivec2(floor(p + 0.5)) + 32768); q = q * uvec2(1597334673u, 3812015801u); uint v = (q.x ^ q.y) * 1597334673u; v ^= v >> 15u; return float(v & 0xffffffu) / float(0xffffff); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float edge = vnoise(vec2(a * 6.0, progress * 8.0)) * 0.05;
	float front = progress * 0.95 + edge;
	float ring = smoothstep(0.035, 0.0, abs(r - front));
	float echo = smoothstep(0.035, 0.0, abs(r - front * 0.72)) * 0.45;
	float fade = (1.0 - progress) * (1.0 - progress);
	float streak = 0.6 + 0.4 * vnoise(vec2(a * 18.0, r * 4.0 - progress * 6.0));
	ALBEDO = color * (ring * 1.6 + echo) * fade * streak * 0.9;
}
