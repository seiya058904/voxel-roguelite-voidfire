shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Local seconds, anticipation, hit brightness, seconds since the strike.
instance uniform vec4 motion = vec4(0.0, 0.0, 0.0, 1.0);
instance uniform bool slam = false;
// Phase, shield, frost and the shedding of the solar wings.
instance uniform vec4 status = vec4(0.0);
instance uniform float fold = 0.0;
instance uniform float drive = 0.0;
varying float charge_light;
varying float occlusion;
varying float flash;

mat2 turn(float angle) {
	float c = cos(angle);
	float s = sin(angle);
	return mat2(vec2(c,s), vec2(-s,c));
}

#include "district_motion.gdshaderinc"
#include "coast_motion.gdshaderinc"
#include "warden_motion.gdshaderinc"

void vertex() {
	// UV.x identifies a rigid joint, UV.y is the enamel's light output.
	int joint = int(UV.x + 0.5);
	float t = motion.x;
	float prep = smoothstep(0.0, 1.0, motion.y);
	float hit = clamp(motion.z, 0.0, 1.0);
	// Sustained rotary fire should never turn the whole lion into a white blob.
	bool giant = (joint >= 30 && joint < 40) || (joint >= 110 && joint < 200) || joint>=400;
	flash = hit * hit * (giant ? 0.21 : 1.0);
	hit *= giant ? 0.32 : 1.0;
	float age = motion.w;
	float kick = 1.0 - smoothstep(0.0, 0.16, age);
	float rebound = smoothstep(0.04, 0.14, age) * (1.0 - smoothstep(0.14, 0.32, age));
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	float glow = 1.0;
	if (joint>=400) {
		warden_motion(p,n,glow,joint,t,prep,hit,kick,rebound,status.w,slam,fold,drive);
	} else if (joint>=300) {
		coast_motion(p,n,glow,joint,t,prep,hit,kick,rebound,status.w);
	} else if (joint>=200) {
		district_motion(p,n,glow,joint,t,prep,hit,kick,rebound);
	} else if (joint < 10) {
		// Mouse. Opposite paws share a diagonal, with a planted half-stride.
		float run = t * 18.0;
		float step_sign = joint == 1 ? 1.0 : -1.0;
		if (joint == 1 || joint == 2) {
			p.y += 0.095 * max(0.0, step_sign * sin(run));
			p.z += 0.095 * step_sign * cos(run);
		} else {
			if (joint == 3) {
				// Rotate the brass key about its inclined shaft.
				mat2 slope = turn(-0.70);
				mat2 rotor = turn(-t * 5.1);
				p.yz = transpose(slope) * (p.yz - vec2(0.47,-0.36));
				n.yz = transpose(slope) * n.yz;
				p.xz = rotor * p.xz;
				n.xz = rotor * n.xz;
				p.yz = slope * p.yz + vec2(0.47,-0.36);
				n.yz = slope * n.yz;
			}
			if (joint == 4) {
				mat2 wag = turn(0.18 * sin(run - 0.6) - 0.42 * hit);
				p.yz = wag * (p.yz - vec2(0.57,0.20)) + vec2(0.57,0.20);
				n.yz = wag * n.yz;
			}
			mat2 lean = turn(0.052 * sin(run));
			p.xy = lean * (p.xy - vec2(0.0,0.40)) + vec2(0.0,0.40);
			n.xy = lean * n.xy;
			p.y += 0.042 * abs(cos(run)) - 0.035 * prep;
		}
	} else if (joint < 20) {
		// Steamer. The basket sinks, its pressure lid lifts, then both snap shut.
		float stride = t * 11.0;
		float walk = 1.0 - prep;
		float hop = max(0.0, abs(sin(stride)) - 0.42) * walk;
		if (joint == 11 || joint == 12) {
			float side = joint == 11 ? 1.0 : -1.0;
			p.z += 0.145 * side * cos(stride) * walk;
			p.y += 0.115 * max(0.0, side * sin(stride)) * walk;
			p.x += 0.069 * side * prep;
		} else {
			if (joint == 13) {
				p.y += prep * (0.196 + 0.023 * sin(t * 49.0)) + 0.065 * hop;
			}
			mat2 tilt = turn(0.093 * cos(stride) * walk + 0.048 * sin(t * 44.0) * prep);
			p.xy = tilt * (p.xy - vec2(0.0,0.5)) + vec2(0.0,0.5);
			n.xy = tilt * n.xy;
			p.y += 0.145 * hop - 0.145 * prep + 0.098 * kick - 0.053 * rebound;
		}
	} else if (joint < 30) {
		// Saucer. Rotating segmented rim, telescoping emitter and hovering core.
		if (joint == 21) {
			mat2 ring = turn(t * 2.5 + prep * 4.2);
			p.xz = ring * p.xz;
			n.xz = ring * n.xz;
		} else if (joint == 22) {
			p.y += 0.125 * prep - 0.043 * kick;
		} else if (joint == 23) {
			p.z += 0.145 * prep - 0.091 * kick;
		}
		mat2 bank = turn(0.105 * sin(3.3 * t) * (1.0 - prep));
		p.xy = bank * (p.xy - vec2(0.0,1.1)) + vec2(0.0,1.1);
		n.xy = bank * n.xy;
		p.y += 0.063 * sin(4.8 * t) + 0.088 * prep;
		p.z -= 0.127 * kick;
	} else if (joint < 40) {
		// Lion dance. The hind feet brace before the mask rises and strikes down.
		float beat = t * 6.6;
		float walk = 1.0 - max(prep, kick);
		float coil = smoothstep(0.0, 0.5, prep);
		float rise = smoothstep(0.37, 1.0, prep);
		float lift = 0.098 * abs(sin(beat)) * walk - coil * 0.19 + rise * (slam ? 0.34 : -0.088);
		if (joint >= 34 && joint <= 37) {
			bool front = joint < 36;
			float pair = (joint == 34 || joint == 37) ? 1.0 : -1.0;
			float side = (joint == 34 || joint == 36) ? 1.0 : -1.0;
			float cycle = beat + (front ? 0.0 : 0.39);
			p.z += 0.205 * pair * cos(cycle) * walk;
			p.y += 0.195 * max(0.0, pair * sin(cycle)) * walk;
			p.x += side * coil * 0.068;
			if (front) {
				p.y += (slam ? 0.48 : 0.068) * rise + 0.052 * rebound;
				p.z += 0.18 * kick - 0.13 * coil + (slam ? 0.0 : 0.24 * rise);
			}
		} else {
			if (joint == 31 || joint == 32 || joint == 38) {
				if (joint == 32) {
					mat2 bite = turn(0.056 * sin(beat * 2.0) + 0.27 * rise - 0.20 * kick);
					p.yz = bite * (p.yz - vec2(1.31,0.78)) + vec2(1.31,0.78);
					n.yz = bite * n.yz;
				} else if (joint == 38) {
					p.y += 0.048 * sin(beat * 2.0 - 1.4) + 0.087 * rise;
				}
				mat2 pitch = turn(-0.068 - 0.056 * sin(beat * 2.0) + 0.126 * coil
						- (slam ? 0.39 : 0.067) * rise + (slam ? 0.19 : -0.09) * kick);
				p.yz = pitch * (p.yz - vec2(1.86,0.52)) + vec2(1.86,0.52);
				n.yz = pitch * n.yz;
				mat2 roll = turn(0.073 * sin(beat - 0.4) * walk + 0.028 * sin(t * 51.0) * rise);
				p.xy = roll * (p.xy - vec2(0.0,1.92)) + vec2(0.0,1.92);
				n.xy = roll * n.xy;
				p.y += (slam ? 0.13 : -0.085) * rise - (slam ? 0.17 : 0.0) * kick + 0.09 * rebound;
				p.z += 0.27 * kick - 0.17 * coil + (slam ? 0.0 : 0.22 * rise);
			}
			if (joint == 33) {
				mat2 swish = turn(0.51 * cos(beat - 0.83) * walk + 0.19 * prep);
				p.xz = swish * (p.xz - vec2(0.0,-1.17)) + vec2(0.0,-1.17);
				n.xz = swish * n.xz;
				p.y += 0.062 * sin(beat) + 0.21 * coil;
			}
			p.y += lift - 0.157 * kick;
			p.x += 0.055 * sin(beat) * walk;
		}
	} else if (joint < 50) {
		// Hare, with the drive stroke and the ear flick half a beat apart.
		float hop = sin(t*15.4);
		if (joint == 41) {
			mat2 ears = turn(0.15*hop-0.25*hit);
			p.yz = ears*(p.yz-vec2(0.65,0.21))+vec2(0.65,0.21);
			n.yz = ears*n.yz;
		} else if (joint == 42) {
			p.z += 0.155*cos(t*15.4);
		} else if (joint == 43) {
			p.z = -0.38+(p.z+0.38)*(1.0+1.22*max(0.0,hop));
			glow = 1.0+0.81*max(0.0,hop);
		}
		p.y += max(0.0,hop)*0.225;
	} else if (joint < 60) {
		if (joint == 51) {
			p.x += 0.17*sin(t*6.5)*max(0.0,0.5-p.y);
		} else if (joint == 52) {
			p.y += 0.06*sin(t*36.0)*prep-0.213*kick;
			glow = 1.0+0.68*prep*(1.0+sin(t*29.0));
		}
		p.xz *= 1.0+0.14*prep-0.23*kick;
		p.y += 0.07*sin(t*5.0)+0.14*prep;
	} else if (joint < 70) {
		if (joint == 61) {
			mat2 tail = turn(0.52*cos(t*9.2));
			p.xz = tail*(p.xz-vec2(0.0,-0.36))+vec2(0.0,-0.36);
			n.xz = tail*n.xz;
		} else if (joint >= 62) {
			float side = joint == 62 ? 1.0 : -1.0;
			vec2 pivot = vec2(side*0.27,0.90);
			mat2 fins = turn(side*(0.34*sin(t*8.1)+0.76*prep-0.35*kick));
			p.xy = fins*(p.xy-pivot)+pivot;
			n.xy = fins*n.xy;
		}
		p.y += 0.12*sin(t*4.6);
		p.z -= 0.18*kick;
	} else if (joint < 80) {
		if (joint >= 71) {
			mat2 canopy = turn(t*1.28+prep*3.0);
			p.xz = canopy*p.xz*(0.92+0.22*prep);
			n.xz = canopy*n.xz;
			p.y += 0.28*prep-0.17*kick;
			if (joint == 72) {
				p.y += 0.054*sin(t*9.1+p.x);
				p.xz *= 1.0+0.27*prep;
			}
		}
		p.y += 0.068+0.067*cos(t*4.4);
	} else if (joint < 90) {
		if (joint == 83) {
			p.y += (0.264+0.044*cos(t*38.0))*prep-0.045*kick;
			mat2 lid = turn(1.57*prep);
			p.xz = lid*p.xz;
			n.xz = lid*n.xz;
		} else if (joint == 81 || joint == 82) {
			float leg = joint == 81 ? 1.0 : -1.0;
			p.y += 0.146*max(0.0,leg*sin(t*9.8))*(1.0-prep);
			p.z += 0.097*leg*cos(t*9.8)*(1.0-prep);
		}
	} else if (joint < 100) {
		if (joint == 91 || joint == 92) {
			float leg = joint == 91 ? 1.0 : -1.0;
			p.y += 0.088*max(0.0,leg*sin(t*15.8));
			p.z += 0.099*leg*cos(t*15.8);
		} else if (joint > 92) {
			float side = joint == 93 ? 1.0 : -1.0;
			mat2 claw = turn(side*(0.42*prep-0.74*kick));
			vec2 pivot = vec2(side*0.47,0.39);
			p.xz = claw*(p.xz-pivot)+pivot;
			n.xz = claw*n.xz;
			p.x += side*(0.235*prep-0.48*kick);
			p.y += 0.296*prep;
			p.z += 0.45*kick;
		}
	} else if (joint < 110) {
		if (joint >= 102) {
			float side = joint == 102 ? 1.0 : -1.0;
			mat2 stick = turn(side*(0.17*sin(t*11.0)+1.65*prep+1.94*kick));
			p.xz = stick*(p.xz-vec2(side*0.44,0.0))+vec2(side*0.44,0.0);
			n.xz = stick*n.xz;
		}
		if (joint >= 101) {
			mat2 drum = turn(0.34*sin(t*7.4)*(1.0-prep));
			p.xz = drum*p.xz;
			n.xz = drum*n.xz;
			p.y += 0.061*sin(t*5.0)+0.122*prep-0.058*kick;
		}
	} else if (joint < 120) {
		if (joint == 114 || joint == 115) {
			float foot = joint == 114 ? 1.0 : -1.0;
			p.y += 0.158*max(0.0,foot*sin(t*11.1))*(1.0-prep);
			p.z += 0.232*foot*cos(t*11.1)*(1.0-prep);
		} else {
			if (joint >= 116) {
				mat2 spread = turn(0.115*sign(float(joint)-117.0)*(-prep+kick));
				p.xy = spread*(p.xy-vec2(0.0,1.24))+vec2(0.0,1.24);
				n.xy = spread*n.xy;
				mat2 sweep = turn(0.20*sin(t*3.6+float(joint)*1.7)-0.36*prep+0.21*kick);
				p.yz = sweep*(p.yz-vec2(1.24,-0.88))+vec2(1.24,-0.88);
				n.yz = sweep*n.yz;
			} else if (joint >= 111) {
				if (joint == 112 || joint == 113) p.z += 0.238*prep+0.109*cos(t*6.65);
				mat2 mask = turn(0.069*cos(t*4.8)-0.23*prep+0.31*kick);
				p.yz = mask*(p.yz-vec2(1.88,0.35))+vec2(1.88,0.35);
				n.yz = mask*n.yz;
			}
			p.y += 0.075*abs(sin(t*11.1))-0.112*prep;
		}
	} else if (joint < 130) {
		if (joint == 121) {
			mat2 roof = turn(t*0.50+1.57*prep);
			p.xz = roof*p.xz;
			n.xz = roof*n.xz;
			p.y += 0.248*prep;
		} else if (joint == 122 || joint == 123) {
			float side = joint == 122 ? 1.0 : -1.0;
			mat2 hammer = turn(-side*(1.08*prep-0.49*kick));
			vec2 pivot = vec2(side*1.67,1.0);
			p.xy = hammer*(p.xy-pivot)+pivot;
			n.xy = hammer*n.xy;
		} else if (joint == 124) p.z += 0.44*sin(t*6.33)+0.32*kick;
		p.y += 0.208+0.121*sin(t*4.5)+0.32*prep-0.19*kick;
	} else {
		float entry = 1.0-smoothstep(0.0,1.15,t);
		float beat = sin(t*4.4);
		float surge = status.y*(1.0-entry);
		float split = 1.0-abs(status.x-1.0);
		float eclipse = smoothstep(1.06,1.95,status.x);
		float shed = smoothstep(0.0,0.78,status.w);
		bool lantern = joint==142 || joint==143;
		if (joint == 132 || joint == 133 || joint>=150 || lantern) {
			float side = (joint == 132 || joint == 142 || (joint>=150 && joint<156)) ? 1.0 : -1.0;
			vec2 pivot = vec2(side*1.36,2.38);
			float sweep = 0.142*beat+0.362*prep-0.31*kick+0.42*surge-0.48*entry;
			sweep += 0.106*split-0.23*eclipse+0.35*shed;
			if (joint>=150) {
				// Each feather trails its neighbour, then breaks from the spar.
				float index = mod(float(joint-150),6.0);
				float lag = 0.093*sin(4.4*t-0.51*index)-0.052*index*eclipse;
				vec2 root = vec2(side*(2.542-0.171*index),2.709-0.114*index);
				mat2 fan = turn(side*(lag+0.42*entry+0.18*prep-shed*(0.23+index*0.29)));
				p.xy = fan*(p.xy-root)+root;
				n.xy = fan*n.xy;
				p += vec3(side*(3.71+0.41*index),2.94-0.85*index,-0.69*index)*shed;
				glow = 0.92+0.31*eclipse+0.43*max(0.0,sin(t*5.1-0.76*index));
			} else if (lantern) {
				vec2 hook = vec2(side*2.622,2.739);
				mat2 swing = turn(side*(0.21*sin(t*5.4)-0.81*sweep));
				p.xy = swing*(p.xy-hook)+hook;
				n.xy = swing*n.xy;
			}
			mat2 wings = turn(side*sweep);
			p.xy = wings*(p.xy-pivot)+pivot;
			n.xy = wings*n.xy;
			mat2 bank = turn(-side*(0.87*entry-0.19*prep+0.34*fold));
			p.xz = bank*(p.xz-vec2(pivot.x,0.14))+vec2(pivot.x,0.14);
			n.xz = bank*n.xz;
		} else if (joint == 131 || joint == 138) {
			if (joint == 138) p.y -= 0.18*prep+0.19*surge;
			mat2 head = turn(0.06*beat-0.164*prep+0.136*kick-0.36*surge+0.24*eclipse);
			p.yz = head*(p.yz-vec2(2.48,0.48))+vec2(2.48,0.48);
			n.yz = head*n.yz;
		} else if (joint>=134 && joint<=136) {
			float forward = joint==135 ? 1.0 : -1.0;
			p.z += forward*(0.115*beat+0.21*prep+0.25*eclipse);
			p.y += 0.19*entry+0.095*forward*beat;
		} else if (joint == 137) {
			p.y += 0.12*sin(t*4.4-p.z*1.4);
		} else if (joint >= 139) {
			// The bronze wheel opens into two crescents. On reassembly it
			// eclipses the sky; tilt it out of the player's projected path.
			float side = joint==139 ? -1.0 : 1.0;
			p -= vec3(0.0,2.981,-0.975);
			float arc = (0.18*sin(1.49*t)+0.31*prep)*(1.0-split)+0.059*side*split*beat;
			mat2 halo = turn(arc+0.46*entry+side*shed*0.4);
			float growth = (1.0+0.05*prep+0.12*surge+0.096*eclipse)*(1.0-0.32*fold);
			if (joint==141) {
				growth *= max(0.002,eclipse*(1.0-shed));
				hit = 0.0;
				flash = 0.0;
			} else {
				p.x += side*(0.87+0.13*beat)*split;
				growth += shed*1.72;
			}
			p.xy = halo*p.xy*growth;
			n.xy = halo*n.xy;
			mat2 tilt = turn(-0.56+1.17*fold);
			p.yz = tilt*p.yz;
			n.yz = tilt*n.yz;
			p += vec3(0.0,3.628-1.25*fold,-1.177+1.08*fold);
			glow = (0.87+0.11*beat+0.32*eclipse)*(1.0-0.51*fold);
		}
		p.y += 0.133+0.112*beat+0.24*prep+2.79*entry+0.68*surge;
	}
	// Keep the feet planted even on a hard hit.
	p.y *= 1.0 - hit * 0.105;
	p.x *= 1.0 + hit * 0.076;
	p.z -= 0.068 * hit * max(0.0, p.y);
	VERTEX = p;
	NORMAL = n;
	occlusion = mix(0.68, 1.0, smoothstep(0.0, giant ? 1.43 : 0.44, p.y));
	charge_light = glow*(1.0 + 1.24 * prep + 0.84 * kick + 0.18 * status.x);
}

void fragment() {
	vec3 enamel = pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4));
	float brass = step(0.47, enamel.g) * step(enamel.b, 0.18) * step(0.81, enamel.r);
	ALBEDO = mix(enamel * occlusion, vec3(1.0,0.62,0.34), 0.19 * flash);
	METALLIC = 0.12 + brass * 0.32;
	ROUGHNESS = 0.34 - brass * 0.12;
	float rim = pow(1.0 - max(0.0, dot(NORMAL, VIEW)), 3.0);
	ALBEDO = mix(ALBEDO,vec3(0.32,0.69,0.98),status.z*0.62);
	EMISSION = enamel * UV.y * charge_light + flash *
		(enamel * 0.81 + vec3(1.0,0.73,0.48) * (0.18 + rim));
	vec3 guard = UV.x>=130.0 && UV.x<200.0 ? vec3(1.0,0.41,0.084) : vec3(0.94,0.26,0.91);
	EMISSION += (0.10+rim)*status.y*guard + rim*status.z*vec3(0.16,0.66,1.0);
}
