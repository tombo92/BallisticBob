// Bumps from a normal map without tangents in the mesh: the directions of the
// picture come from how position and UV change from pixel to pixel.
vec3 bump(vec3 normal, vec3 at, vec2 uv, vec3 slope) {
	vec3 ax = dFdx(at);
	vec3 ay = dFdy(at);
	vec2 ux = dFdx(uv);
	vec2 uy = dFdy(uv);
	vec3 px = cross(ay, normal);
	vec3 py = cross(normal, ax);
	vec3 t = px * ux.x + py * uy.x;
	vec3 b = px * ux.y + py * uy.y;
	float most = max(dot(t, t), dot(b, b));
	if (most < 1e-20) {
		return normal;
	}
	float k = inversesqrt(most);
	return normalize(normal * slope.z + t * k * slope.x + b * k * slope.y);
}

// How open to the sky a surface is: less light from below and in corners.
float open_sky(vec3 normal, vec3 at, mat4 view) {
	vec3 up = normalize(at - view[3].xyz);
	return 0.5 + 0.5 * dot(normal, up);
}
