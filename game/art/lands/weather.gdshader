shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float clock;
uniform int district;
varying vec3 glint;

void vertex() {
	float seed = INSTANCE_CUSTOM.r;
	float t = fract(clock*INSTANCE_CUSTOM.g+seed);
	float orbit = INSTANCE_CUSTOM.b*6.283;
	float size = INSTANCE_CUSTOM.a;
	float h = sin(3.14159*t);
	vec3 v = VERTEX;
	vec2 axis = vec2(cos(orbit+t*PI),sin(orbit+t*PI));
	v.xz = mat2(axis,vec2(-axis.y,axis.x))*v.xz;
	vec3 path = vec3(0);
	if (district==1) {
		path = vec3(0.51*sin(t*5.0+orbit),t*4.62,0.42*cos(t*6.13));
		v.y *= 1.78+1.31*seed;
		glint = mix(vec3(1.92,0.107,0.009),vec3(3.27,1.11,0.059),seed)*h;
	} else if (district==2) {
		path = vec3(sin(t*4.93+orbit),0.29+t*3.09,cos(t*6.7));
		glint = mix(vec3(0.187,1.8,0.87),vec3(1.8,1.61,0.138),seed)*(0.7+0.32*sin(17.0*t));
	} else if (district==3) {
		path = vec3(3.8*t+sin(8.0*t+orbit)*0.39,6.27*(1.0-t),1.33*t);
		glint = vec3(0.676,0.826,1.09)*h;
	} else if (district==4) {
		path = vec3(-4.2*t+0.67*sin(orbit+t*9.0),4.97*(1.0-t),0.51*cos(orbit+t*7.0));
		v.z *= 1.82;
		glint = vec3(1.63,0.28,0.47)*h;
	} else {
		path = vec3(0.19*sin(orbit+t*5.8),4.18*t,0.32*cos(orbit+6.4*t));
		glint = mix(vec3(0.249,0.139,1.31),vec3(1.09,0.21,0.941),seed)*h;
	}
	// A common gust passes through the foreground in waves. The individual
	// district trajectories still carry the sparks, pollen, snow and petals.
	float gust = sin(clock*0.92+MODEL_MATRIX[3].x*0.24+MODEL_MATRIX[3].z*0.12);
	path.xz += vec2(0.42,0.19)*gust*h*(0.37+seed);
	VERTEX = v*(size*sqrt(max(h,0.0)))+path;
}

void fragment() {
	ALBEDO = glint;
}
