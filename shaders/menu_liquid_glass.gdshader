shader_type canvas_item;

// A round, frosted lens for the mobile dungeon menu.  SCREEN_TEXTURE keeps
// the forest readable through the menu while the alpha mask leaves its corners
// completely untouched.
uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;

void fragment() {
	vec2 centered_uv = UV * 2.0 - vec2(1.0);
	float distance_from_center = length(centered_uv);
	float circular_mask = 1.0 - smoothstep(0.88, 0.99, distance_from_center);
	float liquid_wave = sin(centered_uv.y * 26.0 + TIME * 1.1) * 0.0024;
	liquid_wave += cos(centered_uv.x * 21.0 - TIME * 0.82) * 0.0018;
	vec2 distortion = centered_uv * liquid_wave * (0.35 + distance_from_center * 0.65);
	vec3 refracted_forest = textureLod(SCREEN_TEXTURE, SCREEN_UV + distortion, 3.8).rgb;
	vec3 violet_tint = vec3(0.105, 0.045, 0.185);
	vec3 glass_color = mix(refracted_forest, violet_tint, 0.52);
	float vertical_sheen = smoothstep(-0.92, 0.35, centered_uv.y) * 0.18;
	float rim = smoothstep(0.72, 0.95, distance_from_center);
	glass_color += vec3(0.22, 0.16, 0.34) * vertical_sheen;
	glass_color += vec3(0.48, 0.31, 0.72) * rim * 0.30;
	COLOR = vec4(glass_color, circular_mask * (0.62 + rim * 0.12));
}
