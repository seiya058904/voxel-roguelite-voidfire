shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

// Element, device and coupling additive profiles (13..25).
uniform vec2 apron = vec2(34.0,23.0);
uniform vec3 hero_focus;
varying flat vec4 profile;
varying vec2 deck;
varying vec2 from_hero;

void vertex() {
	profile = INSTANCE_CUSTOM;
	deck = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	from_hero = (MODELVIEW_MATRIX * vec4(VERTEX,1.0) - VIEW_MATRIX * vec4(hero_focus,1.0)).xy;
}

float grain(vec2 p) {
	vec3 q = fract(floor(p).xyx * vec3(0.1031, 0.103, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

#include "energy.gdshaderinc"
#include "device.gdshaderinc"
#include "link.gdshaderinc"

void fragment() {
	vec3 light = COLOR.rgb;
	float t = profile.y;
	if (profile.x > 22.5) {
		if (profile.x < 24.5 && (abs(deck.x) > apron.x || abs(deck.y) > apron.y)) {
			discard;
		}
		light = attachment(UV, profile.x, t, light, deck);
	} else if (profile.x > 17.5) {
		light = instrument(UV, profile.x, t, light);
	} else {
		light = energy_field(UV, profile.x, t, light);
	}
	ALBEDO = light;
	float gain = 1.0;
	if (profile.z < 0.5) {
		vec2 delta = from_hero * vec2(1.0, 0.74);
		gain = mix(0.19, 1.0, smoothstep(0.33, 1.77, dot(delta, delta)));
	}
	ALPHA = COLOR.a * gain;
}
