shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Both caustics and mechanical motion use simulation time. The depth tint
// prevents the fish from sharing the brightness range of collectible energy.
uniform float clock;
uniform vec2 eclipse;
varying vec3 pos;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
	float lit = 0.5+0.5*sin(pos.x*3.3+clock*1.1+sin(pos.z*3.4+clock*0.69));
	float bars = pow(lit,4.0);
	float depth = smoothstep(-2.35,-0.25,pos.y);
	vec3 lacquer = pow(COLOR.rgb,vec3(2.2));
	float glint = dot(lacquer,vec3(0.33));
	ALBEDO = lacquer * vec3(0.94,0.84,0.83)*(0.32+0.48*depth+0.11*bars);
	METALLIC = 0.29;
	ROUGHNESS = 0.39;
	SPECULAR = 0.24;
	EMISSION = (vec3(0.004,0.023,0.049) + lacquer*(0.21+0.136*bars)*depth
		+vec3(0.018,0.168,0.189)*glint*bars)*(1.0-eclipse.x*0.67);
	if (OUTPUT_IS_SRGB) {
		ALBEDO = pow(ALBEDO,vec3(0.50));
		EMISSION = pow(EMISSION,vec3(0.58));
	}
}
