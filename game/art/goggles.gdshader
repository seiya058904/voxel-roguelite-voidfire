shader_type spatial;

// Amber glass, with a pale reflection of the upper lattice, an inverted
// red-gold horizon and a narrow secondary reflection inside the lower rim.
void fragment() {
	vec2 uv = UV;
	vec3 right = normalize(dFdx(VERTEX) * dFdy(uv.y) - dFdy(VERTEX) * dFdx(uv.y));
	right *= sign(dot(cross(dFdx(VERTEX), dFdy(VERTEX)), NORMAL) *
		(dFdx(uv.x)*dFdy(uv.y)-dFdx(uv.y)*dFdy(uv.x)));
	vec3 up = cross(NORMAL, right);
	float r = length(uv);
	vec3 ray = reflect(-VIEW, normalize(NORMAL + (uv.x * right + uv.y * up) * 0.43));
	vec2 p = uv + vec2(dot(VIEW, right), dot(VIEW, up)) * 0.46;
	float halo = pow(max(0.0,1.0-length(p+vec2(0.14,0.68))*0.77), 2.35);
	vec3 resin = mix(vec3(0.89,0.123,0.009),vec3(0.081,0.009,0.026),smoothstep(-0.67,0.44,p.y));
	float window = smoothstep(0.35,0.435,ray.y)*(1.0-smoothstep(0.74,0.86,ray.y));
	float bar = smoothstep(0.005,0.053,abs(ray.x+0.112+0.137*ray.y));
	float glint = pow(max(0.0,1.0-length(ray.xy-vec2(0.321,0.573))*3.82),1.76);
	float crescent = smoothstep(0.685,0.771,r) * (1.0-smoothstep(0.804,0.892,r)) * smoothstep(0.07,0.81,-uv.y);
	float bevel = 1.0 - 0.85*smoothstep(0.757,0.953,r);
	float amber = 1.0-smoothstep(0.052,0.119,abs(r-0.762));
	float sky = smoothstep(0.68,0.84,ray.y+0.112*ray.x);
	ALBEDO = resin * bevel;
	METALLIC = 0.123;
	ROUGHNESS = 0.217;
	EMISSION = ((halo*1.586+0.817*crescent)*vec3(1.0,0.486,0.051)
		+ vec3(1.0,0.861,0.653)*window*(glint*3.45+0.14*bar) + resin*0.43
		+ amber*vec3(0.318,0.11,0.018)+vec3(0.134,0.228,0.284)*sky)*bevel;
	if (OUTPUT_IS_SRGB) ALBEDO = pow(max(ALBEDO,vec3(0.0)),vec3(0.53));
}
