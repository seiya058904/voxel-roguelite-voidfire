// Metric coordinates on the gameplay plane. Both the stone and the flush
// glass use this distance, including in cameras with an oblique viewing angle.
uniform int district = 0;
uniform float clock;
uniform vec2 bounds;
uniform vec2 eclipse;

float plate_id(vec2 p) {
	vec3 h = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	h += dot(h, h.yzx + 33.33);
	return fract((h.x + h.y) * h.z);
}

float stone_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(plate_id(i), plate_id(i + vec2(1, 0)), f.x),
		mix(plate_id(i + vec2(0, 1)), plate_id(i + vec2(1, 1)), f.x), f.y);
}

float soft_union(float a, float b, float k) {
	float h = max(0.0, k - abs(a - b));
	return min(a, b) - h * h * 0.25 / k;
}

float cut_box(vec2 p, vec2 half_size, float c) {
	vec2 d = abs(p) - half_size;
	return max(max(d.x,d.y), (d.x+d.y+c)*0.70710678);
}

float aperture(vec2 p) {
	float lane = cut_box(p,vec2(bounds.x-3.15,1.71),0.91);
	float well = length(p) - 4.19;
	return soft_union(lane,well,1.34);
}

vec2 slabs(vec2 p) {
	vec2 g = p / vec2(2.0,1.5);
	g.x += 0.5*mod(floor(g.y*0.5),2.0);
	return g;
}

float band(float d, float size, float aa) {
	return 1.0 - smoothstep(size-aa,size+aa,abs(d));
}
