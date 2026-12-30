shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "../inlay.gdshaderinc"

uniform bool portrait = false;
varying vec2 v;
void vertex() {
	v = VERTEX.xy;
}

float nebula(vec2 a) {
	return stone_noise(a)*0.56+stone_noise(a*2.05-3.1)*0.27+stone_noise(a*4.18+7.31)*0.13+stone_noise(a*8.6)*0.04;
}

// Emissive ribbons on distant, inclined orbits. A warped far limb and a
// narrower lower arc frame the shadow. Artistic projection, no ray march.
vec3 accretion(vec2 offset,float t,vec3 haze) {
	vec2 a = vec2(0.956,0.294);
	vec2 p = vec2(dot(offset,a),dot(offset,vec2(-a.y,a.x)));
	float r = length(p);
	float ph = atan(p.y,p.x+0.0001);
	float side = smoothstep(-2.28,1.27,p.x);
	float bend = sqrt(max(0.0,1.0-p.x*p.x*0.69));
	float back = abs(p.y-1.17*bend+0.075);
	float rim = abs(r-1.006);
	float split = abs(p.y+0.84*bend+0.138);
	float d = abs(p.y+0.139+0.058*bend);
	float o = length(p*vec2(0.51,1.26));
	float swirl = nebula(vec2(ph*1.41+5.0*r-t*0.52,r*10.2+0.05*t));
	float silk = nebula(vec2(p.x*0.48-t*0.41,22.46*min(d,back)+swirl));
	float lanes = 0.5+0.5*cos(131.0*d+4.7*silk+3.9*swirl+t*0.63+p.x);
	float stain = (0.13+0.76*silk+0.48*swirl)*(0.63+0.47*lanes);
	float belt = (exp(-d*14.7)*1.91+exp(-d*76.0)*2.39)*exp(-0.341*o*o);
	float crown = (exp(-back*14.4)+0.41*exp(-split*25.0))*exp(-0.23*p.x*p.x);
	float halo = (0.597+swirl)*exp(-9.1*rim)+exp(-rim*139.0)*1.86;
	vec3 shine = mix(vec3(1.0,0.106,0.016),vec3(1.0,0.381,0.059),side);
	vec3 color = mix(vec3(0.002,0.0006,0.007),haze,smoothstep(0.95,1.04,r));
	color += mix(vec3(0.39,0.061,0.51),vec3(0.099,0.21,0.83),swirl)*exp(-1.4*rim)*smoothstep(0.99,1.08,r);
	color += (0.59+1.39*side)*shine*stain*(belt+1.49*crown+0.36*halo);
	color *= mix(0.146,1.0,max(smoothstep(0.72,0.97,r),1.0-smoothstep(0.07,0.18,d)));
	color += vec3(2.37,1.92,1.42)*exp(-rim*129.0)*stain;
	return color;
}

void fragment() {
	vec2 p = (v-(portrait?vec2(0,-2.0):vec2(0,16)))*(portrait?0.43:1.0);
	float mist = nebula(p*0.19+vec2(clock*0.017,0));
	vec2 star = p*2.75;
	float id = plate_id(floor(star));
	vec2 uv = fract(star)-vec2(fract(id*9.41),fract(id*28.3));
	float point = exp(-dot(uv,uv)*523.0)*step(0.71,id)*(0.62+0.38*sin(2.06*clock+423.0*id));
	float haze = exp(-abs(p.y-0.4)*0.28);
	vec3 hue = vec3(0.036,0.082,0.159);
	vec3 dust = vec3(0.123,0.305,0.61);
	if (district==1) {
		hue = mix(vec3(0.032,0.062,0.145),vec3(0.21,0.083,0.067),haze);
		vec2 q = p-vec2(portrait?-2.5:-13.0,4.45);
		float moon = length(q);
		float r = 3.37;
		if (moon<r) {
			float n = nebula(q*2.02);
			float cut = smoothstep(0.02,0.09,abs(q.x+0.37*q.y+0.77*sin(q.y*2.9)+0.35*n));
			float lit = max(0.0,dot(normalize(vec3(q,sqrt(max(r*r-moon*moon,0.01)))),vec3(-0.6,0.21,0.61)));
			hue = mix(vec3(0.17,0.19,0.29),vec3(0.42,0.62,0.89),lit)*(0.38+n*1.44)*cut;
		}
		hue += exp(-abs(moon-r)*3.8)*vec3(0.67,0.81,1.19);
	} else if (district==2) {
		vec2 q = p*vec2(0.18,0.38);
		hue = mix(vec3(0.019,0.097,0.144),vec3(0.32,0.53,0.45),smoothstep(0.32,0.91,mist+0.16*haze));
		hue += vec3(0.034,0.15,0.08)*sin(q.x+q.y);
		hue += pow(mist,4.1)*vec3(0.74,0.65,0.42);
		dust = vec3(0.078,0.44,0.37);
	} else if (district==3) {
		hue = mix(vec3(0.004,0.021,0.105),vec3(0.27,0.23,0.43),haze);
		float x = p.x+clock*0.31;
		for (int i=0;i<3;i++) {
			float u = float(i);
			float pole = p.y-3.0-2.68*sin(0.15*x+1.51*u)-0.86*sin(x*0.43+u)-u*1.68;
			float streak = 0.64+0.55*stone_noise(vec2(x*4.61+pole*0.42,u*0.28));
			hue += mix(vec3(0.017,0.55,0.345),vec3(0.051,0.081,0.62),u*0.4)
				*exp(-abs(pole)*(pole>0.0?0.45:2.17))*streak*(0.42+0.56*sin(0.291*x-2.27*u));
		}
		hue += vec3(1.29,0.42,0.19)*exp(-length(vec2(p.x-5.9,p.y)*vec2(0.51,1.1)));
	} else if (district==4) {
		float cloud = nebula(p*vec2(0.091,0.41)-vec2(clock*0.021,0.0));
		hue = mix(vec3(0.007,0.019,0.087),vec3(0.285,0.089,0.245),exp(-abs(p.y-1.64)*0.26));
		hue += vec3(0.287,0.093,0.219)*cloud*cloud;
		vec2 q = p-vec2(4.26,3.16);
		float sun = length(q);
		float strip = step(0.093+0.107*clamp(q.y,-1.03,1.0),fract(q.y*3.91));
		hue += vec3(1.68,0.52,0.206)*(0.24*exp(-sun*0.57)+strip*(1.0-smoothstep(1.78,1.817,sun)));
	} else if (district==5) {
		vec2 q = (p-(portrait?vec2(0.49,2.38):vec2(-6.31,2.62)))/(portrait?2.05:4.06);
		float r = length(q);
		vec2 curl = (q+0.27*vec2(-q.y,q.x))/(1.0+r*0.216);
		float trail = nebula(curl*3.274+0.057*clock);
		float haze_a = exp(-abs(q.y-0.28*q.x-1.09*mist)*1.31);
		hue = mix(vec3(0.003,0.006,0.034),vec3(0.23,0.047,0.42),trail*haze_a);
		hue += vec3(0.047,0.062,0.187)*smoothstep(0.37,0.78,trail);
		hue = accretion(q,clock,hue);
		point *= smoothstep(1.0,1.06,r);
		mist *= smoothstep(0.82,1.02,r);
	}
	hue = max(vec3(0.002),hue+point*vec3(0.69,0.86,1.15)+0.13*mist*dust);
	hue *= mix(vec3(1),vec3(0.62,0.33,0.68),eclipse.x);
	hue *= mix(0.31,1.0,smoothstep(-12.3,-0.76,p.y));
	ALBEDO = hue;
}
