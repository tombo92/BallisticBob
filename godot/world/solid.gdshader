shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Everything built with Sculpt: painted clay in soft light. The colour comes
// from the vertices; vertex alpha below 1 means "glows by itself" (0 = fully).
uniform vec3 sky = vec3(0.45, 0.6, 1.0);
uniform float flash = 0.0;

void fragment() {
	vec3 paint = COLOR.rgb;
	float glow = 1.0 - COLOR.a;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = paint;
	ROUGHNESS = 1.0;
	EMISSION = paint * glow * 0.9 + sky * rim * 0.16 + vec3(flash);
}

void light() {
	// Wrapped light: the dark side stays soft and readable.
	float d = dot(NORMAL, LIGHT);
	float soft = smoothstep(-0.45, 1.0, d);
	DIFFUSE_LIGHT += soft * mix(0.45, 1.0, ATTENUATION) * LIGHT_COLOR / PI;
}
