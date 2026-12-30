shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

// Give translucent edges a solid interior, in contrast to the additive
// bloom batch below it. X is launch to tip. All time comes from the shot.
uniform vec3 hero;
varying flat vec4 mark;
varying vec2 offset;

void vertex() {
	mark = INSTANCE_CUSTOM;
	if (mark.x>5.5 && mark.x<6.5) {
		// A ribbon in actual 3D, fixed to the beam rather than the screen.
		float x = UV.x;
		float sweep = x*mark.w-mark.y*1.72+mark.z;
		float taper = smoothstep(0.0,0.16,x)*(1.0-smoothstep(0.64,1.0,x));
		vec2 radial = vec2(cos(TAU*sweep),sin(TAU*sweep));
		VERTEX.yz = radial*(0.28+0.061*VERTEX.y)*taper;
		VERTEX.y += VERTEX.y*VERTEX.y*0.41+(0.5-UV.y)*0.109*taper;
	}
	offset = (MODELVIEW_MATRIX*vec4(VERTEX,1.0)-VIEW_MATRIX*vec4(hero,1.0)).xy;
}

float cut(float d) {
	float aa = max(0.002,0.57*fwidth(d));
	return 1.0-smoothstep(-aa,aa,d);
}

float saw(float x) {
	return abs(fract(x)-0.5)*4.0-1.0;
}

float octagon(vec2 p) {
	p = abs(p);
	return max(max(p.x,p.y),dot(p,vec2(0.707107)));
}

void fragment() {
	vec2 p = UV*2.0-1.0;
	float x = UV.x;
	float y = -p.y;
	float age = mark.y;
	float sign_y = mark.z;
	vec3 tint = COLOR.rgb;
	float mask = 0.0;
	vec3 ink = tint;
	if (mark.x<0.5) {
		// A split nib. The tip is deliberately asymmetric.
		float v = y+sign_y*(0.67*x*x-0.29*x);
		float w = min(0.37+3.06*x,1.18-1.18*x);
		float gash = abs(v+0.12-0.42*x)-max(0.0,0.16*x-0.02);
		float tip = abs(v)-w;
		if (x>0.24) tip = max(tip,-gash);
		mask = cut(tip);
		ink = mix(2.07*tint+vec3(0.08),vec3(3.95,3.26,2.37),cut(abs(v)*1.69+0.84*x-0.516));
	} else if (mark.x<1.5) {
		float rise = smoothstep(0.0,0.27,age);
		float edge = sin(3.14159*x);
		float path = 0.193*saw(x*1.42+0.21-age*0.9)+0.124*saw(x*3.8-age*2.68);
		float v = y+(sign_y*0.43+path)*x+0.23*path*edge;
		float width = (0.056+0.493*edge)*mix(0.76,1.0,rise)+0.055*saw(4.8*x-1.4*age);
		float tear = abs(v-0.24*x+0.047)-max(0.0,(x-0.33)*0.31);
		float d = max(abs(v)-width,x>0.33 ? -tear : -0.33);
		d = max(d,max(0.96*age*age-x,x-0.98));
		mask = cut(d)*min(1.0,(1.0-x)*3.12);
		ink = tint*mix(1.46,0.628,x)*mix(0.68,1.0,cut(v+0.13*saw(x*3.48+age)));
	} else if (mark.x<2.5) {
		float v = y+sign_y*(1.28*x*x-1.05*x);
		float rib = abs(v);
		float width = min(1.68*x,1.806*(1.0-x));
		float edge = fract(6.1*x-0.913*rib+(v>0.0?0.39:0.0));
		float notch = 0.926*max(0.0,edge-0.619);
		float quill = cut(rib-0.066*(1.0-x));
		float wing = min(width,min(1.0,3.8*x)*0.85)-notch;
		mask = max(cut(rib-wing),quill);
		vec3 hot = mix(vec3(0.922,0.004,0.002),vec3(2.784,0.748,0.01),x*x);
		ink = mix(hot,vec3(3.55,2.7,0.424),0.472*x*x+0.427*step(0.56,edge));
		ink *= v>0.0 ? 1.0 : 0.752;
		ink = mix(ink,vec3(2.331,0.641,0.086),quill);
	} else if (mark.x<3.5) {
		float r = octagon(p);
		float s = 0.052+0.081*mark.z;
		float rim = abs(r-0.864);
		mask = cut(rim-s)+0.25*cut(rim-1.69*s);
		ink = tint*(1.481+1.214*cut(rim-0.41*s)) + vec3(1.54)*cut(abs(r-0.884)-0.193*s);
		ink *= 0.77+0.28*p.y;
	} else if (mark.x<4.5) {
		float r = octagon(p);
		float theta = atan(p.y,p.x+0.00001)+6.28*mark.z;
		float phase = 0.5+0.5*cos(theta*3.0+0.67*age);
		float d = r-0.642+0.079*saw(theta*1.90986)+0.031*saw(theta*2.86479);
		float bite = max(0.0,phase-0.156);
		float width = (0.283+0.124*age)*bite;
		float tear = abs(d+0.064)-0.028*smoothstep(0.25,0.65,age);
		mask = cut(max(abs(d)-width,-tear))*smoothstep(0.055,0.226,bite);
		ink = tint*(0.35+0.59*step(0.0,d)+0.24*phase);
	} else if (mark.x<5.5) {
		vec2 q = abs(p);
		float d = q.x+q.y;
		mask = cut(d-1.0);
		ink = tint*(y>0.0?1.89:0.89);
		ink += vec3(0.4,0.32,0.23)*(cut(0.68-d)+step(q.x,q.y));
	} else if (mark.x<6.5) {
		float glare = 0.5+0.5*cos((x*mark.w-1.72*age+mark.z)*TAU);
		ink = tint*(1.27+glare)+vec3(1.47,1.59,1.53)*cut(abs(y)-0.51);
		mask = (0.494+glare*0.48)*smoothstep(0.0,0.117,x)*(1.0-smoothstep(0.66,1.0,x));
	} else if (mark.x<7.5) {
		float bend = sign_y*0.462*4.0*x*(1.0-x);
		float v = y+bend+0.14*(1.0-x)*saw(3.31*x+age*3.797);
		float r = abs(v)+max(0.0,0.134*saw(x*3.13+age*1.43));
		float width = min(x*0.77,(1.0-x)*4.8);
		mask = cut(r-width);
		float core = cut(r+0.21-width);
		ink = mix(tint*0.93,vec3(3.11,1.36,0.059),core)*(0.65+0.65*x);
		ink += vec3(1.231,1.194,0.669)*cut(r-width*0.34);
	} else if (mark.x<8.5) {
		float r = octagon(p);
		float theta = atan(p.y,p.x+0.00001)/TAU+age+mark.z;
		float arc = fract(theta);
		float d = r-0.12-0.74*arc;
		mask = cut(abs(d)-0.112*(1.0-arc))*smoothstep(0.0,0.26,arc);
		ink = tint*(0.54+0.51*step(d,0.0)+0.18*step(0.5,fract(arc*14.0)));
	} else if (mark.x<9.5) {
		// Heraldic hooked crescent, open toward the point of release.
		float outer = length(vec2(p.x*0.91,p.y))-0.93;
		float inner = length(vec2((p.x+0.324)*0.97,p.y))-0.934;
		float d = max(outer,-inner);
		mask = cut(d);
		float band = abs(outer+0.159);
		float stitch = 0.33*step(0.46,fract((p.y-outer*0.24)*8.0));
		ink = mix(tint*(1.14+stitch),vec3(2.88,2.83,1.74),max(cut(band-0.043),cut(outer* -1.0-0.038)));
	} else {
		mask = cut(abs(y)-0.089-0.661*x)*smoothstep(0.0,0.169,x);
		ink = mix(vec3(0.811,0.003,0.011),vec3(2.1,0.203,0.031),x);
	}
	vec2 near = offset*vec2(1.0,0.75);
	float clearance = mix(0.214,1.0,smoothstep(0.22,1.81,dot(near,near)));
	ALBEDO = ink;
	ALPHA = min(1.0,mask)*COLOR.a*clearance;
}
