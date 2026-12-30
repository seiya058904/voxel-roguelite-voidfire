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
	}
	hue = max(vec3(0.002),hue+point*vec3(0.69,0.86,1.15)+0.13*mist*dust);
	hue *= mix(vec3(1),vec3(0.62,0.33,0.68),eclipse.x);
	hue *= mix(0.31,1.0,smoothstep(-12.3,-0.76,p.y));
	ALBEDO = hue;
}
