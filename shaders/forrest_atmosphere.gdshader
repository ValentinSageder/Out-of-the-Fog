shader_type canvas_item;
render_mode unshaded;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, repeat_disable, filter_linear_mipmap;

uniform vec3 evening_tint : source_color = vec3(1.08, 0.86, 0.55);
uniform float evening_strength : hint_range(0.0, 1.0) = 0.24;
uniform float contrast : hint_range(0.8, 1.4) = 1.12;
uniform float global_darkness : hint_range(0.0, 0.7) = 0.28;

uniform float shadow_strength : hint_range(0.0, 1.0) = 0.33;
uniform float shadow_scale : hint_range(0.5, 8.0) = 2.8;
uniform float shadow_speed : hint_range(0.0, 0.3) = 0.025;

uniform float heat_strength : hint_range(0.0, 0.05) = 0.012;
uniform vec2 wind_dir = vec2(0.9, 0.3);
uniform vec2 flow_offset = vec2(0.0, 0.0);
uniform vec2 world_offset = vec2(0.0, 0.0);

uniform float vignette_strength : hint_range(0.0, 1.0) = 0.14;
uniform float rain_strength : hint_range(0.0, 1.0) = 0.0;
uniform float rain_speed : hint_range(0.0, 4.0) = 1.0;
uniform float mist_strength : hint_range(0.0, 1.0) = 0.0;
uniform float lightning_flash : hint_range(0.0, 1.0) = 0.0;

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
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(9.7, 6.3);
		a *= 0.52;
	}
	return v;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 col = texture(SCREEN_TEXTURE, uv).rgb;
	col = (col - 0.5) * contrast + 0.5;
	col = mix(col, col * evening_tint, evening_strength);

	float t = TIME * shadow_speed;
	vec2 flow = normalize(wind_dir);
	vec2 world_uv = uv + world_offset;

	float s1 = fbm(world_uv * shadow_scale + flow * t + flow_offset);
	float s2 = fbm(world_uv * (shadow_scale * 1.9) - flow.yx * t * 1.2 + flow_offset * 1.2);
	float shadow_field = smoothstep(0.52, 0.84, s1 * 0.66 + s2 * 0.4);
	col *= 1.0 - shadow_field * shadow_strength;

	float rain_time = TIME * rain_speed;
	vec2 rain_uv = world_uv * vec2(18.0, 30.0);
	rain_uv += vec2(-rain_time * 1.8, rain_time * 8.0);
	float rain_noise = fbm(rain_uv + vec2(flow_offset.x * 4.0, flow_offset.y * 6.0));
	float rain_lines = smoothstep(0.73, 0.93, rain_noise);
	float rain_mask = smoothstep(0.12, 0.92, uv.y);
	col = mix(col, col + vec3(0.08, 0.10, 0.14) * rain_lines, rain_strength * rain_mask * 0.32);

	vec2 heat_uv = uv;
	heat_uv.x += (noise(world_uv * 9.0 + vec2(TIME * 0.21, 0.0)) - 0.5) * heat_strength;
	heat_uv.y += (noise(world_uv * 7.0 + vec2(0.0, TIME * 0.17)) - 0.5) * heat_strength * 0.45;
	vec3 warped = texture(SCREEN_TEXTURE, heat_uv).rgb;
	col = mix(col, warped, 0.08);

	float mist = fbm(world_uv * 3.8 + vec2(TIME * 0.015, -TIME * 0.022) + flow_offset * 0.6);
	float mist_field = smoothstep(0.42, 0.88, mist) * mist_strength;
	col = mix(col, col + vec3(0.05, 0.07, 0.08), mist_field * 0.28);

	col *= 1.0 - global_darkness;
	col += vec3(0.18, 0.20, 0.24) * lightning_flash;

	float edge = distance(uv, vec2(0.5));
	float vignette = smoothstep(0.36, 0.82, edge);
	col *= 1.0 - vignette * vignette_strength;

	COLOR = vec4(col, 1.0);
}
