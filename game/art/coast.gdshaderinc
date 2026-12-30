// The toll travels between the measured inside and outside of a donut.
// The clear center stays clear for the full decay.
vec3 toll(vec2 p, float t, float inside, vec3 ink) {
	float r = length(p);
	float aa = max(0.002, fwidth(r)*0.57);
	float a = atan(p.y,p.x+0.00001);
	float angle = abs(fract(a*6.366198+0.5)-0.5);
	float band = (r-inside)/(1.0-inside);
	float room = smoothstep(0.0,aa,band)*(1.0-smoothstep(1.0-aa,1.0,band));
	float wave = 1.0-pow(1.0-t,3.0);
	float d = band-wave;
	float edge = min(band,1.0-band);
	float ticks = 1.0-smoothstep(0.384,0.46,angle);
	float gold = exp(-86.0*d*d)*(0.29+1.16*ticks);
	float frost = exp(-186.0*edge*edge)*(0.25+0.67*ticks);
	float peaks = 1.0-smoothstep(0.006,aa*2.0+0.018,abs(d));
	return room*(ink*gold+vec3(0.32,0.738,0.97)*frost+vec3(0.97,0.813,0.669)*peaks);
}

// A punched transit ticket. Ink breaks into individual perforated squares.
vec3 ticket(vec2 p, float t, vec3 ink) {
	float height = abs(p.y);
	float aa = max(0.009,fwidth(height));
	float x = abs(fract(7.0*p.x+0.5)-0.5);
	float mark = 1.0-smoothstep(0.03,aa+0.103,abs(height-0.723));
	float cut = 1.0-smoothstep(0.283,0.35,x);
	float fill = 1.0-smoothstep(0.63,0.756,height);
	float perfs = smoothstep(0.176,0.276,abs(x+0.171*t-0.142))*fill;
	float fade = 1.0-smoothstep(0.0,0.721,t-0.164*(1.0-p.x*p.x));
	return ink*(0.26*fill+0.52*perfs+1.1*mark)*fade+vec3(0.91,0.571,0.23)*cut*mark;
}
