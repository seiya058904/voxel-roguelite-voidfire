// Northern harbor, railway and rift. Each pose follows the actual wind-up
// and contact. "change" carries a shell opening or a skate in motion.
void coast_motion(inout vec3 p, inout vec3 n, inout float glow, int joint,
		float t, float prep, float hit, float kick, float rebound, float change) {
	float free = 1.0-max(prep,kick);
	if (joint<310) {
		float beat = t*7.93;
		float stride = free*(1.0-change);
		float tucked = max(prep,change);
		float bank = 0.124*sin(beat)*stride-0.194*tucked+0.27*kick;
		if (joint==301 || joint==302) {
			float s = joint==301 ? 1.0 : -1.0;
			hinge(p.xz,n.xz,vec2(s*0.229,0.0),s*(0.11+stride*0.215*sin(beat)));
			p.x += s*(0.085*stride*(0.5+0.5*s*cos(beat))+0.091*prep);
			p.z += s*(0.185*cos(beat)*stride+0.19*tucked);
			p.y += 0.068*max(0.0,s*sin(beat))*stride;
			glow += change;
		} else {
			if (joint==303 || joint==304) {
				float s = joint==303 ? 1.0 : -1.0;
				hinge(p.xz,n.xz,vec2(s*0.331,0.052),s*(0.313*s*cos(beat)*stride-0.77*tucked+0.59*kick));
				hinge(p.xy,n.xy,vec2(s*0.331,0.739),s*(0.26+0.25*stride*sin(beat)));
			}
			if (joint>=305) {
				float i = float(joint-305);
				hinge(p.xz,n.xz,vec2(0.0,-0.292),0.237*cos(beat*1.17-0.47*i));
				p.y += (i+1.0)*(0.048+0.026*tucked)*sin(t*11.94-0.537*i);
			}
			hinge(p.xy,n.xy,vec2(0.0,0.382),bank);
			hinge(p.yz,n.yz,vec2(0.399,0.0),0.089+0.38*tucked+0.088*kick);
			p.y += 0.045*abs(sin(beat))*stride-0.071*tucked;
		}
	} else if (joint<320) {
		float beat = t*5.57;
		float toll = smoothstep(0.28,0.881,prep);
		if (joint==311 || joint==312) {
			float s = joint==311 ? 1.0 : -1.0;
			p.y += free*0.107*max(0.0,s*sin(beat));
			p.z += free*0.097*s*cos(beat)+0.094*kick;
			p.x += s*(0.069*toll+0.126*kick);
		} else {
			if (joint>=314) {
				float angle = 0.231*sin(beat-0.711)*free+0.846*toll-0.83*kick+0.287*rebound;
				if (joint==315) hinge(p.yz,n.yz,vec2(1.388,-0.239),-angle*0.764);
				hinge(p.yz,n.yz,vec2(1.546,-0.239),angle);
				glow += toll;
			}
			if (joint==313) {
				hinge(p.yz,n.yz,vec2(0.596,0.306),0.087*sin(beat-0.413)*free-0.174*prep+0.11*kick);
				p.z += 0.149*kick;
			}
			hinge(p.xy,n.xy,vec2(0.0,0.28),0.093*sin(beat)*free);
			p.y = p.y*(1.0-0.177*kick+0.034*rebound)+0.052*free*abs(sin(beat))+0.085*toll;
		}
	} else if (joint<330) {
		float beat = t*5.84;
		if (joint>320 && joint<325) {
			float s = (joint==321 || joint==323) ? 1.0 : -1.0;
			if (joint>=323) {
				hinge(p.xy,n.xy,vec2(0.767*s,1.048),s*(0.279*sin(beat-0.89)*free+0.372*prep));
			}
			hinge(p.xy,n.xy,vec2(0.298*s,1.053),s*(0.338*sin(beat)*free+0.551*prep-0.43*kick));
			glow += 0.436*prep;
		} else if (joint>=325) {
			float span = max(0.0,-p.z-0.379);
			p.x += span*0.291*sin(beat-2.37*span);
			p.y += span*(0.207*sin(beat-2.154*span)+0.362*prep);
		}
		p.y += sin(beat-0.68)*0.103-0.111*prep;
		p.z -= 0.119*kick;
		hinge(p.yz,n.yz,vec2(1.151,0.0),0.087*sin(beat-1.52)+0.172*kick);
	} else if (joint<340) {
		float opened = smoothstep(0.0,1.0,change);
		float closed = 1.0-opened;
		float beat = t*17.64;
		if (joint>=335) {
			// The plates expand briefly, then splinter at the scripted break.
			vec3 center = vec3(0.0,0.631,0.014);
			hinge(p.xy,n.xy,center.xy,-t*3.422+opened);
			float scale = (1.0+opened*0.413)*(1.0-smoothstep(0.268,0.782,opened));
			p = center+(p-center)*scale;
			glow += change;
		} else {
			if (joint==332 || joint==333) {
				float s = joint==332 ? 1.0 : -1.0;
				p.y += 0.175*max(0.0,s*sin(beat))*opened;
				p.z += 0.23*cos(beat)*s*opened;
			} else if (joint==334) {
				hinge(p.yz,n.yz,vec2(0.389,-0.45),opened*0.19*sin(beat-0.981)+closed*0.697);
				hinge(p.xz,n.xz,vec2(0.0,-0.442),0.274*sin(beat*0.537));
			} else {
				if (joint==331) hinge(p.yz,n.yz,vec2(0.462,0.281),-0.088*cos(beat-0.56)*opened);
				p.y += 0.056*abs(cos(beat))*opened;
			}
			p.z *= 0.695+opened*0.479;
			p.y += (0.138+0.057*sin(t*6.718))*closed;
			p.z += 0.029*closed;
		}
	} else if (joint<350) {
		float beat = t*9.027;
		float rise = smoothstep(0.0,0.846,prep);
		float stamp = smoothstep(0.913,1.0,prep);
		if (joint==341 || joint==342) {
			float s = joint==341 ? 1.0 : -1.0;
			p.y += s>0.0 ? 0.123*max(0.0,sin(beat))*free : 0.123*max(0.0,-sin(beat))*free;
			p.z += 0.131*s*cos(beat)*free;
		} else {
			if (joint==343) {
				hinge(p.xy,n.xy,vec2(0.0,0.804),0.106*cos(beat*0.453)+0.136*rise-0.246*kick);
			} else if (joint==344) {
				hinge(p.xz,n.xz,vec2(0.0,-0.189),0.471*sin(beat*0.464));
			} else if (joint>=345) {
				float impact = max(stamp*0.72,kick);
				if (joint==346) {
					hinge(p.yz,n.yz,vec2(1.413,-0.606),0.059*sin(beat-0.319)-0.528*rise+1.865*impact);
					p.x -= 0.212*max(rise,impact);
					glow += rise;
				}
				hinge(p.yz,n.yz,vec2(0.82,-0.312),0.11*sin(beat*0.51)*free-0.156*rise+1.094*impact-0.112*rebound);
				p.x -= 0.123*impact;
			}
			p.y += 0.039*free*abs(cos(beat))+0.049*rise-0.093*kick;
			hinge(p.yz,n.yz,vec2(0.29,0.0),0.084*kick-0.059*rise);
		}
	} else if (joint<360) {
		float beat = t*7.761;
		if (joint==351 || joint==352) {
			float s = joint==351 ? 1.0 : -1.0;
			float step = max(0.0,s*sin(beat))*free;
			hinge(p.yz,n.yz,vec2(0.523,0.094),-0.407*step);
			p.y += 0.113*step;
			p.z += 0.097*free*s*cos(beat);
		} else {
			if (joint>=353) {
				float tilt = 0.141*cos(beat-0.754)*free-0.543*prep+0.237*kick;
				if (joint==354) {
					hinge(p.yz,n.yz,vec2(1.403,1.058),-tilt*0.941+0.272*sin(beat-0.24));
					hinge(p.xy,n.xy,vec2(0.0,1.427),0.212*sin(beat*0.611)+0.477*kick);
					glow += prep;
				}
				hinge(p.yz,n.yz,vec2(1.451,0.245),tilt);
				p.y += 0.13*prep;
			}
			p.y += 0.076*abs(cos(beat))*free-0.117*kick+0.035*rebound;
		}
	} else if (joint<370) {
		float tilt = sin(t*4.34)*0.094-0.277*prep+0.176*kick;
		if (joint==361 || joint==362) {
			hinge(p.yz,n.yz,vec2(0.197,(joint==361 ? 0.487 : -0.487)),-t*23.179);
		} else {
			if (joint>=363 && joint<=365) {
				if (joint>=364) {
					float s = joint==364 ? 1.0 : -1.0;
					hinge(p.yz,n.yz,vec2(1.423,0.021),0.163*sin(t*10.723+0.432*s)-0.274*prep+0.246*kick);
				}
				hinge(p.xz,n.xz,vec2(0.0,0.053),0.579*prep-0.159*kick);
			} else if (joint==366) {
				p.y += 0.032*abs(sin(t*15.6))+0.122*prep;
			} else if (joint==367) {
				p.z = -0.349+(p.z+0.349)*(1.0+1.51*prep+0.251*sin(t*27.453));
				glow += prep;
			} else if (joint==368) {
				hinge(p.yz,n.yz,vec2(1.043,-0.131),0.149*cos(t*12.112)+0.203*prep);
			}
			hinge(p.xy,n.xy,vec2(0.0,0.263),tilt);
			p.y += 0.024*sin(t*15.632);
		}
	} else if (joint<380) {
		float beat = t*4.243;
		float pulse = sin(beat-0.39)*free;
		if (joint==371) {
			p.xz *= 1.0-0.092*pulse+0.194*prep-0.133*kick;
			p.y = 1.167+(p.y-1.167)*(1.0+0.139*pulse-0.11*prep+0.14*kick);
			hinge(p.xz,n.xz,vec2(0.0),t*0.721+0.577*prep);
		} else if (joint>=372) {
			float i = mod(float(joint-372),4.0);
			float s = mod(i,2.0)<1.0 ? 1.0 : -1.0;
			float u = i<2.0 ? 1.0 : -1.0;
			float wave = sin(beat-0.84*i)*free;
			vec2 origin = vec2(s*0.214,u*0.193);
			hinge(p.xy,n.xy,vec2(origin.x,0.893),s*(0.349*wave+0.709*prep-0.332*kick));
			hinge(p.xz,n.xz,origin,s*u*(0.18*wave-0.418*prep));
			p.x += s*(u<0.0 ? 0.399 : 0.061)*prep;
			if (joint>=376) glow += 1.057*prep;
		}
		p.y += 0.162*sin(beat)+0.124*prep-0.056*kick;
	} else if (joint<390) {
		float beat = t*6.346;
		if (joint==381) {
			hinge(p.xy,n.xy,vec2(0.0,1.23),0.117*sin(beat*0.535)-0.211*prep);
		} else if (joint==382 || joint==383) {
			float side = joint==382 ? 1.0 : -1.0;
			hinge(p.xz,n.xz,vec2(side*0.269,-0.138),side*(0.611*sin(beat)-0.721*prep+0.612*kick));
		} else if (joint>=384 && joint<=386) {
			float i = float(joint-385);
			hinge(p.xy,n.xy,vec2(i*0.236,0.771),0.232*sin(beat-i*1.44)+i*0.427*prep);
			hinge(p.yz,n.yz,vec2(0.747,0.0),0.331*cos(beat-i*1.512)+0.334*kick);
		} else if (joint>=387) {
			float raise = 0.417*prep-0.276*kick;
			if (joint==388) {
				hinge(p.xy,n.xy,vec2(-0.729,1.349),0.141*cos(beat*0.47)+1.571*prep);
				hinge(p.xz,n.xz,vec2(-0.729,0.518),0.278*sin(beat)+0.648*prep);
				glow += 1.074*prep;
			}
			hinge(p.yz,n.yz,vec2(0.794,0.297),0.089*sin(beat-0.332)-raise);
			p.y += raise*0.654;
			p.z += 0.329*kick;
		}
		p.y += 0.115*sin(beat);
		hinge(p.xy,n.xy,vec2(0.0,1.031),0.096*sin(beat*0.39)+0.119*kick);
	} else {
		float beat = t*7.343;
		if (joint==391 || joint==392) {
			float s = joint==391 ? 1.0 : -1.0;
			p.y += 0.103*free*max(0.0,s*sin(beat));
			p.z += 0.115*free*s*cos(beat);
		} else {
			if (joint>=393 && joint<=396) {
				float s = (joint==394 || joint==396) ? 1.0 : -1.0;
				float u = joint>394 ? 1.0 : -1.0;
				hinge(p.xy,n.xy,vec2(s*0.347,0.921),s*u*(0.124*sin(beat*0.674)+0.34*prep-0.267*kick));
				hinge(p.xz,n.xz,vec2(s*0.347,-0.034),s*(-0.43+0.242*cos(beat-u*0.45)+0.429*prep-0.448*kick));
				glow += 0.741*prep;
			} else if (joint>=397) {
				if (joint==398) {
					p.y -= 0.064*fract(t*2.61);
					glow += prep;
				}
				hinge(p.xy,n.xy,vec2(0.0,0.908),3.14159*smoothstep(0.16,0.78,prep));
			}
			p.y += 0.034*free*abs(cos(beat))+0.127*prep-0.11*kick;
		}
	}
}
