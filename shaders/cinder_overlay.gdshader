shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_back;
// Additive ember cracks + fire rim, layered over a character's own material.
uniform vec4 ember : source_color = vec4(1.0, 0.32, 0.06, 1.0);
uniform float crack_strength = 2.6;
uniform float rim_strength = 0.45;
uniform float vein_scale = 1.6;
uniform float pulse = 1.0;
uniform sampler2D crack_noise : filter_linear_mipmap, repeat_enable;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float tri(vec3 p, vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0)); w /= dot(w, vec3(1.0));
	return texture(crack_noise, p.zy).r * w.x + texture(crack_noise, p.xz).r * w.y + texture(crack_noise, p.xy).r * w.z;
}
void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float t = TIME * 0.35;
	float c = tri(wpos * vein_scale + vec3(0.0, -t, 0.0), n);
	// Thin bright veins where the cellular noise is near its ridge.
	float vein = smoothstep(0.86, 0.97, c);
	float flicker = 0.75 + 0.25 * sin(TIME * 7.0 + wpos.y * 4.0) * sin(TIME * 3.1);
	// abs(): some imported rigs arrive with inward-facing normals.
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	vec3 col = ember.rgb * (vein * crack_strength * flicker + rim * rim_strength) * pulse;
	ALBEDO = col;
	ALPHA = 1.0;
}
