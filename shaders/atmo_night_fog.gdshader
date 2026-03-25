shader_type canvas_item;
render_mode unshaded;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, repeat_disable, filter_linear_mipmap;

uniform vec4 night_tint : source_color = vec4(0.08, 0.16, 0.14, 1.0);
uniform float night_strength : hint_range(0.0, 1.0) = 0.44;
uniform float saturation : hint_range(0.0, 2.0) = 0.84;
uniform float contrast : hint_range(0.5, 2.0) = 1.08;

uniform float fog_density : hint_range(0.0, 1.0) = 0.34;
uniform float fog_scale : hint_range(0.5, 12.0) = 4.9;
uniform float fog_speed : hint_range(0.0, 0.3) = 0.036;
uniform vec2 wind_dir = vec2(0.92, 0.34);
uniform vec2 flow_offset = vec2(0.0, 0.0);
uniform vec2 world_offset = vec2(0.0, 0.0);

uniform vec2 player_screen_uv = vec2(0.5, 0.5);
uniform float light_radius : hint_range(0.01, 0.8) = 0.21;
uniform float light_softness : hint_range(0.01, 0.6) = 0.18;
uniform float light_strength : hint_range(0.0, 1.5) = 0.62;
uniform vec3 light_color : source_color = vec3(1.0, 0.86, 0.60);

uniform float vignette_strength : hint_range(0.0, 1.0) = 0.26;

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
	for (int i = 0; i < 5; i++) {
		value += amplitude * noise(p);
		p = p * 2.07 + vec2(13.1, 7.7);
		amplitude *= 0.52;
	}
	return value;
}

vec3 apply_saturation(vec3 color, float amount) {
	float luma = dot(color, vec3(0.2126, 0.7152, 0.0722));
	return mix(vec3(luma), color, amount);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec4 src = texture(SCREEN_TEXTURE, uv);
	vec3 col = src.rgb;

	col = apply_saturation(col, saturation);
	col = (col - 0.5) * contrast + 0.5;
	vec3 night_col = mix(col, col * night_tint.rgb, night_strength);

	float t = TIME * fog_speed;
	vec2 flow = normalize(wind_dir);
	vec2 world_uv = uv + world_offset;
	float n1 = fbm(world_uv * fog_scale + flow * t + flow_offset);
	float n2 = fbm(world_uv * (fog_scale * 1.7) - flow.yx * t * 1.3 + flow_offset * 1.37);
	float fog_field = smoothstep(0.44, 0.82, n1 * 0.68 + n2 * 0.42);

	float fog_alpha = fog_density * fog_field;
	vec3 fog_color = vec3(0.82, 0.87, 0.90);
	vec3 mixed = mix(night_col, fog_color, fog_alpha * 0.45);

	float edge = distance(uv, vec2(0.5));
	float vignette = smoothstep(0.36, 0.78, edge);
	mixed *= 1.0 - vignette * vignette_strength;

	COLOR = vec4(mixed, 1.0);
}
