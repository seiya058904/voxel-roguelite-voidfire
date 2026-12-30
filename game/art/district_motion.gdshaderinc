// Positive local Z faces the avatar. Every hinge rotates the normal and
// position in the same frame so highlights travel along the enamel.
void hinge(inout vec2 v, inout vec2 n, vec2 pivot, float angle) {
	mat2 spin = turn(angle);
	v = spin*(v-pivot)+pivot;
	n = spin*n;
}

void district_motion(inout vec3 p, inout vec3 n, inout float glow, int joint,
		float t, float prep, float hit, float kick, float rebound) {
	float free = 1.0-max(prep,kick);
	if (joint<210) {
		// The face remains readable as the flywheel builds momentum.
		if (joint==201) {
			hinge(p.xz,n.xz,vec2(0.0),t*7.6+prep*12.56637+kick*6.28318);
			p.xz *= 1.0+0.236*prep+0.37*kick;
			p.y += prep*0.07-0.09*kick;
		} else if (joint==202) {
			hinge(p.xz,n.xz,vec2(0.0),t*1.5-prep*3.14159);
		}
		hinge(p.xy,n.xy,vec2(0.0,0.05),0.18*sin(t*8.0)*free+kick*0.264);
		p.y *= 1.0-0.23*prep+0.11*rebound;
	} else if (joint<220) {
		float wave = sin(t*15.27);
		if (joint>=213) {
			float root = joint==213 ? 0.251 : -0.251;
			p.x = root+(p.x-root)*(1.0+5.56*prep);
		} else if (joint>210) {
			float s = joint==211 ? 1.0 : -1.0;
			hinge(p.xy,n.xy,vec2(s*0.331,1.086),s*(0.59*wave*free+0.43*prep-0.46*kick));
			hinge(p.xz,n.xz,vec2(s*0.331,0.08),s*(0.25*cos(t*15.27-0.48)*free+0.38*kick));
			p.x += s*0.561*prep;
		}
		p.y += 0.116*cos(t*7.62)-0.144*kick;
		p.z -= 0.281*kick;
		hinge(p.xy,n.xy,vec2(0.0,1.11),0.08*sin(t*3.0));
	} else if (joint<230) {
		// Fruit can wobble against the wooden skewer without detaching.
		float beat = t*11.42;
		if (joint>223) {
			float s = joint==224 ? 1.0 : -1.0;
			p.z += 0.165*s*cos(beat);
			p.y += 0.144*max(0.0,s*sin(beat));
		} else {
			if (joint>=221) {
				float i = float(joint-221);
				hinge(p.xz,n.xz,vec2(0.0),0.146*sin(beat-1.05*i)-0.11*hit);
				p.y += 0.054*max(0.0,cos(beat-0.58*i));
			}
			hinge(p.xy,n.xy,vec2(0.0,0.26),0.205*cos(beat*0.5));
			p.y += 0.046*abs(cos(beat));
		}
	} else if (joint<240) {
		if (joint==232) {
			hinge(p.yz,n.yz,vec2(0.218,0.0),t*19.41);
		} else {
			if (joint==231) hinge(p.yz,n.yz,vec2(0.621,0.0),-0.55+0.21*cos(t*18.12));
			hinge(p.yz,n.yz,vec2(0.28,0.0),0.126+0.093*sin(t*19.41));
			p.y += 0.029*cos(t*19.41);
		}
	} else if (joint<250) {
		float beat = t*9.6;
		if (joint==241 || joint==242) {
			float s = joint==241 ? 1.0 : -1.0;
			p.z += s*0.157*cos(beat)*free;
			p.y += 0.131*max(0.0,s*sin(beat))*free;
		} else {
			if (joint>242) {
				float s = joint==243 ? 1.0 : -1.0;
				hinge(p.xy,n.xy,vec2(0.635*s,0.611),-s*(0.239*prep-0.34*kick));
				p.z += 0.274*prep-0.08*kick;
			}
			hinge(p.yz,n.yz,vec2(0.527,0.0),0.11*prep-0.123*kick);
			p.z += 0.049*prep*sin(t*44.76);
			p.y += 0.034*sin(beat)*free-0.094*prep;
		}
	} else if (joint<260) {
		float beat = t*8.16;
		float squat = smoothstep(0.0,0.19,prep)*(1.0-smoothstep(0.17,0.46,prep));
		float arc = smoothstep(0.17,0.58,prep);
		float sweep = smoothstep(0.87,1.0,prep);
		if (joint==251 || joint==252) {
			float leg = joint==251 ? 1.0 : -1.0;
			p.y += 0.158*max(0.0,leg*sin(beat))*free+0.18*(arc-sweep);
			p.z += leg*0.12*cos(beat)*free-0.226*(arc-sweep);
		} else {
			if (joint>252) {
				float arm = joint==253 ? 1.0 : -1.0;
				float throw_angle = arm*0.32*cos(beat-0.48)*free
					-1.84*(arc-sweep)+0.47*squat-0.121*sweep;
				hinge(p.yz,n.yz,vec2(0.97,0.102),throw_angle);
				p.y += 0.12*squat-0.151*kick;
				p.z += 0.155*sweep;
			}
			p.y += 0.05*abs(cos(beat))*free-0.17*squat-0.098*kick+0.052*rebound;
			hinge(p.yz,n.yz,vec2(0.62,0.0),0.18*squat-0.17*(arc-sweep)+0.112*kick);
		}
	} else if (joint<270) {
		if (joint>=264) {
			float step_sign = joint==264 ? 1.0 : -1.0;
			p.z += 0.085*step_sign*cos(t*9.16)*free;
			p.y += 0.037*max(0.0,step_sign*sin(t*9.16))*free;
		} else if (joint==261) {
			hinge(p.yz,n.yz,vec2(0.254,0.35),0.059*sin(t*5.62)-0.341*prep+0.27*kick);
			p.z += 0.18*kick;
		} else if (joint==262 || joint==263) {
			if (joint==263) p.y += 0.089*prep-0.061*kick;
			hinge(p.yz,n.yz,vec2(0.74,-0.22),0.094*sin(t*4.58)-0.12*prep);
			glow += prep*(1.0+0.3*sin(t*23.0));
		}
	} else if (joint<280) {
		float hop = max(0.0,sin(6.15*t))*free;
		if (joint==271) {
			p = (p-vec3(0.0,0.42,0.44))*(1.0+0.37*prep-0.19*kick)+vec3(0.0,0.42,0.44);
			glow += prep*0.93;
		} else if (joint==272 || joint==273) {
			p.z -= hop*0.21;
			p.y -= hop*0.135;
		} else if (joint==274) {
			hinge(p.xy,n.xy,vec2(0.774,1.27),0.565*sin(6.15*t-0.71)+0.736*kick);
		} else if (joint==275) {
			p.xz *= 1.0+0.66*prep+0.85*kick;
			p.y = 1.068+(p.y-1.068)*(1.0-0.29*prep-0.36*kick);
			glow += 0.84*prep+0.65*kick;
		}
		p.y += 0.253*hop;
	} else if (joint<290) {
		float beat = t*14.23;
		if (joint==282 || joint==283) {
			float leg = joint==282 ? 1.0 : -1.0;
			p.z += 0.129*leg*cos(beat)*free;
			p.y += 0.151*max(0.0,leg*sin(beat))*free;
		} else {
			if (joint>=284) {
				float side = joint==284 ? 1.0 : -1.0;
				hinge(p.xy,n.xy,vec2(0.21*side,0.91),side*(0.173*sin(beat-0.61)*free+0.7*prep-0.42*kick));
				hinge(p.xz,n.xz,vec2(0.21*side,0.16),side*(1.39*kick-0.31*prep));
				p.z += 0.234*kick;
				glow += prep+kick;
			}
			if (joint==281) hinge(p.xy,n.xy,vec2(0.0,1.24),0.17*cos(beat*0.41)*free);
			hinge(p.yz,n.yz,vec2(0.55,0.08),0.13*sin(t*4.14)*free-0.223*prep+0.34*kick);
			p.y += 0.039*abs(cos(beat))*free-0.136*kick;
		}
	} else {
		float wing = t*12.12;
		if (joint==291) {
			hinge(p.xy,n.xy,vec2(0.0,1.38),0.117*sin(wing*0.43));
			p.y += 0.101*prep-0.072*kick;
		} else if (joint>=292) {
			float side = (joint==292 || joint==294) ? 1.0 : -1.0;
			float lag = joint>=294 ? 0.84 : 0.0;
			hinge(p.xz,n.xz,vec2(0.213*side,0.0),side*(0.387*sin(wing-lag)*free-0.49*prep+0.34*kick));
			hinge(p.xy,n.xy,vec2(0.202*side,1.06),side*(0.331*sin(wing-lag-0.74)*free+0.5*prep-0.39*kick));
			glow += 0.84*prep;
		}
		p.y += 0.112*sin(wing*0.5)+0.16*prep;
	}
}
