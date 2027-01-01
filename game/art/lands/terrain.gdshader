shader_type spatial;
#include "../inlay.gdshaderinc"

uniform bool portrait = false;
uniform sampler2D mirror : filter_linear, repeat_disable;
varying vec2 ground;

void vertex() {
	ground = VERTEX.xz;
}

float mark(vec2 p,vec2 box,float aa) {
	vec2 q = abs(p)-box;
	return 1.0-smoothstep(-aa,aa,max(q.x,q.y));
}

float rays(vec2 p,float number,float inner,float outer,float width,float aa) {
	float a = TAU/number;
	float r = length(p);
	float f = mod(atan(p.y,p.x+0.0001)+0.5*a,a)-0.5*a;
	return band(f*r,width,aa)*band(r-(inner+outer)*0.5,(outer-inner)*0.5,aa);
}

float anvil(vec2 p,float aa) {
	float d = length(p);
	vec2 q = vec2(dot(p,vec2(0.707,0.707)),dot(p,vec2(-0.707,0.707)));
	float tool = mark(q-vec2(0.0,0.26),vec2(0.167,1.79),aa);
	tool += mark(q+vec2(0.0,1.16),vec2(1.13,0.42),aa);
	tool += mark(vec2(abs(q.x)-1.12,q.y+1.16),vec2(0.10,0.52),aa);
	tool += band(d-3.19,0.106,aa)+band(d-3.53,0.03,aa);
	tool += rays(p,12.0,3.33,4.1,0.137,aa);
	tool += rays(p,4.0,3.94,5.67,0.09,aa);
	return min(1.0,tool);
}

float flower(vec2 p,float aa) {
	float r = length(p);
	float a = abs(mod(atan(p.y,p.x+0.0001)+PI/8.0,PI/4.0)-PI/8.0);
	vec2 v = vec2(r*cos(a),r*sin(a));
	float petal = length(vec2(v.x-1.86,v.y+0.92))-1.431;
	float bud = length(vec2(v.x-2.04,v.y+1.16))-1.39;
	return band(petal,0.059,aa)+band(bud,0.035,aa)+band(r-0.59,0.068,aa);
}

float racetrack(vec2 p,vec2 h,float radius) {
	vec2 q = abs(p)-h;
	return min(max(q.x,q.y),0.0)+length(max(q,vec2(0)))-radius;
}

float blossom(vec2 p,float aa) {
	float r = length(p);
	float a = abs(mod(atan(p.x,-p.y+0.0001)+PI/5.0,TAU/5.0)-PI/5.0);
	vec2 v = vec2(r*cos(a)-1.49,r*sin(a));
	float d = length(v*vec2(0.59,1.18))-0.74;
	d += 0.29*max(0.0,1.0-v.y*2.97)*smoothstep(0.41,1.19,v.x);
	float sel = (1.0-smoothstep(-aa,aa,d))*smoothstep(0.24,0.3,r);
	sel *= 1.0-0.73*band(v.y,0.035,aa)*(1.0-smoothstep(0.8,1.69,r));
	return sel;
}

float asterism(vec2 p,float aa) {
	const vec2 chain[7] = vec2[7](vec2(-2.3,4.3),vec2(-1.3,1.66),vec2(1.88,1.33),vec2(3.1,-0.91),vec2(0.86,-3.64),vec2(-3.04,-2.37),vec2(-2.34,0.46));
	float stroke = 0.0;
	for (int i=0;i<7;i++) {
		vec2 a = chain[i];
		vec2 b = chain[i==6?3:i+1];
		vec2 v = b-a;
		vec2 d = p-a;
		float u = clamp(dot(d,v)/dot(v,v),0.0,1.0);
		float spark = (1.0-smoothstep(0.096-aa,0.114+aa,length(d)))+band(abs(d.x)+abs(d.y)-0.204,0.029,aa);
		stroke += band(length(d-v*u),0.018,aa)*0.55+spark;
	}
	return min(1.34,stroke);
}

float flake(vec2 p,float aa) {
	float r = length(p);
	float a = abs(mod(atan(p.y,p.x+0.0001)+PI/6.0,PI/3.0)-PI/6.0);
	vec2 v = vec2(r*cos(a),r*sin(a));
	float stem = mark(v,vec2(4.65,0.084),aa);
	stem += band(v.y+v.x*0.577-1.1,0.069,aa)*step(1.2,v.x);
	stem += band(abs(v.y)-v.x+2.95,0.121,aa)*(1.0-smoothstep(0.95,1.0,v.y));
	stem += band(abs(v.y)-v.x+3.76,0.086,aa)*(1.0-smoothstep(0.58,0.63,v.y));
	stem += band(abs(v.y)-v.x+1.84,0.065,aa)*(1.0-smoothstep(0.49,0.56,v.y));
	return clamp(stem,0.0,1.0);
}

vec2 ice_sheet(vec2 p) {
	vec2 a = floor(p);
	vec2 f = fract(p);
	vec2 nearest = vec2(12.0);
	float id = 0.0;
	for (int i=-1;i<=1;i++){
		for (int j=-1;j<=1;j++){
			vec2 b = vec2(float(i),float(j));
			float h = plate_id(a+b);
			vec2 center = b+0.22+0.56*vec2(h,fract(h*37.46))-f;
			float d = dot(center,center);
			if (d<nearest.x) { nearest = vec2(d,nearest.x); id = h; }
			else { nearest.y = min(nearest.y,d); }
		}
	}
	return vec2(sqrt(nearest.y)-sqrt(nearest.x),id);
}

void fragment() {
	vec2 p = ground;
	vec2 q = abs(p);
	vec2 rim = bounds-q;
	float outside = min(rim.x,rim.y);
	float aa = max(0.006,max(fwidth(p.x),fwidth(p.y))*0.56);
	float cut = aperture(p);
	if (cut<0.0) { discard; }
	float n = stone_noise(p*0.36);
	float fine = stone_noise(p*vec2(9.2,12.1)+n);
	float vein = stone_noise(p*vec2(3.6,1.79)+n);
	float moisture = smoothstep(0.19,0.92,n*0.61+vein*0.36+fine*0.11);
	vec2 size = vec2(2.67,2.0);
	if (district==2) { size = vec2(1.25); }
	if (district==4) { size = vec2(3.0,1.86); }
	if (district==5) { size = vec2(2.4); }
	vec2 id = (p/size);
	if (district==1 || district==4) {
		id.x += 0.5*mod(floor(id.y),2.0);
	} else if (district==5) {
		id = vec2(p.x+p.y,p.x-p.y)*0.247;
	}
	vec2 uv = fract(id);
	vec2 cell = (0.5-abs(uv-0.5))*size;
	float edge = min(cell.x,cell.y);
	float gap = smoothstep(0.006-aa,0.018+aa,edge+0.006*(vein-0.5));
	float plate = plate_id(floor(id));
	float bevel = band(edge-0.033,0.013,aa);
	float wear = 0.81+0.17*plate+0.19*n+0.11*vein+0.047*fine;
	float side = min(1.0,exp(-outside*0.54));
	float line = band(outside-0.63,0.077,aa)+band(outside-0.854,0.02,aa);
	line *= step(0.034,fract(max(rim.x,rim.y)*0.2));
	vec3 color = vec3(0.027,0.032,0.058);
	vec3 gold = vec3(0.34,0.17,0.042);
	vec3 bounce = vec3(0.0);
	float rough = 0.59;
	float metal = 0.17;
	float lamp = exp(-abs(mod(p.x+4.0,8.0)-4.0+n*0.4)*1.14-abs(p.y+bounds.y)*0.36);
	if (district==1) {
		// Forged slabs, brass rivets, stripe inlays and a hand hammer maker's mark.
		color = mix(vec3(0.017,0.022,0.042),vec3(0.055,0.061,0.087),n*0.54+plate*0.37);
		float stud = length(cell-vec2(0.099));
		color += band(stud-0.029,0.018,aa)*vec3(0.113,0.077,0.051);
		color += gold*line;
		if (max(q.x,q.y)<6.1) { color += anvil(p,aa)*gold*0.72; }
		float caution = (1.0-smoothstep(3.63,3.66,rim.x+rim.y));
		caution *= step(0.48,fract((rim.x-rim.y)*0.82))*smoothstep(0.90,0.94,outside);
		color += gold*(caution+0.48*band(q.x-0.53,0.035,aa)*smoothstep(4.5,4.6,q.y));
		float bar = band(q.y,0.06,aa)*step(18.9,q.x);
		color += gold*(0.57*bar+band(cut-0.39,0.023,aa));
		float fire = exp(-abs(q.x-10.1)*0.39-abs(p.y+bounds.y)*0.45);
		bounce = (lamp*0.7+fire*2.11+0.71*side+exp(-cut*1.22)*0.32)*vec3(0.52,0.084,0.012);
		vec2 panel = q-vec2(13.01,10.0);
		if (abs(panel.x)<5.25 && abs(panel.y)<2.66) {
			float intake = cut_box(panel,vec2(3.84,1.26),0.48);
			color = mix(color,vec3(0.008,0.012,0.024),1.0-smoothstep(0.01,0.06,intake));
			float slat = band(mod(panel.x-0.36*panel.y,0.51)-0.255,0.127,aa);
			color += slat*vec3(0.022,0.027,0.037)*(1.0-smoothstep(-0.19,-0.13,intake));
			// Recessed firebox. The cooler slats remain opaque over the coals.
			float opening = (1.0-slat)*(1.0-smoothstep(-0.31,-0.20,intake));
			float firebed = stone_noise(panel*vec2(1.8,3.1)+vec2(0.0,clock*0.82)+vein);
			float draft = 0.33+0.67*smoothstep(0.22,0.89,firebed+0.18*sin(2.1*clock+panel.x));
			bounce += vec3(1.07,0.196,0.017)*opening*draft*(0.5+0.5*cos(panel.x*1.09));
			bounce += vec3(0.121,0.019,0.002)*slat*band(intake+0.32,0.05,aa);
			color += gold*(band(intake-0.037,0.042,aa)*0.36+band(intake-0.211,0.021,aa)*0.26);
			float strip = band(intake+0.16,0.032,aa)*step(0.7,fract((panel.x+clock*0.41)*0.32));
			bounce += vec3(0.27,0.032,0.006)*strip;
		}
		float conduit = min(abs(q.y-10.0),abs(q.y-q.x*0.79));
		color += vec3(0.04,0.023,0.013)*band(conduit-0.139,0.035,aa)*smoothstep(14.9,19.0,q.x);
		rough = 0.65-0.26*moisture;
		metal = 0.32;
	} else if (district==2) {
		// Wet steps and leaf veins. Broken tiles carry a sparser second colour.
		float moss = smoothstep(0.47,0.74,plate*0.25+vein*0.16+n*0.58);
		color = mix(vec3(0.013,0.039,0.049),vec3(0.031,0.066,0.053),moss*0.77);
		color *= 0.86+0.22*plate+0.13*stone_noise(p*vec2(0.24,2.1));
		vec2 lotus = vec2(q.x-6.0,q.y-8.5);
		if (length(lotus)<3.9) { color += flower(lotus,aa)*vec3(0.013,0.078,0.068); }
		float stem = q.y-(10.1+0.65*sin(q.x*0.87));
		if (abs(stem)<1.9 && q.x>6.0) {
			vec2 bud = vec2(mod(q.x-0.49*abs(stem),2.56)-1.28,abs(stem));
			float veinlet = band(bud.x*0.97-bud.y*0.24,0.034,aa)*step(bud.y,1.1);
			float blade = abs(bud.x-0.24*bud.y)+0.69*pow(abs(bud.y-0.76),1.47);
			float leaf = band(blade-0.337,0.043,aa)+veinlet;
			float vine = (band(stem,0.054,aa)+0.84*leaf)*smoothstep(6.1,11.0,q.x);
			color += vec3(0.063,0.081,0.019)*vine;
		}
		gold = vec3(0.014,0.162,0.12);
		float edge_light = clamp(exp(-cut*1.23)+side+lamp,0.0,1.0);
		bounce = vec3(0.012,0.134,0.078)*(0.78+0.32*sin(clock*0.6+p.x))*edge_light;
		bounce += vec3(0.011,0.26,0.175)*line;
		bounce += vec3(0.18,0.024,0.085)*exp(-abs(q.x-12.0)*0.36-abs(p.y+bounds.y)*0.53);
		rough = 0.51-0.27*moisture;
		metal = 0.045;
		gap = mix(0.32,1.0,gap);
		float fringe = (1.0-smoothstep(0.022,0.101,edge+0.053*(fine-0.5)))*moss;
		color = mix(color,vec3(0.044,0.117,0.043)*(0.43+0.77*vein),fringe);
		bounce += vec3(0.004,0.047,0.072)*moisture*smoothstep(0.55,0.83,n+0.12*vein);
	} else if (district==3) {
		// Thin translucent fissures beneath a frosted surface.
		vec2 ice = ice_sheet((p+0.334*vec2(n,vein)+0.08*fine)*vec2(0.283,0.369));
		float crack = 1.0-smoothstep(0.003,0.021+aa*0.23,ice.x);
		float powder = (1.0-smoothstep(0.48,2.71,outside+0.8*(vein-n)))*(0.27+0.69*n);
		color = mix(vec3(0.018,0.039,0.089),vec3(0.052,0.109,0.167),0.6*n+0.25*ice.y);
		color += (powder+0.21*crack)*vec3(0.24,0.29,0.36);
		// Bubbles under the ice have a blue shadow and a displaced upper glint.
		vec2 pocket = p*1.87;
		float inclusion = plate_id(floor(pocket));
		vec2 bubble = fract(pocket)-0.22-0.56*vec2(fract(inclusion*19.4),fract(inclusion*47.6));
		float air = band(length(bubble)-0.079,0.018,aa*1.85)*step(0.84,inclusion);
		color += vec3(0.039,0.124,0.167)*air*(0.67-3.6*bubble.y);
		color += vec3(0.009,0.042,0.061)*band(ice.x-0.042,0.009,aa*0.3);
		if (max(q.x,q.y)<5.8) { color += flake(p*0.92,aa)*vec3(0.094,0.154,0.186); }
		bounce = vec3(0.039,0.079,0.117)*(exp(-ice.x*13.0)+side*0.76);
		bounce += vec3(0.39,0.084,0.009)*lamp;
		bounce += vec3(0.003,0.047,0.056)*exp(-abs(p.y-6.0*sin(clock*0.32+p.x*0.38))*0.35);
		gap = 1.0;
		bevel = 0.0;
		metal = 0.12;
		rough = 0.31+powder*0.36;
	} else if (district==4) {
		color = mix(vec3(0.022,0.027,0.057),vec3(0.057,0.058,0.094),0.11+plate*0.38+n*0.54);
		vec3 sakura = vec3(0.51,0.149,0.223);
		float orbit = racetrack(q,vec2(1.98,0.46),3.27);
		float track = racetrack(q,vec2(14.41,2.79),2.71);
		float outer = racetrack(q,vec2(bounds.x-3.99,bounds.y-3.7),2.06);
		color += sakura*(band(orbit,0.057,aa)+band(track,0.042,aa)*0.47);
		color += sakura*band(outer,0.107,aa)*0.82;
		color += gold*(band(orbit-0.34,0.038,aa)+band(outer+0.42,0.035,aa));
		color += gold*band(q.y,0.045,aa)*step(5.4,q.x);
		float station = mod(q.x-0.03,5.0);
		color += gold*mark(vec2(abs(station-2.5)-0.23,q.y),vec2(0.067,0.29),aa)*step(5.4,q.x);
		if (q.x<4.0 && q.y<4.0) {
			color += sakura*blossom(p,aa)*0.61;
			color += gold*band(length(q),0.153,aa);
		}
		vec2 bar = vec2(abs(q.x-12.0)-0.24,q.y-14.71);
		float stamp = mark(bar,vec2(0.079,0.67),aa)+mark(q-vec2(12.0,14.71),vec2(1.31,0.049),aa);
		color += gold*min(1.0,stamp);
		float queue = exp(-abs(q.y-11.3)*1.78);
		color += vec3(0.093,0.073,0.071)*band(q.y-10.71,0.124,aa)*step(0.38,fract(q.x*1.14))*step(q.x,17.5);
		float rain = stone_noise(p*vec2(1.23,0.068)+n*0.318);
		bounce = (side*0.52+queue*0.26+lamp*0.43)*mix(vec3(0.034,0.227,0.35),vec3(0.671,0.113,0.21),rain);
		bounce += vec3(0.371,0.143,0.026)*lamp;
		// Reflections along the train glass, broken up by wet tile seams.
		float station_light = exp(-abs(cut-0.46)*1.64)*smoothstep(0.41,0.88,rain+0.12*fine);
		bounce += mix(vec3(0.04,0.24,0.32),vec3(0.49,0.19,0.081),step(0.0,p.x*p.y))*station_light;
		metal = 0.22;
		rough = 0.38-0.23*moisture;
	} else if (district==5) {
		color = mix(vec3(0.012,0.016,0.041),vec3(0.041,0.031,0.079),0.39*n+0.27*plate);
		color += vec3(0.011,0.009,0.016)*fine;
		gold = vec3(0.39,0.184,0.044);
		float r = length(p);
		float ellipse = length(p*vec2(0.69,1.0));
		float d = length(q-vec2(25.04,14.46));
		float lines = rays(p,8.0,6.33,8.69,0.033,aa)+rays(p,48.0,5.88,6.42,0.043,aa);
		lines += band(r-6.06,0.027,aa)+band(ellipse-10.02,0.036,aa)+band(ellipse-12.63,0.043,aa);
		lines += band(outside-1.41,0.084,aa)+band(outside-1.81,0.032,aa);
		lines += band(min(q.x,q.y),0.044,aa)*smoothstep(12.36,12.51,ellipse);
		lines += band(abs(q.x-24.0)+q.y-1.63,0.114,aa);
		if (d<4.67) {
			vec2 arm = q-vec2(25.04,14.46);
			lines += band(d-2.84,0.064,aa)+band(d-3.19,0.077,aa)+rays(arm,24.0,2.52,3.03,0.079,aa);
			lines += band(d-1.17,0.118,aa)+rays(arm,4.0,0.4,2.64,0.09,aa);
			lines += rays(arm,8.0,3.0,4.39,0.057,aa);
			float dial = atan(arm.y,arm.x+0.0001);
			bounce += vec3(0.22,0.066,0.007)*band(d-2.38,0.127,aa)*pow(max(0.0,sin(dial*2.0-clock)),3.0);
		}
		if (q.x>16.9 && q.x<27.0 && q.y>1.52 && q.y<12.6) {
			vec2 chain = q-vec2(22.07,6.28);
			if (p.x*p.y<0.0) { chain.x = -chain.x; }
			float constellation = asterism(chain,aa);
			lines += constellation;
			bounce += vec3(0.28,0.147,0.041)*constellation*constellation;
		}
		color += gold*min(1.0,lines)*0.54;
		vec2 stars = p*vec2(3.2,3.9);
		float seed = plate_id(floor(stars));
		vec2 point = fract(stars)-0.5;
		float pinpoint = max(0.0,1.0-dot(point,point)*57.0)*step(0.957,seed);
		bounce += vec3(0.079,0.127,0.253)*pinpoint*(0.69+0.27*cos(clock*1.7+seed*814.0));
		bounce += vec3(0.033,0.007,0.078)*smoothstep(0.69,0.89,vein*0.39+0.77*n);
		bounce += vec3(0.137,0.038,0.29)*(0.42*exp(-cut*0.86)+0.62*side+0.52*lamp);
		gap = mix(0.55,1.0,gap);
		rough = 0.48-0.19*moisture;
		metal = 0.32;
	}
	if (cut<0.36) {
		color = mix(color, gold*(0.22+0.53*wear),1.0-smoothstep(0.19,0.23,cut));
		color += gold*band(cut-0.309,0.029,aa);
		if (district!=2) {
			float stud = length(vec2(mod(max(q.x,q.y)+0.62,1.24)-0.62,cut-0.125));
			color *= 1.0-0.85*band(stud,0.062,aa);
		}
	}
	color *= (0.45+0.55*gap)*wear;
	if (district!=3) {
		float up = cell.x<cell.y ? uv.x : uv.y;
		color *= 1.0-0.31*(1.0-up)*(1.0-smoothstep(0.02,0.112,edge));
		color += vec3(0.025,0.036,0.047)*bevel*up;
	}
	color += vec3(0.009,0.014,0.022)*bevel*(0.64+0.29*plate);
	bounce *= (0.19+0.88*moisture)*(0.47+0.61*fine)*gap;
	if (portrait) {
		vec2 screen = vec2(SCREEN_UV.x,1.0-SCREEN_UV.y);
		screen += vec2((fine-0.5)*0.009,(vein-0.5)*(district==3?0.019:0.048));
		vec3 reflection = texture(mirror,screen).rgb;
		bounce *= 0.61;
		bounce += reflection*reflection*vec3(0.38,0.43,0.49)*(0.19+moisture*0.77)*gap;
	}
	ALBEDO = color*mix(vec3(1),vec3(0.68,0.51,0.82),eclipse.x);
	EMISSION = bounce*(1.0-0.53*eclipse.x)+vec3(0.126,0.078,0.05)*eclipse.y;
	if (OUTPUT_IS_SRGB) {
		ALBEDO = pow(max(ALBEDO, vec3(0.0)), vec3(0.52));
		EMISSION = pow(max(EMISSION, vec3(0.0)), vec3(0.63));
	}
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = portrait?0.26:0.184;
}
