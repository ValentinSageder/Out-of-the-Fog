shader_type canvas_item;
render_mode unshaded;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, repeat_disable, filter_linear_mipmap;

uniform float brightness_lift : hint_range(0.0, 0.35) = 0.0;
uniform float darkness_strength : hint_range(0.0, 0.8) = 0.0;
uniform vec3 tint_color : source_color = vec3(1.0, 1.0, 1.0);
uniform float tint_strength : hint_range(0.0, 1.0) = 0.0;

uniform vec3 sun_color : source_color = vec3(1.0, 0.90, 0.70);
uniform float sun_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec2 sun_origin = vec2(0.18, 0.14);
uniform float sun_radius : hint_range(0.05, 1.2) = 0.42;
uniform float sun_softness : hint_range(0.01, 0.6) = 0.22;

uniform vec3 reflection_color : source_color = vec3(1.0, 0.78, 0.50);
uniform float reflection_strength : hint_range(0.0, 0.5) = 0.0;
uniform float reflection_center : hint_range(0.0, 1.0) = 0.72;
uniform float reflection_height : hint_range(0.02, 0.4) = 0.14;
uniform float shimmer_speed : hint_range(0.0, 3.0) = 0.8;
uniform float shimmer_amount : hint_range(0.0, 1.0) = 0.35;

uniform vec2 player_screen_uv = vec2(0.5, 0.5);
uniform vec3 player_light_color : source_color = vec3(1.0, 0.84, 0.54);
uniform float player_light_radius : hint_range(0.02, 0.8) = 0.16;
uniform float player_light_softness : hint_range(0.01, 0.5) = 0.16;
uniform float player_light_strength : hint_range(0.0, 1.5) = 0.0;
uniform float player_light_flicker_strength : hint_range(0.0, 1.0) = 0.0;
uniform float player_light_flicker_speed : hint_range(0.0, 12.0) = 4.0;

uniform float vignette_strength : hint_range(0.0, 0.6) = 0.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 34.45);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(a, b, u.x) + (c - a) * u.y * (1.0 - u.x) + (d - b) * u.x * u.y;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 col = texture(SCREEN_TEXTURE, uv).rgb;

	col += vec3(brightness_lift);
	col *= 1.0 - darkness_strength;
	col = mix(col, col * tint_color, tint_strength);

	float sun_dist = distance(uv, sun_origin);
	float sun_mask = 1.0 - smoothstep(sun_radius, sun_radius + sun_softness, sun_dist);
	float sun_directional = smoothstep(1.05, 0.16, uv.y + uv.x * 0.32);
	col += sun_color * (sun_mask * sun_directional * sun_strength);

	float reflection_band = 1.0 - smoothstep(0.0, reflection_height, abs(uv.y - reflection_center));
	reflection_band *= smoothstep(reflection_center - 0.06, reflection_center + 0.12, uv.y);
	float shimmer_noise = noise(vec2(uv.x * 14.0 + TIME * shimmer_speed, uv.y * 22.0));
	float shimmer = mix(1.0 - shimmer_amount, 1.0 + shimmer_amount, shimmer_noise);
	col += reflection_color * (reflection_band * shimmer * reflection_strength);

	float flicker_noise = noise(vec2(TIME * player_light_flicker_speed, TIME * player_light_flicker_speed * 0.37));
	float flicker = mix(1.0 - player_light_flicker_strength, 1.0 + player_light_flicker_strength, flicker_noise);
	float player_dist = distance(uv, player_screen_uv);
	float player_mask = 1.0 - smoothstep(player_light_radius, player_light_radius + player_light_softness, player_dist);
	float player_light_mix = clamp(player_mask * player_light_strength * flicker, 0.0, 1.0);
	vec3 player_lit = mix(col, src.rgb + (player_light_color * 0.22), player_light_mix);
	col = player_lit;

	float edge = distance(uv, vec2(0.5));
	float vignette = smoothstep(0.42, 0.84, edge);
	col *= 1.0 - vignette * vignette_strength;

	COLOR = vec4(col, 1.0);
}
