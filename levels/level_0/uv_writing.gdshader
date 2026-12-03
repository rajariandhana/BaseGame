shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;

// Hidden UV ink: shows only where a UV light's cone reaches, and only while the
// room is dark. uv_writing.gd sets the uniforms every frame.
uniform sampler2D ink : source_color, filter_linear;
uniform vec4 glow_color : source_color = vec4(0.75, 0.55, 1.0, 1.0);
uniform vec3 light_pos;
uniform vec3 light_dir = vec3(0.0, 0.0, -1.0);
uniform float cone_cos = 0.96;
uniform float light_range = 7.0;
uniform float strength = 0.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 to_frag = world_pos - light_pos;
	float dist = length(to_frag);
	float facing = dot(to_frag / max(dist, 0.0001), normalize(light_dir));
	// soft edge at the rim of the cone, fading out towards the end of the range
	float cone = smoothstep(cone_cos, mix(cone_cos, 1.0, 0.35), facing);
	float reach = 1.0 - smoothstep(light_range * 0.6, light_range, dist);
	float ink_alpha = texture(ink, UV).a;
	ALBEDO = glow_color.rgb;
	ALPHA = ink_alpha * cone * reach * strength;
}
