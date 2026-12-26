shader_type spatial;
// A tile of engraving cut into the steel, laid along the barrel in the gun's own space.
render_mode blend_mix, depth_draw_never;
uniform sampler2D tile : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 inlay : source_color = vec3(0.03, 0.03, 0.035);
uniform float metal = 0.4;
uniform float size = 0.0185;        // width of the band, m
varying vec3 p; varying vec3 n;
void vertex() { p = VERTEX; n = NORMAL; }
void fragment() {
	vec2 q = abs(n.x) > 0.62 ? p.zy : p.zx;
	vec2 uv = vec2(q.x / (size * 2.0), -q.y / size + (abs(n.x) > 0.62 ? 0.15 : 0.5));
	float cut = texture(tile, uv).r;
	float e = cut - texture(tile, uv + vec2(0.0, 0.006)).r;
	ALBEDO = mix(inlay, vec3(0.9), clamp(e, 0.0, 1.0) * 0.6); METALLIC = metal; ROUGHNESS = 0.5;
	ALPHA = cut * 0.82 * smoothstep(1.0, 0.75, abs(n.z));
}
