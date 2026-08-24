shader_type canvas_item;
render_mode unshaded;

uniform vec4 deep_color : source_color = vec4(0.035, 0.180, 0.255, 1.0);
uniform vec4 mid_color : source_color = vec4(0.065, 0.340, 0.410, 1.0);
uniform vec4 cold_color : source_color = vec4(0.190, 0.420, 0.470, 1.0);
uniform vec4 glint_color : source_color = vec4(0.68, 0.82, 0.84, 1.0);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float value = 0.0;
	float amplitude = 0.52;
	for (int i = 0; i < 5; i++) {
		value += noise(p) * amplitude;
		p = p * 2.04 + vec2(13.7, 8.2);
		amplitude *= 0.48;
	}
	return value;
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * 0.045;
	vec2 drift = vec2(t, -t * 0.56);
	float broad = fbm(uv * vec2(7.0, 11.0) + drift);
	float crossing = fbm(uv * vec2(15.0, 8.0) + vec2(-t * 1.35, t * 0.42));
	float wave = sin((uv.y * 118.0) + (broad * 7.0) - (TIME * 0.72));
	float broken_wave = smoothstep(0.72, 0.98, wave * 0.5 + 0.5) * smoothstep(0.42, 0.82, crossing);
	float depth = smoothstep(0.12, 0.92, broad * 0.72 + crossing * 0.28);
	vec3 color = mix(deep_color.rgb, mid_color.rgb, depth);
	color = mix(color, cold_color.rgb, crossing * 0.18);
	color += glint_color.rgb * broken_wave * 0.16;
	float dark_rift = smoothstep(0.78, 0.98, fbm(uv * vec2(4.0, 6.0) - drift * 0.3));
	color *= 1.0 - dark_rift * 0.18;
	COLOR = vec4(color, 1.0);
}
