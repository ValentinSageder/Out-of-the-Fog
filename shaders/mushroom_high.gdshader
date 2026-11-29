shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	float wave_x = sin(uv.y * 24.0 + TIME * 4.0) * 0.0035;
	float wave_y = cos(uv.x * 17.0 - TIME * 2.7) * 0.0025;
	vec2 warped = clamp(uv + vec2(wave_x, wave_y) * intensity, vec2(0.0), vec2(1.0));
	vec2 split = vec2(0.0030 * intensity, 0.0);
	vec3 color = vec3(
		texture(screen_texture, clamp(warped + split, vec2(0.0), vec2(1.0))).r,
		texture(screen_texture, warped).g,
		texture(screen_texture, clamp(warped - split, vec2(0.0), vec2(1.0))).b
	);
	float brightness = dot(color, vec3(0.299, 0.587, 0.114));
	color = mix(vec3(brightness), color, 1.0 + 0.24 * intensity);
	float hue_wave = 0.5 + 0.5 * sin(TIME * 2.3 + uv.x * 8.0 + uv.y * 5.0);
	color = mix(color, vec3(0.36 + hue_wave * 0.28, 0.22 + (1.0 - hue_wave) * 0.20, 0.65 + hue_wave * 0.22), 0.12 * intensity);
	COLOR = vec4(clamp(color, vec3(0.0), vec3(1.0)), 1.0);
}
