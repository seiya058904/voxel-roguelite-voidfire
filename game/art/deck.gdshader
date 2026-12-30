shader_type spatial;

// Fixed pools of stall light on a brushed tile deck. The floor also responds
// to real point lights, moving shadows and combat flashes.
varying vec2 deck;
uniform vec2 bounds;
uniform float clock;
uniform vec2 eclipse;

void vertex() {
	deck = VERTEX.xz;
}

float hash(vec2 p) {
	vec3 a = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
	           mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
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

// Brass-clad crosswalks split the four service courts. A narrow moving
// reflection follows each sunk blue channel. They have no collider.
vec3 crosswalk(vec2 p, vec3 plate, float wear) {
	vec2 q = abs(p);
	float edge = min(q.x, q.y);
	float along = max(q.x, q.y);
	vec3 metal = mix(plate, vec3(0.009,0.021,0.067),0.32);
	metal *= 1.0 - 0.422*ink(edge - 0.735,0.043);
	metal += vec3(0.002,0.008,0.021) * ink(edge - 0.278,0.169);
	metal = mix(metal, plate, smoothstep(0.89,0.95,edge));
	float trim = ink(edge - 1.052, 0.078) + ink(edge - 1.423, 0.027);
	trim *= 0.58 + 0.42 * step(0.24, fract(along*0.478));
	metal *= 1.0 - 0.449 * ink(edge - 1.188,0.061);
	metal += vec3(0.255,0.135,0.027) * trim * wear;
	metal += vec3(0.412,0.216,0.072) * ink(edge - 1.059,0.112) * step(0.93,fract(along*0.227));
	return metal;
}

vec3 waylight(vec2 p, float rough) {
	vec2 q = abs(p);
	float edge = min(q.x,q.y);
	float along = max(q.x,q.y);
	float pulse = abs(fract((along - clock * 0.865)*0.14) - 0.5);
	float glint = 1.0 - smoothstep(0.0, 0.165, pulse);
	float width = max(0.0, 0.89 - edge * 1.04);
	return vec3(0.012,0.273,0.574) * width * width * (rough + 0.17) * (0.127 + glint);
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

// Hammered bronze, worn at the edges. A circular key-pattern rim catches
// the key light but never uses the pulsating scarlet of a warning.
vec3 medallion(vec2 p, vec3 base, float wear) {
	vec2 q = p / vec2(7.96, 8.37);
	float r = length(q);
	float size = max(fwidth(r), 0.0013);
	vec3 copper = vec3(0.142, 0.066, 0.019) * wear;
	vec3 aged = vec3(0.064, 0.034, 0.021) * wear;
	vec3 gold = vec3(0.334, 0.187, 0.049) * wear;
	float rim = smoothstep(0.906, 0.917, r);
	vec3 plate = mix(base * vec3(1.04, 0.92, 0.827), aged, rim);
	plate *= 1.0 - 0.81 * ink(abs(r-0.954)*8.0 - 0.366, 0.058);
	float edge = ink(abs(r-0.954)*8.0 - 0.291, 0.062);
	float thin = ink(abs(r-0.734)*8.0-0.136, 0.038);
	float brass = 0.62 * ink((r-0.734)*8.0, 0.176);
	vec2 fold = max(abs(q.xy), abs(q.yx));
	vec2 corners = vec2(min(abs(q.x),abs(q.y)),fold.x) * 8.0;
	vec2 knot = corners - vec2(0.54, 5.19);
	brass += box(knot - vec2(0.02, 0.0), vec2(0.32, 0.049));
	brass += box(knot - vec2(0.28, 0.241), vec2(0.053, 0.235));
	brass += box(knot - vec2(0.053, 0.456), vec2(0.264, 0.045));
	brass += box(knot + vec2(0.252, -0.299), vec2(0.053, 0.207));
	brass += box(knot,vec2(0.068, 0.099));
	brass += ink(max(abs(knot.x),abs(knot.y)) - 0.519, 0.075);
	float rad = atan(q.y, q.x + 0.0002) * 5.092958;
	float orbit = min(ink((r-0.838)*8.0,0.032),0.64);
	vec2 beads = vec2((fract(rad*0.1875-clock*0.044+0.5)-0.5)*6.94, (r-0.838)*8.0);
	float stud = length(beads);
	plate += gold * orbit * 0.52;
	plate = mix(plate,gold*(0.95-beads.y*1.87),1.0-smoothstep(0.125,0.162,stud));
	plate += vec3(0.025,0.019,0.008)*ink(r-0.54,0.005);
	vec2 pin = vec2((fract(rad+0.5)-0.5)*1.481, (r-0.954)*8.0);
	float boss = length(pin);
	float shapes = seal(p * 0.747);
	brass += shapes * 0.78;
	plate = mix(plate, copper, clamp(brass, 0.0, 1.0));
	plate = mix(plate, gold, min(1.0, edge + thin * 0.48));
	plate *= 0.48 + 0.52 * smoothstep(0.101, 0.164, boss);
	plate += gold * ink(boss, 0.085) * (0.72 - pin.y * 3.78);
	plate = mix(plate, base*0.51, smoothstep(0.996 - size, 0.996 + size, r));
	return mix(plate, base, smoothstep(1.0, 1.012, r));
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

void fragment() {
	vec2 p = deck;
	vec2 tile = deck * vec2(68.0 / 44.0, 44.0 / 29.0);
	vec2 grid = fract(tile);
	vec2 edge = min(grid, 1.0 - grid);
	float dist = min(edge.x, edge.y);
	float aa = max(fwidth(tile.x), fwidth(tile.y)) * 0.55;
	float joint = smoothstep(0.003 - aa, 0.004 + aa, dist);
	float bevel = 1.0 - smoothstep(0.009 - aa, 0.017 + aa, dist);
	float plate = hash(floor(tile));
	float gravel = noise(p * 23.0);
	float ripple = noise(p * vec2(6.0, 17.0));
	float haze = noise(p * vec2(2.5, 5.7));
	float patina = 0.86 + 0.18 * plate + 0.16 * (gravel - 0.5) + 0.10 * haze;
	vec3 metal = vec3(0.0205, 0.0245, 0.051) * patina;
	vec2 bay = vec2(abs(p.x) - bounds.x * 0.53, p.y - bounds.y * 0.46);
	vec2 stamp = p * 2.15;
	float flank = step(bounds.x * 0.46, abs(p.x));
	metal *= mix(vec3(1.0), vec3(0.75, 1.124, 1.15), flank);
	metal *= mix(1.0, 0.748, step(bounds.y - 4.0, p.y));
	// Ceramic service panels in the sunken side channels.
	vec2 alley = abs(p) - bounds;
	float rail = abs(alley.x + 2.11);
	float channel = 1.0 - smoothstep(0.56, 0.641, rail);
	float rib = 1.0 - smoothstep(0.103, 0.138, abs(fract((p.y + p.x * 0.45) * 1.5) - 0.5));
	metal *= 1.0 - channel * (0.21 + 0.29 * rib);
	metal += vec3(0.032, 0.019, 0.008) * ink(rail - 0.654, 0.053) * step(0.152, fract(p.y * 0.21));
	float enamel = 0.0;
	if (abs(bay.x) < 4.4 && abs(bay.y) < 3.25) {
		enamel = berth(bay);
		metal *= 0.8 + 0.2 * smoothstep(-0.1, 0.06, max(abs(bay.x) - 4.16, abs(bay.y) - 3.03));
	}
	vec2 north = vec2(abs(p.x) - bounds.x * 0.43, p.y + bounds.y * 0.52);
	if (abs(north.x) < 4.5 && abs(north.y) < 2.0) {
		enamel = cloud(north);
	}

	vec2 rim = bounds - abs(p);
	float bands = ink(rim.x - 3.88, 0.042) * step(0.16, fract(p.y * 0.27));
	bands += ink(p.y - (bounds.y - 3.299), 0.035) * step(0.087, fract(p.x * 0.192));
	bands += box(vec2(abs(p.x) - (bounds.x - 3.72), p.y), vec2(0.147, bounds.y - 4.69)) * step(0.84, fract(p.y * 0.759));
	float wear = 0.54 + 0.31 * gravel + 0.15 * haze;
	metal += vec3(0.017, 0.027, 0.035) * wear * clamp(enamel + bands, 0.0, 1.0);
	float marking = box(rim - vec2(1.85,6.65), vec2(0.434,2.76)) * step(0.41, fract((rim.y + 0.505 * rim.x) * 1.389));
	marking += box(rim - vec2(2.83,9.42), vec2(0.61,0.059));
	marking += box(rim - vec2(3.57,3.79), vec2(1.35,0.093));
	marking += box(vec2(rim.x - 2.008,abs(p.y)-4.441), vec2(0.059,1.876));
	marking += box(vec2(rim.x - 3.049,abs(p.y)-2.605), vec2(1.123,0.059));
	metal += vec3(0.269,0.143,0.024) * wear * marking;
	if (min(abs(p.x),abs(p.y)) < 1.64) {
		metal = crosswalk(p, metal, wear);
	}
	if (abs(p.y)<10.0 && abs(p.x)<19.2 && abs(p.x)>2.1 && abs(p.y)>1.5) {
		float gold = gilt_cloud(p);
		float edge_light = gilt_cloud(p+vec2(0.0,0.033));
		metal = mix(metal,wear * vec3(0.193,0.094,0.033),gold*0.80);
		metal += vec3(0.119,0.061,0.026)*(gold-edge_light)*0.68;
		metal = max(metal,vec3(0.005));
	}
	if (length(stamp/vec2(7.96,8.37))<1.012) {
		metal = medallion(stamp, vec3(0.021,0.026,0.061) * patina, wear) * 0.918;
	}
	vec2 intake_p = (bounds - abs(p) - vec2(0.385)) * 1.688;
	if (intake_p.x + intake_p.y < 5.89) {
		metal = intake(intake_p, metal, wear);
	}
	vec2 vent = vec2(abs(mod(p.x + 3.88, 7.76) - 3.88), abs(p.y - (bounds.y - 1.637)));
	if (vent.x < 1.12 && vent.y < 0.359) {
		metal *= 0.74;
		metal *= 1.0 - 0.53 * box(vent, vec2(0.912, 0.24)) * step(0.38, fract(vent.x * 6.75));
	}
	metal *= mix(0.34, 1.0, joint) + bevel * joint * (grid.y > 0.9 ? 0.20 : 0.015);
	// Recessed rivets at alternate corners. Tiny enough to stay beneath telegraphs.
	float screw = length(edge - vec2(0.046));
	if (plate > 0.48 && grid.x > 0.5) {
		metal *= 0.66 + 0.34 * smoothstep(0.009, 0.022 + aa, screw);
	}
	float d = max(0.0, p.y + bounds.y + 0.02);
	float x = p.x + (haze - 0.5) * 0.24 + (ripple - 0.5) * 0.37;
	float w = 0.189 + 0.106 * d;
	float hot = reflected_sign(x, -4.65, 1.19 * w) + reflected_sign(x, 0.0, 0.64 * w)
		+ reflected_sign(x, 3.83, 1.21 * w) + reflected_sign(x, 8.44, 1.22 * w)
		+ reflected_sign(x, -9.28, w) + reflected_sign(x, -13.08, w)
		+ reflected_sign(x, -17.16, w) + reflected_sign(x, 12.99, w)
		+ reflected_sign(x, 17.06, w);
	float cool = reflected_sign(x, 6.312, 0.48 * w) + reflected_sign(x, -1.895, 0.42 * w);
	hot += reflected_sign(abs(x),23.83,w) + reflected_sign(abs(x),27.67,w);
	hot += 0.66*reflected_sign(abs(x),22.1,w) + 0.66*reflected_sign(abs(x),29.4,w);
	float rough = clamp(haze * 0.625 + ripple * 0.619 + gravel * 1.04 - 0.788, 0.04, 1.0);
	vec3 sheen = hot * vec3(1.73, 0.431, 0.037) + cool * vec3(0.017, 0.42, 0.66);
	sheen *= (0.092 + rough * 1.16) * exp(-d * 0.385) * joint;
	sheen += vec3(0.008, 0.157, 0.296) * rough * exp(-abs(x + 12.85) * 0.45 - d * 0.305);
	float sconce_step = bounds.y * 4.0 / ceil(bounds.y);
	float lamp = abs(mod(d + sconce_step*0.25, sconce_step) - sconce_step*0.5);
	float sconce = exp(-abs(abs(x) - (bounds.x - 0.28)) * 1.7) * exp(-lamp * 1.5);
	sheen += sconce * rough * joint * vec3(0.67, 0.193, 0.017);
	float ferry = exp(-abs(abs(x) - 9.0) * 0.48) * exp(-max(0.0, bounds.y - 0.4 - p.y) * 0.71);
	sheen += rough * joint * ferry * vec3(0.012, 0.242, 0.39);
	float border = max(abs(p.x) - bounds.x, abs(p.y) - bounds.y);
	metal *= 1.0 - smoothstep(-0.52, 0.0, border) * 0.39;
	sheen += waylight(p,rough) * joint * smoothstep(3.74,4.09,length(p));
	vec2 glaze = p * vec2(0.175, 0.455) + vec2(-0.39, 0.4);
	float wash = noise(glaze) * noise(glaze * 0.47 + 1.22);
	metal *= 0.899 + wash * 0.339;
	float edge_depth = max(0.0, bounds.y-p.y);
	float berth_lamp = exp(-abs(mod(x-1.57,6.652)-3.326)*2.48 - edge_depth*0.644);
	sheen += vec3(0.45,0.165,0.012)*berth_lamp*joint*rough;
	sheen += vec3(0.001, 0.007, 0.015) * joint * wash * (0.25 + rough) * (1.0 + 0.76 * flank);
	// Low, broken pools of reflected lantern light, below every attack marker.
	float pool = exp(-d * 0.20)*smoothstep(0.18,0.63,wash+0.163);
	sheen += vec3(0.299,0.062,0.009)*pool*joint*(0.25+rough);
	metal *= mix(vec3(1.0),vec3(0.65,0.43,0.81),eclipse.x);
	sheen = mix(sheen,sheen*vec3(0.66,0.42,0.34),eclipse.x);
	sheen += joint*rough*(0.53+wash)*vec3(0.256,0.092,0.014)*eclipse.y;
	float tidal = exp(-abs(length(p*vec2(0.74,1.0))-11.0-0.39*sin(clock*0.68))*0.63);
	sheen += tidal*vec3(0.065,0.022,0.006)*eclipse.x*joint*rough;
	ALBEDO = metal;
	METALLIC = 0.09;
	SPECULAR = 0.118;
	ROUGHNESS = 0.36 + 0.27 * (1.0 - rough);
	EMISSION = sheen;
}
