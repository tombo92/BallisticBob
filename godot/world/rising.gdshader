shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
// A building that is going up: solid.gdshader, cut off above `reveal`, with a
// warm edge where the builder is at work.
uniform float reveal = 0.0;
varying float high;

void vertex() {
	high = VERTEX.y;
}

void fragment() {
	if (high > reveal) {
		discard;
	}
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	EMISSION = COLOR.rgb * (1.0 - COLOR.a) * 0.9 + vec3(1.0, 0.75, 0.35) * smoothstep(reveal - 0.05, reveal, high) * 0.55;
}

void light() {
	float soft = smoothstep(-0.45, 1.0, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += soft * mix(0.45, 1.0, ATTENUATION) * LIGHT_COLOR / PI;
}
