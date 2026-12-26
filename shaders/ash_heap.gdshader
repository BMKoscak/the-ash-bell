shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley;
// Ash: pale and dead on top, black underneath, with coals that breathe where the wind gets in.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
instance uniform vec4 lie = vec4(1.0, 0.0, 0.0, 0.0);      // how much of it is there, heat, seed
instance uniform vec4 tint : source_color = vec4(1.0, 0.36, 0.08, 1.0);
varying vec3 at;

void vertex() {
	at = VERTEX;
	VERTEX.y *= smoothstep(0.0, 1.0, lie.x);
}

void fragment() {
	float n = texture(noise, at.xz * 1.1 + lie.z).r;
	float f = texture(noise, at.xz * 5.5 + lie.z * 1.7).r;
	float g = texture(noise, at.xz * 17.0 + at.y * 9.0).r;
	float lump = COLOR.g;
	float a = COLOR.r * smoothstep(0.0, 0.55, lie.x * 1.6 - (1.0 - COLOR.r) * 0.6 - n * 0.5);
	a *= mix(smoothstep(0.10, 0.62, COLOR.r + (f - 0.5) * 0.9), 1.0, lump);
	vec3 pale = mix(vec3(0.085, 0.078, 0.072), vec3(0.225, 0.210, 0.196), smoothstep(0.35, 0.75, f * 0.6 + g * 0.4));
	vec3 dark = vec3(0.022, 0.019, 0.017);
	float under = smoothstep(0.50, 0.72, n * 0.6 + g * 0.4);
	vec3 col = mix(pale, dark, under * 0.85);
	col = mix(col, mix(dark * 1.4, vec3(0.34, 0.31, 0.27) * (0.5 + 0.6 * g), COLOR.b * 0.8), lump);
	ALBEDO = col;
	ROUGHNESS = 0.97;
	SPECULAR = 0.15;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4((g - 0.5) * 0.9, 0.0, (f - 0.5) * 0.9, 0.0)).xyz);
	float breath = 0.65 + 0.35 * sin(TIME * 1.3 + n * 14.0 + lie.z);
	float vein = (1.0 - smoothstep(0.0, 0.055, abs(f - 0.52))) * smoothstep(0.42, 0.62, n);
	float coal = max(vein * under, lump * (1.0 - COLOR.b) * smoothstep(0.48, 0.66, g) * step(0.45, n));
	EMISSION = tint.rgb * coal * lie.y * breath * 3.2;
	ALPHA = a;
}
