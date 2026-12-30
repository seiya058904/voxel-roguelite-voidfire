shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float d = max(0.0,1.0-dot(q,q));
	ALBEDO = vec3(0.002,0.002,0.014);
	ALPHA = d*d*0.583;
}
