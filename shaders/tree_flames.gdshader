shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// The candles on the Christmas tree, all in one draw. INSTANCE_CUSTOM: x = seed, y = height 0..1.
// Each is a flame on a camera-facing quad: teardrop body, flickering tip that leans
// with a breeze, blue root, white-hot core, soft halo. `seed` desyncs neighbours.
uniform float lit : hint_range(0.0, 1.0) = 0.0;   // climbs from the lowest branch to the star
varying float seed;
varying float on;
uniform float intensity = 3.0;
uniform vec3 hot = vec3(1.0, 0.92, 0.7);
uniform vec3 warm = vec3(1.0, 0.48, 0.12);

float hash(vec2 p) { uvec2 q = uvec2(ivec2(floor(p + 0.5)) + 32768); q = q * uvec2(1597334673u, 3812015801u); uint v = (q.x ^ q.y) * 1597334673u; v ^= v >> 15u; return float(v & 0xffffffu) / float(0xffffff); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

void vertex() {
	seed = INSTANCE_CUSTOM.x * 10.0;
	on = smoothstep(INSTANCE_CUSTOM.y * 0.92, INSTANCE_CUSTOM.y * 0.92 + 0.05, lit);
	on *= 1.0 + 2.0 * (1.0 - smoothstep(0.0, 0.10, lit - INSTANCE_CUSTOM.y * 0.92 - 0.03));   // flares as it catches
	// Billboard around Y so the flame always faces the camera but stays upright.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], MODEL_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	float t = TIME * 1.0 + seed * 17.0;
	vec2 uv = UV * 2.0 - 1.0;            // -1..1, y down
	float y = 1.0 - UV.y;                // 0 at the wick, 1 at the tip
	float n = vnoise(vec2(y * 3.0 - t * 4.0, seed)) - 0.5;
	float sway = (sin(t * 2.3) * 0.08 + n * 0.25) * y * y;
	float x = uv.x - sway;
	// Teardrop: wide near the bottom third, pinched to a tip.
	float w = mix(0.55, 0.02, pow(clamp(y, 0.0, 1.0), 0.75)) * smoothstep(0.0, 0.18, y);
	float flicker = 0.85 + 0.15 * sin(t * 13.0) * vnoise(vec2(t * 3.0, seed));
	float body = smoothstep(w, w * 0.35, abs(x)) * smoothstep(1.0, 0.75 * flicker, y);
	float core = smoothstep(w * 0.45, 0.0, abs(x)) * smoothstep(0.6, 0.1, y) * smoothstep(0.05, 0.2, y);
	float root = smoothstep(0.25, 0.0, y) * smoothstep(w, 0.0, abs(x));
	float halo = exp(-dot(vec2(x, (y - 0.3) * 1.3), vec2(x, (y - 0.3) * 1.3)) * 5.0) * 0.18;
	vec3 col = warm * body + hot * core * 1.6 + vec3(0.25, 0.4, 1.0) * root * 0.5 + warm * halo;
	ALBEDO = col * intensity * flicker * on;
}
