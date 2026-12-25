shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
// What a rocket engine blows out: the mesh is a cone from y 0 to -1. White at
// the nozzle, then blue, then orange, with the bright knots of a real jet.
varying float down;

void vertex() {
	down = -VERTEX.y;
}

void fragment() {
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	float knots = 0.75 + 0.25 * sin(down * 34.0 - TIME * 46.0) * (1.0 - down);
	vec3 color = mix(vec3(0.75, 0.88, 1.0), vec3(1.0, 0.5, 0.16), smoothstep(0.1, 0.6, down));
	ALBEDO = color * edge * knots * pow(1.0 - down, 1.3) * COLOR.a * 1.5;
}
