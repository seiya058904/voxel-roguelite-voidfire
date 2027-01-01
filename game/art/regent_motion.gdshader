shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "foe_joints.gdshaderinc"

// Local choreography 1..4, zero between casts. A windup holds the same
// gesture until its recovery has finished, even across frame drops.
instance uniform int gesture = 0;

void foundry(inout vec3 p, inout vec3 n, inout float glow, int j, float t,
		float prep, float kick, float rebound, float hit) {
	float shift = smoothstep(0.0,1.0,status.x);
	float bell = smoothstep(1.0,2.0,status.x);
	float collapse = status.w;
	float drive_in = prep*(1.0-smoothstep(0.807,1.0,prep));
	float snap = max(kick,smoothstep(0.846,1.0,prep))-0.38*rebound;
	float beat = sin(t*3.617);
	float intake = gesture==2 || gesture==4 ? prep : 0.34*prep;
	float heave = 0.095*beat + intake*0.312 - snap*0.24;
	float twist = 0.058*sin(t*1.631) + (gesture==2 ? -0.09 : 0.06)*drive_in;
	float side = p.x<0.0 ? -1.0 : 1.0;
	if (j<=601) {
		hinge(p.xz,n.xz,vec2(0.0),(j==600 ? 0.22 : -0.37)*t + prep*0.41);
		p.xz *= 1.0 + 0.069*snap + collapse*0.53;
	} else if (j<=606) {
		float q = float(j-602)*0.2;
		hinge(p.xy,n.xy,vec2(0.0,0.63),twist*q);
		p.y += heave*q;
		p.z -= 0.195*intake*q;
		p.xz *= 1.0 + sin(t*3.617-q*3.1)*0.023 + prep*0.061;
		glow += 0.181*beat + shift*0.96 + 1.26*max(0.0,cos(6.8*q-7.81*t));
	} else if (j<630) {
		float jaw = 0.133*shift+0.117*bell+0.024*(1.0+beat)+intake*0.398+0.276*kick;
		if (j==611) hinge(p.yz,n.yz,vec2(2.985,1.267),jaw);
		if (j>=612 && j<=617) {
			int link = (j-612)%3;
			if (link>1) {
				hinge(p.xy,n.xy,vec2(2.177*side,2.912),side*(0.24*sin(4.18*t-1.19)-0.18*prep+0.4*rebound));
			}
			if (link>0) {
				hinge(p.xy,n.xy,vec2(1.544*side,3.612),side*(0.133*sin(4.18*t-0.51)+0.512*drive_in-0.21*snap));
			}
			hinge(p.xz,n.xz,vec2(1.159*side,1.783),side*(0.118*sin(4.18*t)+0.228*drive_in-0.242*snap));
		} else if (j>=620) {
			float strand = float(j-620);
			hinge(p.yz,n.yz,vec2(4.384-0.333*strand,-0.313),0.17*sin(t*4.94-strand*0.701)+0.23*intake-0.36*snap);
			p.z -= 0.318*bell;
		}
		hinge(p.yz,n.yz,vec2(3.482,0.115),-0.137-0.168*intake+0.035*beat+0.251*snap+hit*0.137);
		hinge(p.xy,n.xy,vec2(0.0,0.63),twist-0.508*collapse);
		p.y += heave - 0.19*bell - 0.732*fold;
		p.z -= 0.195*intake-0.391*snap;
	} else if (j<650) {
		// Both ends of the chain are constrained. Calculate the travel of
		// the eye at the bottom of each hammer after its rotation.
		float s = (j==630 || (j>=632 && j<640)) ? 1.0 : -1.0;
		float phase = 2.776*t+1.13*s;
		float smith = gesture==1 ? 1.0 : 0.0;
		float raise = drive_in*(1.0+smith*0.96);
		float strike = smith*max(0.0,snap);
		float loose = smoothstep(0.112-0.067*s,0.864,collapse);
		float tilt = s*(0.167*sin(phase)+0.325*raise-0.311*snap+loose*4.1);
		vec3 delta = vec3(s*(0.219*sin(phase)+0.402*shift-0.415*raise-0.389*fold),
			0.25*cos(phase)+1.01*shift-1.69*bell+raise-1.597*strike,
			0.241*sin(phase)+1.181*strike-0.671*raise);
		delta += scatter(vec3(s*3.61,-2.41,-1.447),loose,1.781);
		vec3 crown = vec3(3.622*s,2.841,0.146);
		if (j<632) {
			hinge(p.xy,n.xy,crown.xy,tilt);
			p += delta;
			glow += (gesture==3 ? 1.57 : 0.145)*prep+0.29*shift;
		} else {
			float q = float((j-632)%8)/7.0;
			vec3 lower = vec3(1.856*s,0.797,-0.263);
			vec3 upper = crown-vec3(0.0,1.08,0.0);
			vec3 anchor = mix(lower,upper,q);
			upper.xy = turn(tilt)*(upper.xy-crown.xy)+crown.xy;
			upper += delta;
			vec3 slope = upper-lower;
			float sag = max(0.0,3.636-length(slope))*0.283;
			vec3 bend = vec3(0.457*s,-sag,-0.446+0.362*sin(phase-q));
			slope += bend*3.14159*cos(q*3.14159);
			vec3 along = normalize(slope+vec3(0.0,0.0001,0.0));
			vec3 crossbar = normalize(cross(along, vec3(0.0,0.0,1.0)));
			mat3 link = mat3(crossbar,along,cross(crossbar,along));
			float stretch = clamp(length(slope)/1.33,1.04,4.5);
			p -= anchor;
			p.y *= stretch;
			n.y /= stretch;
			n = normalize(link*n);
			p = link*p+mix(lower,upper,q)+bend*sin(q*3.14159);
		}
	} else {
		float strike = gesture==4 ? drive_in-1.26*snap : 0.0;
		if (j==651) hinge(p.xy,n.xy,vec2(0.0,-0.246),0.384*beat-strike);
		hinge(p.xz,n.xz,vec2(0.0),t*0.441);
		hinge(p.xy,n.xy,vec2(0.0,1.58),0.078*sin(t*3.29)-0.19*strike);
		float open = max(0.001,bell*(1.0-0.36*fold));
		p = p*open+vec3(0.0,3.626+2.806*bell+0.164*beat+0.557*strike,-1.223);
		p.y += 3.516*collapse;
		glow = bell*(1.284+0.419*beat+0.746*snap);
	}
}

void peacock(inout vec3 p, inout vec3 n, inout float glow, int j, float t,
		float prep, float kick, float rebound, float hit) {
	float fan = smoothstep(0.005,0.963,status.x);
	float wreath = smoothstep(1.012,1.974,status.x);
	float entry = 1.0 - smoothstep(0.224,1.06,t);
	float beat = sin(t*3.47);
	float puff = smoothstep(0.0,0.51,prep);
	float shed = status.w;
	float side = p.x<0.0 ? -1.0 : 1.0;
	float cast = max(kick, smoothstep(0.881,1.0,prep))-0.44*rebound;
	float inhale = puff*(1.0-smoothstep(0.81,1.0,prep));
	float dip = 0.093*beat + 0.232*inhale - 0.28*cast + 0.42*wreath;
	float nod = -0.077*inhale + 0.118*cast + 0.034*sin(2.694*t);
	if (j<=663) {
		if (j<=661) {
			hinge(p.xz,n.xz,vec2(0.0),t*(j==660 ? 0.29 : -0.149)+0.34*prep);
			p.xz *= 1.0+0.15*cast;
		} else {
			hinge(p.xz,n.xz,vec2(0.0),0.12*t-0.25*prep);
			float uncurl = ((j==662 ? 1.0 : -1.0)*0.041*beat + 0.173*fan + 0.241*wreath + 0.119*inhale);
			p.xz *= (1.0+uncurl)*(1.0-0.55*entry);
			p.y -= uncurl*1.3+cast*0.181;
			p.xz *= 1.0+shed;
		}
	} else if (j<680) {
		if (j>=668) {
			float order = min(float(j-668),6.0)/6.0;
			float roll = sin(3.147*t-0.91*order);
			float sing = gesture==3 ? 1.0 : 0.0;
			if (j>=676) {
				float sway = 0.212*sin(3.91*t+float(j-677))+0.358*cast;
				hinge(p.yz,n.yz,vec2(4.724,1.074),sway);
			} else if (j==675) {
				hinge(p.yz,n.yz,vec2(4.185,1.571),0.33*inhale+0.11*beat+0.22*cast);
			}
			if (j>=674) {
				hinge(p.xz,n.xz,vec2(-0.086,0.664),0.227*roll-0.478*inhale);
				hinge(p.yz,n.yz,vec2(4.213,0.613),-0.078+0.089*beat+cast*0.32);
			}
			hinge(p.xy,n.xy,vec2(0.0,2.71),0.097*roll+0.176*inhale);
			hinge(p.yz,n.yz,vec2(2.71,0.328),-0.19*inhale+(0.143+sing*0.234)*cast+0.041*roll);
		}
		if (j==666) {
			p.y += dip*smoothstep(1.0,1.823,p.y);
		} else {
			p.y += dip;
			hinge(p.yz,n.yz,vec2(1.956,0.0),nod);
			glow += 0.372*wreath+0.197*beat;
		}
	} else if (j<=686) {
		// Return each feather to the plane of the fan. Rotate about the
		// hip, roll its outside edge forwards, then tilt the entire train.
		float order = float(j-683);
		float edge = abs(order)/3.0;
		float unfurl = smoothstep(0.054*edge,0.81+0.168*edge,fan);
		float closed = 1.0-unfurl;
		float breeze = sin(t*3.34-0.787*abs(order));
		float sweep = order*(0.337*closed-0.017*breeze+0.057*inhale-0.062*cast);
		vec3 pivot = vec3(0.0,1.544,-0.746);
		p -= pivot;
		hinge(p.yz,n.yz,vec2(0.0),0.361);
		hinge(p.xy,n.xy,vec2(0.0),sweep);
		float peel = smoothstep(0.074+0.208*(1.0-edge),0.882,shed);
		hinge(p.xz,n.xz,vec2(0.0),order*(closed*0.192+0.851*peel));
		p.x += order*(0.327*closed+0.178*unfurl);
		p.z += closed*edge*0.836;
		p.z -= closed*0.136;
		float slope = -0.469+0.243*closed+0.103*breeze-0.127*inhale+0.23*cast-0.456*fold;
		hinge(p.yz,n.yz,vec2(0.0),slope);
		p *= (1.0-0.362*entry)*(1.0-0.284*fold);
		p += pivot + vec3(0.0,0.131*beat+0.348*wreath,0.0);
		p += scatter(vec3(1.818*order,2.86-4.66*edge,-2.784),peel,1.34);
		glow = 1.11+0.314*breeze+0.746*max(0.0,sin(5.773*t-1.178*abs(order)));
	} else if (j<704) {
		float s = j<697 ? 1.0 : -1.0;
		int k = (j-690)%7;
		vec2 wrist = vec2(s*1.493,2.961);
		vec2 elbow = vec2(s*0.621,2.59);
		float flap = 0.121*beat-0.325*(1.0-fan)+0.267*inhale-0.527*cast+0.196*wreath;
		if (k>0 && k<6) {
			float index = float(k-1);
			hinge(p.xy,n.xy,wrist,s*(0.147*sin(3.47*t-0.337*index)-0.066*index*inhale+0.149*cast));
			p.x += s*shed*(2.271+0.362*index);
		}
		if (k==6) hinge(p.xy,n.xy,wrist,s*(-flap+0.246*sin(4.43*t)-0.37*inhale));
		hinge(p.xy,n.xy,elbow,s*flap);
		hinge(p.xz,n.xz,vec2(elbow.x,0.354),s*(-0.39*entry+0.113*beat-0.19*inhale+0.22*cast));
		p.y += dip;
	} else {
		float open = max(0.001,wreath*(1.0-0.323*fold));
		float spin = 0.468*t+0.651*prep+1.843*shed;
		if (j>704) {
			float a = sin(4.813*t+float(j-705)*2.094);
			p.xy *= 1.0+0.041*a;
			p.z += 0.416*a;
			glow = 0.89+0.317*a;
		}
		hinge(p.xy,n.xy,vec2(0.0),spin);
		hinge(p.yz,n.yz,vec2(0.0),-0.837+0.131*beat+0.209*inhale);
		p = p*open*(1.0+0.174*cast+0.863*shed)+vec3(0.0,3.26+dip,-0.922);
	}
}

#define REGALIA
#include "signal_motion.gdshaderinc"
#include "hound_motion.gdshaderinc"

void vertex() {
	enamel_at = VERTEX;
	int joint = int(UV.x+0.5);
	float t = motion.x;
	float prep = smoothstep(0.0,1.0,motion.y);
	float hit = clamp(motion.z,0.0,1.0);
	flash = hit*hit*0.174;
	float age = motion.w;
	float kick = 1.0-smoothstep(0.0,0.237,age);
	float rebound = smoothstep(0.02,0.153,age)*(1.0-smoothstep(0.153,0.382,age));
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	float glow = 1.0;
	if (joint<660) foundry(p,n,glow,joint,t,prep,kick,rebound,hit);
	else if (joint<720) peacock(p,n,glow,joint,t,prep,kick,rebound,hit);
	else if (joint<780) orca(p,n,glow,joint,t,prep,kick,rebound,hit);
	else if (joint<840) conductor(p,n,glow,joint,t,prep,kick,rebound,hit);
	else hound(p,n,glow,joint,t,prep,kick,rebound,hit);
	float height = 1.0 - hit*0.026 - rebound*0.023;
	vec2 lean = vec2(corner,-0.022*hit);
	p.y *= height;
	p.xz += lean*max(0.0,p.y);
	n.y = n.y/height-dot(n.xz,lean);
	VERTEX = p;
	NORMAL = normalize(n);
	occlusion = mix(0.67,1.046,smoothstep(0.0,2.516,p.y));
	charge_light = glow*(1.0+0.86*prep+0.741*kick);
}
#include "foe_enamel.gdshaderinc"
