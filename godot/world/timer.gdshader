shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
// A small dial that always faces the camera: `share` of its rim is filled.
uniform float share = 0.0;
uniform vec3 tint : source_color = vec3(1.0, 0.8, 0.3);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2],
			MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p);
	float turn = fract(atan(p.x, -p.y) / TAU);
	float rim = step(0.66, d) * step(d, 0.92);
	vec3 dial = vec3(0.07, 0.08, 0.2);
	ALBEDO = mix(dial, turn <= share ? tint : vec3(0.3, 0.32, 0.5), rim);
	ALPHA = (1.0 - smoothstep(0.93, 1.0, d)) * 0.92;
}
