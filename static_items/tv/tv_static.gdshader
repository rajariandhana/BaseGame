shader_type spatial;
render_mode unshaded;

// Animated CRT static with scanlines
uniform vec3 tint : source_color = vec3(0.78, 0.86, 1.0);
uniform float resolution = 110.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 cell = floor(UV * vec2(resolution, resolution * 0.75));
	float n = hash(cell + floor(TIME * 24.0) * vec2(13.1, 7.7));
	float scan = 0.8 + 0.2 * sin(UV.y * 320.0 + TIME * 12.0);
	float roll = 0.85 + 0.15 * sin(UV.y * 6.0 - TIME * 2.5);
	ALBEDO = tint * (0.25 + 0.75 * n) * scan * roll;
}
