shader_type spatial;

// Low-poly wooden plank flooring, mapped in world space (planks run along Z).
// Each plank is one flat colour picked from a few tones; no grain detail.
uniform vec3 color_a : source_color = vec3(0.56, 0.37, 0.21);
uniform vec3 color_b : source_color = vec3(0.40, 0.25, 0.13);
uniform int tones = 3;
uniform float plank_width = 0.15;
uniform float plank_length = 1.2;
uniform float gap = 0.006;
uniform vec3 seam_color : source_color = vec3(0.22, 0.13, 0.07);
uniform float roughness_value = 0.9;

varying vec3 world_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	float row = floor(p.x / plank_width);
	float offset = hash(vec2(row, 7.0)) * plank_length;
	float along = p.y + offset;
	float col = floor(along / plank_length);
	vec2 local = vec2(fract(p.x / plank_width), fract(along / plank_length));

	float steps = float(max(tones, 1));
	float tone = floor(hash(vec2(row, col)) * steps) / max(steps - 1.0, 1.0);
	vec3 base = mix(color_a, color_b, tone);

	float edge_x = min(local.x, 1.0 - local.x) * plank_width;
	float edge_y = min(local.y, 1.0 - local.y) * plank_length;
	float seam = step(gap * 0.5, min(edge_x, edge_y));

	ALBEDO = mix(seam_color, base, seam);
	ROUGHNESS = roughness_value;
	SPECULAR = 0.2;
}
