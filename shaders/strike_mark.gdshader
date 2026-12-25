shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled, shadows_disabled;
// Where the ground is about to open: a dark scorch, glowing cracks, and a ring that closes as time runs out.
uniform vec4 tint : source_color = vec4(1.0, 0.4, 0.1, 1.0);
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float progress = 0.0;
uniform float bright = 2.4;
uniform float fade = 1.0;
varying vec2 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	float r = length(c);
	float n = texture(noise_tex, at * 0.35).r;
	float inside = 1.0 - smoothstep(0.82, 0.96, r + (n - 0.5) * 0.12);
	float crack = (1.0 - smoothstep(0.0, 0.05, abs(n - 0.5))) * inside * smoothstep(0.0, 0.5, progress);
	float rim = smoothstep(0.80, 0.88, r) * (1.0 - smoothstep(0.90, 0.99, r));
	float closing = 1.0 - smoothstep(0.0, 0.06, abs(r - mix(0.9, 0.05, progress)));
	float glow = rim * 0.9 + closing * 0.8 * inside + crack * 1.3 + inside * progress * progress * 0.35;
	ALBEDO = mix(vec3(0.015, 0.01, 0.01), tint.rgb * bright, clamp(glow, 0.0, 1.0));
	ALPHA = clamp(inside * 0.45 + glow, 0.0, 1.0) * fade;
}
