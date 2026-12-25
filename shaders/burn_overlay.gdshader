shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, depth_prepass_alpha;
// Charred patches with smouldering edges, layered over a character's own material.
// Works in the mesh's own (skinned) space so the marks stay put on the body as it moves.
uniform sampler2D burn_noise : filter_linear_mipmap, repeat_enable;
uniform vec4 char_color : source_color = vec4(0.075, 0.062, 0.054, 1.0);
uniform vec4 ember : source_color = vec4(1.0, 0.36, 0.08, 1.0);
uniform float coverage = 0.5;   // 0 = no burns, 1 = nearly all charred
uniform float ember_energy = 1.4;
uniform float scale = 0.85;
uniform float seed = 0.0;
// A thin edge of dusty light, so a body between you and a fire still reads as a body.
uniform vec4 edge : source_color = vec4(0.62, 0.42, 0.34, 1.0);
uniform float edge_strength = 0.34;
varying vec3 lp;
varying vec3 ln;
void vertex() {
	// Mesh space can be in centimetres; bring it back to metres.
	float s = length(MODEL_MATRIX[0].xyz);
	lp = VERTEX * s + vec3(seed);
	ln = NORMAL;
}
float tri(vec3 p, vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= dot(w, vec3(1.0));
	return texture(burn_noise, p.zy).r * w.x + texture(burn_noise, p.xz).r * w.y + texture(burn_noise, p.xy).r * w.z;
}
void fragment() {
	float n = tri(lp * scale, normalize(ln));
	float t = 1.0 - coverage;
	float charred = smoothstep(t, t + 0.06, n);
	// A thin hot band where char meets skin or cloth, flickering like a coal.
	float band = smoothstep(t - 0.018, t, n) * (1.0 - smoothstep(t + 0.004, t + 0.03, n));
	// Only some edges are still burning.
	float live = smoothstep(0.45, 0.7, tri(lp * scale * 2.7 + vec3(7.3), normalize(ln)));
	band *= live;
	float flicker = 0.7 + 0.3 * sin(TIME * 5.0 + lp.y * 9.0 + lp.x * 5.0);
	ALBEDO = mix(char_color.rgb, char_color.rgb * 1.6, band);
	ROUGHNESS = 0.95;
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.6);
	float a = max(charred, band);
	float a2 = max(a, rim * 0.7);
	EMISSION = ember.rgb * band * ember_energy * flicker + edge.rgb * rim * edge_strength;
	ALPHA = a2;
}
