shader_type spatial;
// Bitters standing level in the bottle however it is tipped: everything above the line is cut away,
// and the far wall seen through the cut is painted as the surface.
render_mode cull_disabled, specular_schlick_ggx;
uniform float level = 0.0;          // world height of the surface
uniform vec3 color : source_color = vec3(0.42, 0.13, 0.03);
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (at.y > level) discard;
	float rim = smoothstep(0.006, 0.0, level - at.y);
	ALBEDO = FRONT_FACING ? mix(color, color * 2.2, rim) : color * 1.7;
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
	EMISSION = color * 0.10;
	if (!FRONT_FACING) NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
