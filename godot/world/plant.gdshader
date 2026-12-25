shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Like solid.gdshader, but it sways: the higher a vertex, the further, each
// plant in its own rhythm (custom r, g). Custom b is 0 for stones and ice.
uniform vec3 sky = vec3(0.45, 0.6, 1.0);
uniform float sway = 0.16;

void vertex() {
	vec3 root = INSTANCE_CUSTOM.rgb;
	float beat = TIME * 1.5 + root.r * 40.0;
	float gust = 0.6 + 0.4 * sin(TIME * 0.4 + root.g * 9.0);
	float h = max(VERTEX.y, 0.0) * root.b;
	VERTEX.x += sin(beat) * h * sway * gust;
	VERTEX.z += cos(beat * 0.8) * h * sway * 0.6 * gust;
}

void fragment() {
	vec3 paint = COLOR.rgb;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = paint;
	ROUGHNESS = 1.0;
	EMISSION = paint * (1.0 - COLOR.a) * 0.9 + sky * rim * 0.12;
}

void light() {
	float soft = smoothstep(-0.45, 1.0, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += soft * mix(0.45, 1.0, ATTENUATION) * LIGHT_COLOR / PI;
}
