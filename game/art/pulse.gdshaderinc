void fragment() {
	float facing = dot(NORMAL, normalize(vec3(-0.4, 0.65, 0.7)));
	float light = 0.48 + 0.48 * max(0.0, facing);
	ALBEDO = COLOR.rgb * (light + 3.42 * COLOR.a * COLOR.a);
}
