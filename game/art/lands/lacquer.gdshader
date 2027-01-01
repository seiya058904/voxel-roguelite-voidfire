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
	vec3 q = abs(local);
	float edge = smoothstep(0.91,0.976,max(max(q.x,q.y)+q.z,q.x+q.y));
	float grain = sin(dot(local,vec3(92.4,0.93,2.1)))*0.013;
	float lip = 1.0-smoothstep(-0.49,-0.34,local.y);
	ALBEDO = pigment*(0.98+0.096*local.y+grain-0.14*lip) + edge*0.052;
	METALLIC = metal;
	SPECULAR = 0.32+0.17*metal;
	ROUGHNESS = 0.60 - 0.23*metal - 0.19*edge + grain;
	// Polished edges pick up a cool skylight even against warm lamps.
	float grazing = 1.0-clamp(dot(NORMAL,VIEW),0.0,1.0);
	EMISSION = pigment*heat*(1.0+local.y*0.24) + vec3(0.018,0.043,0.062)*edge*grazing*grazing;
}
