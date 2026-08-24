shader_type canvas_item;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;

void fragment() {
	vec2 centered_uv = UV - vec2(0.5);
	float ripple = sin(centered_uv.y * 30.0 + TIME * 1.35) * 0.0018;
	ripple += cos(centered_uv.x * 22.0 - TIME * 0.95) * 0.0013;
	vec2 refracted_uv = SCREEN_UV + vec2(ripple, ripple * 0.55);
	vec3 blurred_world = textureLod(SCREEN_TEXTURE, refracted_uv, 3.4).rgb;
	float edge = smoothstep(0.0, 0.16, UV.x) * smoothstep(0.0, 0.16, UV.y);
	edge *= smoothstep(0.0, 0.16, 1.0 - UV.x) * smoothstep(0.0, 0.16, 1.0 - UV.y);
	vec3 glass_tint = vec3(0.035, 0.12, 0.105);
	vec3 color = mix(blurred_world, glass_tint, 0.34);
	color += vec3(0.075, 0.16, 0.14) * (0.22 + sin(TIME * 1.1 + UV.y * 17.0) * 0.035);
	COLOR = vec4(color, 0.70 * edge);
}
