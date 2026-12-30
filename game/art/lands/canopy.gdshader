shader_type spatial;
render_mode depth_draw_never;
uniform float clock;
void fragment(){
	float edge = pow(1.0-max(dot(NORMAL,VIEW),0.0),2.2);
	float band = 0.5+0.5*sin((UV.y+clock*0.17)*19.3);
	ALBEDO = vec3(0.014,0.24,0.179);
	EMISSION = vec3(0.054,0.91,0.78)*(edge*1.61+band*0.47);
	ROUGHNESS = 0.21;
	ALPHA = clamp(0.31+0.48*edge,0.0,1.0);
}
