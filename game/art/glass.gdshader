shader_type spatial;
render_mode unshaded, depth_draw_never, blend_mix;

#include "inlay.gdshaderinc"
varying vec2 deck;

void vertex() {
	deck = VERTEX.xz;
}

void fragment() {
	vec2 p = deck;
	float cut = aperture(p);
	if (cut > 0.015) { discard; }
	vec2 ripple = p*vec2(1.51,3.13) + vec2(clock*0.18,0.0);
	float r = stone_noise(ripple);
	float n = stone_noise(p*vec2(4.0,7.0)+r*0.6 - vec2(0.0,clock*0.29));
	float caustic = 1.0 - smoothstep(0.005,0.12,abs(r*0.8+n*0.26-0.55));
	float edge = exp(1.52*cut);
	float pane = abs(mod(p.x+1.50,3.0)-1.50);
	float rivet = band(pane,0.013,0.019)*smoothstep(3.9,5.0,abs(p.x));
	float spec = smoothstep(0.42,0.98,cos(p.x*2.36+p.y*1.38+0.29*r+0.65*sin(p.y*0.41))*0.5+0.5);
	float drift = sin(p.x*1.63+clock*0.72+2.2*r)+sin(p.y*3.4-clock*0.53+n);
	float glint = band(drift-0.45,0.042,0.073)*(0.37+0.63*spec);
	vec3 tint = vec3(0.006,0.044,0.081)+vec3(0.005,0.122,0.164)*edge;
	tint += vec3(0.013,0.049,0.051)*caustic * (0.33+edge+spec);
	tint += vec3(0.041,0.079,0.099)*pow(spec,3.0)*(0.16+0.42*n);
	tint += vec3(0.068,0.116,0.168)*rivet;
	tint += vec3(0.071,0.175,0.244)*band(cut+0.064,0.024,0.023);
	if (district==1) {
		tint = vec3(0.047,0.017,0.037)+vec3(0.11,0.023,0.006)*edge+vec3(0.14,0.096,0.067)*rivet;
	} else if (district==2) {
		tint = vec3(0.004,0.055,0.045)+vec3(0.009,0.091,0.042)*(caustic+edge);
		rivet = 0.0;
	} else if (district==4) {
		tint = vec3(0.017,0.026,0.073)+vec3(0.071,0.014,0.086)*edge+vec3(0.043,0.074,0.13)*rivet;
	} else if (district==5) {
		tint = vec3(0.021,0.007,0.056)+vec3(0.089,0.023,0.127)*(edge+spec*0.41);
		rivet = 0.0;
	}
	if (district==0 || district==2) {
		tint += vec3(0.063,0.32,0.39)*(glint+0.19*caustic)*smoothstep(0.0,0.42,-cut);
	}
	ALBEDO = mix(tint, vec3(0.057,0.014,0.079),eclipse.x*0.72);
	if (OUTPUT_IS_SRGB) ALBEDO = pow(ALBEDO,vec3(0.48));
	ALPHA = 0.31 + edge*0.13 + rivet*0.21;
}
