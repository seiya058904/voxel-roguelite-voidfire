shader_type spatial;
render_mode unshaded;
#include "../inlay.gdshaderinc"
varying vec3 p;
varying vec3 tone;
varying float id;
void vertex() {
	p = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	id = INSTANCE_CUSTOM.r;
	tone = pow(COLOR.rgb,vec3(2.2));
}
void fragment() {
	vec2 cell = vec2(p.x+p.z,p.y)*vec2(2.03,1.51);
	vec2 roll = floor(cell);
	float noise = plate_id(roll);
	float lit = smoothstep(0.42,0.79,noise)*step(0.18,plate_id(vec2(roll.y,0.14)));
	vec2 uv = abs(fract(cell)-0.5);
	float pane = 1.0-smoothstep(0.21,0.32,max(uv.x,uv.y*1.29));
	vec3 shade = mix(vec3(0.142,0.609,0.84),vec3(1.54,0.544,0.259),plate_id(roll+7.35));
	ALBEDO = tone+shade*pane*lit*(0.37+1.64*id);
}
