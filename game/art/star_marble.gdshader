shader_type spatial;
// Blue glass with a faceted silhouette, a concave inner horizon and a pearl
// painted into the lower hemisphere. Opaque core avoids transparent sorting.
varying vec3 surface;
void vertex() {
	surface = normalize(VERTEX);
}
void fragment() {
	vec3 n = normalize(mix(NORMAL,mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*surface,0.72));
	vec3 r = reflect(-VIEW,n);
	float fresnel = pow(1.0-max(0.0,dot(VIEW,n)),2.71);
	float high = smoothstep(-0.24,0.61,r.y-0.18*r.x);
	float glaze = smoothstep(0.78,0.94,r.y-0.342*r.x);
	float pin = smoothstep(0.9,0.99,dot(normalize(vec3(0.81,0.37,0.535)),r));
	float spark = 1.0-smoothstep(0.087,0.493,length(n.xy-vec2(-0.11,-0.39)));
	float ring = 1.0-smoothstep(0.028,0.173,abs(n.y+0.34+0.22*sin(n.x*4.2+surface.x)));
	vec3 body = mix(vec3(0.034,0.019,0.132),vec3(0.127,0.433,0.914),high);
	ALBEDO = body;
	NORMAL = n;
	METALLIC = 0.42;
	ROUGHNESS = 0.215;
	EMISSION = body*0.43+vec3(0.07,0.825,0.974)*(spark*1.37+fresnel+ring*0.28)
		+vec3(0.574,0.29,0.546)*ring*high+vec3(0.87,0.92,1.0)*(glaze*1.75+pin);
}
