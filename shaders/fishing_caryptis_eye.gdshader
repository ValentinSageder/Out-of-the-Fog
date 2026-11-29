shader_type canvas_item;
render_mode blend_mix;

uniform vec2 eye_look = vec2(0.0);
uniform float blink : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	// One shader pixel spans about two world pixels. No filtered edge or
	// smooth vector shape can break the painted sprite's pixel grid.
	vec2 uv = (floor(UV * vec2(44.0, 28.0)) + vec2(0.5)) / vec2(44.0, 28.0);
	vec2 p = uv * 2.0 - 1.0;
	float open_amount = max(0.055, 1.0 - 0.97 * blink);
	float socket = 1.0 - step(1.0, length(p / vec2(0.94, 0.72)));
	float socket_inner = 1.0 - step(1.0, length(p / vec2(0.83, 0.59)));
	float sclera = 1.0 - step(1.0, length(p / vec2(0.79, 0.49 * open_amount)));
	float upper_shade = step(0.0, -p.y) * sclera;
	vec2 gaze = vec2(eye_look.x * 0.22, eye_look.y * 0.17 * open_amount);
	float iris = (1.0 - step(1.0, length((p - gaze) / vec2(0.27, 0.35 * open_amount)))) * sclera;
	float iris_inner = (1.0 - step(1.0, length((p - gaze) / vec2(0.20, 0.29 * open_amount)))) * sclera;
	float pupil = (1.0 - step(1.0, length((p - gaze) / vec2(0.10, 0.23 * open_amount)))) * sclera;
	float glint = (1.0 - step(1.0, length((p - gaze - vec2(-0.095, -0.13 * open_amount)) / vec2(0.045, 0.071)))) * sclera;
	vec3 color = vec3(0.015, 0.045, 0.10);
	color = mix(color, vec3(0.025, 0.13, 0.22), socket_inner);
	color = mix(color, vec3(0.62, 0.91, 0.92), sclera);
	color = mix(color, vec3(0.85, 0.97, 0.94), upper_shade * 0.30);
	color = mix(color, vec3(0.055, 0.55, 0.69), iris);
	color = mix(color, vec3(0.025, 0.35, 0.55), iris_inner);
	color = mix(color, vec3(0.01, 0.025, 0.065), pupil);
	color = mix(color, vec3(0.95, 1.0, 1.0), glint);
	float closed_lid = step(0.67, blink) * (1.0 - step(0.085, abs(p.y))) * (1.0 - step(0.72, abs(p.x)));
	color = mix(color, vec3(0.14, 0.48, 0.56), closed_lid);
	COLOR = vec4(color, socket);
}
