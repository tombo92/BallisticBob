shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_back;
// A cockpit's bubble: clear in the middle, bright at the rim, with the window
// shaped reflection everybody draws on glass.

void fragment() {
	vec3 n = normalize(NORMAL);
	float rim = pow(1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0), 2.4);
	vec2 g = n.xy - vec2(-0.42, 0.5);
	float shine = smoothstep(0.2, 0.13, length(g * vec2(1.0, 1.5))) * 0.75;
	shine += smoothstep(0.07, 0.03, abs(n.x * 0.8 + n.y * 0.55 - 0.62)) * 0.16;
	ALBEDO = mix(vec3(0.5, 0.78, 1.0), vec3(1.0), clamp(shine + rim * 0.5, 0.0, 1.0));
	ALPHA = clamp(0.06 + rim * 0.75 + shine, 0.0, 0.92) * COLOR.a;
}
