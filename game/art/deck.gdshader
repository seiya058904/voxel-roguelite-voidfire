shader_type spatial;

#include "inlay.gdshaderinc"

uniform bool portrait = false;
uniform sampler2D mirror : filter_linear, repeat_disable;
varying vec2 deck;

void vertex() {
	deck = VERTEX.xz;
}

float reflected_sign(float x, float source, float width) {
	float dx = (x - source) / width;
	return 1.0 / (1.0 + dx * dx);
}

float ink(float d, float width) {
	return 1.0 - smoothstep(width - 0.019, width + 0.019, abs(d));
}

float box(vec2 p, vec2 s) {
	vec2 q = abs(p) - s;
	return 1.0 - smoothstep(-0.017, 0.017, max(q.x, q.y));
}

float octagon(vec2 p, float radius) {
	p = abs(p);
	return max(max(p.x, p.y), (p.x + p.y) * 0.707107) - radius;
}

// Cut the phases out of the enamel itself. Solid rectangular ends and a low
// contrast rim keep this calendar distinct from rings that signal damage.
vec3 calendar(vec2 p, float aa, float patina) {
	vec2 q = abs(p);
	float frame = cut_box(p,vec2(3.92,0.87),0.29);
	float trim = band(frame+0.06,0.026,aa)+0.52*band(frame+0.16,0.016,aa);
	float stud = band(q.x+q.y-4.06,0.067,aa)*step(3.39,q.x)*step(0.36,q.y);
	float step_id = min(2.0,floor(q.x/1.31+0.5));
	vec2 body = vec2(q.x-1.31*step_id,p.y);
	float radius = 0.465-0.047*step_id;
	float moon = 1.0-smoothstep(radius-aa,radius+aa,length(body));
	float crescent = length(body+vec2(0.67-0.23*step_id,0.063));
	moon *= max(1.0-step(0.5,step_id),smoothstep(radius-aa,radius+aa,crescent));
	vec3 enamel = vec3(0.002,0.044,0.047)*(1.0-smoothstep(-aa,aa,frame));
	return enamel+vec3(0.163,0.092,0.028)*(moon*patina+trim+stud);
}

// A crescent above three stepped cloud bands, surrounded by a broken jade seal.
// All details are enamel in the surface. No transparent decals or collision.
float seal(vec2 p) {
	vec2 q = abs(p);
	float ring = ink(octagon(q, 3.15), 0.050) * step(0.79, min(q.x, q.y));
	ring += ink(octagon(q, 2.96), 0.024) * step(1.34, min(q.x, q.y));
	ring += box(vec2(q.x - 3.24, q.y), vec2(0.125, 0.468));
	ring += box(vec2(q.x, q.y - 3.24), vec2(0.468, 0.125));
	vec2 moon = p + vec2(0.13, 0.37);
	float cut = smoothstep(1.093, 1.129, length(moon - vec2(0.51, -0.34)));
	float body = cut * (1.0 - smoothstep(1.24, 1.276, length(moon)));
	body *= 1.0 - smoothstep(0.320, 0.355, p.y);
	vec2 star = abs(p - vec2(0.689, -0.56));
	body += 1.0 - smoothstep(0.329, 0.371, star.x + star.y * 0.78);
	float cloud = box(p - vec2(0.0, 0.54), vec2(1.74, 0.065));
	cloud += box(p - vec2(0.143, 0.822), vec2(1.153, 0.065));
	cloud += box(p - vec2(-0.296, 1.121), vec2(0.826, 0.066));
	cloud += box(vec2(q.x - 1.76, p.y - 0.332), vec2(0.065, 0.275));
	cloud += box(vec2(q.x - 1.574, p.y - 0.12), vec2(0.183, 0.065));
	return min(1.0, body * 0.82 + ring + cloud);
}

// Mirrored docking guides. Their stepped square corners differ from the
// arrows, circular warning zones and saturated drops used in combat.
float berth(vec2 p) {
	vec2 q = abs(p);
	vec2 k = vec2(4.16, 3.03) - q;
	float frame = max(ink(k.x, 0.035) * box(k - vec2(0.0, 1.096), vec2(0.12, 0.934)),
	                  ink(k.y, 0.035) * box(k - vec2(1.239, 0.0), vec2(1.077, 0.12)));
	frame += ink(max(abs(k.x - 0.2), abs(k.y - 0.2)) - 0.21, 0.048);
	frame += box(k - vec2(0.678, 0.376), vec2(0.455, 0.051));
	frame += box(k - vec2(0.377, 0.678), vec2(0.051, 0.455));
	frame += box(vec2(k.x - 0.111, q.y), vec2(0.091, 0.436));
	frame += box(vec2(q.x, k.y - 0.121), vec2(1.084, 0.124)) * step(0.5, fract((q.x + k.y) * 2.86));
	float guide = box(p, vec2(1.294, 0.043)) + box(p, vec2(0.042, 0.814));
	guide += ink(octagon(p, 0.651), 0.039);
	return min(1.0, frame + guide * 0.65);
}

// A pair of counter-wound, tapering inlays. Fold at the crosswalks, so
// the bright tip on one side never reads as a direction to dodge.
float scroll(vec2 p, float radius, float turn) {
	vec2 d = p / vec2(1.39, 1.0);
	float angle = fract(atan(d.x*turn, -d.y + 0.0001)/TAU + 1.0);
	float r = length(d) / radius;
	float winding = min(abs(r - (1.0 - 0.67*angle)), abs(r - (0.33 - 0.67*angle)));
	float aa = 0.024/radius;
	float width = min(0.167,r*0.72) * smoothstep(0.0,0.38,1.12-r);
	return (1.0-smoothstep(width-aa,width+aa,winding)) * smoothstep(0.015,0.115,r);
}

float gilt_cloud(vec2 p) {
	vec2 q = abs(p);
	float t = clamp((q.x-2.15)/5.13,0.0,1.0);
	float line = 1.72 + 2.04*smoothstep(0.0,1.0,t)+0.14*sin(PI*t*2.0);
	float taper = 0.09 + 0.077*sin(t*TAU+0.6);
	float body = ink(q.y-line,taper) * step(2.15,q.x)*step(q.x,7.28);
	body += scroll(q-vec2(7.28,4.71),0.95,1.0);
	float u = clamp((q.x-6.53)/6.43,0.0,1.0);
	float trail = 5.22 + 1.82*smoothstep(0.0,1.0,u);
	body += ink(q.y-trail,0.128-0.077*sin(PI*u))*step(6.53,q.x)*step(q.x,12.96);
	body += scroll(q-vec2(12.96,8.28),1.24,1.0);
	float w = clamp((q.x-8.19)/10.7,0.0,1.0);
	body += ink(q.y-(3.95+0.59*sin(w*6.28)+0.61*w),0.095*(1.0-w))*step(8.19,q.x)*step(q.x,18.89);
	return clamp(body,0.0,1.0);
}

// Stepped cloud scroll with a cutout spiral. Break the repeats into separate
// north stalls. These are matte paint under the joint and wear layers.
float cloud(vec2 p) {
	vec2 q = vec2(abs(p.x), p.y);
	float line = box(q - vec2(1.655, 0.67), vec2(1.645, 0.064));
	line += box(q - vec2(1.51, 1.05), vec2(1.131, 0.051));
	line += box(q - vec2(1.98, 0.0), vec2(0.718, 0.062));
	line += box(q - vec2(2.697, 0.337), vec2(0.062, 0.399));
	line += box(q - vec2(1.262, -0.315), vec2(0.061, 0.354));
	line += box(q - vec2(0.953, -0.647), vec2(0.383, 0.062));
	line += box(q - vec2(0.572, -0.877), vec2(0.061, 0.282));
	line += box(q - vec2(0.27, -1.099), vec2(0.35, 0.06));
	line += ink(octagon(q - vec2(0.0, 0.016), 0.371), 0.071);
	line += box(q - vec2(2.14, 0.258), vec2(0.43, 0.047));
	return min(line, 1.0);
}

vec3 intake(vec2 q, vec3 plate, float wear) {
	float rim = min(min(q.x,q.y), (5.6 - q.x - q.y) * 0.7071);
	float edge = smoothstep(0.562, 0.611, rim);
	float grille = abs(fract((q.x - q.y) * 1.87) - 0.5);
	float slats = smoothstep(0.22, 0.29, grille);
	vec3 casing = vec3(0.054,0.043,0.067) * wear;
	casing *= 1.0 - 0.82 * ink(rim - 0.38, 0.047);
	casing += vec3(0.071,0.066,0.082) * ink(rim - 0.505,0.045);
	casing = mix(casing, vec3(0.002,0.003,0.006) + vec3(0.039,0.034,0.053) * slats, edge);
	vec2 pin = vec2(max(q.x,q.y), min(q.x,q.y));
	casing += vec3(0.67,0.22,0.039) * (ink(length(pin - vec2(0.22)), 0.115)
		+ ink(length(pin - vec2(4.64,0.201)), 0.096));
	return mix(plate, casing, smoothstep(-0.022,0.022,rim));
}

// The glass is a separate surface. Only the opaque stone writes depth.
void fragment() {
	vec2 p = deck;
	float cut = aperture(p);
	float aa = max(max(fwidth(p.x),fwidth(p.y))*0.55,0.002);
	if (cut < 0.0) { discard; }
	vec2 tile = slabs(p);
	vec2 grid = fract(tile);
	vec2 edge = min(grid, 1.0-grid) * vec2(2.0,1.5);
	float plate = plate_id(floor(tile));
	float n = stone_noise(p*vec2(0.46,0.65)+plate*0.54);
	float fine = stone_noise(p*vec2(8.1,10.4));
	float flake = stone_noise(p*vec2(2.42,3.64)+n);
	float wear = (fine-0.5)*0.010 + (flake-0.55)*0.024;
	float dist = min(edge.x, edge.y)+wear;
	float joint = smoothstep(0.008-aa,0.014+aa,dist);
	float bevel = band(dist-0.033,0.013,aa);
	float cloud_bank = stone_noise(p*vec2(0.147,0.275)+n*0.22 + vec2(0.0,clock*0.006));
	float patina = 0.82 + 0.21*plate + 0.202*(n-0.5) + 0.118*flake + 0.071*(fine-0.5);
	// Smooth broken reflections over a rough substrate, aligned to the stalls.
	float wet = smoothstep(0.34,0.67,cloud_bank*0.47+flake*0.19+n*0.36+0.06*fine);
	vec2 rim = bounds-abs(p);
	float d = max(0.0,p.y+bounds.y);
	float x = p.x+0.16*(flake-0.5)+0.095*(fine-0.5);
	float ripple = stone_noise(vec2(x*3.8,p.y*12.0)+n*1.46);
	float w = min(0.62,0.15 + 0.064*d);
	float hot = reflected_sign(x,-4.65,1.19*w) + reflected_sign(x,0.0,0.64*w)
		+ reflected_sign(x,3.83,1.21*w) + reflected_sign(x,8.44,1.22*w)
		+ reflected_sign(x,-9.28,w)+reflected_sign(abs(x),13.08,w)
		+ reflected_sign(abs(x),17.16,w)+reflected_sign(abs(x),23.83,w)+reflected_sign(abs(x),27.67,w);
	float cool = reflected_sign(x,6.312,0.48*w) + reflected_sign(x,-1.895,0.54*w);
	float shine = (0.036 + 0.17*flake + 0.93*wet) * (0.68+0.49*ripple);
	vec3 sheen = (hot*vec3(2.28,0.586,0.094)+cool*vec3(0.018,0.667,1.01))*exp(-d*0.437);
	sheen += vec3(0.141,0.043,0.018) * exp(-d*0.23);
	float lamp = abs(mod(d+1.0,4.0)-2.0);
	sheen += exp(-rim.x*1.07-lamp*2.26)*vec3(1.31,0.362,0.071);
	sheen += exp(-abs(mod(x-1.57,6.652)-3.326)*2.96-rim.y*0.653)*vec3(0.74,0.21,0.034)*step(0.0,p.y);
	// Moonlight is a broad, irregular streak across multiple stones.
	float moon = exp(-abs(p.x+12.6+p.y*0.435+1.72*n)*0.181-abs(p.y+4.0)*0.073);
	sheen += (moon*vec3(0.054,0.093,0.147) + vec3(0.006,0.008,0.016)*wet);
	sheen += exp(-abs(cut)*1.45)*vec3(0.002,0.036,0.045);
	sheen *= shine*joint;
	vec3 stone = mix(vec3(0.022,0.032,0.066),vec3(0.038,0.049,0.085),cloud_bank)*patina;
	stone *= 1.0-0.23*wet;
	float decoration = 0.0;
	vec2 phases = vec2(p.x,abs(p.y)-6.37);
	if (abs(phases.x)<4.04 && abs(phases.y)<0.97) {
		stone += calendar(phases,aa,patina);
	}
	if (abs(p.x)<21.0 && abs(p.y)<13.5) {
		vec2 glyph = vec2(p.x,abs(p.y)-3.21);
		decoration = gilt_cloud(glyph)*smoothstep(4.72,5.34,abs(p.y));
		stone = mix(stone,vec3(0.111,0.069,0.051)*patina,decoration*0.68);
	}
	vec2 north = vec2(abs(p.x)-bounds.x*0.61,p.y+bounds.y*0.72);
	if (abs(north.x)<4.0 && abs(north.y)<1.86) {
		stone += vec3(0.062,0.031,0.012)*cloud(north);
	}
	vec2 bay = vec2(abs(p.x)-bounds.x*0.55,p.y-bounds.y*0.65);
	if (abs(bay.x)<4.4 && abs(bay.y)<3.25) {
		stone += vec3(0.032,0.043,0.044)*berth(bay);
	}
	vec2 axis = vec2(p.x,abs(p.y)-13.5);
	if (abs(axis.x)<4.3 && abs(axis.y)<4.3) {
		stone += vec3(0.072,0.043,0.021)*seal(axis*0.89)*0.77;
	}
	stone *= mix(0.21,1.0,joint);
	// Key light on the top edge, with an occluded return on the lower lip.
	float facing = edge.x<edge.y ? grid.x : grid.y;
	stone *= 1.0-0.27*(1.0-smoothstep(0.017,0.101,dist))*(1.0-facing);
	sheen += joint*wet*vec3(0.028,0.071,0.106)*smoothstep(0.53,0.96,ripple)
			*(0.2+0.8*cloud_bank)*smoothstep(3.2,16.0,abs(p.x));
	stone += bevel * (edge.x<edge.y ? (grid.x>0.5?0.008:0.001) : (grid.y>0.5?0.014:0.002))*vec3(0.82,0.94,1.0);
	stone *= 0.75+0.25*smoothstep(0.0,0.34,min(rim.x,rim.y));
	vec2 intake_p = (rim-vec2(0.385))*1.688;
	if (intake_p.x+intake_p.y<5.89) {
		stone = intake(intake_p,stone,patina);
	}
	float outline = min(rim.x,rim.y);
	float lanes = band(outline-1.02,0.073,aa) + band(outline-1.201,0.019,aa);
	lanes *= mix(0.41,1.0,step(0.066,fract(max(rim.x,rim.y)*0.251)));
	stone += vec3(0.187,0.089,0.026)*lanes;
	float rail = 1.0-smoothstep(0.319,0.345,cut);
	if (cut<0.52) {
		float angle = atan(p.y,p.x+0.0001);
		float bolt = abs(p.x)>4.6 ? abs(mod(p.x+0.80,1.60)-0.80) : abs(fract(angle*5.09296+0.5)-0.50)*0.845;
		float stud = length(vec2(bolt,cut-0.166));
		vec3 trim = mix(vec3(0.061,0.032,0.017),vec3(0.198,0.092,0.031),smoothstep(0.082,0.12,cut));
		trim += vec3(0.159,0.115,0.058)*(band(cut-0.043,0.029,aa)+band(cut-0.269,0.024,aa));
		trim *= 1.0-0.68*band(stud-0.055,0.017,aa);
		trim += vec3(0.21,0.133,0.034)*(1.0-smoothstep(0.036,0.052,stud));
		trim *= 1.0-0.83*smoothstep(0.289,0.31,cut);
		stone = mix(stone,trim*(0.51+0.51*flake),rail);
		stone += band(cut-0.431,0.019,aa)*vec3(0.107,0.063,0.021);
		sheen *= 1.0-0.73*rail;
	}
	if (portrait) {
		// The reflected camera is under the plaza. Warping its UVs instead of
		// the character silhouette keeps the reflection attached to the soles.
		vec2 uv = vec2(SCREEN_UV.x,1.0-SCREEN_UV.y);
		vec2 warp = vec2((fine-0.5)*0.004+(ripple-0.5)*0.005,(n-0.5)*0.016+(ripple-0.5)*0.048);
		uv += warp*(0.71+0.45*flake);
		vec3 reflected = texture(mirror,uv).rgb;
		sheen *= 0.59;
		sheen += reflected*reflected*vec3(0.33,0.36,0.43)*(0.22+wet*0.73)*(0.57+0.67*fine)*joint;
		stone *= 0.76;
	}
	stone *= mix(vec3(1.0),vec3(0.67,0.43,0.84),eclipse.x);
	sheen *= mix(vec3(1.0),vec3(0.66,0.43,0.32),eclipse.x);
	sheen += vec3(0.237,0.069,0.016)*eclipse.y*shine;
	float tidal = exp(-abs(length(p*vec2(0.74,1.0))-11.0-0.39*sin(clock*0.68))*0.63);
	sheen += tidal*vec3(0.065,0.022,0.006)*eclipse.x*joint*shine;
	ALBEDO = stone;
	if (OUTPUT_IS_SRGB) {
		ALBEDO = pow(max(stone, vec3(0.0)), vec3(0.52));
		sheen = pow(max(sheen, vec3(0.0)), vec3(0.63));
	}
	METALLIC = 0.08+rail*0.4;
	SPECULAR = 0.18+0.07*wet;
	ROUGHNESS = 0.67-0.39*wet-0.073*rail;
	EMISSION = sheen;
}
