shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
uniform float heat_strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	float ground_mask = smoothstep(0.30, 1.0, uv.y);
	float wide_wave = sin(uv.y * 27.0 + TIME * 2.15 + sin(uv.x * 5.0));
	float fine_wave = sin(uv.y * 51.0 - TIME * 3.2 + uv.x * 12.0) * 0.36;
	vec2 shimmer = vec2((wide_wave + fine_wave) * 0.00145, cos(uv.x * 13.0 + TIME * 1.6) * 0.00032);
	vec4 scene = texture(screen_texture, uv + shimmer * heat_strength * ground_mask);
	vec3 humid_tint = vec3(1.055, 0.985, 0.82);
	scene.rgb = mix(scene.rgb, scene.rgb * humid_tint, heat_strength * ground_mask * 0.20);
	COLOR = scene;
}
