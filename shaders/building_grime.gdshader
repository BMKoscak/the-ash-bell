shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_disabled;
// Weathering overlay for town buildings: ground dust + vertical grime streaks.
uniform sampler2D grime_noise : filter_linear_mipmap, repeat_enable;
uniform vec4 dust_color : source_color = vec4(0.66, 0.50, 0.37, 1.0);
uniform vec4 streak_color : source_color = vec4(0.10, 0.08, 0.065, 1.0);
uniform float dust_height = 1.5;
uniform float dust_amount = 0.75;
uniform float streak_amount = 0.42;
uniform float base_y = 0.0;   // ground height under the building (frontier sites sit above 0)
varying vec3 wpos;
varying vec3 wnorm;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec2 side = abs(wnorm.x) > abs(wnorm.z) ? wpos.zy : wpos.xy;
	float n = texture(grime_noise, side * 0.35).r;
	float n2 = texture(grime_noise, side * vec2(1.2, 0.08)).r;
	float h = wpos.y - base_y;
	float dust = (1.0 - smoothstep(0.0, dust_height * (0.6 + n * 0.8), h)) * dust_amount;
	float up = 1.0 - abs(wnorm.y);
	float streak = smoothstep(0.55, 0.85, n2) * streak_amount * up * smoothstep(0.4, 2.5, h);
	float top = smoothstep(0.6, 0.95, wnorm.y) * 0.55 * n;
	vec3 col = mix(streak_color.rgb, dust_color.rgb, clamp(dust + top, 0.0, 1.0) / max(dust + top + streak, 0.001));
	ALBEDO = col;
	ROUGHNESS = 1.0;
	ALPHA = clamp(dust + streak + top, 0.0, 0.85);
}
