shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
// A ring of light lying on the ground. `dashes` above 0 cuts it into pieces
// that run round; `filled` tints the inside as well.
uniform vec3 tint = vec3(1.0);
uniform float strength = 1.0;
uniform float inner = 0.72;
uniform float dashes = 0.0;
uniform float filled = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p);
	float ring = smoothstep(inner - 0.05, inner, d) * (1.0 - smoothstep(0.9, 0.96, d));
	if (dashes > 0.0) {
		ring *= smoothstep(-0.25, 0.1, sin(atan(p.y, p.x) * dashes + TIME * 2.5));
	}
	float inside = filled * (0.35 + 0.65 * smoothstep(0.0, 1.0, d)) * (1.0 - smoothstep(0.9, 0.96, d));
	ALBEDO = tint;
	ALPHA = max(ring, inside) * strength;
}
