shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;

// Pool of light on the floor around the portal, in a few flat bands.
uniform vec3 portal_color : source_color = vec3(0.35, 0.8, 1.0);
uniform float intensity = 0.45;
uniform float bands = 4.0;

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float d = length(uv);
	float g = floor((1.0 - smoothstep(0.0, 1.0, d)) * bands) / bands;
	float pulse = 0.85 + 0.15 * sin(TIME * 1.7);
	ALBEDO = portal_color * g * intensity * pulse;
}
