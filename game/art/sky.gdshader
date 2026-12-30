shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec2 field;
uniform vec2 center;
uniform float clock;

void vertex() {
	field = VERTEX.xy;
}

float hash(vec2 p) {
	vec3 a = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

void fragment() {
	vec2 cell = field * 2.35;
	float h = hash(floor(cell));
	vec2 star = abs(fract(cell) - vec2(fract(h * 72.0), fract(h * 14.0)));
	float intensity = step(0.76, h) * (1.0 - smoothstep(0.018, 0.052, max(star.x, star.y)));
	float dust = 0.45 + 0.35 * sin(field.x * 0.35 + field.y * 0.51) + 0.20 * cos(field.y * 0.22);
	float halo = max(0.0, length(field - center) - 3.722);
	float haze = exp(-halo * 2.25) + 0.18 * exp(-halo * 0.36);
	float spill = exp(-abs(field.y - center.y + 0.497) * 0.497) * 0.7;
	vec3 space = vec3(0.0008, 0.002, 0.010) + dust * vec3(0.001, 0.014, 0.028);
	vec3 glint = vec3(0.33, 0.74, 1.0) * (0.82 + 0.18 * sin(clock * 1.79 + h * 239.0));
	ALBEDO = space + glint * intensity + haze * vec3(0.107, 0.047, 0.414) + spill * vec3(0.059,0.024,0.116);
}
