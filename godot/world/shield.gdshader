shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
// The dome over a fort. Instance colour is its tint; alpha says how much of it
// is left, and a hit lights it up (colour brighter than one).

void fragment() {
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.2);
	float wave = 0.5 + 0.5 * sin(UV.y * 60.0 - TIME * 3.0);
	ALBEDO = COLOR.rgb;
	ALPHA = clamp((0.1 + 0.07 * wave + 0.75 * rim) * COLOR.a, 0.0, 0.95);
}
