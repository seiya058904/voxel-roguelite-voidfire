shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

// Both trails, two paired contact marks, and the footing dial are one mesh.
// Each knot stores horizontal position, drive, and the lateral load at capture.
uniform vec4 knots[26];
uniform vec4 strikes[4];
uniform vec4 heading;
uniform vec4 mode;
uniform vec2 bounds;
varying flat float part;
varying vec2 power;
varying vec2 ground;

void vertex() {
	float code = VERTEX.z;
	part = code;
	vec2 p = UV*2.0-1.0;
	if (code<1.5) {
		int foot = int(round(code))*13;
		int index = int(round(VERTEX.x));
		vec4 v = knots[foot+index];
		vec2 axis = knots[foot+max(0,index-1)].xy-knots[foot+min(12,index+1)].xy;
		float facing = step(0.001, dot(axis,axis));
		axis = normalize(mix(heading.zw,axis,facing));
		vec2 side = vec2(axis.y,-axis.x);
		float u = 1.0-UV.x;
		float size = (0.124 + 0.051*v.w) * (0.13+u*0.87);
		ground = v.xy + side*p.y*size;
		VERTEX = vec3(ground.x,0.036,ground.y);
		power = vec2(v.z, v.w);
	} else if(code<5.5) {
		vec4 v = strikes[int(round(code))-2];
		float radius = 0.71+0.36*abs(v.w);
		ground = v.xy+p*radius;
		VERTEX = vec3(ground.x,0.039,ground.y);
		power = v.zw;
	} else {
		ground = heading.xy + (p.x*vec2(heading.w,-heading.z)+p.y*heading.zw)*1.17;
		VERTEX = vec3(ground.x,0.082,ground.y);
		power = mode.xy;
	}
}

void fragment() {
	if (abs(ground.x)>bounds.x || abs(ground.y)>bounds.y) discard;
	vec2 p = UV*2.0-1.0;
	vec3 ice = vec3(0.021,1.0,0.837);
	vec3 ember = vec3(1.0,0.488,0.047);
	vec3 light = vec3(0.0);
	if (part<1.5) {
		float u = 1.0-UV.x;
		float side = p.y*(part<0.5?-1.0:1.0);
		float f = clamp(fwidth(side)*0.55,0.013,0.43);
		float curve = 0.27*cos(4.6*u+0.16);
		float x = abs(side-curve);
		float edge = 1.0-smoothstep(0.054-f,0.127+f,x);
		float split = 1.0-smoothstep(0.093-f,0.164+f,abs(side+0.582));
		float root = smoothstep(0.0,0.31,u);
		light = ice*(0.67*exp(-5.9*side*side)+1.51*edge);
		light += mix(ice*0.24,ember*2.79,power.y)*split;
		light += vec3(0.911,1.42,1.41)*edge*pow(u,3.0);
		light *= power.x*root*u;
	} else if(part<5.5) {
		float age = clamp(power.x,0.0,1.0);
		float tail = (1.0-age)*(1.0-age);
		float r = length(p);
		float a = atan(p.y,p.x+0.0001);
		float aa = clamp(0.55*fwidth(r),0.008,0.048);
		float sweep = 0.25+0.57*(1.0-tail);
		float dash = pow(max(0.0,cos(a*11.0+part*13.97)),6.0);
		float ring = abs(r-sweep);
		float sliver = 1.0-smoothstep(0.027-aa,0.058+aa,ring);
		float weight = abs(power.y);
		float arc = smoothstep(-0.19,0.73,cos(a+power.y*3.0));
		light = mix(ice,ember,weight)*(1.11*exp(-r*r*6.91)+arc*(1.37*sliver+2.16*dash*exp(-32.0*ring*ring)));
		light *= tail*(1.0-smoothstep(0.84,1.0,r))*(0.681+weight);
	} else {
		float r = length(p);
		float trim = clamp(fwidth(r)*0.54,0.006,0.036);
		float angle = atan(p.x,p.y+0.00001);
		float span = 0.651;
		float cut = abs(r-span);
		float line = 1.0-smoothstep(0.014-trim,0.025+trim,cut);
		float notch = smoothstep(-0.77,-0.38,cos(angle*4.0));
		float bias = smoothstep(0.0,0.781,p.y);
		float dash = 1.0-smoothstep(0.11-trim,0.18+trim,abs(fract(angle*7.63944+0.5)-0.5));
		float marks = dash * (1.0-smoothstep(0.021-trim,0.037+trim,abs(r-0.768)));
		float dot_cue = 1.0-smoothstep(0.0,0.037+trim,abs(r-0.359));
		vec2 cursor = vec2(abs(p.x),p.y-0.878);
		float tip = 1.0-smoothstep(0.031-trim,0.046+trim,abs(cursor.y+cursor.x*0.718));
		tip *= 1.0-smoothstep(0.128,0.172,cursor.x);
		vec3 jade = mix(ice,vec3(1.0,0.901,0.731),mode.z);
		light = jade*(0.374*dot_cue+notch*(line*(0.9+bias)+0.21*exp(-134.0*cut*cut)));
		light += mix(jade,ember,0.71+0.3*power.y)*(tip*(0.68+1.63*power.x)+marks*bias*(0.5+power.y*1.64));
	}
	ALBEDO = light;
	ALPHA = 0.88;
}
