// Mechanisms use the player's existing additive batch. Timers come from the
// same shot as collision. The centre stays clear around mines and beam marks.
vec3 instrument(vec2 uv, float kind, float t, vec3 ink) {
	vec2 p = uv*2.0-1.0;
	float r = length(p);
	float angle = atan(p.y,p.x+0.00001);
	float aa = max(0.003,0.53*fwidth(r));
	float rim = 1.0-smoothstep(0.016-aa,0.016+aa,abs(r-0.82));
	float border = 1.0-smoothstep(0.96-aa,0.96+aa,r);
	if (kind<18.5) {
		// Portal. Rings pull in opposite directions around a dim core.
		float whorl = 0.5+0.5*cos(angle*3.0+18.71*r+8.0*t);
		float sectors = abs(fract(angle*2.387+0.53*t)-0.5);
		float facets = 1.0-smoothstep(0.313,0.431,sectors+0.46*abs(r-0.84));
		float rail = exp(-93.0*pow(abs(r-0.8),2.0));
		float echo = 1.0-smoothstep(0.006-aa,0.006+aa,abs(r-0.691));
		float outer = exp(-1381.0*pow(abs(r-0.939),2.0))*facets;
		return border*(ink*(rail*(0.39+0.72*facets)+1.07*outer+0.27*whorl*whorl*whorl)
			+vec3(0.441,1.233,2.2)*(0.93*rim+0.57*echo+0.423*rail*whorl));
	}
	if (kind<19.5) {
		float tick = abs(fract(12.0*angle/6.2831853+0.5)-0.5);
		float mark = (1.0-smoothstep(0.038,0.068,tick))*smoothstep(0.521,0.577,r)*(1.0-smoothstep(0.719,0.737,r));
		float minor = abs(fract(60.0*angle/6.2831853+0.5)-0.5);
		float thin = (1.0-smoothstep(0.03,0.122,minor))*smoothstep(0.693,0.752,r)*(1.0-smoothstep(0.746,0.789,r));
		float inner = 1.0-smoothstep(0.009-aa,0.009+aa,abs(r-0.487));
		float phase = t*6.2831853;
		float hand = abs(dot(p,vec2(cos(phase),sin(phase))));
		hand = (1.0-smoothstep(0.021,0.041,hand)) * step(0.0,dot(p,vec2(-sin(phase),cos(phase))));
		float short_hand = 1.0-smoothstep(0.027,0.052,abs(dot(p,vec2(-0.61,0.792))));
		short_hand *= step(0.0,p.x)*(1.0-smoothstep(0.311,0.436,r));
		vec3 brass = vec3(1.71,0.719,0.137);
		float core = 1.0-smoothstep(0.063,0.104,r);
		return border*(ink*(rim+mark*1.61+thin+0.36*inner+0.14+0.23*exp(-184.0*pow(abs(r-0.815),2.0)))
			+brass*(core+0.84*short_hand+hand*(1.0-smoothstep(0.63,0.77,r))));
	}
	if (kind<20.5) {
		float stripe = smoothstep(0.091,0.291,cos(16.0*angle+1.44*t));
		float ghost = exp(-77.0*pow(abs(r-0.736),2.0));
		return ink*border*(rim*(0.12+0.79*stripe)+0.19*ghost*stripe+0.27*exp(-8.4*r));
	}
	if (kind<21.5) {
		vec2 q = abs(p);
		float outer = max(q.x,q.y);
		float corners = 1.0-smoothstep(0.021-aa,0.023+aa,abs(outer-0.71));
		corners *= smoothstep(0.32,0.383,min(q.x,q.y));
		return vec3(1.71,0.751,0.058)*(corners+0.53*rim+0.21*exp(-17.81*r*r));
	}
	// Thread under tension, with alternating small streaks and a silk crest.
	float edge = abs(p.y);
	float gliss = fract(uv.x*7.0-t*2.23);
	float weft = smoothstep(0.42,0.72,gliss);
	float ridge = exp(-196.0*edge*edge);
	float glow = exp(-7.0*edge*edge);
	float wrap = 1.0-smoothstep(0.014,0.091,abs(edge-0.39*sin(uv.x*33.7-t*11.6)));
	return ink*(ridge*(0.45+1.1*weft)+0.301*glow+0.57*wrap)+vec3(0.872,0.643,0.833)*ridge*weft;
}
