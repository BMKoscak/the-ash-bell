shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_map : source_color, repeat_enable;
uniform sampler2D normal_map : hint_normal, repeat_enable;
uniform sampler2D roughness_map : repeat_enable;
uniform sampler2D ao_map : repeat_enable;
uniform vec4 albedo_tint : source_color = vec4(0.82, 0.77, 0.68, 1.0);
uniform float tile_scale = 0.90;
uniform float rut_half_width = 0.145;
uniform float rut_darkening = 0.25;

void fragment() {
	vec3 world_position = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 world_normal = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec2 world_uv = world_position.xz * tile_scale;
	vec3 base_color = texture(albedo_map, world_uv).rgb * albedo_tint.rgb;
	float base_roughness = texture(roughness_map, world_uv).r;
	float base_ao = texture(ao_map, world_uv).r;

	float road_wear = texture(roughness_map, world_uv * 0.16 + vec2(0.13, -0.07)).r;
	float stagecoach_waver = sin(world_position.z * 0.071) * 0.20 + sin(world_position.z * 0.18) * 0.055 + sin(world_position.z * 0.36) * 0.016;
	float left_rut_distance = abs(world_position.x - (-0.98 + stagecoach_waver));
	float right_rut_distance = abs(world_position.x - (0.98 + stagecoach_waver));
	float nearest_rut_distance = min(left_rut_distance, right_rut_distance);
	float rut_texture_noise = texture(roughness_map, world_uv * 0.31).r;
	float edge_breakup = (road_wear - 0.5) * 0.11;
	float local_half_width = rut_half_width * mix(0.78, 1.24, rut_texture_noise);
	float rut = 1.0 - smoothstep(local_half_width * 0.22, local_half_width, nearest_rut_distance + edge_breakup);
	float berm = 1.0 - smoothstep(0.025, 0.11, abs(nearest_rut_distance - local_half_width * 1.30 + edge_breakup));
	float ground_surface = smoothstep(0.70, 0.92, world_normal.y);
	float rut_mask = rut * ground_surface;
	float berm_mask = berm * ground_surface;

	base_color *= 1.0 - rut_darkening * rut_mask;
	base_color = mix(base_color, base_color * vec3(1.09, 1.04, 0.97), berm_mask * 0.14);
	ALBEDO = base_color;
	METALLIC = 0.0;
	ROUGHNESS = mix(base_roughness, 0.96, rut_mask * 0.74);
	AO = mix(base_ao, base_ao * 0.78, rut_mask * 0.68);
	AO_LIGHT_AFFECT = 0.55;
	NORMAL_MAP = texture(normal_map, world_uv).rgb;
	NORMAL_MAP_DEPTH = 0.72 * ground_surface;
}
