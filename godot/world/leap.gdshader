shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
// Fish that jump out of a lake now and then: each instance waits for its turn
// (custom r), then flies one arc along its z axis and dives in again.
// None jump where the water is poisoned.
#include "res://world/taint.gdshaderinc"
uniform mat3 to_planet = mat3(1.0);

void vertex() {
	float wait = 7.0 + 6.0 * INSTANCE_CUSTOM.g;
	float t = fract(TIME / wait + INSTANCE_CUSTOM.r) * wait / 1.1;
	float on = step(t, 1.0);
	float pitch = mix(-1.0, 1.0, t);
	vec3 v = VERTEX;
	v.x += sin(TIME * 22.0 + v.z * 9.0) * 0.12 * (0.5 - v.z);
	v = vec3(v.x, v.y * cos(pitch) - v.z * sin(pitch), v.y * sin(pitch) + v.z * cos(pitch));
	v += vec3(0.0, 2.6 * 4.0 * t * (1.0 - t) - 0.55, (t - 0.5) * 3.6);
	VERTEX = v * on * (1.0 - step(0.3, taint_on(to_planet * MODEL_MATRIX[3].xyz)));
}

void fragment() {
	ALBEDO = COLOR.rgb;
	EMISSION = COLOR.rgb * 0.18;
}
