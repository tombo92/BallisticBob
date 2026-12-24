shader_type spatial;
render_mode unshaded, shadows_disabled;
// A building that is only planned: see-through, breathing, with a bright rim.

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float light = 0.75 + 0.25 * dot(NORMAL, normalize(vec3(-0.4, 0.8, 0.45)));
	ALBEDO = mix(COLOR.rgb * light, vec3(0.75, 0.93, 1.0), 0.25 + 0.6 * rim);
	ALPHA = 0.62 + 0.14 * sin(TIME * 4.0) + 0.2 * rim;
}
