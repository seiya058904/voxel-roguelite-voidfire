shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
instance uniform float charge : hint_range(0.0,1.0);
instance uniform float repeats = 3.0;
instance uniform float extent = 0.0;
instance uniform int form = 0;
instance uniform float aperture = 0.0;
instance uniform float passed = 0.0;
instance uniform float delay_beat = 0.0;

instance uniform vec4 orbit = vec4(0.0);
uniform vec2 apron = vec2(34.0,23.0);
varying vec2 comet;
varying vec2 deck;

#include "contours.gdshaderinc"

// 128 centreline steps plus one row for each round end of the course.
void vertex() {
	comet = vec2(0.0);
	if (form == 9) {
		float row = round(UV.y*130.0)-1.0;
		float u = max(passed,clamp(row/128.0,0.0,1.0));
		float radius = mix(orbit.x,orbit.y,u);
		vec2 axis = vec2(sin(u*orbit.z),cos(u*orbit.z));
		vec2 tangent = normalize(axis*(orbit.y-orbit.x)+vec2(axis.y,-axis.x)*orbit.z*radius);
		float cap = row-clamp(row,0.0,128.0);
		VERTEX.xz = radius*axis+orbit.w*(tangent*cap+vec2(tangent.y,-tangent.x)*(UV.x*2.0-1.0));
		comet = vec2(u,cap);
	}
	deck = (MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
}

void fragment() {
	if (abs(deck.x)>apron.x || abs(deck.y)>apron.y) discard;
	vec2 p = UV * 2.0 - 1.0;
	float d = length(vec2(p.x,max(0.0,abs(p.y)*(extent+1.0)-extent)));
	if (form == 6) d = gong_distance(p,extent,aperture);
	if (form == 7) d = petal_distance(p,extent,aperture);
	float route = 0.0;
	if (form == 8) {
		float reach = abs(extent);
		float bow = 1.0-aperture;
		float root = (reach*reach-bow*bow)/(2.0*bow);
		float angle = atan(reach,root);
		vec2 axis = vec2(sign(extent)*p.x+root,p.y*(reach+aperture));
		float theta = clamp(atan(axis.y,axis.x),(passed*2.0-1.0)*angle,angle);
		d = length(axis-vec2(cos(theta),sin(theta))*(root+bow))/aperture;
		route = theta/(2.0*angle)+0.5;
	}
	if (form == 9) {
		d = length(vec2(p.x,comet.y));
		route = comet.x;
	}
	if (d > 1.0) discard;
	float aa = max(0.003, fwidth(d));
	// A dark keyline separates the closed damage edge from glints and fire.
	float edge = max(0.067, min(0.19,aa*2.25));
	float outstroke = smoothstep(1.0-edge-aa,1.0-edge+aa,d);
	float keyline = smoothstep(1.0-edge*1.78-aa,1.0-edge*1.78+aa,d)*(1.0-outstroke);
	float ring = 0.0;
	float stripe = 0.0;
	float alpha = 0.0;
	float heat = smoothstep(0.64,1.0,charge);
	float lead = 0.0;
	float notch = 0.0;
	// Disk / support pulse, shot direction, beam corridor, charge lane.
	if (form == 1 || form == 3 || form == 5) {
		float angle = atan(p.y,p.x+0.00001) * 0.159155;
		float arc = abs(fract(angle*12.0)-0.5);
		float tick = step(0.43,arc)*smoothstep(0.74,0.78,d);
		float clock = 1.0-smoothstep(0.008,0.019+aa,abs(d-charge));
		ring = max(outstroke,max(clock,tick));
		lead = step(fract(angle+0.25),charge) * outstroke;
		stripe = step(0.70,fract((p.x+p.y)*5.0));
		alpha = 0.14 + 0.14*charge + 0.07*stripe;
		// Four notches draw inward on the final beat. Keep the full closed
		// perimeter intact and keep the safe centre of an annulus untouched.
		if (form!=3) {
			float lane = form==5 ? (d-aperture)/max(0.001,1.0-aperture) : d;
			float travel = 0.78-heat*0.29;
			float tooth = abs(fract((angle+0.125)*4.0)-0.5);
			float head = abs(lane-travel-1.31*tooth);
			notch = (1.0-smoothstep(0.023,0.053+aa,head))*(1.0-smoothstep(0.066,0.094,tooth));
			notch *= smoothstep(0.31,0.66,charge);
		}
		if (form == 5) {
			// The transparent hole is a genuine safe region. Both borders
			// have the same dark keyline, including at full charge.
			if (d < aperture) discard;
			float inside = 1.0-smoothstep(aperture+0.036-aa,aperture+0.036+aa,d);
			float inkey = 1.0-smoothstep(aperture+0.078-aa,aperture+0.078+aa,d);
			float sweep = mix(aperture,1.0,charge);
			ring = max(max(inside,outstroke),1.0-smoothstep(0.01,0.031+aa,abs(d-sweep)));
			keyline = max(keyline,inkey*(1.0-inside));
			lead = max(lead,inside*heat);
		}
		if (form == 3) {
			ring *= step(0.14,arc)*0.52;
			alpha = 0.035;
			lead = 0.0;
			keyline = 0.0;
		}
	} else if (form == 2) {
		// A moving shot is a heading preview. An open, fading end separates
		// it from a closed instant-damage beam with a finite reach.
		float fade = 1.0-smoothstep(0.82,1.0,UV.y);
		float pulse = 1.0-smoothstep(0.028,0.141,abs(fract(UV.y*repeats*0.58+abs(p.x)*0.14-charge*1.8)-0.5));
		lead = pulse*fade*(1.0-smoothstep(0.39,0.82,d));
		ring = fade*(1.0-smoothstep(0.11,0.29+aa,d)) * (0.39+0.57*heat);
		alpha = max(lead*0.87,fade*(1.0-d) * (0.35+0.28*charge+0.58*pulse));
		keyline = fade*smoothstep(0.48,0.81,d)*(1.0-lead)*0.51;
		// Taper the heading into a bright barb matching the live projectile.
		notch = fade*pulse*(0.61+0.39*heat)*(1.0-smoothstep(0.39,0.87,d));
	} else if (form == 8) {
		float ties = step(0.778,fract(route*repeats*1.18));
		float arrow = abs(fract(route*repeats*0.467+0.253*d-charge*1.914)-0.5);
		stripe = 1.0-smoothstep(0.073,0.121,arrow);
		ring = max(outstroke,1.0-smoothstep(0.036,0.089+aa,abs(d-0.622)));
		lead = stripe*(1.0-smoothstep(0.42,0.58,d));
		alpha = 0.219 + 0.183*ties + 0.427*lead + 0.138*heat;
	} else if (form == 9) {
		float teeth = route*repeats*0.59-charge*1.68;
		float arrow = abs(fract(teeth+d*0.31)-0.5);
		stripe = (1.0-smoothstep(0.072,0.119,arrow))*(1.0-smoothstep(0.49,0.67,d));
		float spark = 1.0-smoothstep(0.0,0.046,abs(route-passed));
		ring = max(outstroke,spark*0.36);
		lead = max(stripe*0.96,spark*0.85);
		alpha = 0.178+0.132*heat+0.59*stripe+0.212*spark;
	} else if (form >= 6) {
		float along = form == 6 ? atan(abs(p.y),abs(p.x))*0.63662 : UV.y;
		float tick = step(0.83,fract(along*(form == 6 ? 12.0 : 7.0)));
		float fuse = 1.0-smoothstep(0.027,0.091+aa,abs(d-0.67*(1.0-charge)));
		ring = max(outstroke,fuse);
		lead = max(fuse*heat,outstroke*step(along,charge));
		alpha = 0.23 + 0.18*tick + 0.23*heat;
	} else if (form == 4) {
		float shutter = abs(abs(p.x)-(1.0-charge)*0.86);
		stripe = step(0.68,fract(p.x*0.48 + UV.y*repeats));
		ring = max(outstroke,1.0-smoothstep(0.027,0.05+aa,shutter));
		lead = outstroke*step(abs(p.y),charge);
		alpha = 0.20 + 0.13*stripe + heat*0.23;
	} else {
		float t = fract(UV.y*repeats + abs(p.x)*0.46 - charge*1.7);
		stripe = (1.0-smoothstep(0.086,0.134,abs(t-0.48)))*step(abs(p.x),0.70);
		ring = outstroke;
		lead = max(outstroke*step(UV.y,charge),stripe);
		alpha = 0.19+0.23*charge+0.32*stripe;
	}
	// A second beat has a dashed spine until it is about to land. As the
	// attack unfolds the gaps close and the edge turns gold on impact.
	if (form==4) {
		float close = smoothstep(0.78,0.976,charge);
		float second = min(1.0,delay_beat*4.31);
		float slash = abs(fract(UV.y*repeats+abs(p.x)*0.23)-0.5);
		float dash = 1.0-smoothstep(0.143,0.191,slash);
		float core = 1.0-smoothstep(0.067,0.149+aa,d);
		float stroke = mix(1.0,dash,second*(1.0-close));
		lead = max(lead,core*stroke*(0.412+0.557*close));
		alpha = max(alpha,core*stroke*0.947);
		alpha *= 1.0-0.216*second*(1.0-close);
	}
	vec3 tint = form == 3 ? vec3(0.51,0.14,0.97) : vec3(1.0,0.006,0.044);
	keyline *= 1.0-max(ring,lead);
	ALBEDO = mix(tint,vec3(1.0,0.61,0.19),max(ring*heat*0.73,lead*0.64));
	ALBEDO = mix(ALBEDO,vec3(1.0,0.88,0.53),notch);
	ALBEDO = mix(ALBEDO,vec3(0.095,0.003,0.022),keyline);
	EMISSION = (tint*(0.43+0.23*heat+ring*1.06+stripe*0.26)+vec3(0.93,0.39,0.09)*lead)*(1.0-keyline);
	ALPHA = min(1.0,max(max(alpha,ring*0.94),max(keyline*0.92,notch)));
}
