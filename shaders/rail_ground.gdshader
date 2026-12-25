shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Country seen from a moving train: gravel and rock under wind-packed snow. `scroll` is how far the
// train has run, so the pattern stays nailed to ground that is itself sliding past.
uniform sampler2D albedo_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_a : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D albedo_r : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_r : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D macro_noise : repeat_enable, filter_linear_mipmap;
uniform float scroll = 0.0;
uniform float snow : hint_range(0.0, 1.0) = 1.0;
uniform vec3 snow_shade : source_color = vec3(0.75, 0.80, 0.88);
uniform vec3 snow_light : source_color = vec3(0.86, 0.90, 0.95);
varying vec3 wpos;
varying vec3 wn;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wpos.z -= scroll;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float slope = 1.0 - clamp(normalize(wn).y, 0.0, 1.0);
	float cliff = smoothstep(0.16, 0.42, slope);
	vec2 p = wpos.xz;
	// Rock faces take their pattern from the side, or it would smear down them.
	float flank = smoothstep(-0.2, 0.2, abs(wn.x) - abs(wn.z));
	vec2 uv = p / 2.5;
	vec2 uvr = p / 5.0;
	// Every projection is read whole and then mixed: switching from one to another pixel by pixel tears.
	float steep = smoothstep(0.35, 0.65, cliff);
	vec3 rock = mix(texture(albedo_r, uvr).rgb, mix(texture(albedo_r, wpos.xy / 5.0).rgb, texture(albedo_r, wpos.zy / 5.0).rgb, flank), steep);
	vec3 rock_n = mix(texture(normal_r, uvr).rgb, mix(texture(normal_r, wpos.xy / 5.0).rgb, texture(normal_r, wpos.zy / 5.0).rgb, flank), steep);
	float n1 = texture(macro_noise, p * 0.006).r;
	float n2 = texture(macro_noise, p * 0.021 + 0.4).r;
	float n3 = texture(macro_noise, p * vec2(0.09, 0.03) + 0.2).r;
	vec3 col = mix(texture(albedo_a, uv).rgb, rock, max(cliff, smoothstep(0.55, 0.75, n1) * 0.7));
	vec3 nrm = mix(texture(normal_a, uv).rgb, rock_n, cliff);
	float grit = dot(col, vec3(0.333));
	float lying = smoothstep(0.30, 0.52, n2 * 0.45 + n3 * 0.40 + snow * 0.38 - slope * 1.15 - grit * 0.25) * snow * 0.96;
	// Blown thin where the ballast begins, so the bed has no ruled edge.
	lying *= smoothstep(2.7, 5.2, abs(wpos.x) + (n3 - 0.5) * 3.0 + (grit - 0.35) * 1.6);
	vec3 white = mix(snow_shade, snow_light, smoothstep(0.25, 0.75, n3));
	ALBEDO = mix(col * mix(1.0, 0.7, snow), white, lying);
	NORMAL_MAP = mix(nrm, vec3(0.5 + (n3 - 0.5) * 0.25, 0.5 + (n2 - 0.5) * 0.2, 1.0), lying * 0.8);
	NORMAL_MAP_DEPTH = 1.1;
	ROUGHNESS = mix(0.95, 0.58, lying);
	SPECULAR = 0.35;
}
