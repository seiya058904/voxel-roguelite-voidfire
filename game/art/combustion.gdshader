shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;

uniform vec3 hero;
varying flat vec4 data;
varying vec2 offset;
varying vec4 coal;
varying float opacity;

mat2 roll(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat2(vec2(c,s),vec2(-s,c));
}

void vertex() {
	// The clock comes from combat. Pausing never advances the cooling curve.
	data = INSTANCE_CUSTOM;
	float t = data.x;
	float form = data.y;
	float seed = data.z;
	float tier = UV.x;
	float id = UV.y;
	float wobble = sin(id*27.41+tier*4.73+seed);
	vec2 arm = UV2;
	vec3 p = VERTEX;
	float h = 0.0;
	float ridges = 0.0;
	float rim = 0.0;
	opacity = 1.0;
	if (form>6.5) {
		// A chip has a flight, a thin folded back and a flash along its ridge.
		// data.z follows Build.Impact. Change the silhouette with the material.
		float flight = 1.0-pow(1.0-t,3.0);
		float size = (0.29+0.22*tier+0.12*wobble)*(1.0-t*t);
		float width = 0.70;
		float sweep = 0.33*wobble*t;
		vec2 axis = arm;
		if (seed>0.5 && seed<1.5) {
			width = 1.35; // broad ice facets
			size *= 1.27;
		} else if (seed>1.5 && seed<2.5) {
			width = 0.44;
			size *= 1.46;
			sweep += floor(t*3.21)*0.127*wobble;
		} else if (seed>2.5 && seed<3.5) {
			width = 0.83;
			axis.y += 0.51*flight;
		} else if (seed>3.5 && seed<4.5) {
			axis.y *= 0.52;
			size *= 1.17;
		} else if (seed>4.5) {
			axis = vec2(arm.y,-arm.x);
			width = 0.48;
			size *= 1.54;
		}
		vec2 d = roll(sweep)*normalize(axis);
		mat2 fan = mat2(d,vec2(-d.y,d.x));
		p.y *= width;
		p *= size*(0.54+0.46*flight);
		p.x += 0.119+flight*(0.72+0.41*tier+0.21*wobble);
		p.xy = fan*p.xy;
		NORMAL.xy = fan*NORMAL.xy;
		opacity = 0.994*(1.0-smoothstep(0.39,1.0,t));
		ridges = VERTEX.z;
	} else if (form>5.5) {
		// Each gilt jade piece turns about its own fracture.
		float throw_out = 1.0-pow(1.0-t,3.0);
		vec2 d = roll(t*(0.41+0.19*wobble))*arm;
		p.x -= 0.54;
		p.xz = roll(t*3.85*wobble)*p.xz;
		p.xy = roll(0.78*wobble*t)*p.xy;
		p *= (1.0-smoothstep(0.54,1.0,t))*(0.33+0.67*smoothstep(0.04,0.24,t));
		p.x += 0.23+throw_out*(0.77+0.15*wobble);
		p.xy = mat2(d,vec2(-d.y,d.x))*p.xy;
		p.y += 0.57*t-1.06*t*t;
		opacity = 0.961*(1.0-smoothstep(0.44,0.99,t));
	} else if ((form>0.5 && form<2.5) && tier<2.5) {
		// Three interlaced rings of red foil. The centre opens last.
		bool firecracker = form>1.5;
		float u = max(0.0,t-0.023*tier);
		float open = 1.0-pow(max(0.0,1.0-3.55*u),3.0);
		float drift = smoothstep(0.22,0.76,t);
		float width = (0.183-0.031*tier)*(0.21+0.79*open);
		vec2 d = roll(0.46*seed+u*(tier==1.0 ? -0.73 : 0.53)+wobble*drift)*arm;
		// A pointed, folded wafer cut from a bevelled voxel.
		float l = 0.5+p.y*0.5;
		float taper = max(0.039,1.0-abs(l-0.59)*1.59);
		p.x *= taper;
		p.z += 0.47-0.91*abs(p.x)-2.41*(l-0.48)*(l-0.48);
		p.xz = roll(drift*(wobble*3.82))*p.xz;
		p.x *= width;
		p.z *= width*0.653;
		p.y *= (0.314-0.046*tier)*open;
		p *= 1.0-smoothstep(0.32,0.81-0.069*tier,t);
		p.y += (0.406-0.124*tier+0.049*wobble)*open+drift*(0.39+0.13*wobble);
		p.z += 0.103*tier;
		p.xy = mat2(vec2(d.y,-d.x),d)*p.xy;
		if (firecracker) {
			p.y *= 0.68;
			p.y += 0.34*drift;
		} else {
			p.x *= 1.136;
		}
		p.y += 0.148*open+0.26*t-0.863*drift*t;
		h = 1.005+0.153*tier-0.874*l-1.14*t+0.091*wobble;
		ridges = abs(VERTEX.x);
		rim = l;
		opacity = 0.962*smoothstep(0.0,0.078,u)*(1.0-smoothstep(0.33,0.711,t));
	} else {
		// Ring, rising column, top knots and small ascending coals.
		float u = max(0.0,t-0.024*tier);
		float spread = 1.0-pow(max(0.0,1.0-3.74*u),3.0);
		float plume = 1.0-pow(max(0.0,1.0-2.37*u),3.0);
		float curl = smoothstep(0.09,0.95,t);
		float rot = (2.22*t+0.12)*(wobble+0.44);
		vec2 d = roll(0.48*seed+rot*0.28)*arm;
		p.yz = roll(0.57*wobble+u*2.11)*p.yz;
		p.xy = roll(rot)*p.xy;
		vec3 center;
		float size;
		if (tier<0.5) {
			center = vec3((0.39+0.104*wobble)*d.x,0.089+0.109*d.y+0.091*wobble,-0.092+d.y*0.236);
			size = 0.219+0.044*wobble;
		} else if (tier<1.5) {
			center = vec3((0.213+0.041*wobble)*d.x,0.32+0.24*d.y+0.108*wobble,-0.159+0.094*d.x);
			size = 0.264+0.066*wobble;
		} else if (tier<2.5) {
			center = vec3(0.139*d.x+0.079*seed,0.584+0.189*d.y+0.132*wobble,-0.27);
			size = 0.181+0.066*wobble;
		} else {
			center = vec3(d.x*(0.691+0.181*wobble),0.242+abs(d.y)*0.294+0.163*wobble,-0.167);
			size = 0.108+0.045*wobble;
		}
		if (form>2.5 && form<3.5) {
			center.x *= 1.37;
			center.y *= 0.64;
			p.y *= 0.73;
		} else if (form>3.5 && form<4.5) {
			center.x *= 0.67;
			center.y *= 1.24;
			p.y *= 1.32;
		}
		center.x *= spread;
		center.y *= plume;
		center.y += 0.069*spread+curl*(0.333+0.087*wobble);
		center.x += (tier<0.5 ? d.x : 0.187*seed+sin(t*9.36+center.y*3.69))*curl*0.246;
		p *= size*(0.14+0.86*spread)*(1.0-smoothstep(0.33+0.089*wobble,0.899+0.101*wobble,t));
		p += center;
		h = 1.398-2.133*t-length(p.xy-vec2(0.0,0.17))*1.495+0.22*p.z;
		ridges = (VERTEX.y+0.317*VERTEX.x+1.0)*0.5;
		rim = wobble;
		opacity = (0.921-0.171*curl)*(1.0-smoothstep(0.411+0.122*wobble,0.917+0.083*wobble,t));
	}
	coal = vec4(h,ridges,rim,tier);
	VERTEX = p;
	offset = (MODELVIEW_MATRIX*vec4(p,1.0)-VIEW_MATRIX*vec4(hero,1.0)).xy;
}

void fragment() {
	float t = data.x;
	float form = data.y;
	float h = coal.x;
	float lit = 0.5+0.5*dot(NORMAL,vec3(-0.43,0.77,0.47));
	vec3 ink;
	float fade = opacity;
	if (form>6.5) {
		float crest = smoothstep(0.048,0.105,coal.y);
		ink = COLOR.rgb*(0.41+1.55*lit+0.35*coal.w);
		ink += vec3(1.68,1.48,1.2)*crest*(1.0-t);
	} else if (form>5.5) {
		ink = COLOR.rgb*(0.73+1.29*lit)+vec3(1.0,0.55,0.135)*0.99*(1.0-smoothstep(0.0,0.219,t));
	} else if (form>0.5 && form<2.5 && coal.w<2.5) {
		float crease = smoothstep(0.76,0.97,coal.y)+smoothstep(0.86,1.0,coal.z);
		ink = mix(vec3(0.189,0.008,0.029),vec3(1.06,0.044,0.008),smoothstep(-0.04,0.311,h));
		ink = mix(ink,vec3(2.03,0.48,0.049),smoothstep(0.33,0.66,h));
		ink = mix(ink,vec3(2.88,2.13,0.82),smoothstep(0.694,1.033,h));
		ink = ink*(0.54+0.69*lit)+vec3(1.53,0.587,0.088)*crease*(1.0-t);
	} else {
		float line = abs(coal.y-0.364+0.101*coal.z);
		float ember = (1.0-smoothstep(0.013,0.081,line))*(1.0-smoothstep(0.37,0.686,t));
		h += 0.123*lit;
		float heat = smoothstep(0.014,0.271,h);
		vec3 smoke = mix(vec3(0.024,0.009,0.031),vec3(0.152,0.083,0.148),lit*lit);
		ink = mix(smoke,vec3(0.589,0.054,0.012),heat);
		ink = mix(ink,vec3(1.53,0.202,0.017),smoothstep(0.303,0.48,h));
		ink = mix(ink,vec3(2.03,0.823,0.062),smoothstep(0.51,0.72,h));
		ink = mix(ink,vec3(2.48,1.755,0.662),smoothstep(0.759,0.979,h));
		// Heat fractures travel up the coal after the white core rolls over.
		float fissure = abs(fract(coal.y*2.6+coal.z*0.51-t*1.3)-0.5);
		float seam = (1.0-smoothstep(0.009,0.065,fissure))*smoothstep(0.14,0.39,t)*(1.0-smoothstep(0.45,0.83,t));
		ink += vec3(1.92,0.276,0.021)*ember + vec3(1.37,0.31,0.036)*seam;
		ink *= 0.69+0.42*lit;
		fade *= 1.0-0.37*smoothstep(0.29,0.51,t);
	}
	// Leave a sight line to the pilot on direct hits.
	vec2 safe = offset*vec2(1.0,0.73);
	ALBEDO = ink;
	ALPHA = fade*smoothstep(0.552,1.969,dot(safe,safe))*(1.0-0.31*data.w);
}
