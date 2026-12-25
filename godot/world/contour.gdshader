shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
// A dark line round everything built with Sculpt: its shape once more, a bit
// bigger and seen from inside. What glows by itself (alpha below 1) has none.
uniform vec3 ink = vec3(0.09, 0.05, 0.12);
uniform float wide = 0.0011;  // of the distance to the camera
uniform float most = 0.0021;  // in planet radii

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	float far = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	// No line at all: shrunk to a point, or it would shine through flat leaves.
	VERTEX *= step(0.76, COLOR.a);
	VERTEX += NORMAL * min(far * wide, most) * smoothstep(0.75, 1.0, COLOR.a) / max(size, 0.0001);
}

void fragment() {
	ALBEDO = ink;
}
