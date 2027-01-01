shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Voxel faces retain flat normals. A pair of studio strips is reflected in the
// bevels, so a moving weapon reads even when it crosses an unlit section.
varying vec3 local_pos;
instance uniform float pressure = 0.0;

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
	// Low contrast brushing only survives when a player inspects a gun.
	float grain = dot(local_pos,vec3(13.61,4.38,19.4));
	float brushed = (0.5-abs(fract(grain)-0.5))*(1.0-smoothstep(0.12,0.41,fwidth(grain)))*metal;
	float window = 1.0-step(0.7,COLOR.a);
	// A warm reflected horizon separates the brass bore lips from the
	// dark lining, even when the entire front cap faces away from the key.
	float horizon = 1.0-smoothstep(0.147,0.423,abs(r.y-0.2*r.x+0.213));
	ALBEDO = base * raised * mix(vec3(1.0),vec3(1.1,0.87,0.72),brass);
	METALLIC = 0.073+0.34*metal+0.15*brass;
	ROUGHNESS = 0.34+0.069*iron-0.112*brass-0.066*pearl+brushed*0.167;
	SPECULAR = 0.43+0.105*brass;
	EMISSION = rim*fresnel*(0.26+0.18*metal)+band*(0.037+0.101*metal)*(softbox+strip*0.78)
			+brass*base*(0.088+0.186*softbox)
			+vec3(1.0,0.552,0.107)*brass*horizon*(OUTPUT_IS_SRGB ? 0.179 : 0.104)
			+window*base*(0.556+1.54*pressure);
	if (OUTPUT_IS_SRGB) ALBEDO = pow(max(ALBEDO,vec3(0.0)),vec3(0.53));
}
