// Drive describes distance travelled, not elapsed time. Stop both feet
// before the semaphore reaches its highest position.
instance uniform float stride = 0.0;
varying vec3 enamel_at;

void tow(inout vec3 p, inout vec3 n, int j, float t, float open,
		float sweep, float slip, float storm) {
	bool chain = j>=760;
	float s = (chain ? j<767 : j<736) ? 1.0 : -1.0;
	int part = chain ? 4 : (j-730)%6;
	float sway = sin(3.11*t+s*0.64);
	float lift = s*(0.157*sway+0.459*sweep-0.188*slip+0.156*open);
	float swing = s*(0.081*sin(4.07*t+1.68*s)+0.529*sweep-0.311*slip);
	float fan = s*(0.116*sway-0.211*sweep+0.23*slip);
	float fall = status.w;
	if (part==0) {
		hinge(p.xy,n.xy,vec2(s*1.764,1.857),s*(0.224*sway+0.443*sweep-0.16*slip+0.545*storm));
		hinge(p.xz,n.xz,vec2(s*1.764,1.066),s*(-1.126*open-0.185*sweep+0.184*slip));
	} else {
		vec3 base = vec3(s*1.694,2.259,0.629);
		vec3 wrist = vec3(s*3.039,2.193,1.071);
		vec3 end = vec3(s*3.992,1.654,1.936);
		if (chain) {
			// The sag varies with the distance between the hull and the
			// shackle. Orient each link along the new cable tangent.
			int i = (j-760)%7;
			float u = float(i)/6.0;
			vec3 pin = mix(base,end,u)-vec3(0.0,0.434*sin(u*PI),0.0);
			vec3 goal = end;
			goal.xy = turn(swing)*(end.xy-wrist.xy)+wrist.xy;
			vec3 bend = vec3(-0.061*s,-max(0.185,3.782-distance(base,goal))*0.534,0.086*sway);
			vec3 path = goal-base+bend*(PI*cos(u*PI));
			vec3 along = normalize(path);
			vec3 crossbar = normalize(cross(along,vec3(0.0,0.0,1.0)));
			mat3 axis = mat3(along,crossbar,cross(along,crossbar));
			p -= pin;
			if (i%2==1) hinge(p.yz,n.yz,vec2(0.0),1.479);
			float k = max(1.1,length(path)/2.164);
			p.x *= k;
			n.x /= k;
			p = axis*p+mix(base,goal,u)+bend*sin(u*PI);
			n = normalize(axis*n);
		} else {
			if (part==3) {
				float drag = s*0.467*sin(4.23*t-0.967*s)-0.83*sweep*s;
				hinge(p.xy,n.xy,end.xy,drag-swing-lift);
				hinge(p.xz,n.xz,end.xz,-fan);
			}
			if (part>=2) hinge(p.xy,n.xy,wrist.xy,swing);
		}
		hinge(p.xy,n.xy,base.xy,lift);
		hinge(p.xz,n.xz,base.xz,fan);
		p = base+(p-base)*max(0.001,open*(1.0-fold*0.239));
		p += vec3(s*3.67,1.521,-1.98)*fall;
	}
}

void orca(inout vec3 p, inout vec3 n, inout float glow, int j, float t,
		float prep, float kick, float rebound, float hit) {
	float lower = smoothstep(0.027,0.917,status.x);
	float storm = smoothstep(1.001,1.998,status.x);
	float heave = sin(2.719*t);
	float draw = prep*(1.0-smoothstep(0.827,1.0,prep));
	float spit = max(smoothstep(0.847,1.0,prep),kick)-0.39*rebound;
	float intake = draw*(gesture==2 ? 1.0 : 0.52);
	float lift = draw*(gesture==3 ? 1.0 : 0.39);
	float thump = spit*(gesture==3 ? 1.0 : 0.41);
	float fluke = cos(2.719*t-0.764);
	float fall = status.w;
	if (j==721) {
		float gape = 0.042+0.201*lower+0.438*intake+0.067*heave-0.161*spit;
		hinge(p.yz,n.yz,vec2(1.48,1.935),max(0.0,gape));
	} else if (j==722 || j==723) {
		float s = j==722 ? 1.0 : -1.0;
		hinge(p.xz,n.xz,vec2(s*2.574,-0.476),t*2.291*s+0.647*draw);
		p.x += s*(0.357*draw+fall*3.45);
		glow = 0.617+0.77*max(0.0,sin(6.17*t+s*1.51));
	} else if (j>=724 && j<=729) {
		if (j<728) {
			if (j>=726) {
				float s = j==726 ? 1.0 : -1.0;
				hinge(p.xy,n.xy,vec2(0.0,2.537),s*(0.199*cos(2.719*t-1.939)-0.151*draw+0.277*spit));
			}
			if (j>=725) hinge(p.yz,n.yz,vec2(2.129,-2.84),0.187*cos(2.719*t-1.344)+0.154*draw);
			hinge(p.xz,n.xz,vec2(0.0,-1.39),0.147*sin(1.72*t)-0.475*lift+0.569*thump);
			hinge(p.yz,n.yz,vec2(2.2,-1.39),0.181*fluke+0.191*draw+0.137*spit);
		} else {
			hinge(p.yz,n.yz,vec2(3.068,-1.413),0.072*fluke-0.677*storm);
			glow += 0.577*storm;
		}
	} else if ((j>=730 && j<744) || j>=760) {
		tow(p,n,j,t,lower,lift,thump,storm);
	} else if (j>=744 && j<750) {
		if (j==745) {
			hinge(p.xz,n.xz,vec2(0.0,-0.146),t*2.427+0.85*draw);
			glow = 0.947+0.476*cos(4.854*t);
		}
		if (j>=746) {
			float s = j==746 ? 1.0 : -1.0;
			vec3 pivot = vec3(0.0,4.526,-0.146);
			hinge(p.yz,n.yz,pivot.yz,-0.349+0.217*cos(5.216*t+s-7.071)+0.52*spit);
			p = pivot+(p-pivot)*max(0.001,storm);
		}
		p.y -= max(0.0,p.y-3.31)*fold*0.368;
		p.y += fall*3.56;
	} else if (j>=750) {
		float ray = float(j-753);
		float edge = abs(ray)/3.0;
		float wave = sin(t*3.51-edge*1.77);
		float spread = smoothstep(0.171*edge,0.863+0.131*edge,storm);
		vec3 root = vec3(0.0,2.937,-1.336);
		float ring = 0.031*wave+0.094*draw-0.116*spit+0.34*(1.0-spread);
		float crack = smoothstep(0.037+0.191*edge,0.72+0.143*edge,fall);
		hinge(p.xy,n.xy,root.xy,ray*(ring+0.369*crack));
		hinge(p.yz,n.yz,root.yz,0.095*wave-0.363*draw+0.322*spit-0.611*fold);
		p = root+(p-root)*max(0.001,spread*1.77375*(1.0-0.266*fold));
		p += scatter(vec3(ray*1.43,2.24-3.21*edge,-2.66),crack,1.473);
		glow += (1.0+wave)*0.47+0.281*edge;
	}
	float roll = 0.047*fluke+0.04*draw-0.127*spit+0.044*hit+0.792*fall;
	hinge(p.yz,n.yz,vec2(2.022,0.336),roll);
	p.z += 0.18*heave-0.316*intake-0.264*spit;
	p.y -= 0.314*fold+0.209*thump;
}

void conductor(inout vec3 p, inout vec3 n, inout float glow, int j, float t,
		float prep, float kick, float rebound, float hit) {
	float gates = smoothstep(0.012,0.997,status.x);
	float clockface = smoothstep(1.0,1.947,status.x);
	float rest = sin(3.44*t);
	float draw = prep*(1.0-smoothstep(0.824,1.0,prep));
	float snap = max(smoothstep(0.814,1.0,prep),kick)-0.41*rebound;
	float launch = gesture==2 ? draw : 0.0;
	float warning = gesture==1 ? draw : 0.0;
	float call = gesture==3 ? draw : 0.0;
	float toll = gesture==4 ? draw : 0.0;
	float fall = status.w;
	float pace = stride*(1.0-prep);
	float bounce = (0.148*abs(sin(drive))-0.068)*pace;
	float rise = 0.044*rest+0.137*draw-0.185*snap+bounce;
	float dip = -0.071+0.028*rest-0.087*draw+0.163*snap+0.092*hit;
	float sway = 0.042*sin(2.02*t)+0.111*toll-0.084*call-0.376*fall;
	if (j==782 || j==783) {
		float s = j==782 ? 1.0 : -1.0;
		float step_phase = s*sin(drive);
		p.z += 0.432*step_phase*pace;
		p.x += s*(0.187*draw-0.066*snap);
		p.y += max(0.0,s*cos(drive))*0.279*pace;
		p.y += 0.61*rise*smoothstep(0.271,0.94,p.y);
	} else if (j>=806 && j<=809) {
		float s = j<=807 ? 1.0 : -1.0;
		float open = max(0.001,gates*(1.0-clockface)*(1.0-0.264*fold));
		vec3 portal = vec3(s*3.467,1.193,-0.958);
		if (j==807 || j==809) {
			float slide = smoothstep(0.03,0.681,launch+snap);
			p.y += slide*1.337;
			p.z -= slide*0.456;
		}
		hinge(p.xz,n.xz,portal.xz,s*(-0.716*(1.0-open)+0.206*launch));
		p = (p-portal)*open+mix(vec3(0.0,1.31,0.0),portal,open);
		p.y += (0.301+0.061*sin(3.19*t+s)-0.137*snap)*open;
	} else if (j>=810) {
		vec3 pivot = vec3(0.0,2.694,-1.407);
		p -= pivot;
		if (j==811 || j==812) {
			float k = t*3.5;
			float tick = (floor(k)+smoothstep(0.0,0.337,fract(k)))*0.52359878;
			float sweep = j==811 ? 1.157-0.231*t : -tick;
			hinge(p.xy,n.xy,vec2(0.0),sweep+toll*0.716-snap*0.523599-4.75*fall);
		}
		if (j>=813) {
			float s = j==813 || j==815 ? 1.0 : -1.0;
			if (j>=815) hinge(p.xy,n.xy,vec2(3.017*s,0.391),0.18*sin(4.1*t+s)+0.354*snap*s);
			hinge(p.xy,n.xy,vec2(2.206*s,0.0),s*(-0.481*(1.0-clockface)+0.118*rest+0.235*draw));
		}
		float size = max(0.001,clockface*1.061*(1.0-0.327*fold));
		hinge(p.yz,n.yz,vec2(0.0),-0.235+0.062*sin(2.48*t)-0.479*fold);
		p = p*size+vec3(0.0,2.36+1.896*size+0.114*rest+0.624*draw,-1.96*size);
		float release = smoothstep(0.095,0.89,fall);
		p += scatter(vec3(0.0,2.17,-2.42),release,1.62);
		if (j>=813) {
			float side = j==813 || j==815 ? 1.0 : -1.0;
			float breakaway = smoothstep(0.163+0.072*side,0.781,fall);
			p += scatter(vec3(3.9*side,-4.95,0.824),breakaway,0.718);
		}
		glow += 0.317*rest+0.682*snap;
	} else {
		if (j==781) {
			hinge(p.xy,n.xy,vec2(0.0,2.268),0.117*sin(4.164*t)+pace*0.33*sin(drive));
			hinge(p.yz,n.yz,vec2(2.268,0.815),-0.253*draw-0.422*snap);
		} else if (j>=784 && j<=787) {
			float s = j%2==0 ? 1.0 : -1.0;
			float drag = 0.087*sin(4.316*t+s)+pace*0.132*sin(drive-0.918);
			hinge(p.xy,n.xy,vec2(s*0.946,2.29),s*(0.096*draw+0.133*snap+drag+0.187*clockface));
			if (j>=786) hinge(p.yz,n.yz,vec2(2.29,-0.257),0.243+0.34*draw+0.21*rest-0.29*rebound);
		} else if (j>=790 && j<802) {
			float s = j<796 ? 1.0 : -1.0;
			int part = (j-790)%6;
			vec3 shoulder = vec3(1.144*s,2.089,0.236);
			vec3 elbow = vec3(2.197*s,1.852,0.469);
			vec3 fist = vec3(2.466*s,1.944,1.513);
			float beat = sin(3.171*t+0.67*s);
			float open = gates*(1.0-clockface);
			float direct = (0.89*launch+0.832*call+0.527*open)*(1.0-warning);
			float up = s<0.0 ? 0.913*toll+0.266*clockface : 0.187*toll;
			float wave = 0.062*beat+0.46*warning+0.332*direct+up-0.477*snap;
			float point = s*(0.943*direct-0.239*draw+0.103*beat);
			float pump = -0.103*beat-0.186*warning+0.272*direct+0.278*snap;
			if (part>=2) {
				if (part==3) {
					float extension = clamp(direct+0.65*clockface,0.0,1.0);
					p.x += s*extension*0.241;
					p.z += extension*0.261;
				}
				if (part==4 || part==5) {
					float scale = part==4 ? 1.0-gates : (s<0.0 ? clockface : 0.0);
					p = (p-fist)*max(0.001,scale)+fist;
					float wind = -wave*0.713-0.176*warning+0.169*beat+0.554*snap;
					hinge(p.xy,n.xy,fist.xy,s*wind);
					p += scatter(vec3(s*4.762,-1.3,0.877),smoothstep(0.0,0.784,fall),2.04);
					glow = 0.858+0.554*max(0.0,beat)+0.718*draw;
				}
				hinge(p.xz,n.xz,fist.xz,-point*0.712);
			}
			if (part>=1) {
				hinge(p.xz,n.xz,elbow.xz,-point);
				hinge(p.yz,n.yz,elbow.yz,pump);
			}
			hinge(p.xy,n.xy,shoulder.xy,s*wave);
			hinge(p.xz,n.xz,shoulder.xz,s*(0.056*beat-0.117*draw+0.151*snap));
		} else if (j>=802) {
			if (j==803 || j==804) {
				float s = j==803 ? 1.0 : -1.0;
				float back = 0.083*sin(4.693*t+s)-0.419*draw+0.164*snap-0.19*clockface;
				hinge(p.yz,n.yz,vec2(3.711,-0.037),back);
				hinge(p.xy,n.xy,vec2(s*0.638,3.711),s*(0.131*rest-0.107*call-0.164*snap-0.314*fall));
			}
			if (j==805) {
				hinge(p.yz,n.yz,vec2(3.519,0.193),-0.147*draw+0.133*rebound);
				p.y += 0.142*rebound+2.663*fall;
			}
			hinge(p.xz,n.xz,vec2(0.0),0.121*sin(t*2.069)+0.227*toll);
			hinge(p.yz,n.yz,vec2(2.51,0.261),dip);
			p.y -= 0.133*fold;
		}
		p.y += rise;
		hinge(p.xy,n.xy,vec2(0.0,1.324),sway);
	}
}
