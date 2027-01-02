// How thick the fog is, for fog.gdshader and mist.gdshader.
uniform sampler2D thickness : filter_linear, repeat_disable; // r: before, g: now
uniform float turned = 1.0; // from before to now
uniform sampler3D clouds : filter_linear, repeat_enable;

// The whole sphere on a square, as in Fog.to_square().
float amount_at(vec3 dir) {
	vec3 d = dir / (abs(dir.x) + abs(dir.y) + abs(dir.z));
	vec2 p = d.xy;
	if (d.z < 0.0) {
		p = (1.0 - abs(d.yx)) * vec2(d.x < 0.0 ? -1.0 : 1.0, d.y < 0.0 ? -1.0 : 1.0);
	}
	float side = float(textureSize(thickness, 0).x);
	vec2 both = textureLod(thickness, (p * 0.5 + 0.5) * (1.0 - 1.0 / side) + 0.5 / side, 0.0).rg;
	return mix(both.r, both.g, turned);
}

float puff(vec3 p) {
	return textureLod(clouds, p, 0.0).r;
}

// The most there is at `up` and `far` around it. Between two corners of the mesh
// lies no more than 0.05.
float most_around(vec3 up, float far) {
	vec3 side = normalize(cross(up, abs(up.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0))) * far;
	vec3 along = cross(up, side);
	return max(amount_at(up), max(max(amount_at(up + side), amount_at(up - side)),
			max(amount_at(up + along), amount_at(up - along))));
}

// How far the clouds have closed there.
float closed(float amount) {
	return smoothstep(0.56, 0.92, amount);
}
