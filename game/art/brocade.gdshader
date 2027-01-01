shader_type spatial;
render_mode cull_disabled;

// A closed moving centreline shared by both hems and the tassel.
// The cross section twists about its tangent as the fabric changes direction.
uniform vec3 seam[19];
uniform vec3 crossways[19];
uniform vec3 short_seam[14];
varying float short_end;

void vertex() {
	short_end = step(1.5,UV.x);
	UV.x -= 2.0*short_end;
	int k = int(round(UV.x * mix(18.0,13.0,short_end)));
	vec3 along = normalize(seam[min(k+1,18)]-seam[max(k-1,0)]);
	vec3 center = seam[k];
	vec3 wide = crossways[k];
	if (short_end>0.5) {
		center = short_seam[k];
		along = normalize(short_seam[min(k+1,13)]-short_seam[max(k-1,0)]);
		wide = normalize(wide-along*dot(wide,along));
	}
	vec3 front = normalize(cross(along,wide));
	VERTEX = center + wide*VERTEX.y + front*VERTEX.z;
	NORMAL = normalize(front*NORMAL.z + wide*NORMAL.y);
}

float curl(vec2 p, float r) {
	float dist = abs(length(p)-r);
	dist = max(dist,min(-p.y,-p.x));
	return dist;
}

void fragment() {
	vec2 p = (UV - vec2(0.816,0.53))*vec2(5.6,1.0);
	float embroidery = min(curl(p-vec2(0.06,0.062),0.161),curl(p-vec2(-0.204,-0.038),0.124));
	embroidery = min(embroidery,curl(vec2(-p.x,p.y)+vec2(0.324,0.056),0.112));
	embroidery = min(embroidery,length(vec2(max(abs(p.x-0.052)-0.267,0.0),p.y+0.121)));
	embroidery = min(embroidery,length(p-vec2(0.224,-0.134))-0.023);
	float edge = min(UV.y,1.0-UV.y);
	if (short_end>0.5) {
		vec2 knot = abs((UV-vec2(0.793,0.5))*vec2(4.4,1.0));
		embroidery = min(abs(knot.x+knot.y-0.209),abs(0.92-UV.x)*4.4);
	}
	float filigree = min(embroidery-0.024, min(abs(edge-0.076)-0.024,(0.992-UV.x)*5.6));
	float aa = clamp(fwidth(filigree)*0.61,0.004,0.09);
	float gilt = 1.0-smoothstep(-aa,aa,filigree);
	gilt *= 1.0-smoothstep(0.066,0.18,fwidth(UV.y));
	vec3 dye = mix(vec3(0.281,0.0017,0.012), vec3(0.913,0.016,0.055),
		0.65+0.28*sin(5.6*UV.y+UV.x*3.54)+0.07*cos(47.0*UV.y));
	dye *= 1.0-short_end*0.19;
	float velvet = 1.0-clamp(dot(VIEW,NORMAL),0.0,1.0);
	vec3 silk = vec3(1.0,0.537,0.047);
	ALBEDO = mix(dye,silk,gilt);
	METALLIC = mix(0.028,0.302,gilt);
	ROUGHNESS = mix(0.691,0.389,gilt);
	EMISSION = vec3(0.244,0.014,0.029)*pow(velvet,2.8) + silk*gilt*0.478 + dye*0.099;
	if (OUTPUT_IS_SRGB) ALBEDO = pow(max(ALBEDO,vec3(0.0)),vec3(0.53));
}
