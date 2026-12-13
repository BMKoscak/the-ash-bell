shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform sampler2D dust_atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform float frame_index = 0.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform float opacity : hint_range(0.0, 1.0) = 0.28;

void fragment() {
	float frame = mod(floor(frame_index), 16.0);
	vec2 cell = vec2(mod(frame, 4.0), floor(frame / 4.0));
	vec2 local_uv = clamp(UV, vec2(0.004), vec2(0.996));
	vec2 atlas_uv = (cell + local_uv) * 0.25;
	vec3 dust = texture(dust_atlas, atlas_uv).rgb;
	float luminance = dot(dust, vec3(0.2126, 0.7152, 0.0722));
	float alpha = smoothstep(0.012, 0.13, luminance) * opacity;
	ALBEDO = dust * tint;
	ALPHA = alpha;
}
