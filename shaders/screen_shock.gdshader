shader_type canvas_item;
// Full-screen ripple when a shockwave passes the camera: a ring of refraction racing out from
// `center` with a faint warm fringe and a brief vignette squeeze.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec2 center = vec2(0.5, 0.5);
uniform float progress = 0.0;
uniform float strength = 0.035;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - center;
	d.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float r = length(d);
	float front = progress * 1.4;
	float band = exp(-pow((r - front) * 14.0, 2.0));
	float fade = 1.0 - progress;
	vec2 dir = normalize(d + 1e-5);
	dir.x /= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 off = dir * band * strength * fade;
	vec3 c;
	c.r = texture(screen_tex, uv - off * 1.15).r;
	c.g = texture(screen_tex, uv - off).g;
	c.b = texture(screen_tex, uv - off * 0.85).b;
	c += vec3(1.0, 0.45, 0.15) * band * 0.12 * fade;
	float vig = smoothstep(0.9, 0.3, length(uv - 0.5)) ;
	c *= mix(1.0, vig, 0.35 * fade * smoothstep(0.0, 0.1, progress));
	COLOR = vec4(c, 1.0);
}
