shader_type canvas_item;

// Individual iOS-style frosted glass cards for the dungeon menu actions.
uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;

float rounded_rectangle_mask(vec2 uv, float radius) {
	vec2 bounds = vec2(0.5 - radius);
	vec2 corner = abs(uv - vec2(0.5)) - bounds;
	float signed_distance = length(max(corner, 0.0)) - radius;
	return 1.0 - smoothstep(0.0, 0.018, signed_distance);
}

void fragment() {
	float mask = rounded_rectangle_mask(UV, 0.12);
	float ripple = sin(UV.y * 32.0 + TIME * 1.35) * 0.0018;
	ripple += cos(UV.x * 19.0 - TIME) * 0.0014;
	vec3 refracted_world = textureLod(SCREEN_TEXTURE, SCREEN_UV + vec2(ripple, ripple * 0.48), 3.2).rgb;
	vec3 violet_glass = vec3(0.16, 0.075, 0.25);
	vec3 color = mix(refracted_world, violet_glass, 0.56);
	float top_sheen = smoothstep(0.62, 0.04, UV.y) * 0.16;
	float rim = max(smoothstep(0.035, 0.0, UV.x), smoothstep(0.965, 1.0, UV.x));
	rim = max(rim, max(smoothstep(0.08, 0.0, UV.y), smoothstep(0.92, 1.0, UV.y)));
	color += vec3(0.30, 0.24, 0.50) * top_sheen;
	color += vec3(0.44, 0.58, 0.88) * rim * 0.34;
	COLOR = vec4(color, mask * 0.68);
}
