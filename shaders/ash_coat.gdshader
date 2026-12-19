shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_disabled;
// Cinder Rest: a century of fallen ash over everything. Thick on anything facing up, a pale
// film everywhere else, gathered in drifts at the foot of walls.
uniform sampler2D ash_noise : filter_linear_mipmap, repeat_enable;
uniform vec4 ash_color : source_color = vec4(0.43, 0.415, 0.40, 1.0);
uniform float film = 0.68;
uniform float top_amount = 0.95;
varying vec3 wpos;
varying vec3 wnorm;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec2 side = abs(wnorm.x) > abs(wnorm.z) ? wpos.zy : wpos.xy;
	vec2 uv = abs(wnorm.y) > 0.6 ? wpos.xz : side;
	float n = texture(ash_noise, uv * 0.22).r;
	float fine = texture(ash_noise, uv * 1.7).r;
	float up = smoothstep(0.25, 0.85, wnorm.y);
	float drift = 1.0 - smoothstep(0.0, 0.7 + n * 0.6, wpos.y);
	float a = film * (0.55 + 0.45 * n) + up * top_amount * smoothstep(0.25, 0.6, n + 0.2) + drift * 0.5;
	ALBEDO = ash_color.rgb * (0.82 + 0.3 * fine);
	ROUGHNESS = 1.0;
	ALPHA = clamp(a, 0.0, 0.92);
}
