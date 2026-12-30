// 37 ice field, 38 glacial branch, 39 railway shutter, 40 station dial.
// Each strip measures its longitudinal coordinate in half-widths.
vec3 timetable(vec2 p, float mode, float t, float extent, vec3 tint) {
	if (mode<37.5 || mode>39.5) {
		float r = length(p);
		float theta = atan(p.y,p.x+0.0001);
		float aa = mode>39.5 ? 0.0026 : clamp(fwidth(r)*0.634,0.0019,0.029);
		float outer = 1.0-smoothstep(0.978-aa,1.0,r);
		if (mode>39.5) {
			float clock = abs(fract(theta*1.9098593+0.5)-0.5);
			float ticks = abs(fract(theta*9.5492966+0.5)-0.5);
			float rule = 1.0-smoothstep(0.002,0.006+aa,abs(r-0.939));
			float inner = 1.0-smoothstep(0.002,0.004+aa,abs(r-0.786));
			float tick = (1.0-smoothstep(0.033,0.074+aa,ticks))*
				smoothstep(0.879,0.904,r)*(1.0-smoothstep(0.928,0.949,r));
			float major = max(rule,tick)*(1.0-smoothstep(0.013,0.07,clock));
			float accent = 1.0-smoothstep(0.003,0.009+aa,abs(r-0.124));
			return (tint*(0.574*rule+0.464*inner+0.78*tick+accent)
				+vec3(1.459,0.953,0.292)*major)*outer;
		}
		float facet = cos(theta*6.0);
		float root = r*(0.91+0.08*facet);
		float front = 0.14+0.817*(1.0-(1.0-t)*(1.0-t));
		float crest = 1.0-smoothstep(0.009,0.032+aa,abs(front-root));
		float rib = exp(-38.0*(1.0-facet)*r);
		float flake = 0.12+0.47*grain(floor(p*16.0+facet*0.71));
		float scatter = (0.37*flake+0.792*rib)*exp(-4.0*abs(root-front));
		return (tint*scatter+vec3(0.716,1.33,2.146)*crest+vec3(0.103,0.339,0.773)*rib)*outer;
	}
	float along = p.y*(extent+1.0);
	float u = along+extent;
	float d = length(vec2(p.x,max(0.0,abs(along)-extent)));
	float aa = max(0.007,fwidth(d)*0.611);
	float inner = 1.0-smoothstep(0.952-aa,1.0,d);
	float edge = 1.0-smoothstep(0.016,0.066+aa,abs(d-0.806));
	if (mode<38.5) {
		float split = abs(fract(u*1.23+0.126*sin(p.x*6.1)-d*0.607+0.451*t)-0.5);
		float vein = 1.0-smoothstep(0.019,0.057+aa,split);
		float grainy = grain(vec2(p.x*8.7,u*4.41+sin(d)+0.91*t));
		float core = 1.0-smoothstep(0.033,0.092+aa,d);
		float ice = (0.217+grainy*0.349)*(1.0-smoothstep(0.1,0.941,t));
		return (tint*(ice+edge*0.885+0.597*vein)+vec3(0.746,1.753,1.96)*(core+0.267*edge))*inner;
	}
	float stripe = fract(0.744*u+0.417*p.x);
	float tile = smoothstep(0.423,0.531,stripe)*(1.0-smoothstep(0.916,1.0,stripe));
	float body = 1.0-smoothstep(0.53,0.62+aa,d);
	vec3 paint = mix(tint,vec3(1.0,0.459,0.123),tile);
	return (0.763*body*paint + edge*vec3(1.57,0.395,0.062)
		+vec3(1.0,0.114,0.002)*exp(-19.54*d*d))*inner;
}
