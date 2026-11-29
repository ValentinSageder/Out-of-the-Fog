shader_type canvas_item;
render_mode blend_mix;

uniform float phase_offset = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec2 eye_look = vec2(0.0);
uniform float blink : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float t = TIME;

	// Screen Y points down. Decreasing the phase of 3*a - 14*r makes a
	// crest move clockwise AND inward, exactly like the boat and bobber.
	float warping = 0.18 * sin(7.0 * a - 18.0 * r - 1.1 * t)
		+ 0.09 * sin(13.0 * a - 33.0 * r - 2.4 * t);
	float phase = 3.0 * a - 14.0 * r - 1.85 * t + phase_offset + warping;
	float broad_stream = smoothstep(-0.34, 0.76, sin(phase));
	float bright_crest = smoothstep(0.65, 0.98, sin(phase + 0.28));
	float secondary = smoothstep(0.48, 0.94, sin(2.0 * phase + 0.7));
	float lace = smoothstep(0.66, 0.96, sin(6.0 * a - 28.0 * r - 3.7 * t + phase_offset));
	float flecks = smoothstep(0.83, 0.98, sin(17.0 * a - 64.0 * r - 7.0 * t));
	float visible = 1.0 - smoothstep(0.83, 0.99, r);
	float wall = 1.0 - smoothstep(0.13, 0.83, r);
	float abyss = 1.0 - smoothstep(0.055, 0.30, r);
	float rim_light = pow(max(dot(normalize(p + vec2(0.001)), normalize(vec2(-0.66, -0.75))), 0.0), 3.0);
	float depth_glow = exp(-16.0 * abs(r - 0.40));

	// Layered transparent water, a shaded funnel wall, and a luminous lip
	// give the opening depth without quantizing it into pixel-art bands.
	vec3 color = mix(vec3(0.018, 0.055, 0.14), vec3(0.06, 0.28, 0.57), smoothstep(0.12, 0.92, r));
	color *= 1.0 - wall * 0.48;
	color = mix(color, vec3(0.08, 0.50, 0.69), broad_stream * (0.33 + 0.25 * r));
	color = mix(color, vec3(0.37, 0.84, 0.93), bright_crest * 0.48 + secondary * 0.12);
	color = mix(color, vec3(0.78, 0.97, 1.0), lace * 0.21 + flecks * 0.09);
	color += vec3(0.045, 0.15, 0.20) * depth_glow * rim_light;
	color = mix(color, vec3(0.015, 0.018, 0.06), abyss * 0.91);
	float alpha = visible * (0.25 + broad_stream * 0.29 + bright_crest * 0.16 + lace * 0.10 + wall * 0.24 + abyss * 0.34);

	// A living eye sits in the dimensional opening. The sclera closes as
	// blink rises; the iris and pupil independently follow eye_look.
	float socket_distance = length(p / vec2(0.185, 0.116));
	float socket = 1.0 - smoothstep(0.93, 1.08, socket_distance);
	float open_amount = 1.0 - 0.96 * blink;
	float eye_distance = length(p / vec2(0.151, 0.081 * open_amount));
	float eye = 1.0 - smoothstep(0.90, 1.05, eye_distance);
	vec2 gaze = vec2(eye_look.x * 0.049, eye_look.y * 0.027 * open_amount);
	float iris_distance = length((p - gaze) / vec2(0.050, 0.050 * open_amount));
	float iris = (1.0 - smoothstep(0.79, 1.02, iris_distance)) * eye;
	float pupil_distance = length((p - gaze) / vec2(0.023, 0.033 * open_amount));
	float pupil = (1.0 - smoothstep(0.76, 1.05, pupil_distance)) * eye;
	float glint = (1.0 - smoothstep(0.0, 0.011, length(p - gaze - vec2(-0.014, -0.017 * open_amount)))) * eye;
	color = mix(color, vec3(0.015, 0.035, 0.095), socket);
	color = mix(color, vec3(0.70, 0.94, 0.94), eye);
	color = mix(color, vec3(0.06, 0.64, 0.76), iris);
	color = mix(color, vec3(0.012, 0.019, 0.055), pupil);
	color = mix(color, vec3(0.96, 1.0, 1.0), glint);
	alpha = max(alpha, socket * 0.96);
	color = mix(color, vec3(0.85, 0.98, 1.0), flash * 0.27);
	COLOR = vec4(color, clamp(alpha + flash * visible * 0.10, 0.0, 0.98));
}
