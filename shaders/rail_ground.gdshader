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
	float cliff = smoothstep(0.10, 0.30, slope);
	vec2 p = wpos.xz;
	// Rock faces take their pattern from the side, or it would smear down them.
	vec3 w = pow(abs(normalize(wn)), vec3(5.0));
	w /= w.x + w.y + w.z;
	vec2 uv = p / 2.5;
	vec2 uvr = p / 5.0;
	vec3 rock = texture(albedo_r, uvr).rgb * w.y + texture(albedo_r, wpos.xy / 5.0).rgb * w.z + texture(albedo_r, wpos.zy / 5.0).rgb * w.x;
	// Bumps are laid on in world space, each from its own side: the mesh has no tangents to hang them on.
	vec2 ty = texture(normal_r, uvr).xy * 2.0 - 1.0;
	vec2 tz = texture(normal_r, wpos.xy / 5.0).xy * 2.0 - 1.0;
	vec2 tx = texture(normal_r, wpos.zy / 5.0).xy * 2.0 - 1.0;
	vec3 rock_b = vec3(ty.x, 0.0, ty.y) * w.y + vec3(tz.x, tz.y, 0.0) * w.z + vec3(0.0, tx.y, tx.x) * w.x;
	vec2 ta = texture(normal_a, uv).xy * 2.0 - 1.0;
	float n1 = texture(macro_noise, p * 0.006).r;
	float n2 = texture(macro_noise, p * 0.021 + 0.4).r;
	float n3 = texture(macro_noise, p * vec2(0.09, 0.03) + 0.2).r;
	vec3 col = mix(texture(albedo_a, uv).rgb, rock, max(cliff, smoothstep(0.55, 0.75, n1) * 0.7));
	vec3 bump = mix(vec3(ta.x, 0.0, ta.y), rock_b, cliff);
	float grit = dot(col, vec3(0.333));
	float lying = smoothstep(0.30, 0.52, n2 * 0.45 + n3 * 0.40 + snow * 0.38 - slope * 1.15 - grit * 0.25) * snow * 0.96;
	// Blown thin where the ballast begins, so the bed has no ruled edge.
	lying *= smoothstep(2.7, 5.2, abs(wpos.x) + (n3 - 0.5) * 3.0 + (grit - 0.35) * 1.6);
	vec3 white = mix(snow_shade, snow_light, smoothstep(0.25, 0.75, n3));
	ALBEDO = mix(col * mix(1.0, 0.7, snow), white, lying);
	bump = mix(bump, vec3((n3 - 0.5) * 0.25, 0.0, (n2 - 0.5) * 0.2), lying * 0.8);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(normalize(wn) + bump * 1.0), 0.0)).xyz);
	ROUGHNESS = mix(0.95, 0.58, lying);
	SPECULAR = 0.35;
}
