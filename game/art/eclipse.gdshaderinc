// 41 stamped brass paw, 42 disc of the eclipsed moon, 43 stellar wake.
vec3 dogstar(vec2 p, float mode, float age, float curl, vec3 tint) {
	float r = length(p);
	float aa = clamp(0.55*fwidth(r),0.004,0.046);
	float cut = 1.0-smoothstep(0.94-aa,1.0,r);
	if (mode<41.5) {
		// A broad heart pad and four oval toes. Keep the outermost edge
		// dark so that a lit paw cannot obscure its real warning circle.
		vec2 q = vec2(abs(p.x),p.y);
		float center = length((q-vec2(0.0,-0.172))*vec2(1.12,1.03))-0.346;
		center = min(center,length((q-vec2(0.214,-0.246))*vec2(1.07,1.0))-0.224);
		float toes = length((q-vec2(0.194,0.418))*vec2(1.19,0.873))-0.191;
		toes = min(toes,length((q-vec2(0.529,0.168))*vec2(1.057,0.871))-0.173);
		float d = min(center,toes);
		float pad = 1.0-smoothstep(-aa,aa,d);
		float lip = 1.0-smoothstep(0.024-aa,0.05+aa,abs(d));
		float stroke = 1.0-smoothstep(0.013,0.035+aa,abs(r-0.781));
		vec3 fire = mix(tint,vec3(1.94,0.77,0.06),age);
		return (pad*fire*(0.681+0.849*age)+vec3(1.132,0.644,0.364)*lip+
			tint*(0.462*stroke+0.277*exp(-2.1*r)))*cut;
	}
	float angle = atan(p.y,p.x+0.00001);
	float fleck = grain(p*33.0);
	if (mode<42.5) {
		float radius = 0.361+0.082*age;
		float corona = abs(r-radius);
		float ray = cos(angle*18.0+3.6*r+7.8*age);
		float flame = exp(-corona*(10.0+4.0*ray))*(0.21+0.422*fleck);
		float eclipse = 1.0-smoothstep(0.011,0.049+aa,corona);
		float ring = length(vec2(p.x,p.y*3.36))-0.813;
		float tilt = 1.0-smoothstep(0.022,0.053+aa,abs(ring));
		tilt *= max(smoothstep(-0.1,0.04,p.y),smoothstep(radius-0.01,radius+0.023,r));
		return (vec3(1.86,0.784,0.194)*(eclipse+1.14*tilt)
			+vec3(1.57,0.237,0.061)*flame+tint*exp(-5.9*corona)*0.46)*cut;
	}
	float wave = cos(2.0*angle-13.0*r+curl*age*8.7+fleck*0.63);
	float arm = pow(max(wave,0.0),8.0);
	float lane = wave*0.39+0.69;
	float flare = exp(-100.0*(r-0.137)*(r-0.137));
	float edge = 1.0-smoothstep(0.007,0.031+aa,abs(r-0.856));
	float light = (lane*fleck*0.556+arm*0.73+0.12)*(1.0-r)+0.341*edge;
	return (tint*light+vec3(1.93,0.797,0.143)*(arm*lane*(1.0-r)*0.626+flare))*cut;
}
