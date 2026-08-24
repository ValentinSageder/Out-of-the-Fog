shader_type canvas_item;

uniform vec4 fog_color : source_color = vec4(0.68, 0.74, 0.78, 1.0);
uniform float density : hint_range(0.0, 1.0) = 0.72;
uniform float pulse : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float value = 0.0;
	float amplitude = 0.55;
	for (int i = 0; i < 5; i++) {
		value += noise(p) * amplitude;
		p = p * 2.03 + vec2(17.2, 9.4);
		amplitude *= 0.48;
	}
	return value;
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * 0.055;
	float broad = fbm(uv * vec2(4.5, 3.0) + vec2(t, -t * 0.42));
	float wisps = fbm(uv * vec2(10.0, 5.0) + vec2(-t * 1.7, t * 0.65));
	float veil = smoothstep(0.18, 0.88, broad * 0.78 + wisps * 0.42);
	float edge = smoothstep(0.0, 0.34, uv.y) * smoothstep(1.0, 0.66, uv.y);
	float alpha = clamp((0.24 + veil * 0.56) * density + pulse * 0.16, 0.0, 0.88);
	vec3 color = mix(fog_color.rgb * 0.70, fog_color.rgb, broad) + vec3(0.05) * wisps;
	COLOR = vec4(color, alpha * (0.82 + edge * 0.18));
}
