shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
// A line of light: sparks, tracer shots. The quad lies along its flight, its
// head at the top.

void fragment() {
	float side = 1.0 - abs(UV.x - 0.5) * 2.0;
	float along = 1.0 - UV.y;
	float glow = side * side * pow(along, 1.5) * smoothstep(0.0, 0.08, UV.y);
	ALBEDO = (COLOR.rgb * glow * 1.6 + vec3(pow(side, 8.0) * along * 0.9)) * COLOR.a;
}
