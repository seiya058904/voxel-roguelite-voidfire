shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

// District foe, warden and regent additive profiles (26..43).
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

#include "coast.gdshaderinc"
#include "parade.gdshaderinc"
#include "ceremony.gdshaderinc"
#include "timetable.gdshaderinc"
#include "eclipse.gdshaderinc"

void fragment() {
	if (abs(deck.x) > apron.x || abs(deck.y) > apron.y) discard;
	vec2 p = UV * 2.0 - 1.0;
	vec3 light = COLOR.rgb;
	float t = profile.y;
	if (profile.x > 40.5) {
		light = dogstar(p, profile.x, t, profile.w, light);
	} else if (profile.x > 36.5) {
		light = timetable(p, profile.x, t, profile.w, light);
	} else if (profile.x > 32.5) {
		light = ceremony(p, profile.x, t, profile.w, light);
	} else if (profile.x > 27.5) {
		light = parade_glow(p, profile.x, t, profile.w, light);
	} else if (profile.x < 26.5) {
		light = toll(p, t, profile.w, light);
	} else {
		light = ticket(p, t, light);
	}
	ALBEDO = light;
	float gain = 1.0;
	if (profile.z < 0.5) {
		vec2 delta = from_hero * vec2(1.0, 0.74);
		gain = mix(0.19, 1.0, smoothstep(0.33, 1.77, dot(delta, delta)));
	}
	ALPHA = COLOR.a * gain;
}
