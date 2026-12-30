// Committed strikes. Width/inner radius come from the warning footprint.
vec3 parade_glow(vec2 p, float kind, float t, float inner, vec3 paint) {
	float u = 1.0-t;
	float ease = 1.0-u*u*u;
	if (kind<28.5) {
		// Taut weft and two loose silk filaments. Pulse from both ends.
		float y = p.y+0.237*sin(13.71*p.x+6.28*ease)*(1.0-p.x*p.x)*u;
		float shine = abs(abs(p.x)-u);
		float thread = abs(abs(y)-0.547*u);
		float edge = 1.0-smoothstep(0.03,0.071+fwidth(y),thread);
		float core = exp(-74.0*y*y);
		float taper = 1.0-smoothstep(0.861,1.0,abs(p.x));
		return (paint*(edge*0.827+exp(-5.73*y*y)*(0.416+exp(-45.0*shine*shine)))+vec3(1.0,0.773,0.354)*core)*taper;
	}
	if (kind<29.5) {
		// Lunar phases in the ring. Keep both the center and exterior dark.
		float r = length(p);
		float a = atan(p.y,p.x+0.00001);
		float b = (r-inner)/max(0.003,1.0-inner);
		float fade = smoothstep(0.0,0.057,b)*(1.0-smoothstep(0.928,1.0,b));
		float orbit = 2.864789*a+1.73*ease;
		vec2 d = vec2((fract(orbit)-0.5)*2.62,(b-0.5)*3.84);
		float moon = 1.0-smoothstep(0.834,0.951,length(d));
		moon *= smoothstep(0.793,0.86,length(d-vec2(sin(a-3.14159*t)*1.84,0.0)));
		float run = abs(b-0.5);
		float cut = 1.0-smoothstep(0.007,0.025+fwidth(b),abs(run-0.387));
		float halo = exp(-4.0*run*run);
		return fade*(paint*(0.422*halo+cut)+vec3(1.4,0.827,0.327)*moon);
	}
	if (kind<30.5) {
		// The fork of a reindeer's antler, with a moving cyan-violet curtain.
		float y = abs(p.y-0.153*sin(5.0*p.x-7.85*t));
		float frost = 0.33+0.37*pow(0.5+0.5*cos(69.0*p.x+4.7*t),2.0);
		float ripples = cos(p.x*8.24-3.14*ease);
		vec3 color = mix(vec3(0.635,0.132,1.13),paint,0.5+ripples*0.5);
		float tip = clamp(1.0-abs(p.x+1.0-2.0*ease)*1.38,0.0,1.0);
		return (color*(frost+tip)*exp(-3.4*y*y)+vec3(0.82,1.21,1.43)*exp(-111.0*y*y))*(1.0-smoothstep(0.77,0.999,y))*(1.0-smoothstep(0.812,1.0,p.x));
	}
	if (kind<31.5) {
		// Crossing gates retract across the striped footprint.
		float y = abs(p.y);
		float width = 1.0-smoothstep(0.717,0.78,y);
		float stripes = smoothstep(-0.09,0.09,cos(p.x*30.0+2.93*p.y-7.33*t));
		float border = 1.0-smoothstep(0.018,0.07+fwidth(y),abs(y-0.77));
		float retract = smoothstep(0.65*ease-0.69,0.73*ease,abs(p.x));
		return paint*(0.31*width+border*1.481)+vec3(1.0,0.496,0.163)*stripes*width*retract;
	}
	// A golden fan rib, spreading lacquer flecks outward.
	float grainy = grain(p*vec2(84.0,8.0));
	float across = abs(p.y)*(1.0-0.317*p.x);
	float brush = smoothstep(0.09,0.23,grainy+0.83*u-across);
	float ridge = exp(-123.0*p.y*p.y);
	float dash = 0.5+0.5*sin(21.69*p.x-11.68*ease);
	return paint*brush*(0.43+0.38*dash)+vec3(1.3,0.774,0.31)*ridge;
}
