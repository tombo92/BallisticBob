shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Butterflies: wings beat and the whole insect circles over its flower.
// Instance colour is the wing colour, its alpha the rhythm.
// None fly where the ground is poisoned.
#include "res://world/taint.gdshaderinc"
uniform mat3 to_planet = mat3(1.0);

void vertex() {
	float own = COLOR.a * 50.0;
	float t = TIME * 0.7 + own;
	VERTEX.y += abs(VERTEX.x) * (0.4 + 1.3 * sin(TIME * 15.0 + own));
	float turn = -t;
	mat2 r = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
	VERTEX.xz = r * VERTEX.xz;
	VERTEX += vec3(cos(t) * 3.2, 4.0 + sin(t * 2.3) * 1.2, sin(t) * 3.2);
	VERTEX *= 1.0 - smoothstep(0.2, 0.5, taint_on(to_planet * MODEL_MATRIX[3].xyz));
}

void fragment() {
	ALBEDO = COLOR.rgb;
}
