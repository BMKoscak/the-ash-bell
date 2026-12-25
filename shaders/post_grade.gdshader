// In-game camera finish: split-tone grade (cool shadows, warm highlights), filmic
// contrast, vignette, lens fringing at the frame edge, camera motion blur from look speed,
// and fine film grain. Drawn over the 3D view, under the HUD.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform vec3 shadow_tint = vec3(0.86, 0.95, 1.12);
uniform vec3 highlight_tint = vec3(1.08, 1.0, 0.9);
uniform float contrast = 1.06;
uniform float exposure = 1.0;
uniform float lift = 0.0;
uniform float saturation = 1.04;
uniform float vignette = 0.32;
uniform float fringe = 0.0016;
uniform float grain = 0.035;
uniform vec2 blur_dir = vec2(0.0);
uniform float hurt = 0.0;

const vec2 SCREEN_LO = vec2(0.0012, 0.0021);   // two pixels at 1080p

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

vec3 sample_fringe(vec2 uv) {
	vec2 c = uv - 0.5;
	float d = dot(c, c);
	vec2 off = c * d * fringe * 8.0;
	// Past the edge there is nothing to read: without this a coloured line runs down the side of the frame.
	vec2 lo = SCREEN_LO, hi = vec2(1.0) - SCREEN_LO;
	return vec3(texture(screen_tex, clamp(uv + off, lo, hi)).r, texture(screen_tex, uv).g, texture(screen_tex, clamp(uv - off, lo, hi)).b);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 col = sample_fringe(uv);
	float bl = length(blur_dir);
	if (bl > 0.0005) {
		// Each pixel starts at its own offset, so bright specks smear into streaks, not rows of ghosts.
		vec3 acc = vec3(0.0);
		float j = hash(uv * vec2(911.3, 1713.7) + fract(TIME * 3.7));
		for (int i = 0; i < 12; i++) {
			acc += texture(screen_tex, clamp(uv + blur_dir * ((float(i) + j) / 12.0 - 0.5), SCREEN_LO, vec2(1.0) - SCREEN_LO)).rgb;
		}
		col = acc / 12.0;
	}
	col = col * exposure + lift * (1.0 - col);
	float luma = dot(col, vec3(0.2126, 0.7152, 0.0722));
	float hi = smoothstep(0.15, 0.8, luma);
	col *= mix(shadow_tint, highlight_tint, hi);
	col = mix(vec3(luma), col, saturation);
	col = (col - 0.5) * contrast + 0.5;
	vec2 c = uv - 0.5;
	c.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float v = smoothstep(0.95, 0.25, length(c) * (1.0 + hurt * 0.6));
	col *= mix(1.0 - vignette, 1.0, v);
	col = mix(col, col * vec3(1.25, 0.55, 0.5), hurt * (1.0 - v) * 0.8);
	float g = hash(uv * vec2(1931.7, 1213.3) + fract(TIME * 7.13)) - 0.5;
	col += g * grain * (1.0 - luma * 0.6);
	COLOR = vec4(max(col, vec3(0.0)), 1.0);
}
