shader_type spatial;
render_mode unshaded;
#include "../inlay.gdshaderinc"
varying vec2 p;
void vertex() {
	p = VERTEX.xz;
}

void fragment() {
	vec2 q = p*0.162;
	float r = length(q);
	// Continuous cylindrical coordinates keep the angular seam invisible.
	float pitch = 0.87/(0.21+r);
	float turn = pitch*4.1-clock*(0.39+0.12*pitch);
	vec2 axis = vec2(cos(turn),sin(turn));
	vec2 uv = mat2(axis,vec2(-axis.y,axis.x))*q;
	float wisps = stone_noise(uv*8.7)+0.48*stone_noise(uv*16.2)+0.26*stone_noise(uv*35.1);
	float glint = exp(-abs(0.609-r+0.096*(wisps-0.73))*12.03);
	float banding = exp(-abs(0.43-r)*7.2);
	float ring = exp(-abs(0.307-r)*71.0);
	vec3 color = mix(vec3(0.023,0.009,0.057),vec3(0.128,0.062,0.232),wisps);
	color += (wisps*wisps*glint+ring*0.23)*vec3(0.261,0.059,0.239);
	color += vec3(0.224,0.069,0.011)*smoothstep(0.88,1.23,wisps)*banding;
	color *= smoothstep(0.23,0.41,r);
	ALBEDO = color+vec3(0.004,0.001,0.012);
}
