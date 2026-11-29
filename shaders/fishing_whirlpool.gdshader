shader_type canvas_item;
render_mode blend_mix;

uniform float phase_offset = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	// Positive screen-space angle is clockwise. The negative time and radius
	// coefficients carry each crest clockwise while drawing it into the eye.
	float phase = 2.0 * a - 13.0 * r - 2.3 * TIME + phase_offset;
	phase += 0.13 * sin(7.0 * a - 20.0 * r - 2.0 * TIME);
	float stream = smoothstep(-0.20, 0.86, sin(phase));
	float crest = smoothstep(0.66, 0.98, sin(phase + 0.18));
	float foam = smoothstep(0.71, 0.97, sin(4.0 * a - 29.0 * r - 4.6 * TIME + phase_offset));
	float visible = 1.0 - smoothstep(0.77, 0.99, r);
	float eye = 1.0 - smoothstep(0.06, 0.25, r);
	float wall = 1.0 - smoothstep(0.17, 0.66, r);
	vec3 color = mix(vec3(0.018, 0.07, 0.20), vec3(0.065, 0.29, 0.60), smoothstep(0.14, 0.94, r));
	color *= 1.0 - 0.37 * wall;
	color = mix(color, vec3(0.11, 0.57, 0.78), stream * 0.46);
	color = mix(color, vec3(0.66, 0.94, 0.98), crest * 0.45 + foam * 0.17);
	color = mix(color, vec3(0.01, 0.025, 0.075), eye * 0.92);
	color = mix(color, vec3(0.85, 0.98, 1.0), flash * 0.25);
	float alpha = visible * (0.22 + stream * 0.39 + crest * 0.17 + foam * 0.09 + wall * 0.18 + eye * 0.39);
	COLOR = vec4(color, clamp(alpha + flash * visible * 0.12, 0.0, 0.96));
}
