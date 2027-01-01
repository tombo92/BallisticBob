// How much snow lies somewhere on a frozen moon, see world/snow.gd. `dir` is the
// direction seen from the planet's middle.
uniform sampler2D snow : filter_linear, repeat_enable, hint_default_black;
uniform float snowy = 0.0;  // 0 on every planet that is warm

float snow_at(vec3 dir) {
	vec2 uv = vec2(atan(dir.z, dir.x) / TAU + 0.5, acos(clamp(dir.y, -1.0, 1.0)) / PI);
	return textureLod(snow, uv, 0.0).r;
}
