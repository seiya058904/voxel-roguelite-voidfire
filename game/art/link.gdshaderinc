// Heat and minute marks are anchored to their simulation volumes, with a thin
// rim for location. No global shader clock, so a paused frame stays identical.
vec3 attachment(vec2 uv, float kind, float t, vec3 ink, vec2 deck_pos) {
	vec2 p = uv*2.0-1.0;
	float r = length(p);
	float a = atan(p.y,p.x+0.00001);
	float aa = max(0.003,0.56*fwidth(r));
	if (kind<23.5) {
		float fuel = grain(deck_pos*6.43);
		float phase = 0.27*sin(11.0*a+r*7.6)+0.73*sin(7.0*a-r*2.1+t);
		float rim = 1.0-smoothstep(0.017-aa,0.028+aa,abs(r-0.839+phase*0.02));
		float vein = 0.5+0.5*sin(19.3*r+phase*3.4-t*17.0+fuel*1.3);
		float fire = vein*vein*vein*smoothstep(0.09,0.66,fuel);
		float cut = 1.0-smoothstep(0.61,0.93,r);
		return ink*(0.93*rim+cut*(0.143+0.68*fire))+vec3(1.0,0.613,0.086)*cut*fire*fire;
	}
	if (kind<24.5) {
		float spokes = abs(fract(8.0*a/6.2831853+0.5)-0.5);
		float band = 1.0-smoothstep(0.012-aa,0.018+aa,abs(r-0.881));
		float progress = 1.0-smoothstep(0.014-aa,0.023+aa,abs(r-0.717));
		float tick = (1.0-smoothstep(0.029,0.086,spokes))*smoothstep(0.568,0.61,r)*(1.0-smoothstep(0.733,0.761,r));
		float moon = 1.0-smoothstep(0.014-aa,0.022+aa,abs(r-0.31+0.214*t));
		float front = smoothstep(0.0,0.085,t*6.2831853-3.14159265-a+0.086);
		return ink*(band*0.66+front*(tick+progress)+0.339*moon);
	}
	float x = abs(p.x);
	float h = pow(max(0.0,1.0-x),0.8);
	float y = p.y - sin(9.42*p.x+t*19.0)*0.253*h;
	float width = 0.008+0.022*h;
	float core = 1.0-smoothstep(width,width+fwidth(y),abs(y));
	float along = 0.5+0.5*sin(p.x*14.3-t*42.0);
	float feather = exp(-13.0*abs(y));
	return ink*(core*1.39+feather*(0.37+0.419*along))+vec3(0.97,0.79,0.62)*along*along*core;
}
