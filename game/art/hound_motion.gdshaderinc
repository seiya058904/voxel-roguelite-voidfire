instance uniform float muzzle = 0.0;
instance uniform vec2 trot_axis = vec2(0.0,1.0);

// Front and rear pairs move on opposite diagonals. Each forearm is
// transformed between the actual elbow and paw rather than sliding its tip.
void lope(inout vec3 p, inout vec3 n, int j, float leap, float tuck,
		float dip, float crouch, float kick, float leap_prep, float twist) {
	int limb = (j-858)/3;
	int part = (j-858)%3;
	float s = limb%2==0 ? -1.0 : 1.0;
	bool front = limb<2;
	float phase = drive+(front ? 0.0 : 3.141593);
	float press = max(0.0,s*sin(phase));
	float walk = stride*(1.0-smoothstep(0.0,0.27,motion.y))*(1.0-kick);
	float foot = press*0.392*walk;
	// The stance leg travels backwards by one half-period of the odometer.
	// A linear return keeps the toe planted through the weight shift.
	float clock = fract(phase*0.15915494+(s<0.0 ? 0.5 : 0.0));
	float foot_shift = clock>0.5 ? 1.5-2.0*clock : smoothstep(0.0,0.5,clock)-0.5;
	vec2 step_delta = trot_axis*foot_shift*walk*0.992;
	float forward = step_delta.y;
	float x = (front ? 1.331 : 1.109)*s;
	float z = front ? 1.378 : -1.339;
	vec3 shoulder = vec3(x,1.944,z-(front ? 0.44 : 0.16));
	vec3 elbow = vec3(x,1.302,z-(front ? 0.56 : -0.339));
	vec3 wrist = vec3(x,0.57,z+0.102);
	float reach = (front ? 1.0 : -0.827)*leap;
	vec3 paw = wrist+vec3(step_delta.x+s*0.178*crouch,foot+leap*(front ? 1.58 : 0.815)+tuck*0.281,
		forward+reach*(front ? 0.972 : 1.58)+0.136*crouch);
	float bend = (front ? -0.718 : 0.87)*leap - 0.37*forward;
	bend += (front ? 0.24 : -0.216)*(crouch+0.62*tuck);
	vec3 shift = vec3(s*0.174*leap_prep, dip+0.092*s*twist,(front ? 0.1 : -0.082)*leap_prep);
	vec3 joint = elbow+shift;
	joint.yz = shoulder.yz+shift.yz+turn(bend)*(elbow.yz-shoulder.yz);
	if (part==0) {
		hinge(p.yz,n.yz,shoulder.yz,bend);
		p += shift;
	} else if (part==1) {
		vec3 diff = paw-joint;
		vec3 rest = wrist-elbow;
		vec3 a = normalize(rest);
		vec3 b = normalize(diff);
		vec3 hinge1 = normalize(cross(vec3(1.0,0.0,0.0),a));
		vec3 hinge2 = normalize(cross(vec3(1.0,0.0,0.0),b));
		mat3 back = transpose(mat3(cross(a,hinge1),a,hinge1));
		mat3 pose = mat3(cross(b,hinge2),b,hinge2);
		float cover = length(diff)/length(rest);
		p = back*(p-elbow);
		n = back*n;
		p.y *= cover;
		n.y /= cover;
		p = pose*p+joint;
		n = normalize(pose*n);
	} else {
		hinge(p.yz,n.yz,wrist.yz,(front ? -1.14 : 0.854)*leap+0.116*press*walk+0.191*tuck);
		p += paw-wrist;
	}
}

void hound(inout vec3 p, inout vec3 n, inout float glow, int j, float t,
		float prep, float kick, float rebound, float hit) {
	float age = motion.y;
	float s = p.x<0.0 ? -1.0 : 1.0;
	float phase = smoothstep(0.0,1.0,status.x);
	float dawn = smoothstep(1.0,2.0,status.x);
	float fall = status.w;
	float pulse = sin(3.891*t);
	float paw = gesture==1 ? 1.0 : 0.0;
	float bite = gesture==2 ? 1.0 : 0.0;
	float lash = gesture==3 ? 1.0 : 0.0;
	float sing = gesture==4 ? 1.0 : 0.0;
	float cast = prep*(1.0-smoothstep(0.888,1.0,age));
	float breath = smoothstep(0.0,0.45,age)*(1.0-smoothstep(0.848,1.0,age));
	float coil = paw*smoothstep(0.0,0.4,age)*(1.0-smoothstep(0.424,0.604,age));
	float leap = paw*smoothstep(0.5,0.727,age)*(1.0-smoothstep(0.809,1.0,age));
	float tuck = paw*smoothstep(0.389,0.563,age)*(1.0-smoothstep(0.579,0.72,age));
	float snap = max(kick,smoothstep(0.901,1.0,age))-0.342*rebound;
	float howl = sing*breath;
	float crouch = coil+0.614*snap+0.43*(bite+lash)*cast;
	float trot = (1.0-prep)*stride*(1.0-kick);
	float twist = 0.397*trot*sin(drive)+0.937*lash*cast;
	float dip = 0.061*pulse-0.378*crouch+0.157*howl+0.094*trot*cos(drive*2.0);
	float rock = -0.063*trot*sin(drive)-0.117*lash*cast;
	if (j>=858 && j<870) {
		lope(p,n,j,leap,tuck,dip,crouch,kick,coil,twist);
		glow += leap;
	} else if (j>=870 && j<918) {
		float u = float((j-870)%16)/15.0;
		int strand = (j-870)/16;
		float extra = strand==0 ? 0.0 : (strand==1 ? -phase : dawn);
		float curl = sin(t*2.77-u*2.8);
		float flare = abs(extra);
		vec3 hip = vec3(0.0,1.861,-1.593);
		float wave = (0.239*curl+0.743*leap+0.219*cast-0.411*snap+0.287*flare)*u;
		float turn_out = extra*(0.971+0.32*cast)+0.192*cos(2.03*t-u*4.1)-0.413*twist;
		p -= hip;
		hinge(p.yz,n.yz,vec2(0.0),-wave-0.378*fold-0.44*fall);
		hinge(p.xy,n.xy,vec2(0.0),-turn_out);
		hinge(p.xz,n.xz,vec2(0.0),0.37*turn_out);
		p *= 1.0+0.196*flare+0.226*cast;
		p += hip;
		p.y += 0.581*dip+0.214*flare;
		float comet = smoothstep(0.287-0.251*u+0.047*extra,0.84,fall);
		p += scatter(vec3(extra*4.47*u,1.2*u,-2.16),comet,1.957*u);
		glow = 0.83+0.267*sin(4.61*t-u*6.78)+0.448*cast;
	} else {
		if (j==842) {
			float jaw = 0.053+0.061*(1.0+pulse)+0.38*bite*breath+0.803*howl+0.23*leap;
			hinge(p.yz,n.yz,vec2(2.533,2.238),jaw);
		}
		if (j==843 || j==844) {
			float ear = j==843 ? -1.0 : 1.0;
			float twitch = smoothstep(0.77,1.0,cos(t*2.117-0.228*ear))*sin(t*22.43);
			hinge(p.xy,n.xy,vec2(1.003*ear,3.728),ear*(0.141*twitch-0.296*crouch));
			hinge(p.yz,n.yz,vec2(3.728,1.796),0.078*pulse-0.497*leap+0.252*snap);
		}
		if (j>=918) {
			float open = max(0.002,howl);
			if (j==920) {
				hinge(p.xz,n.xz,vec2(0.0),3.47*t);
				hinge(p.xy,n.xy,vec2(0.0),0.37+0.211*pulse);
			}
			p *= open;
			p += vec3(0.0,2.029,3.598);
			glow += 0.422*howl;
		}
		if ((j>=841 && j<=844) || j>=918) {
			hinge(p.yz,n.yz,vec2(2.977,1.31),-0.107+0.039*pulse+0.143*crouch-0.476*howl-0.105*bite*breath+0.107*snap+0.167*fall-0.341*muzzle);
			hinge(p.xz,n.xz,vec2(0.0,1.31),0.043*sin(2.231*t)+0.437*twist);
			p.z += 0.412*bite*snap+0.217*leap-0.064*hit;
			p.y += 0.105*leap+0.166*muzzle;
			p.z -= 0.462*muzzle;
			glow += 0.144*phase+0.258*dawn;
		}
		if (j==846 || j==847) {
			hinge(p.yz,n.yz,vec2(1.931,1.817),-0.207*sin(4.67*t+s*0.21)-0.561*leap-0.435*rebound);
		}
		if (j>=848 && j<858) {
			float u = clamp((0.984-p.z)/3.128,0.0,1.0);
			float drift = sin(t*4.376-u*3.649+s*0.381);
			p.y += (0.376*drift+0.552*cast+0.724*leap-0.467*snap)*u;
			p.x += s*u*(0.398*phase+0.457*trot+0.162*drift);
			p.z -= u*(0.275*phase+0.527*leap+0.375*trot);
		}
		hinge(p.xy,n.xy,vec2(0.0,1.987),rock);
		p.y += dip;
	}
	hinge(p.xy,n.xy,vec2(0.0,1.134),-0.733*fall);
	float height = 1.0-0.26*fall-0.206*fold;
	p.y *= height;
	n.y /= height;
}
