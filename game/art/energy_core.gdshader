shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Solid, faceted envelopes avoid sorting the prism, liquid and its pot against
// the world. Surface motion is driven by pose, so pause holds the meniscus.
instance uniform float stir = 0.0;
uniform bool flask = false;
varying vec3 local_point;
varying vec3 axis;

void vertex() {
	local_point = VERTEX;
	axis = NORMAL;
}

void fragment() {
	float rim = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),2.5);
	vec3 eye = reflect(-VIEW,NORMAL);
	if (flask) {
		vec3 p = local_point*2.5;
		float height = p.y+sin(p.x*3.6+stir)*0.073+0.037*cos(p.z*4.6-stir);
		// Light catches both the cut surface of the liquid and its far meniscus.
		float top = 1.0-smoothstep(0.024,0.065,abs(height-0.118));
		float fill = 1.0-smoothstep(0.07,0.14,height);
		vec3 glass = vec3(0.063,0.192,0.238)+0.151*max(0.0,eye.y);
		vec3 dye = mix(vec3(0.005,0.082,0.033),vec3(0.026,0.766,0.139),clamp(0.83-height,0.0,1.0));
		dye += vec3(0.021,0.39,0.115)*max(0.0,cos(7.1*p.x+2.3*p.z));
		float highlight = smoothstep(0.75,0.93,eye.y-0.5*eye.x);
		float sip = (1.0-smoothstep(0.0,0.07,abs(eye.x-0.312)))*smoothstep(-0.44,0.65,p.y);
		vec2 bubbles = vec2(3.2*p.x+1.6*p.z,2.37*p.y);
		float cell = fract(sin(floor(bubbles.x)*14.13+1.7)*857.391);
		bubbles.y += cell*1.63-stir*(0.37+cell*0.26);
		bubbles.x += 0.078*sin(stir*1.51+p.z*8.3);
		vec2 tiny = fract(bubbles)-0.5;
		float radius = 0.085+cell*0.136;
		float bubble = 1.0-smoothstep(0.022,0.072,abs(length(tiny)-radius));
		bubble += 0.92*(1.0-smoothstep(0.015,0.069,length(tiny+vec2(radius*0.346,-radius*0.37))));
		ALBEDO = mix(glass,dye,fill);
		EMISSION = 0.147*dye*fill+vec3(0.379,1.14,0.67)*(top+0.364*bubble*fill)
			+vec3(0.661,0.908,0.988)*(highlight+0.82*sip+rim*0.72);
	} else {
		float side = dot(normalize(eye+vec3(0.2,0.5,0.18)),vec3(3.21,-1.74,1.81));
		side += local_point.y*6.3 + local_point.x*3.9 + 2.58*abs(local_point.x+local_point.y);
		vec3 band = 0.5+0.5*cos(vec3(0.0,2.094,4.189)+side+vec3(axis.y*0.68)+stir*0.197);
		float stripe = abs(sin(side*2.1+stir*0.27));
		vec3 glaze = vec3(0.056,0.054,0.181)+band*vec3(0.91,0.791,0.92);
		ALBEDO = glaze;
		EMISSION = glaze*(0.21+0.311*stripe)+vec3(0.52,0.73,1.9)*(rim+0.66*pow(stripe,13.0));
	}
	METALLIC = 0.219;
	ROUGHNESS = 0.197;
}
