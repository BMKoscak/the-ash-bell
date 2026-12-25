shader_type spatial;
render_mode cull_front, diffuse_burley;
// The roof and walls of the cavern over Cinder Rest: dark wet rock, threaded with veins of
// cinder-silver that smoulder red.
uniform sampler2D rock_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D vein_noise : filter_linear_mipmap, repeat_enable;
uniform float scale = 0.11;
uniform vec4 tint : source_color = vec4(0.30, 0.28, 0.27, 1.0);
uniform vec4 vein_color : source_color = vec4(1.0, 0.24, 0.05, 1.0);
uniform float vein_energy = 1.6;
uniform float lift = 0.0;              // salt instead of rock: how far towards white
uniform vec2 door = vec2(0.0);         // half width and height of a way out to the south
varying vec3 wpos;
varying vec3 wnorm;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = -normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
vec3 tri(sampler2D t, vec3 p, vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	return texture(t, p.zy * scale).rgb * w.x + texture(t, p.xz * scale).rgb * w.y + texture(t, p.xy * scale).rgb * w.z;
}
void fragment() {
	if (door.x > 0.0 && wpos.z > 0.0 && pow(wpos.x / door.x, 2.0) + pow(max(wpos.y, 0.0) / door.y, 2.0) < 1.0) {
		discard;
	}
	vec3 rock = tri(rock_albedo, wpos, wnorm);
	ALBEDO = mix(rock, vec3(0.25 + 0.75 * dot(rock, vec3(0.33))), lift) * tint.rgb;
	NORMAL_MAP = tri(rock_normal, wpos, wnorm);
	ROUGHNESS = 0.82;
	float v = tri(vein_noise, wpos * 0.6, wnorm).r;
	float ridge = 1.0 - abs(v * 2.0 - 1.0);
	float patch = smoothstep(0.55, 0.75, tri(vein_noise, wpos * 0.13 + vec3(31.0), wnorm).r);
	float vein = smoothstep(0.975, 0.995, ridge) * patch;
	EMISSION = vein_color.rgb * vein * vein_energy * (0.75 + 0.25 * sin(TIME * 0.7 + wpos.x * 0.3));
}
