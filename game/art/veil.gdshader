shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform float clock;
uniform vec3 ray_tint;
uniform float intensity = 1.0;

void fragment() {
	vec2 q = UV;
	float x = q.x-q.y*0.43 + 0.005*sin(clock*0.47);
	float side = smoothstep(0.0,0.18,q.x)*(1.0-smoothstep(0.78,1.0,q.x));
	float source = smoothstep(0.0,0.12,q.y)*(1.0-smoothstep(0.4,0.99,q.y));
	float light = exp(-abs(x-0.23)*26.0)+exp(-abs(x-0.285)*119.0)*0.81;
	light += exp(-abs(x-0.33)*45.0)*0.39+exp(-abs(x-0.473)*17.0)*0.59;
	light *= 0.83 + 0.049*sin(clock*0.94+x*157.0)+0.061*cos(clock*0.73+x*341.0);
	float grain = fract(sin(dot(floor(q*vec2(1400.0,600.0)),vec2(12.9898,78.233)))*43758.5453);
	float mist = exp(-abs(q.y-0.76+0.019*sin(clock*0.76+q.x*21.0))*10.3)*(0.69+0.31*sin(q.x*17.2+0.52*clock));
	ALBEDO = ray_tint*light*source + vec3(0.072,0.097,0.132)*mist;
	ALPHA = intensity*side*(0.93+grain*0.07);
}
