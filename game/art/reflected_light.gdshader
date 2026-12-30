shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

// One small footprint per emitter. Sampling the floor position keeps the
// breakup fixed to the metal as each emitter moves over the joints.
#include "inlay.gdshaderinc"
varying vec2 deck;
uniform vec2 extent;

void vertex() {
	deck = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float grain(vec2 p) {
	vec3 a = fract(floor(p).xyx * vec3(0.1031, 0.1030, 0.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

void fragment() {
	float overhang = max(abs(deck.x) - extent.x, abs(deck.y) - extent.y);
	if (overhang > 0.0) {
		discard;
	}
	vec2 p = UV * 2.0 - 1.0;
	float scatter = grain(deck * vec2(10.9, 21.4)) * 0.55 + grain(deck * vec2(19.0, 29.0)) * 0.45;
	p.x += 0.17 * (scatter - 0.5);
	vec2 tile = fract(slabs(deck));
	vec2 seam = min(tile, 1.0 - tile);
	float plate = 0.44 + 0.56 * smoothstep(0.0, 0.025, min(seam.x, seam.y));
	float halo = max(1.0 - dot(p, p), 0.0);
	float line = exp(-p.x * p.x * 21.0 - p.y * p.y * 4.2);
	float flecks = 0.48 + scatter * scatter * 1.46;
	ALBEDO = COLOR.rgb * plate * flecks * (0.41 * halo * halo + 0.77 * line);
	ALPHA = COLOR.a * (1.0 - smoothstep(-0.14, 0.0, overhang));
}
