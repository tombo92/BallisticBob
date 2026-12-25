shader_type spatial;
render_mode unshaded, depth_draw_always, shadows_disabled;
// Drifting clouds. They thin out in front of the middle of the planet, so
// they frame the game and never cover it.

void fragment() {
	float ahead = dot(normalize((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz), normalize(INV_VIEW_MATRIX[3].xyz));
	float light = 0.5 + 0.5 * dot(NORMAL, normalize(vec3(-0.5, 0.75, 0.4)));
	ALBEDO = mix(vec3(0.5, 0.58, 0.82), vec3(1.0, 0.97, 0.94), light);
	// Gone means gone: it must not hide anything behind it either.
	if (ahead > 0.44) {
		discard;
	}
	ALPHA = 0.94 * (1.0 - smoothstep(0.2, 0.45, ahead));
}
