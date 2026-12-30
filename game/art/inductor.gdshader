shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform vec2 bounds;
varying flat vec4 shot;
varying vec2 ground;

void vertex() {
	shot = INSTANCE_CUSTOM;
	ground = (MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
}

float stroke(float d, float w, float aa) {
	return 1.0-smoothstep(w-aa,w+aa,abs(d));
}

void fragment() {
	if (abs(ground.x)>bounds.x || abs(ground.y)>bounds.y) discard;
	vec2 p = 2.0*UV-1.0;
	float r = length(p);
	float angle = atan(p.x,p.y+0.00001);
	float aa = clamp(fwidth(r)*0.61,0.009,0.098);
	float t = shot.x;
	float hot = shot.y;
	float tier = shot.z;
	float emphasis = 0.54+0.43*shot.w;
	float decay = (1.0-t)*(1.0-t);
	float rim = 0.45+tier*0.104;
	float radius = rim+0.225*(1.0-decay);
	float gates = smoothstep(-0.52,-0.24,cos(angle*4.0+0.21));
	float crescent = smoothstep(-0.42,0.79,p.y);
	float arc = stroke(r-radius,0.024,aa)*gates;
	float tooth = pow(max(0.0,cos(16.0*angle)),9.0);
	float teeth = tooth*stroke(r-radius-0.062,0.041,aa);
	float facet = abs(p.x)+abs(abs(p.y)-radius);
	float diamond = stroke(facet-0.139,0.024,aa);
	float contact = 0.14*exp(-142.0*pow(abs(r-rim),2.0))*gates;
	vec3 brass = vec3(1.0,0.631,0.167);
	vec3 cloud = vec3(0.068,0.954,0.881);
	vec3 tone = mix(cloud,brass,0.54+tier*0.44);
	tone = mix(tone,COLOR.rgb,0.243);
	vec3 color = tone*emphasis*(arc+diamond*(0.365+0.739*tier)+teeth*tier*0.591)
		*(0.41+crescent*0.89)*decay;
	color += cloud*(stroke(r-rim,0.015,aa)*crescent+contact)*hot*0.59;
	color += brass*0.106*exp(-14.0*r*r)*decay;
	ALBEDO = color;
	ALPHA = 0.81;
}
