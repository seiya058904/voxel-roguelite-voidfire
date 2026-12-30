shader_type spatial;
render_mode unshaded;
uniform float intensity = 3.3;

void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * intensity;
}
