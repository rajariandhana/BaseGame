shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;

// Hover highlight, used as a material overlay: a soft additive tint with a
// brighter rim and a gentle pulse.
uniform vec3 highlight_color : source_color = vec3(1.0, 0.85, 0.45);
uniform float strength = 0.18;
uniform float rim_strength = 0.45;
uniform float rim_power = 2.0;
uniform float pulse_speed = 3.0;

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	float pulse = 0.8 + 0.2 * sin(TIME * pulse_speed);
	ALBEDO = highlight_color * (strength + rim * rim_strength) * pulse;
}
