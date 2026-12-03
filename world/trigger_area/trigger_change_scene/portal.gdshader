shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

// Portal surface: a slowly swirling glow with a bright rim, posterized into a few
// flat bands to match the low-poly look.
uniform vec3 portal_color : source_color = vec3(0.35, 0.8, 1.0);
uniform float intensity = 1.0;
uniform float aspect = 0.5; // width / height of the quad
uniform float swirl_speed = 0.12;
uniform float bands = 5.0;

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	vec2 p = vec2(uv.x * aspect, uv.y);
	float r = length(p);
	float a = atan(p.y, p.x);
	float swirl = sin(a * 3.0 + r * 9.0 - TIME * swirl_speed * 6.2831) * 0.5 + 0.5;
	float rings = sin(r * 14.0 - TIME * 2.0) * 0.5 + 0.5;
	float v = floor(mix(swirl, rings, 0.35) * bands) / bands;
	vec2 e = 1.0 - abs(uv);
	float rim = 1.0 - smoothstep(0.0, 0.18, min(e.x * aspect, e.y));
	float core = 1.0 - smoothstep(0.0, 1.0, r);
	float glow = v * (0.25 + 0.45 * core) + floor(rim * 3.0) / 3.0 * 0.7;
	float pulse = 0.85 + 0.15 * sin(TIME * 1.7);
	ALBEDO = portal_color * glow * intensity * pulse;
}
