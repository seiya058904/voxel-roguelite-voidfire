// Energy fields use the same bounded additive draw as the older guns. All
// motion is a function of normalized age, even when the camera is stationary.
vec3 energy_field(vec2 uv, float kind, float time, vec3 ink) {
	vec2 p = uv*2.0-1.0;
	float t = time;
	float r = max(0.00001,length(p));
	float angle = atan(p.y,p.x+0.000001);
	float aa = max(0.002,0.6*fwidth(r));
	if (kind<13.5) {
		// The conical fan carries steps of heat down its two curled whiskers.
		float u = uv.x;
		float cross_section = 0.073+0.86*u;
		float y = p.y/cross_section;
		float bend = sin(14.3*u-t*11.0+y*3.4)*u*0.13;
		float distance_y = abs(y+bend);
		float curl = 0.51+0.36*sin(t*5.8+u*7.91+y);
		float flame = grain(vec2(u*10.0-t*11.0,y*6.7));
		float vein = mix(curl,flame,0.52);
		float edge = (1.0-smoothstep(0.69,1.0,distance_y+0.13*flame));
		float tip = 1.0-smoothstep(0.69+0.21*vein,1.0,u);
		float claw = 1.0-smoothstep(0.031,0.106,abs(distance_y-0.49-0.283*curl));
		float tail = smoothstep(0.0,0.131,u);
		vec3 heat = mix(vec3(1.0,0.097,0.005),vec3(1.65,0.726,0.025),vein);
		vec3 pilot = vec3(1.48,1.13,0.41)*exp(-4.92*u-8.7*distance_y);
		float openings = smoothstep(0.26,0.65,vein) * smoothstep(0.12,0.57,distance_y);
		float fire = 0.095+0.22*vein+0.57*openings+1.19*claw+0.54*exp(-4.7*u);
		return (heat*fire+pilot*1.56)*edge*tip*tail;
	}
	if (kind<14.5) {
		// Expanding front, clipped trailing notes. Width is a screen-space
		// minimum so a very large radius does not make the note disappear.
		float ring = 1.0-smoothstep(0.007-aa,0.007+aa,abs(r-0.938));
		float tail = smoothstep(0.558,0.943,r)*(1.0-smoothstep(0.793,0.954,r));
		float echo = 1.0-smoothstep(0.006-aa,0.006+aa,abs(r-0.782));
		float dashes = smoothstep(0.0,0.24,sin(27.0*angle-t*7.0));
		float w = pow(abs(sin(4.0*angle-t*2.02)),4.0);
		return ink*((0.49+0.71*w)*ring+echo*dashes*0.69+tail*(0.39+0.18*dashes))+
			vec3(1.11,0.794,0.207)*ring*w;
	}
	if (kind<15.5) {
		// Lobes share the weapon's damage radius. The negative space between
		// veins lets hostile telegraphs and the deck show through.
		float lobes = 0.83+0.091*sin(5.0*angle+t*1.58)+0.031*cos(10.0*angle+t);
		float d = r-lobes;
		float edge = 1.0-smoothstep(0.014-aa,0.017+aa,abs(d));
		float pool = 1.0-smoothstep(-0.061,0.052,d);
		float veins = pow(max(0.0,sin(5.0*angle+t*1.58)),23.0)*smoothstep(0.061,0.746,r);
		float block = grain(uv*vec2(26.0,31.0));
		float patches = 0.5+0.5*cos(14.0*r-t*16.0+sin(angle*5.0)*0.81+block*2.11);
		return vec3(0.045,0.82,0.141)*pool*(0.16+0.25*patches+0.42*veins)+
			ink*(edge*1.25+0.25*exp(-73.0*d*d));
	}
	if (kind<16.5) {
		// A single concave lens, the tessellation compresses near its limb.
		vec2 q = p*vec2(1.02,0.93);
		float outer = length(q);
		float cover = 1.0-smoothstep(0.945,0.99,outer);
		float limb = 1.0-smoothstep(0.018,0.029+aa,abs(outer-0.936));
		vec2 grid = q*(2.02+0.56*outer);
		vec2 cell = vec2(1.0,1.73205);
		vec2 a = mod(grid+0.5*cell,cell)-0.5*cell;
		vec2 b = mod(grid,cell)-0.5*cell;
		vec2 h = abs(dot(a,a)<dot(b,b) ? a : b);
		float wall = max(h.x,dot(h,vec2(0.5,0.866025)));
		float wire = smoothstep(0.452,0.481,wall);
		float sweep = exp(-19.0*(p.y-t*2.0+1.0)*(p.y-t*2.0+1.0));
		return (ink*(0.131+outer*outer*0.179+0.58*wire+sweep*0.18)
			+vec3(0.47,1.23,1.69)*(limb+wire*sweep))*cover;
	}
	// Photosphere, chromosphere and two uneven arcs of plasma.
	float mottled = grain(uv*23.0+vec2(t*8.0,t*6.0));
	float core = 1.0-smoothstep(0.32,0.368,r);
	float surface = 1.0-smoothstep(0.418-aa,0.418+aa,r);
	float uv_ring = r-0.491-0.061*sin(angle*7.0-t*11.0);
	float fringe = exp(-352.0*uv_ring*uv_ring);
	float spikes = pow(max(0.0,sin(11.0*angle+t*5.2)),8.0)*exp(-17.0*(r-0.51)*(r-0.51));
	return ink*(surface*(0.87+0.897*mottled)+0.81*fringe+0.83*spikes+0.52*exp(-4.62*r*r))
		+vec3(1.583,0.823,0.047)*(core+0.33*fringe);
}
