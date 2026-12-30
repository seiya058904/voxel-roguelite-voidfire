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
	if (district==1) {
		return cut_box(vec2(abs(p.x)-13.0,p.y),vec2(6.04,1.56),0.32);
	}
	if (district==2) {
		vec2 pond = vec2(abs(p.x)-13.0,abs(p.y-2.52*sin(p.x*0.44))-4.2);
		float creek = abs(p.y+1.28*sin(p.x*0.292))-0.92;
		float pod = length(pond*vec2(0.84,1.0))-2.13;
		return soft_union(creek,pod,0.66);
	}
	if (district==3) { return 50.0; }
	if (district==4) {
		return cut_box(vec2(p.x,abs(p.y)-8.6),vec2(bounds.x-1.96,1.42),0.36);
	}
	if (district==5) {
		return min(length(p)-5.32,abs(length(p*vec2(0.69,1.0))-11.3)-0.82);
	}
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
