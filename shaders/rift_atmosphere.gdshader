shader_type canvas_item;
render_mode unshaded;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, repeat_disable, filter_linear_mipmap;

uniform float night_factor : hint_range(0.0, 1.0) = 0.0;
uniform float twilight_factor : hint_range(0.0, 1.0) = 0.0;
uniform float contrast : hint_range(0.8, 1.3) = 1.0;
uniform float saturation : hint_range(0.0, 1.2) = 1.0;
uniform float max_darkness : hint_range(0.0, 0.8) = 0.56;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.30;
uniform float mist_strength : hint_range(0.0, 1.0) = 0.18;
uniform float star_haze_strength : hint_range(0.0, 1.0) = 0.16;
uniform float storm_strength : hint_range(0.0, 1.0) = 0.0;
uniform float lightning_flash : hint_range(0.0, 1.0) = 0.0;
uniform vec3 dusk_tint : source_color = vec3(1.02, 0.86, 0.74);
uniform vec3 night_tint : source_color = vec3(0.28, 0.40, 0.72);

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

float fbm(vec2 p) {
	float value = 0.0;
	float amplitude = 0.5;
	for (int i = 0; i < 4; i++) {
		value += amplitude * noise(p);
		p = p * 2.03 + vec2(7.6, 5.1);
		amplitude *= 0.52;
	}
	return value;
}

float star_field(vec2 uv) {
	vec2 scaled = uv * vec2(46.0, 18.0);
	vec2 cell = floor(scaled);
	vec2 local = fract(scaled) - 0.5;
	float seed = hash(cell);
	float star_mask = smoothstep(0.991, 0.9995, seed);
	float shape = max(0.0, 1.0 - length(local) * 3.6);
	return star_mask * pow(shape, 4.0);
}

vec3 apply_saturation(vec3 color, float amount) {
	float luminance = dot(color, vec3(0.299, 0.587, 0.114));
	return mix(vec3(luminance), color, amount);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 color = texture(SCREEN_TEXTURE, uv).rgb;
	color = (color - 0.5) * contrast + 0.5;
	color = mix(color, color * dusk_tint, twilight_factor * 0.24);
	color = mix(color, color * night_tint, night_factor * 0.46);

	float mist = fbm((uv * vec2(4.4, 7.8)) + vec2(TIME * 0.018, -TIME * 0.012));
	float mist_mask = smoothstep(0.42, 0.88, mist) * mist_strength * (0.18 + night_factor * 0.82);
	color = mix(color, color + vec3(0.05, 0.08, 0.12), mist_mask * 0.24);
	float storm_clouds = fbm((uv * vec2(3.1, 5.6)) + vec2(TIME * 0.11, -TIME * 0.035));
	float storm_mask = smoothstep(0.34, 0.78, storm_clouds) * storm_strength;
	color *= 1.0 - (storm_strength * 0.10) - (storm_mask * 0.16);
	color = mix(color, color * vec3(0.68, 0.77, 0.88), storm_mask * 0.28);
	color += vec3(0.54, 0.66, 0.82) * lightning_flash * (0.18 + storm_mask * 0.32);

	float stars = star_field((uv * vec2(1.0, 0.62)) + vec2(TIME * 0.002, 0.0));
	stars += star_field((uv * vec2(1.37, 0.74)) + vec2(-0.03, 0.04)) * 0.7;
	float sky_mask = 1.0 - smoothstep(0.02, 0.42, uv.y);
	color += vec3(0.08, 0.11, 0.18) * stars * star_haze_strength * night_factor * sky_mask;

	color = apply_saturation(color, mix(1.0, saturation, night_factor));
	color *= 1.0 - (max_darkness * night_factor);

	float edge = distance(uv, vec2(0.5));
	float vignette = smoothstep(0.34, 0.84, edge);
	color *= 1.0 - vignette * (vignette_strength * (0.22 + night_factor * 0.78));

	COLOR = vec4(color, 1.0);
}
