shader_type spatial;

varying float heat;
varying float metal;
varying vec3 local;
varying vec3 pigment;

void vertex() {
	heat = INSTANCE_CUSTOM.r;
	metal = INSTANCE_CUSTOM.g;
	local = VERTEX;
	pigment = COLOR.rgb;
	if (OUTPUT_IS_SRGB) pigment = pow(max(pigment,vec3(0.0)),vec3(1.0/2.2));
}

void fragment() {
	float edge = smoothstep(0.94,0.981,max(abs(local.x)+abs(local.z),abs(local.y)+abs(local.z)));
	float grain = sin(dot(local,vec3(112.4,0.93,2.1)))*0.017;
	ALBEDO = pigment*(0.98+0.045*local.y+grain) + edge*0.047;
	METALLIC = metal;
	SPECULAR = 0.32+0.17*metal;
	ROUGHNESS = 0.60 - 0.23*metal - 0.19*edge + grain;
	// Polished edges pick up a cool skylight even against warm lamps.
	float grazing = 1.0-clamp(dot(NORMAL,VIEW),0.0,1.0);
	EMISSION = pigment*heat*(1.0+local.y*0.24) + vec3(0.018,0.043,0.062)*edge*grazing*grazing;
}
