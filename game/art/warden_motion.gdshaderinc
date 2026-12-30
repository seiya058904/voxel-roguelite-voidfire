// Keep the carriage under the cab and the planets on tilted brass tracks.
// All moving parts inherit their parent's final transform, normals included.
void warden_motion(inout vec3 p, inout vec3 n, inout float glow, int j,
		float t, float prep, float hit, float kick, float rebound, float travel,
		bool second, float hidden, float crank) {
	float brace = smoothstep(0.0,0.43,prep);
	float load = smoothstep(0.32,0.976,prep);
	float run = 1.0-max(brace,kick);
	float s = (j%2==1) ? 1.0 : -1.0;
	float note = kick-0.47*rebound;
	if (j<420) {
		// The lift fins, broadside and flukes drift at different phases.
		float wave = t*3.17;
		if (j==401 || j==402) {
			hinge(p.xy,n.xy,vec2(s*0.68,1.244),s*(0.36*sin(wave-0.78)+0.18*prep));
		} else if (j==403 || j==404) {
			p.x += s*(0.148*load-0.086*note);
			p.z += second ? -0.287*prep : 0.358*prep-0.573*note;
			hinge(p.yz,n.yz,vec2(1.634,0.0),second ? -0.506*load : 0.037*sin(wave)-0.067*load);
			hinge(p.xy,n.xy,vec2(s*1.394,1.634),t*0.258+prep*3.141593);
			glow += 0.798*load;
		} else if (j>=405 && j<=407) {
			if (j>=406) hinge(p.xy,n.xy,vec2(-s*0.181,2.228),s*(0.238*sin(wave-1.64)-0.319*prep));
			hinge(p.yz,n.yz,vec2(1.57,-1.395),0.21*sin(wave-1.01)+0.199*prep-0.232*note);
		} else if (j==408) {
			hinge(p.xy,n.xy,vec2(0.0,1.16),0.362*sin(wave-1.184)-0.25*hit);
		} else if (j>=409) {
			if (j>409) {
				float phase = 5.29*t+1.72*float(j-410);
				p.y += (0.258+0.154*sin(phase))*(second ? prep : 0.138);
				p.xz *= 1.0+(second ? 0.424 : 0.129)*load;
				glow += second ? load*1.427 : 0.0;
			}
			hinge(p.xy,n.xy,vec2(0.0,2.302),-0.062*sin(wave-0.91));
		}
		hinge(p.xy,n.xy,vec2(0.0,1.596),0.089*sin(wave)-0.047*hit);
		hinge(p.yz,n.yz,vec2(1.523,0.0),0.064*sin(wave+0.847)+0.067*prep-0.144*note);
		p.y += 0.148*sin(wave)-0.177*brace+0.164*load+0.069*note;
		p.z -= 0.28*note;
	} else if (j<440) {
		// A short crouch leads into a rising hammer or a lowered pair of horns.
		float step_time = t*6.77;
		float step_pos = s*sin(step_time);
		if (j==421 || j==422) {
			float swing = second ? 1.793*load-0.223*note : 0.213*load+0.361*travel;
			hinge(p.yz,n.yz,vec2(1.398,0.627),-swing+0.221*s*cos(step_time)*run);
			p.y += 0.207*max(0.0,step_pos)*run+0.126*load+0.118*rebound;
			p.x += s*(0.224*brace-0.127*note);
			p.z += 0.247*note;
			glow += load;
		} else if (j==423 || j==424) {
			p.z -= 0.197*s*cos(step_time)*run+0.175*brace;
			p.y += 0.186*max(-step_pos,0.0)*run;
		} else {
			if (j==425 || j==426) {
				if (j==426) hinge(p.yz,n.yz,vec2(1.003,1.941),0.362*cos(step_time-1.374)+0.619*travel);
				hinge(p.yz,n.yz,vec2(1.462,0.731),0.05*sin(2.0*step_time)+(second ? -0.139 : 0.467)*prep-0.222*note+0.242*travel);
				p.z += 0.229*load+0.171*note;
				glow += 0.612*load;
			} else if (j==427) {
				p.y += 0.111*abs(sin(step_time))+0.362*prep-0.162*note;
				glow += 1.1*prep;
			} else if (j==428) {
				hinge(p.xz,n.xz,vec2(0.0,-1.256),0.438*cos(step_time-0.64));
			}
			hinge(p.yz,n.yz,vec2(1.349,-0.31),0.073*brace-(second?0.323:0.037)*load+0.12*note);
			p.y += 0.084*abs(step_pos)*run-0.163*brace+0.171*rebound;
			p.x += 0.096*sin(step_time-0.571)*run;
		}
	} else if (j<460) {
		// Six alternating supports and two free silk needles.
		float dance = t*8.18;
		if (j>=445) {
			float leg = mod(float(j-445),4.0);
			float flank = j<449 ? 1.0 : -1.0;
			float z = 0.783-leg*0.565;
			float sway = flank*sin(dance+leg*2.73);
			if (leg<0.1) {
				hinge(p.xz,n.xz,vec2(flank*0.663,z),flank*(-0.181*sin(dance*0.66)-0.602*load+0.396*note));
				hinge(p.yz,n.yz,vec2(1.147,z),-0.278*prep-0.094*sway+0.146*note);
			} else {
				hinge(p.xz,n.xz,vec2(flank*0.663,z),flank*(0.146*cos(dance+leg*2.73)*run+0.079*prep));
				p.y += max(0.0,sway)*0.216*run;
				p.x += flank*0.131*brace;
			}
		} else {
			if (j==443) {
				hinge(p.yz,n.yz,vec2(1.449,-0.725),0.092*abs(sin(dance-1.182))+(second?0.529:0.153)*prep-0.174*note);
				hinge(p.xz,n.xz,vec2(0.0,-0.949),0.19*sin(dance*0.5-0.79)+0.542*prep);
				p.y += (second?0.571:0.231)*load-0.211*note;
			} else if (j==444) {
				hinge(p.yz,n.yz,vec2(2.093,0.561),4.17*t+prep*12.56637);
			} else if (j==441 || j==442) {
				hinge(p.yz,n.yz,vec2(1.193,1.122),0.088*cos(dance)+0.135*load-0.19*note);
				p.z += 0.238*note;
				if (j==442) hinge(p.xy,n.xy,vec2(0.0,0.871),0.341*sin(dance-1.135));
			}
			p.y += 0.067*abs(sin(dance))*run-0.189*brace+0.093*rebound;
			p.x += 0.053*cos(dance)*run;
		}
	} else if (j<480) {
		// Paired hooves gather, front pair rises, the tips overshoot on landing.
		float trot = t*8.416;
		float rise = (second?0.631:0.407)*load;
		float rear = -rise+0.102*note;
		if (j>=461 && j<=464) {
			bool front = j<463;
			float offset = front ? trot : trot+3.482;
			float high = s*sin(offset);
			hinge(p.yz,n.yz,vec2(1.346,front?0.819:-0.819),0.25*s*cos(offset)*run+(front?0.677:-0.188)*rise);
			p.y += 0.227*max(0.0,high)*run;
			if (front) {
				hinge(p.yz,n.yz,vec2(1.367,-0.781),min(rear,0.0));
				p.y += 0.184*rebound;
			}
		} else {
			if (j>=465 && j<=467) {
				if (j>465) {
					float bend = 0.062*sin(trot-1.115)+0.188*load-0.169*note;
					hinge(p.xy,n.xy,vec2(-s*0.383,2.973),-s*bend);
					glow += 0.562*load;
				}
				hinge(p.yz,n.yz,vec2(2.169,0.84),0.077*cos(trot*2.0-0.31)*run+0.494*load+0.281*note);
				hinge(p.xz,n.xz,vec2(0.0,1.021),0.152*cos(trot*0.5)*run);
			} else if (j==468) {
				hinge(p.yz,n.yz,vec2(1.576,-1.055),0.288*sin(trot+0.61)+0.384*prep);
			} else if (j==469) {
				hinge(p.xy,n.xy,vec2(0.0,1.375),0.367*sin(trot-1.73));
			}
			hinge(p.yz,n.yz,vec2(1.367,-0.781),rear);
			p.y += 0.09*abs(sin(trot))*run-0.138*brace+0.145*rebound;
		}
	} else if (j<500) {
		// The coupling rod follows a single crank. Don't rotate the rod itself.
		if (j>=481 && j<=483) {
			hinge(p.yz,n.yz,vec2(0.417,0.981-float(j-481)*0.967),crank);
		} else if (j==484) {
			p.yz += (turn(crank)*vec2(0.106,0.0)-vec2(0.106,0.0));
		} else {
			float heave = 0.031*sin(crank*2.0);
			float whistle = sin(t*39.6)*load;
			if (j==485 || j==486) {
				if (j==486) hinge(p.yz,n.yz,vec2(2.414,1.254),0.36*prep-0.244*note+0.066*whistle);
				hinge(p.yz,n.yz,vec2(2.423,0.31),0.068*sin(t*6.73)+0.25*travel-0.248*load+0.102*note);
				hinge(p.xz,n.xz,vec2(0.0,0.163),0.135*sin(t*3.861)*run);
				p.y += heave*1.27-0.066*brace;
			} else if (j==487) {
				hinge(p.yz,n.yz,vec2(1.939,-0.882),0.19*cos(t*5.43)+0.274*prep-0.294*travel);
				hinge(p.xz,n.xz,vec2(0.1,-0.882),0.311*cos(t*4.93-0.54));
			} else if (j==488) {
				p.y -= 0.068*brace;
			} else if (j>=490) {
				hinge(p.yz,n.yz,vec2(0.984,1.659),0.223*sin(t*7.771)+0.941*travel);
			}
			hinge(p.yz,n.yz,vec2(0.678,0.12),heave+0.039*brace-0.079*note);
			p.y += heave-0.07*brace+0.018*whistle;
			glow += 0.572*load+0.192*whistle;
		}
	} else if (j<520) {
		float plod = t*4.15;
		if (j>=501 && j<=504) {
			float pair = j<503 ? plod : plod+3.51;
			float phase = s*sin(pair);
			p.y += 0.187*run*max(phase,0.0);
			p.z += 0.198*s*cos(pair)*run;
			p.x += s*0.152*brace;
		} else {
			if (j==505) {
				hinge(p.yz,n.yz,vec2(0.957,1.49),0.058*sin(2.0*plod)-0.129*prep-0.146*note);
				p.z += 0.084*sin(plod)-(second?0.668:0.417)*prep+0.311*note;
			} else if (j==506 || j==507) {
				hinge(p.yz,n.yz,vec2(1.172,-0.024),0.415*sin(plod-0.776));
			} else if (j>=509 && j<=516) {
				vec3 origin = vec3(0.0,2.953,0.0);
				p -= origin;
				float accelerate = 6.2831853*prep;
				if (j==510) {
					hinge(p.xz,n.xz,vec2(0.0),t*0.841+accelerate);
				} else if (j==511 || j==512 || j>=513) {
					bool near_track = j==511 || j==513 || j==514;
					float incline = near_track ? -1.299 : -1.85;
					if (j>=513) {
						float orbit_angle = near_track ? t*2.834+accelerate : -t*1.685-accelerate;
						hinge(p.xy,n.xy,vec2(0.0),orbit_angle);
						hinge(p.yz,n.yz,vec2(0.0),incline);
					}
					hinge(p.xz,n.xz,vec2(0.0),0.327*t+0.12*sin(t*1.618));
					p.xz *= 1.0+(second?0.478:0.271)*load-0.123*note;
				} else {
					hinge(p.xz,n.xz,vec2(0.0),t*2.198);
					p *= 1.0+0.632*prep-0.152*note;
				}
				p += origin;
				p.y += 0.41*load-0.278*note;
				glow += 0.641*load;
			} else if (j==517) {
				hinge(p.xz,n.xz,vec2(0.0,-1.569),0.471*sin(plod-1.28));
			}
			hinge(p.xy,n.xy,vec2(0.0,0.98),0.051*sin(plod)*run);
			p.y += 0.049*abs(sin(plod))-0.154*brace+0.129*rebound;
		}
	} else {
		float pulse = t*4.62;
		float pivot = 6.2831853*(second?smoothstep(0.18,0.975,prep):0.0);
		if (j==521) {
			p.y += 0.106*sin(t*13.7)-0.104*load;
			glow += 1.147*prep;
		} else if (j==522 || j==523) {
			hinge(p.xz,n.xz,vec2(0.0),s*(0.162*sin(pulse-0.922)-0.466*load+0.137*note));
			p.xz *= 1.0+smoothstep(0.0,1.0,1.787-p.y)*(0.297*load-0.094*note);
		} else if (j>=524 && j<=526) {
			if (j>524) {
				float delay = abs(p.x)*1.83;
				p.y += abs(p.x)*(0.093*sin(pulse-delay)+0.233*prep-0.161*note);
				p.z += abs(p.x)*(0.135*cos(pulse-delay)-0.29*prep);
			}
			hinge(p.xy,n.xy,vec2(0.0,2.467),0.145*sin(pulse*0.5)-0.239*load+0.135*note);
			hinge(p.xz,n.xz,vec2(0.0,0.061),0.177*sin(pulse*0.67)-0.25*pivot*(1.0-prep));
		} else if (j==527 || j==528) {
			p.x += s*((second?1.699:0.477)*load-0.218*note);
			p.y += 0.121*cos(pulse+s*1.073)+(second?-0.955:0.453)*load;
			p.z -= 0.217*load;
			hinge(p.xz,n.xz,vec2(0.0),pivot+s*0.166*sin(t*1.51));
		} else if (j>=529) {
			float rate = pulse+0.85*s;
			if (j>=531) {
				if (j>=533) hinge(p.xy,n.xy,vec2(s*2.553,1.636),0.611*sin(rate-1.02)-0.151*s*load);
				hinge(p.xy,n.xy,vec2(s*1.393,1.891),s*(0.219*cos(rate-0.55)-0.214*prep+0.312*note));
				hinge(p.yz,n.yz,vec2(1.891,0.616),0.154*sin(rate-0.756)-0.416*load);
			}
			hinge(p.xy,n.xy,vec2(s*0.571,2.234),s*(0.148*sin(rate)+(second?0.861:0.529)*prep-0.27*note));
			hinge(p.xz,n.xz,vec2(s*0.571,0.129),s*(0.164*sin(rate+0.73)+0.229*prep+0.778*note+0.513*hidden));
		}
		hinge(p.xz,n.xz,vec2(0.0),0.104*sin(pulse*0.5)+pivot);
		p.y += 0.133+0.117*sin(pulse)-0.234*brace+0.739*load-0.139*note;
	}
}
