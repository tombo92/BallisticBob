// How much snow lies somewhere on a frozen moon, see world/snow.gd. `dir` is the
// direction seen from the planet's middle.
uniform sampler2D snow : filter_linear, repeat_enable, hint_default_black;
uniform float snowy = 0.0;  // 0 on every planet that is warm

// Where `dir` lies in a picture of the whole planet, see world/tile_picture.gd.
vec2 planet_uv(vec3 dir) {
	return vec2(atan(dir.z, dir.x) / TAU + 0.5, acos(clamp(dir.y, -1.0, 1.0)) / PI);
}

float snow_at(vec3 dir) {
	return textureLod(snow, planet_uv(dir), 0.0).r;
}
