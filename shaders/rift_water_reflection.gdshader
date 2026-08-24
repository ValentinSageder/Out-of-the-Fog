shader_type canvas_item;
render_mode unshaded;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, repeat_disable, filter_linear_mipmap;

uniform vec2 water_rect_min = vec2(0.0, 0.7);
uniform vec2 water_rect_max = vec2(1.0, 1.0);
uniform float edge_softness : hint_range(0.001, 0.08) = 0.018;
uniform float reflection_strength : hint_range(0.0, 1.0) = 0.72;
uniform float wave_speed : hint_range(0.0, 1.0) = 0.18;
uniform float wave_strength : hint_range(0.0, 0.08) = 0.018;
uniform float shimmer_strength : hint_range(0.0, 1.0) = 0.28;
uniform float blur_lod : hint_range(0.0, 4.0) = 1.4;
uniform float night_factor : hint_range(0.0, 1.0) = 0.0;
uniform vec3 day_reflection_tint : source_color = vec3(0.82, 0.96, 1.0);
uniform vec3 night_reflection_tint : source_color = vec3(0.34, 0.54, 0.94);
uniform vec3 star_reflection_tint : source_color = vec3(1.0, 0.96, 0.88);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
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

float fbm(vec2 p) {
	float value = 0.0;
	float amplitude = 0.5;
	for (int i = 0; i < 4; i++) {
		value += amplitude * noise(p);
		p = p * 2.02 + vec2(17.4, 11.3);
		amplitude *= 0.5;
	}
	return value;
}

float rect_mask(vec2 uv) {
	float left = smoothstep(water_rect_min.x - edge_softness, water_rect_min.x + edge_softness, uv.x);
	float top = smoothstep(water_rect_min.y - edge_softness, water_rect_min.y + edge_softness, uv.y);
	float right = 1.0 - smoothstep(water_rect_max.x - edge_softness, water_rect_max.x + edge_softness, uv.x);
	float bottom = 1.0 - smoothstep(water_rect_max.y - edge_softness, water_rect_max.y + edge_softness, uv.y);
	return clamp(left * top * right * bottom, 0.0, 1.0);
}

float star_field(vec2 uv) {
	vec2 scaled = uv * vec2(42.0, 22.0);
	vec2 cell = floor(scaled);
	vec2 local = fract(scaled) - 0.5;
	float seed = hash(cell);
	float star_mask = smoothstep(0.988, 0.9995, seed);
	float shape = max(0.0, 1.0 - length(local) * 3.2);
	shape = pow(shape, 4.0);
	return star_mask * shape;
}

void fragment() {
	vec2 screen_uv = SCREEN_UV;
	vec3 scene_color = texture(SCREEN_TEXTURE, screen_uv).rgb;
	float water_mask = rect_mask(screen_uv);
	vec2 local_uv = clamp((screen_uv - water_rect_min) / max(water_rect_max - water_rect_min, vec2(0.001)), 0.0, 1.0);
	float t = TIME * wave_speed;

	float large_wave = sin((local_uv.x * 15.0) + (local_uv.y * 6.0) + (t * 4.2));
	float cross_wave = cos((local_uv.y * 23.0) - (local_uv.x * 4.0) - (t * 3.4));
	float ripple_noise = fbm((local_uv * vec2(7.5, 18.0)) + vec2(t * 1.6, -t * 1.2));
	vec2 distortion = vec2(large_wave, cross_wave) * wave_strength;
	distortion += vec2(ripple_noise - 0.5, 0.5 - ripple_noise) * wave_strength * 0.9;

	vec2 reflected_uv = vec2(
		clamp(screen_uv.x + distortion.x, 0.0, 1.0),
		clamp(water_rect_min.y - ((screen_uv.y - water_rect_min.y) * 0.92) + distortion.y, 0.0, 1.0)
	);
	vec3 reflected_scene = textureLod(SCREEN_TEXTURE, reflected_uv, blur_lod).rgb;
	float horizon_mask = smoothstep(0.02, 0.88, 1.0 - local_uv.y);
	float ripple_band = fbm((local_uv * vec2(12.0, 32.0)) + vec2(-t * 1.3, t * 1.8));
	float shimmer = smoothstep(0.54, 0.96, ripple_band) * horizon_mask;

	vec3 reflection_tint = mix(day_reflection_tint, night_reflection_tint, night_factor);
	vec3 reflection = reflected_scene * reflection_tint;
	vec3 color = mix(scene_color, scene_color * 0.48 + (reflection * 0.88), reflection_strength * water_mask);
	color += reflection_tint * shimmer * shimmer_strength * water_mask * 0.22;

	float stars = star_field(reflected_uv + vec2(t * 0.03, 0.0));
	stars += star_field((reflected_uv * 1.37) + vec2(-3.1, 1.7) + vec2(-t * 0.02, 0.0)) * 0.7;
	stars *= smoothstep(0.22, 0.88, night_factor) * horizon_mask * water_mask;
	color += star_reflection_tint * stars * 0.85;
	color += reflection_tint * smoothstep(0.0, 0.14, local_uv.y) * (0.05 + (shimmer * 0.04)) * water_mask;

	COLOR = vec4(color, 1.0);
}
