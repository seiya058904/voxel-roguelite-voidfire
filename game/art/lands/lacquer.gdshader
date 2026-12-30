shader_type spatial;

varying float heat;
varying float metal;
varying vec3 local;
varying vec3 pigment;

void vertex() {
	heat = INSTANCE_CUSTOM.r;
	metal = INSTANCE_CUSTOM.g;
	local = VERTEX;
	pigment = pow(max(COLOR.rgb,vec3(0.0)),vec3(2.2));
}

void fragment() {
	float edge = smoothstep(0.94,0.981,max(abs(local.x)+abs(local.z),abs(local.y)+abs(local.z)));
	float grain = sin(dot(local,vec3(112.4,0.93,2.1)))*0.017;
	ALBEDO = pigment*(0.98+0.045*local.y+grain) + edge*0.047;
	METALLIC = metal;
	SPECULAR = 0.32+0.17*metal;
	ROUGHNESS = 0.60 - 0.23*metal - 0.19*edge + grain;
	EMISSION = pigment*heat*(1.0+local.y*0.24);
}
