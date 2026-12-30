void fragment() {
	vec3 enamel = pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4));
	float brass = step(0.47, enamel.g) * step(enamel.b, 0.18) * step(0.81, enamel.r);
	ALBEDO = mix(enamel * occlusion, vec3(1.0,0.62,0.34), 0.19 * flash);
	METALLIC = 0.12 + brass * 0.32;
	ROUGHNESS = 0.34 - brass * 0.12;
	float rim = pow(1.0 - max(0.0, dot(NORMAL, VIEW)), 3.0);
	ALBEDO = mix(ALBEDO,vec3(0.32,0.69,0.98),status.z*0.62);
	EMISSION = enamel * UV.y * charge_light + flash *
		(enamel * 0.81 + vec3(1.0,0.73,0.48) * (0.18 + rim));
	vec3 guard = UV.x>=130.0 && UV.x<200.0 ? vec3(1.0,0.41,0.084) : vec3(0.94,0.26,0.91);
	if (UV.x>=600.0) guard = UV.x<660.0 ? vec3(1.0,0.31,0.03) : vec3(0.14,0.91,0.72);
	EMISSION += (0.10+rim)*status.y*guard + rim*status.z*vec3(0.16,0.66,1.0);
}
