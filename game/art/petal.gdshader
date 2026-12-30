shader_type spatial;
render_mode cull_disabled;
uniform float clock;
uniform bool close = false;
varying float lightness;
varying float life;
void vertex(){
	float seed = INSTANCE_CUSTOM.w;
	float t = clock*(0.066+seed*0.034) + INSTANCE_CUSTOM.x;
	life = fract(t);
	float a = life*TAU;
	float flutter = sin(a*4.0+seed*77.0);
	float breeze = sin(a*2.0+seed*19.0);
	float f = smoothstep(0.0,0.057,life)*(1.0-smoothstep(0.91,1.0,life));
	float altitude = 1.0-smoothstep(0.0,0.65,life);
	float roll = (a*3.0+seed*16.0+flutter*0.67) * altitude;
	mat2 rotation = mat2(vec2(cos(roll),sin(roll)),vec2(-sin(roll),cos(roll)));
	VERTEX.xy = rotation*VERTEX.xy;
	NORMAL.xy = rotation*NORMAL.xy;
	VERTEX *= f;
	float height = INSTANCE_CUSTOM.y;
	float drift = close?0.46:1.0;
	VERTEX.y += (height+0.34*flutter)*altitude+0.036;
	VERTEX.x += drift*(min(life,0.67)*6.0+(breeze*1.11+flutter*0.24)*altitude);
	VERTEX.z += drift*(1.04*cos(a+seed*11.0)+0.56*flutter)*altitude;
	lightness = 0.12 + seed*0.33 + altitude*0.14;
}
void fragment(){
	ALBEDO = mix(vec3(0.61,0.079,0.121),vec3(0.96,0.41,0.45),lightness);
	ROUGHNESS = 0.69;
	EMISSION = vec3(0.56,0.063,0.066)*lightness*lightness;
}
