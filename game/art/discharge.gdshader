shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

// One transparent batch. X selects the profile, Y is the simulation phase.
// An explicit phase keeps motion frozen whenever the game pauses.
uniform vec2 apron = vec2(34.0,23.0);
uniform vec3 hero_focus;
varying flat vec4 profile;
varying vec2 deck;
varying vec2 from_hero;

void vertex() {
	profile = INSTANCE_CUSTOM;
	deck = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	from_hero = (MODELVIEW_MATRIX * vec4(VERTEX,1.0) - VIEW_MATRIX * vec4(hero_focus,1.0)).xy;
}

float grain(vec2 p) {
	vec3 q = fract(floor(p).xyx * vec3(0.1031, 0.103, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

#include "energy.gdshaderinc"
#include "device.gdshaderinc"
#include "link.gdshaderinc"
#include "coast.gdshaderinc"
#include "parade.gdshaderinc"
#include "ceremony.gdshaderinc"
#include "timetable.gdshaderinc"
#include "eclipse.gdshaderinc"

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d2 = dot(p, p);
	vec3 light = COLOR.rgb;
	float t = profile.y;
	if (profile.x>25.5) {
		if (abs(deck.x)>apron.x || abs(deck.y)>apron.y) discard;
		if (profile.x>40.5) {
			light = dogstar(p,profile.x,t,profile.w,light);
		} else if (profile.x>36.5) {
			light = timetable(p,profile.x,t,profile.w,light);
		} else if (profile.x>32.5) {
			light = ceremony(p,profile.x,t,profile.w,light);
		} else if (profile.x>27.5) {
			light = parade_glow(p,profile.x,t,profile.w,light);
		} else if (profile.x<26.5) {
			light = toll(p,t,profile.w,light);
		} else {
			light = ticket(p,t,light);
		}
	} else if (profile.x>22.5) {
		if (profile.x<24.5 && (abs(deck.x)>apron.x || abs(deck.y)>apron.y)) {
			discard;
		}
		light = attachment(UV,profile.x,t,light,deck);
	} else if (profile.x>17.5) {
		light = instrument(UV,profile.x,t,light);
	} else if (profile.x>12.5) {
		light = energy_field(UV,profile.x,t,light);
	} else if (profile.x < 0.5) {
		// Subtle halo behind opaque sparks, jets and pickups.
		light *= exp(-5.2 * d2);
	} else if (profile.x < 1.5) {
		// Tight hot core, faceted star and broad outer glow.
		vec2 q = abs(p);
		float crossed = min(q.x, q.y) * 17.0 + max(q.x, q.y);
		float star = max(0.0, 1.0 - crossed);
		light *= exp(-4.8 * d2) * 0.92 + 3.6 * star;
		light += vec3(3.4, 3.2, 2.3) * exp(-82.0 * d2);
	} else if (profile.x < 2.5) {
		// Jade rail. The entire shaft responds immediately. A bright packet
		// travels towards the tip while the ionised wake narrows and dies.
		float packet = UV.x - 1.79 * t;
		float wave = exp(-105.0 * packet * packet);
		float width = 0.021 + 0.032 * (1.0 - t) + 0.029 * wave;
		float aa = 0.48 * fwidth(p.y);
		float core = 1.0 - smoothstep(width - aa, width + aa, abs(p.y));
		float taper = 1.0 - smoothstep(0.89, 1.0, UV.x);
		float ion = exp(-67.0 * p.y * p.y) * (2.4 + 1.6 * wave);
		light *= ion + 0.39 * exp(-5.6 * p.y * p.y);
		light += vec3(2.1, 2.8, 2.6) * core;
		light *= taper;
	} else if (profile.x > 5.5) {
		float r = max(0.001,sqrt(d2));
		if (profile.x < 6.5) {
			// The muzzle is a short six-lobed plume, not a circular whiteout.
			// Local X points along the real shot in the camera plane.
			vec2 axis = p/r;
			float cubed = abs(axis.y*(3.0*axis.x*axis.x-axis.y*axis.y));
			float spikes = abs(axis.x*(axis.x*axis.x-3.0*axis.y*axis.y));
			float length_scale = 0.55+0.45*axis.x;
			float ray = 0.16+length_scale*(0.81*exp(-3.9*cubed)+0.29*exp(-4.1*spikes));
			float edge = r-ray;
			float aa = max(0.0012,0.53*fwidth(edge));
			float flame = 1.0-smoothstep(-aa,aa,edge);
			float heart = 1.0-smoothstep(0.42*ray-aa,0.54*ray+aa,r);
			light *= 2.73*flame+0.85*exp(-6.8*d2);
			light += vec3(2.6,2.34,1.61)*heart;
		} else if (profile.x < 7.5) {
			// Travelling capacitor train over a continuous ionised wake.
			float u = abs(fract(11.0*UV.x-2.2*t)-0.5);
			float y = abs(p.y);
			float taper = 1.0-smoothstep(0.91,1.0,UV.x);
			float aa = max(fwidth(p.y)*0.59,0.004);
			float wave = UV.x-1.79*t;
			float packet = exp(-105.0*wave*wave);
			float edge = max(y,1.24*u+y*0.24-0.267);
			float charge = 1.0-smoothstep(0.115-aa,0.115+aa,edge);
			float filament = 1.0-smoothstep(0.037-aa,0.037+aa,y);
			light = light*(0.31*exp(-5.6*y*y)+0.56*exp(-28.0*y*y)+charge*(2.28+packet));
			light += vec3(1.43,1.81,1.76)*filament*(charge+0.19);
			light *= taper;
		} else if (profile.x < 8.5) {
			// Diamond-cut ice: four facets, two internal seams and a hot edge.
			vec2 q = vec2(p.x+0.19, p.y);
			float x = q.x / (q.x<0.0 ? 0.81 : 1.19);
			float outer = abs(x)+abs(q.y);
			float aa = max(fwidth(outer)*0.62,0.01);
			float fill = 1.0-smoothstep(1.0-aa,1.0+aa,outer);
			float lip = smoothstep(0.86-aa,0.86+aa,outer);
			float ridge = 1.0-smoothstep(0.018,0.069+aa,min(abs(x),abs(q.y+0.12*x)));
			float facet = (x<0.0 ? 0.82 : 0.47)+(q.y<0.0 ? 0.78 : 0.17);
			light *= facet*fill+0.31*exp(-2.8*d2);
			light += vec3(1.51,2.35,3.65)*(max(lip,ridge)+0.17*facet)*fill;
		} else if (profile.x < 9.5) {
			// Paired tapering crescents rotate around the saw's actual centre.
			float angle = atan(p.y,p.x)+t*6.283185;
			float sweep = fract(angle*0.31830988);
			float tip = 0.87-0.27*sweep*sweep;
			float width = 0.093*smoothstep(0.02,0.74,sweep)*(1.0-smoothstep(0.78,1.0,sweep));
			float aa = max(0.005,0.60*fwidth(r));
			float band = 1.0-smoothstep(width-aa,width+aa,abs(r-tip));
			float curl = 1.0-smoothstep(0.015,0.046+aa,abs(r-tip-0.071));
			light *= band*2.92 + curl*1.32*sweep+0.51*exp(-41.0*(r-tip)*(r-tip));
			light += vec3(0.62,1.38,0.91)*band*sweep;
			light *= smoothstep(0.0,0.21,sweep)*(1.0-smoothstep(0.88,1.0,sweep));
		} else if (profile.x < 10.5) {
			// Hot tip, amber jacket and a long tapered propellant trail.
			float y = abs(p.y);
			float u = UV.x;
			float aa = max(fwidth(p.y)*0.52,0.003);
			float body = 1.0-smoothstep(0.26-aa,0.26+aa,y+max(0.0,abs(u-0.754)-0.096)*3.5);
			float tail = smoothstep(0.0,0.51,u)*(1.0-smoothstep(0.63,0.71,u));
			float wake = 1.0-smoothstep(u*0.28-aa,u*0.28+aa,y);
			float flare = exp(-6.4*(p.x-0.49)*(p.x-0.49)-5.6*y*y);
			light *= 1.46*flare+body*1.92+tail*wake*1.47;
			light += vec3(2.37,1.47,0.31)*body*(1.0-smoothstep(0.024,0.113+aa,y));
		} else if (profile.x < 11.5) {
			// Hammer pressure fan. The bright front edge crosses a scored wake.
			float u = UV.x;
			float w = 0.24 + u * 0.74;
			float y = abs(p.y) / w;
			float aa = max(0.012,fwidth(y)*0.52);
			float fill = 1.0-smoothstep(0.955-aa,0.955+aa,y);
			float striation = grain(vec2(u*4.22-t*3.0,p.y/w*17.6));
			float hit = abs(u*1.08-0.981-y*0.064);
			float crest = exp(-230.0*hit*hit);
			float slit = 1.0-smoothstep(0.0,aa+0.025,hit);
			float slash = 1.0-smoothstep(0.009,0.094+aa,abs(y-0.872));
			light = vec3(1.0,0.254,0.018) * (crest*1.7+slash*1.33+u*(0.416+0.69*striation));
			light = (light+vec3(1.86,1.37,0.521)*slit)*fill*smoothstep(0.0,0.19,u);
		} else {
			// One honed edge with a thin green afterimage instead of overlaid ice.
			float u = UV.x;
			float width = 0.82*(1.0-p.x*p.x);
			float curve = p.y+0.34*(1.0-p.x*p.x);
			float aa = max(0.01,0.63*fwidth(curve));
			float depth = curve/max(width,0.01);
			float face = smoothstep(-0.18-aa,-0.14+aa,depth)*(1.0-smoothstep(0.76,1.0,depth));
			float blade = 1.0-smoothstep(0.037,0.097+aa,abs(curve));
			float flare = 1.0-smoothstep(0.0,0.084+aa,abs(curve-0.69*width));
			light = vec3(0.022,1.0,0.22)*(face*(1.0-0.47*depth)+0.41*flare+0.45*exp(-6.7*curve*curve));
			light = (light+vec3(1.11,2.17,1.06)*blade)*smoothstep(0.0,0.116,u)*(1.0-smoothstep(0.88,1.0,u));
		}
	} else {
		// Floor-only profiles stop at the apron, behind danger telegraphs.
		if (abs(deck.x) > apron.x || abs(deck.y) > apron.y) {
			discard;
		}
		float texture_light = 0.56 + grain(deck * vec2(11, 24)) * 0.79;
		if (profile.x < 3.5) {
			light *= texture_light * exp(-5.2 * d2);
		} else if (profile.x > 4.5) {
			float r = max(sqrt(d2),0.001);
			float arm = atan(p.y,p.x) * 3.0 + 12.0 * r + t * 7.0;
			float twist = pow(max(cos(arm),0.0),5.0);
			float crest = exp(-50.0 * (r-0.40)*(r-0.40));
			float grainy = 0.78 + 0.22*sin(arm*8.0-r*32.0);
			light *= smoothstep(0.09,0.35,r)*(1.0-smoothstep(0.53,1.0,r))*
				(0.16+twist*1.68*grainy+crest*0.57);
		} else {
			// MSAA helper lanes can cross primitives at the quad diagonal.
			// A bad derivative must never turn the entire seam into an edge.
			float r = 1.17*sqrt(d2);
			float wave = 1.0 - (1.0 - t) * (1.0 - t);
			float delta = r - wave;
			float aa = clamp(0.55*fwidth(r),0.001,0.036);
			float bearing = atan(p.y,p.x+0.00001);
			float stroke = fract(bearing*1.4323945+0.29*t);
			float joint = smoothstep(0.013,0.063,stroke)*(1.0-smoothstep(0.86,1.0,stroke));
			float width = 0.006+0.029*(1.0-t)*joint;
			float rim = 1.0 - smoothstep(width-aa,width+aa,abs(delta));
			float rim2 = 1.0-smoothstep(0.006-aa,0.006+aa,abs(delta-0.078*wave));
			float glow = exp(-83.0 * delta * delta);
			float wash = exp(-3.1 * r * r - 4.0 * t);
			light *= rim*(1.34+1.56*joint)+rim2*(1.0-joint)*1.69+texture_light*(glow*0.55+wash*0.72);
			// A trailing compression ridge breaks into nine staggered arcs.
			float backwash = abs(delta+wave*(0.146+0.058*joint));
			float ridge = 1.0-smoothstep(0.006-aa,0.017+aa,backwash);
			light += COLOR.rgb*ridge*joint*(1.0-t)*smoothstep(0.05,0.26,t)*1.46;
			light *= 1.0-smoothstep(1.09,1.16,r);
		}
	}
	ALBEDO = light;
	// A crossing beam still connects end-to-end. Modulate only the light
	// projected on the panda; hostile shots and all floor cues bypass this.
	float gain = 1.0;
	if ((profile.x < 2.5 || profile.x>5.5) && profile.z < 0.5) {
		vec2 delta = from_hero*vec2(1.0,0.74);
		gain = mix(0.19,1.0,smoothstep(0.33,1.77,dot(delta,delta)));
	}
	ALPHA = COLOR.a*gain;
}
