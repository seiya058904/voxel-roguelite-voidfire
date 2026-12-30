shader_type spatial;

// UV.x = socket index (1..6, 0 is the hub). UV.y identifies an inlay.
instance uniform vec4 drive = vec4(1.0,0.0,0.0,0.0);

instance uniform vec3 salvo_left = vec3(0.0);
instance uniform vec3 salvo_right = vec3(0.0);

float gate(float i) {
	if (i<0.5) return 0.0;
	if (i<3.5) return salvo_left[int(i-0.5)];
	return salvo_right[clamp(int(i-3.5),0,2)];
}

void vertex() {
	vec3 p = VERTEX;
	if(UV.x>0.0) {
		float angle = (UV.x-1.0)*1.04719755;
		p.xy += vec2(-sin(angle),cos(angle)) * drive.y*0.047;
		p.z -= drive.y*0.042+gate(UV.x)*0.023;
	}
	VERTEX = p;
}

void fragment() {
	vec3 paint = pow(COLOR.rgb,vec3(2.2));
	float active_cell = step(UV.x,drive.x);
	float hot = clamp(drive.z,0.0,1.0);
	float on = UV.y * active_cell;
	float brass = step(0.141,paint.g)*(1.0-UV.y);
	float rim = pow(1.0-clamp(dot(VIEW,NORMAL),0.0,1.0),3.0);
	vec3 charge = mix(vec3(0.013,0.945,0.78),vec3(0.81,1.0,0.827),hot);
	float discharge = gate(UV.x);
	charge = mix(charge,vec3(1.0,0.624,0.084),discharge);
	ALBEDO = mix(paint, mix(vec3(0.021,0.034,0.047),charge,active_cell), UV.y);
	ROUGHNESS = mix(0.439,0.245,brass);
	METALLIC = mix(0.21,0.55,brass);
	EMISSION = charge*on*(1.23 + 1.93*hot + 0.251*drive.y + 1.68*discharge) + rim*brass*vec3(0.631,0.305,0.055)
		+ vec3(0.68,0.097,0.03)*drive.w;
}
