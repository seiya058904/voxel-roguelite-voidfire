// Local seconds, anticipation, hit brightness, seconds since the strike.
instance uniform vec4 motion = vec4(0.0, 0.0, 0.0, 1.0);
instance uniform bool slam = false;
// Phase, shield, frost and the shedding of the solar wings.
instance uniform vec4 status = vec4(0.0);
instance uniform float fold = 0.0;
instance uniform float drive = 0.0;
instance uniform float corner = 0.0;
varying float charge_light;
varying float occlusion;
varying float flash;

mat2 turn(float angle) {
	float c = cos(angle);
	float s = sin(angle);
	return mat2(vec2(c,s), vec2(-s,c));
}

// Positive local Z faces the avatar. Every hinge rotates the normal and
// position in the same frame so highlights travel along the enamel.
void hinge(inout vec2 v, inout vec2 n, vec2 pivot, float angle) {
	mat2 spin = turn(angle);
	v = spin*(v-pivot)+pivot;
	n = spin*n;
}

// Delay detachment per rigid piece, then let its arc fall back towards the
// ground. Sharing the same timing within a joint keeps its facets watertight.
vec3 scatter(vec3 travel, float u, float height) {
	return travel*u + vec3(0.0,4.0*height*u*(1.0-u),0.0);
}
