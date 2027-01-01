shader_type spatial;

// Panda only. Preserve the lacquer colours while separating the response of
// warm fur, wool, brass and enamel. The soft two-tone rim follows the view.
uniform float hit;
varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec3 dye = pow(COLOR.rgb, vec3(2.2));
	float pale = smoothstep(0.53, 0.89, dye.b);
	float brass = smoothstep(0.182,0.355,dye.g) * step(dye.b,0.065);
	float red = smoothstep(0.241,0.675,dye.r) * step(dye.g,0.134);
	// Soot-blue armour catches a broad reflection from the shopfront.
	// Leave the deeper ink around the eyes and under the chin unlit.
	float value = max(dye.r,max(dye.g,dye.b));
	float slate = smoothstep(0.009,0.031,value)*(1.0-smoothstep(0.042,0.1,value));
	// A folded silk chevron woven into the dyed panels. The weave fades
	// before it can alias into stripes at normal battle distance.
	float thread = (local_pos.y+0.53*abs(local_pos.x)+0.33*local_pos.z)*6.4;
	float weave = (1.0-smoothstep(0.04,0.18,abs(fract(thread)-0.5)))
		* (1.0-smoothstep(0.09,0.29,fwidth(thread)))*red;
	float raised = smoothstep(-0.11,1.05,local_pos.y);
	vec3 fibre = mix(vec3(0.86,0.82,0.963),vec3(1.021,0.996,0.987),raised);
	dye *= mix(vec3(1.0),fibre,pale);
	dye *= 1.0 + red * (0.035 + NORMAL.y * 0.195) - weave*0.135;
	vec3 edge = mix(vec3(0.441,0.052,0.029),vec3(0.015,0.294,0.378),smoothstep(-0.61,0.51,NORMAL.x));
	float rim = 1.0 - clamp(dot(VIEW,NORMAL),0.0,1.0);
	float rim_light = pow(rim,4.217) * smoothstep(-0.127,0.38,NORMAL.y+0.371);
	ALBEDO = mix(dye,vec3(1.0,0.724,0.559),hit*0.451);
	METALLIC = mix(0.027,0.419,brass);
	SPECULAR = mix(0.216,0.482,brass);
	ROUGHNESS = 0.468 + 0.264*pale - 0.214*brass - 0.093*weave;
	vec3 reflected = reflect(-VIEW,NORMAL);
	float bounce = smoothstep(0.2,0.87,reflected.y);
	float pane = 1.0-smoothstep(0.124,0.514,abs(reflected.y-0.29*reflected.x+0.231));
	vec3 lantern = mix(vec3(0.69,0.28,0.194),vec3(0.188,0.433,0.81),smoothstep(-0.68,0.09,reflected.x));
	EMISSION = edge * rim_light + vec3(1.25,0.231,0.063) * hit * hit
		+ vec3(0.388,0.188,0.038)*brass*bounce
		+ lantern*slate*(0.28+0.39*pane+0.17*bounce)*(OUTPUT_IS_SRGB ? 0.19 : 0.068);
	if (OUTPUT_IS_SRGB) ALBEDO = pow(max(ALBEDO,vec3(0.0)),vec3(0.53));
}
