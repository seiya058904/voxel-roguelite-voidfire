shader_type spatial;
render_mode unshaded;
varying vec3 pos;

void vertex() {
	pos = normalize(VERTEX);
}

float hash(vec3 p) {
	p = fract(p * vec3(0.11369, 0.13787, 0.11987));
	p += dot(p, p.yzx + 19.19);
	return fract((p.x + p.y) * p.z);
}

void fragment() {
	vec3 n = normalize(pos);
	float angle = max(dot(NORMAL, VIEW), 0.0);
	float rim = pow(1.0 - angle, 3.63);
	float phase = TIME * 0.011;
	n.xz = mat2(vec2(cos(phase),sin(phase)),vec2(-sin(phase),cos(phase))) * n.xz;
	vec3 cell = floor(n * 114.0);
	float cloud = hash(floor(cell / vec3(7, 3, 5))) * 0.56 + hash(floor(cell / 3.0)) * 0.32 + hash(cell) * 0.19;
	float h = clamp(dot(normalize(pos), normalize(vec3(-0.54, 0.42, -0.79))) * 0.96 + 0.16, 0.0, 1.0);
	h = floor(17.0 * h) / 17.0;
	vec3 blue = mix(vec3(0.004, 0.006, 0.052), vec3(0.222, 0.134, 0.621), h * h);
	float belt = floor((n.y * 0.65 - n.z * 0.77 - n.x * 0.19) * 61.0);
	blue *= 0.91 + 0.067 * sin(belt * 0.55) + 0.139 * cos(belt * 0.321);
	blue *= 0.92 + 0.16 * cloud;
	blue += vec3(0.12, 0.07, 0.11) * smoothstep(0.66, 0.95, cloud) * h * h;
	float lights = smoothstep(0.87,0.98,hash(cell)) * step(0.76,hash(floor(cell / 8.0)));
	blue += lights * vec3(0.028,0.013,0.051) * smoothstep(0.04,0.52,1.0-h);
	ALBEDO = blue + vec3(1.77, 0.908, 4.51) * rim * (0.25 + 0.96 * h);
}
