shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Voxel faces retain flat normals. A pair of studio strips is reflected in the
// bevels, so a moving weapon reads even when it crosses an unlit section.
varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	float brass = smoothstep(0.32,0.57,base.r) * smoothstep(0.09,0.24,base.g) * (1.0-smoothstep(0.093,0.155,base.b));
	float pearl = smoothstep(0.43,0.72,base.b) * smoothstep(0.34,0.63,base.r);
	float iron = 1.0-smoothstep(0.091,0.23,max(max(base.r,base.g),base.b));
	float metal = max(max(iron,brass),pearl*0.74);
	vec3 r = reflect(-VIEW,NORMAL);
	float softbox = smoothstep(0.48,0.89,r.y+0.267*r.x);
	float strip = 1.0-smoothstep(0.026,0.125,abs(r.x-0.41*r.y+0.51));
	float fresnel = pow(1.0-clamp(dot(VIEW,NORMAL),0.0,1.0),3.1);
	float fall = smoothstep(-0.38,0.41,local_pos.y);
	vec3 rim = mix(vec3(0.63,0.297,0.08),vec3(0.19,0.504,0.81),smoothstep(-0.56,0.21,NORMAL.x));
	vec3 band = mix(vec3(0.69,0.81,1.0),vec3(1.0,0.674,0.237),brass);
	float raised = (0.88+0.21*fall) * (0.974+0.113*NORMAL.y);
	ALBEDO = base * raised * mix(vec3(1.0),vec3(1.1,0.87,0.72),brass);
	METALLIC = 0.073+0.34*metal+0.15*brass;
	ROUGHNESS = 0.34+0.069*iron-0.112*brass-0.066*pearl;
	SPECULAR = 0.43+0.105*brass;
	EMISSION = rim*fresnel*(0.26+0.18*metal)+band*(0.037+0.101*metal)*(softbox+strip*0.78)
			+brass*base*(0.088+0.186*softbox);
}
