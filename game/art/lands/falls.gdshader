shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;
uniform float clock;
void fragment(){
	float stream = floor(UV.x*21.0);
	float h = fract(sin(stream*15.71)*413.71);
	float band = fract(UV.y*3.7-clock*(0.51+h*0.4)+h*3.46);
	float strand = smoothstep(0.62,1.0,band);
	ALBEDO = mix(vec3(0.016,0.21,0.23),vec3(0.28,0.73,0.69),strand*0.57+0.35*h);
	ALPHA = smoothstep(0.0,0.26,min(UV.x,1.0-UV.x))*(0.37+0.59*h);
}
