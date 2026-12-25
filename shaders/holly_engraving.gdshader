shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;
// Holly cut into plated steel: leaves strung along a vine, projected from the side of the gun, the
// cuts darkened with old polish, the berries picked out in red gold.
varying vec3 p;
varying vec3 n;

void vertex() { p = VERTEX; n = NORMAL; }

float leaf(vec2 q, float a) {
	q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * q;
	float t = clamp(q.x / 0.42, 0.0, 1.0);
	float w = 0.135 * sin(t * PI) * (0.78 + 0.22 * abs(sin(t * PI * 3.0)));   // spined edge
	float d = abs(q.y) - w;
	float rim = 1.0 - smoothstep(0.012, 0.030, abs(d));
	float rib = (1.0 - smoothstep(0.008, 0.020, abs(q.y))) * step(d, 0.0);
	return max(rim, rib) * step(0.0, q.x) * step(q.x, 0.42);
}

void fragment() {
	// Work in the two longest directions so the pattern runs along the barrel.
	vec2 uv = (abs(n.x) > 0.5 ? p.zy : p.zx) * 46.0;
	vec2 c = vec2(floor(uv.x), floor(uv.y));
	vec2 f = vec2(fract(uv.x), fract(uv.y) - 0.5);
	float side = mod(c.x + c.y, 2.0) < 0.5 ? 1.0 : -1.0;
	float vine = 1.0 - smoothstep(0.016, 0.036, abs(f.y - 0.12 * sin(uv.x * PI)));
	float cut = max(vine, max(leaf(f - vec2(0.22, 0.02 * side), 0.75 * side), leaf(f - vec2(0.50, -0.02 * side), -0.75 * side)));
	float berry = 1.0 - smoothstep(0.040, 0.055, length(f - vec2(0.36, 0.06 * side)));
	float px = fwidth(uv.x) + fwidth(uv.y);
	float fade = 1.0 - smoothstep(0.10, 0.45, px);
	ALBEDO = mix(vec3(0.05, 0.055, 0.065), vec3(0.95, 0.30, 0.16), berry);
	METALLIC = mix(0.4, 1.0, berry);
	ROUGHNESS = mix(0.7, 0.25, berry);
	ALPHA = max(cut * 0.72, berry) * fade;
}
