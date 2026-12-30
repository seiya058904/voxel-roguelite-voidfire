shader_type spatial;

varying vec2 face;

void vertex() {
	face = VERTEX.xy;
}

void fragment() {
	vec2 p = vec2(abs(face.x) - 0.315, face.y);
	float glow = exp(-dot(p, p) * 22.0);
	float sky = smoothstep(-0.12, 0.44, face.y + face.x * 0.145);
	ALBEDO = vec3(0.002, 0.004, 0.012) + sky * vec3(0.007, 0.014, 0.038);
	ROUGHNESS = 0.26;
	SPECULAR = 0.16;
	EMISSION = glow * vec3(0.0, 0.115, 0.21);
}
