shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

instance uniform float seconds = 0.0;
uniform bool gate = false;
varying vec3 local_point;

void vertex() {
	local_point = VERTEX;
}

void fragment() {
	vec3 eye = reflect(-VIEW,NORMAL);
	float rim = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),2.4);
	if (gate) {
		vec2 q = (local_point.xy-vec2(0.0,0.186))*3.12;
		float r = length(q);
		float angle = atan(q.y,q.x+0.0001);
		float ripple = 0.5+0.5*sin(29.1*r+3.0*angle+seconds*5.9);
		float current = 0.5+0.5*sin(r*21.0-seconds*4.41+sin(angle*4.0)*0.931);
		float edge = smoothstep(0.72,1.0,r);
		float pin = 1.0-smoothstep(0.051,0.194,r);
		ALBEDO = vec3(0.002,0.007,0.051);
		EMISSION = vec3(0.017,0.371,0.871)*(0.41*current+0.73*pow(ripple,3.0)+1.36*edge+2.51*pin);
	} else {
		vec3 p = local_point*3.28;
		float angle = atan(p.z,p.x+0.0001);
		float noise = fract(sin(dot(floor(vec2(angle*9.0,p.y*27.0+seconds*6.71)),vec2(93.1,56.1)))*6324.212);
		float height = p.y-0.561*sin(seconds*1.73);
		float sand = max(1.0-smoothstep(-0.1,0.08,height),1.0-smoothstep(0.093,0.141,abs(p.y)));
		float meniscus = 1.0-smoothstep(0.02,0.081,abs(height));
		float facet = smoothstep(0.611,0.89,eye.y-eye.x*0.49);
		float spark = pow(noise,6.51);
		vec3 crystal = vec3(0.033,0.016,0.126)+vec3(0.23,0.081,0.473)*max(0.0,eye.y);
		vec3 pigment = vec3(0.48+noise*0.36,0.01,0.72);
		ALBEDO = mix(crystal,pigment,sand);
		EMISSION = vec3(0.21,0.55,1.2)*(0.75*rim+0.47*facet)+vec3(1.17,0.69,2.0)*(spark*(0.236+0.46*sand)+meniscus);
	}
	METALLIC = 0.146;
	ROUGHNESS = 0.184;
}
