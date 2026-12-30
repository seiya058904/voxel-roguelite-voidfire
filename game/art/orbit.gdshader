shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float edge = smoothstep(0.711, 0.719, r) * (1.0 - smoothstep(0.939, 0.951, r));
	float channel = 1.0 - smoothstep(0.004,0.013,abs(r-0.818));
	float ridge = pow(max(0.0,cos(r * 137.0)),7.0);
	float lit = 0.47 + 0.26 * sin(r * 84.0) + 0.624 * ridge;
	vec3 violet = mix(vec3(0.091,0.029,0.389),vec3(0.421,0.257,1.825),lit);
	ALBEDO = violet + ridge * vec3(0.536,0.315,0.833);
	ALPHA = (0.624 + 0.278 * lit) * edge * (1.0 - channel);
}
