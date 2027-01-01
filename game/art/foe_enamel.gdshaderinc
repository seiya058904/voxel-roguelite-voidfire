void fragment() {
	vec3 enamel = pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4));
	float brass = step(0.41, enamel.g) * step(enamel.b, 0.18) * step(0.81, enamel.r);
	ALBEDO = mix(enamel * occlusion, vec3(1.0,0.62,0.34), 0.19 * flash);
	METALLIC = 0.12 + brass * 0.32;
	ROUGHNESS = 0.34 - brass * 0.12;
#ifndef REGALIA
	// The patrol's gilt hardware, glazed enamel and fibrous silk/paper
	// share one pass. Colour alpha is data, never alpha blending.
	if (COLOR.a < 0.8) {
		bool metal = COLOR.a < 0.25;
		bool matte = COLOR.a > 0.52;
		METALLIC = metal ? 0.62 : (matte ? 0.015 : 0.055);
		ROUGHNESS = metal ? 0.265 : (matte ? 0.62 : 0.197);
	}
#endif
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW),0.0,1.0), 3.0);
	// Two broad reflected bands follow each facet, brightest on the
	// brow and shoulder. Keep the paper weave and undersides matte.
	vec3 mirror_dir = reflect(-VIEW,NORMAL);
	float strip = 1.0-smoothstep(0.041,0.187,abs(mirror_dir.y-0.32*mirror_dir.x-0.62));
	vec3 sky = mix(vec3(0.182,0.394,0.68),vec3(1.0,0.54,0.114),max(brass,METALLIC));
	float gloss = max(0.0,0.62-ROUGHNESS);
	ALBEDO = mix(ALBEDO,vec3(0.32,0.69,0.98),status.z*0.62);
	EMISSION = enamel * UV.y * charge_light + flash *
		(enamel * 0.81 + vec3(1.0,0.73,0.48) * (0.18 + rim));
	EMISSION += sky*gloss*occlusion*(0.428*rim+0.273*strip)*(1.0-status.z);
	vec3 guard = UV.x>=130.0 && UV.x<200.0 ? vec3(1.0,0.41,0.084) : vec3(0.94,0.26,0.91);
	if (UV.x>=600.0) guard = UV.x<660.0 ? vec3(1.0,0.31,0.03) : vec3(0.14,0.91,0.72);
#ifdef REGALIA
	if (UV.x>=720.0) guard = UV.x<780.0 ? vec3(0.08,0.73,1.0) : vec3(1.0,0.36,0.05);
	if (UV.x>=840.0) guard = vec3(0.79,0.14,1.0);
	if (UV.x>=840.0 && COLOR.a<0.23) {
		ALBEDO = enamel*0.17;
		METALLIC = 0.0;
		ROUGHNESS = 1.0;
		EMISSION = vec3(1.0,0.196,0.008)*rim*0.36;
	} else if (UV.x>=840.0 && COLOR.a<0.45) {
		vec3 local = enamel_at*vec3(5.6,5.1,6.13);
		float salt = dot(floor(local),vec3(0.359,0.837,0.451));
		float stars = fract(sin(salt)*311.41);
		float nebula = sin(local.y*0.534+0.357*local.z+0.284*sin(1.314*local.x)-motion.x*2.074);
		float light = smoothstep(0.928,1.0,stars)*(1.0+cos(4.146*motion.x+salt));
		EMISSION += vec3(0.184,0.053,0.616)*(0.183*nebula+rim+0.157)+vec3(1.0,0.67,0.967)*light;
		ROUGHNESS = 0.29;
	} else if (COLOR.a<0.7) {
		vec3 v = enamel_at*vec3(2.9,2.14,4.63);
		float split = dot(floor(v*1.427),vec3(0.179,0.32,0.721));
		float line = abs(fract(v.y + 0.547*v.x + 0.172*v.z + sin(split)*0.095)-0.5);
		float glint = pow(max(0.0,cos(v.y+v.z*0.74-4.91*motion.x)),14.0);
		float crest = (1.0-smoothstep(0.0,max(fwidth(line),0.022),line))*0.321;
		EMISSION += vec3(0.39,0.975,1.0)*(0.561*rim+0.513*glint+crest);
		ROUGHNESS = 0.16;
		METALLIC = 0.24;
	}
#endif
	EMISSION += (0.10+rim)*status.y*guard + rim*status.z*vec3(0.16,0.66,1.0);
	if (OUTPUT_IS_SRGB) ALBEDO = pow(max(ALBEDO,vec3(0.0)),vec3(0.53));
}
