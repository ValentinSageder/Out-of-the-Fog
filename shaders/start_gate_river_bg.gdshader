shader_type canvas_item;
render_mode unshaded;

uniform vec3 base_green : source_color = vec3(0.16, 0.29, 0.20);
uniform vec3 earth_brown : source_color = vec3(0.34, 0.26, 0.18);
uniform vec3 river_color : source_color = vec3(0.26, 0.50, 0.42);

uniform float flow_speed : hint_range(0.0, 0.4) = 0.075;
uniform float river_scale : hint_range(0.5, 8.0) = 3.2;
uniform float river_width : hint_range(0.02, 0.5) = 0.18;
uniform float river_softness : hint_range(0.01, 0.35) = 0.11;
uniform float grain_strength : hint_range(0.0, 0.25) = 0.06;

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
		p = p * 2.03 + vec2(11.3, 7.1);
		amplitude *= 0.52;
	}
	return value;
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * flow_speed;

	vec2 flow_uv = vec2(uv.x * river_scale + t, uv.y * (river_scale * 0.92));
	float n1 = fbm(flow_uv);
	float n2 = fbm(flow_uv * 1.8 + vec2(4.0, -3.5));
	float field = n1 * 0.68 + n2 * 0.32;

	float river_band = smoothstep(river_width + river_softness, river_width, abs(field - 0.52));
	float meander = smoothstep(0.42, 0.74, fbm(uv * 2.1 + vec2(-t * 0.35, t * 0.18)));
	float river = river_band * meander;

	vec3 terrain = mix(base_green, earth_brown, smoothstep(0.35, 0.82, fbm(uv * 2.8 + vec2(2.3, -1.7))));
	vec3 color = mix(terrain, river_color, river * 0.72);

	float grain = (hash(uv * 140.0 + t) - 0.5) * grain_strength;
	color += grain;

	COLOR = vec4(color, 1.0);
}
