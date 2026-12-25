shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
// Drifting clouds of many soft puffs. They thin out in front of the middle of
// the planet, so they frame the game and never cover it.
uniform sampler2DArray grain : filter_linear_mipmap, repeat_enable, hint_default_white;

void fragment() {
	float ahead = dot(normalize((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz), normalize(INV_VIEW_MATRIX[3].xyz));
	// Gone means gone: it must not hide anything behind it either.
	if (ahead > 0.44) {
		discard;
	}
	vec3 n = normalize(NORMAL);
	float wisps = texture(grain, vec3(UV * 0.5 + TIME * 0.004, 7.0)).r;
	float facing = clamp(dot(n, normalize(VIEW)), 0.0, 1.0);
	float dense = smoothstep(0.12, 0.85, facing - (wisps - 0.45) * 0.7);
	float light = clamp(0.5 + 0.55 * dot(n, normalize(vec3(-0.5, 0.75, 0.4))) + (wisps - 0.5) * 0.35, 0.0, 1.0);
	ALBEDO = mix(vec3(0.42, 0.5, 0.78), vec3(1.0, 0.98, 0.95), light);
	ALPHA = 0.62 * dense * (1.0 - smoothstep(0.2, 0.43, ahead));
}
