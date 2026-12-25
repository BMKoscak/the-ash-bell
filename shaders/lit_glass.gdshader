shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley, specular_schlick_ggx;
// A car window at night. From a seat it is plain glass; from out on the prairie it holds the lamplight,
// which no real lamp in the car is strong enough to show at that distance.
uniform vec3 lamp : source_color = vec3(1.0, 0.60, 0.26);
uniform float strength = 1.0;
varying float outside;
varying float high;

void vertex() {
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	outside = smoothstep(1.95, 3.2, abs(eye.x)) * smoothstep(3.0, 14.0, distance(eye, VERTEX));
	high = clamp((VERTEX.y - 0.9) / 1.1, 0.0, 1.0);
}

void fragment() {
	float glow = outside * strength;
	ALBEDO = mix(vec3(0.75, 0.80, 0.82), lamp * 0.4, glow);
	EMISSION = lamp * glow * mix(0.35, 1.25, high);
	ALPHA = mix(0.045, 0.80, glow);
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
}
