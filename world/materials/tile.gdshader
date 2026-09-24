shader_type spatial;

// Low-poly square tiles: flat colour per tile (two tones) with hard grout lines,
// projected in world space on any face.
uniform vec3 tile_color : source_color = vec3(0.9, 0.91, 0.9);
uniform vec3 tile_color_alt : source_color = vec3(0.84, 0.86, 0.86);
uniform vec3 grout_color : source_color = vec3(0.62, 0.63, 0.62);
uniform float tile_size = 0.1;
uniform float grout_width = 0.004;
uniform float alt_ratio = 0.25;
uniform float roughness_value = 0.6;

varying vec3 world_pos;
varying vec3 world_normal;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = abs(world_normal);
	vec2 p;
	if (n.y >= n.x && n.y >= n.z) {
		p = world_pos.xz;
	} else if (n.x >= n.z) {
		p = world_pos.zy;
	} else {
		p = world_pos.xy;
	}
	vec2 cell = floor(p / tile_size);
	vec2 f = fract(p / tile_size) * tile_size;
	float edge = min(min(f.x, tile_size - f.x), min(f.y, tile_size - f.y));
	float tile = step(grout_width * 0.5, edge);
	vec3 c = hash(cell) < alt_ratio ? tile_color_alt : tile_color;

	ALBEDO = mix(grout_color, c, tile);
	ROUGHNESS = roughness_value;
	SPECULAR = 0.3;
}
