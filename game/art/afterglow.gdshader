shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform float time;
uniform vec3 hero;
uniform vec2 apron = vec2(34.0,23.0);
varying flat vec3 mark;
varying vec2 ground;
varying vec2 safe;

void vertex() {
	float t = (time-INSTANCE_CUSTOM.x)*INSTANCE_CUSTOM.y;
	mark = vec3(t,INSTANCE_CUSTOM.zw);
	ground = (MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
	safe = (MODELVIEW_MATRIX*vec4(VERTEX,1.0)-VIEW_MATRIX*vec4(hero,1.0)).xy;
	if (t>1.0 || t<0.0) { VERTEX = vec3(0.0); }
}

void fragment() {
	vec2 p = UV*2.0-1.0;
	float t = clamp(mark.x,0.0,1.0);
	float tail = 1.0-t;
	float r = length(p);
	float aa = max(0.003,0.68*fwidth(r));
	float kind = mark.y;
	vec3 light = COLOR.rgb;
	if (kind<0.5 || kind>2.5) {
		// Two ribbons follow the finishing blow. A shorter, rotated set of
		// rays breaks the cross into a faceted flare with tapered points.
		vec2 q = abs(p);
		float size = 0.44 + 0.53*sin(pow(t,0.56)*PI);
		float ray = max(0.0,1.0-(q.x+q.y*(9.3+12.0*t))/size);
		ray += max(0.0,1.0-(q.y*1.66+q.x*18.0)/size);
		float edge = abs(q.x-q.y);
		float spokes = max(0.0,1.0-(edge*13.5+r*1.78)/size);
		float spark = exp(-r*r*76.0);
		light *= 3.6*ray + 2.21*spokes + 0.45*exp(-7.0*r*r);
		light += vec3(3.51,2.98,1.87)*(spark+0.54*ray);
		if (kind>2.5) {
			float a = atan(p.y,p.x+0.0001);
			float lobes = pow(max(cos(9.0*a+mark.z+t*0.69),0.0),6.0);
			light += COLOR.rgb*1.77*lobes*(1.0-smoothstep(0.04,size,r));
		}
	} else {
		if (abs(ground.x)>apron.x || abs(ground.y)>apron.y) { discard; }
		float angle = atan(p.y,p.x+0.0001)+mark.z;
		float radius = 0.13+0.82*(1.0-tail*tail*tail);
		float d = r-radius;
		float arc = 0.29+0.71*smoothstep(-0.5,0.44,cos(5.0*angle+2.83*t));
		float ring = 1.0-smoothstep(0.013-aa,0.013+aa,abs(d));
		float flakes = fract(angle*3.81972+t*0.57);
		vec2 facet = vec2((flakes-0.5)*0.17,r-radius*0.81);
		float diamonds = 1.0-smoothstep(0.029-aa,0.029+aa,abs(facet.x)*1.36+abs(facet.y));
		light *= (0.77*exp(-abs(d)*17.0)+1.86*ring)*arc+diamonds*1.32;
		if (kind>1.5) {
			float sweep = cos(angle*6.0-t*3.44+r*8.0);
			float crest = 1.0-smoothstep(0.0,0.067,abs(d+0.13-0.093*sweep));
			light += vec3(0.41,0.99,0.74)*crest*arc*tail;
		}
	}
	ALBEDO = light;
	ALPHA = COLOR.a*tail*tail*smoothstep(0.07,1.95,dot(safe,safe))*(1.0-smoothstep(0.91,1.0,r));
}
