shader_type spatial;
render_mode diffuse_burley, specular_disabled;
// The floor of Cinder Rest: wind-rippled ash in long drifts, burnt rubble showing through where it
// has blown thin, and here and there a seam of the old fire still alive underneath.
uniform sampler2D ash_noise : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rubble_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rubble_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 ash_color : source_color = vec3(0.27, 0.25, 0.235);
uniform float ember = 1.8;
varying vec3 wpos;

float height_at(vec2 p) {
	float warp = texture(ash_noise, p * 0.021).r;
	float ripple = sin((p.x * 0.55 + p.y * 1.0) * 5.5 + warp * 26.0) * 0.5 + 0.5;
	return texture(ash_noise, p * 0.045).r * 1.0 + ripple * 0.10 * smoothstep(0.42, 0.62, warp) + texture(ash_noise, p * 0.36).r * 0.16;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float e = 0.06;
	float h = height_at(p);
	vec2 slope = vec2(height_at(p + vec2(e, 0.0)) - h, height_at(p + vec2(0.0, e)) - h) / e;
	float cover = smoothstep(0.40, 0.56, texture(ash_noise, p * 0.045).r + texture(ash_noise, p * 0.36).r * 0.16 - 0.06);
	vec3 rubble = texture(rubble_albedo, p * 0.32).rgb * vec3(0.30, 0.27, 0.25);
	vec3 grit = texture(grit_albedo, p * 0.5).rgb;
	float g = dot(grit, vec3(0.333));
	float broad = texture(ash_noise, p * 0.009).r;
	vec3 ash = ash_color * (0.55 + 0.55 * broad) * (0.62 + 0.85 * g);
	ALBEDO = mix(rubble, ash, cover);
	vec3 nt = mix(texture(rubble_normal, p * 0.32).rgb, texture(grit_normal, p * 0.5).rgb, cover) * 2.0 - 1.0;
	float strength = mix(1.2, 0.55, cover);
	vec3 n = normalize(vec3(nt.x * strength - slope.x * 0.55, 1.0, -nt.y * strength - slope.y * 0.55));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 1.0;
	// Seams: thin ridges of the noise, only in the bare patches, breathing slowly.
	float r = abs(texture(ash_noise, p * 0.11 + 0.37).r - 0.5);
	float seam = smoothstep(0.022, 0.0, r) * (1.0 - cover) * smoothstep(0.56, 0.68, texture(ash_noise, p * 0.017 + 0.71).r);
	float breathe = 0.6 + 0.4 * sin(TIME * 0.9 + p.x * 0.7 + p.y * 0.4);
	EMISSION = vec3(1.0, 0.20, 0.03) * seam * ember * breathe;
	AO = mix(0.75, 1.0, cover);
}
