shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
instance uniform float charge : hint_range(0.0,1.0);
instance uniform float repeats = 3.0;
instance uniform float extent = 0.0;
instance uniform int form = 0;
instance uniform float aperture = 0.0;

#include "contours.gdshaderinc"

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(vec2(p.x,max(0.0,abs(p.y)*(extent+1.0)-extent)));
	if (form == 6) d = gong_distance(p,extent,aperture);
	if (form == 7) d = petal_distance(p,extent,aperture);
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
	// Disk / support pulse, shot direction, beam corridor, charge lane.
	if (form == 1 || form == 3 || form == 5) {
		float arc = abs(fract(atan(p.y,p.x)*1.90986)-0.5);
		float tick = step(0.43,arc)*smoothstep(0.74,0.78,d);
		float clock = 1.0-smoothstep(0.008,0.019+aa,abs(d-charge));
		ring = max(outstroke,max(clock,tick));
		float angle = atan(p.y,p.x) * 0.159155;
		lead = step(fract(angle+0.25),charge) * outstroke;
		stripe = step(0.70,fract((p.x+p.y)*5.0));
		alpha = 0.14 + 0.14*charge + 0.07*stripe;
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
	vec3 tint = form == 3 ? vec3(0.51,0.14,0.97) : vec3(1.0,0.006,0.044);
	keyline *= 1.0-max(ring,lead);
	ALBEDO = mix(tint,vec3(1.0,0.61,0.19),max(ring*heat*0.73,lead*0.64));
	ALBEDO = mix(ALBEDO,vec3(0.095,0.003,0.022),keyline);
	EMISSION = (tint*(0.43+0.23*heat+ring*1.06+stripe*0.26)+vec3(0.93,0.39,0.09)*lead)*(1.0-keyline);
	ALPHA = min(1.0,max(max(alpha,ring*0.94),keyline*0.92));
}
