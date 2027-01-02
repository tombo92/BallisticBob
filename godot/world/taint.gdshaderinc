// How badly the Fizzers have poisoned a spot, see world/taint.gd. `dir` is the
// direction seen from the planet's middle.
#include "res://world/snow.gdshaderinc"
uniform sampler2D taint : filter_linear, repeat_enable, hint_default_black;
uniform float tainted = 0.0;  // 0 on every planet without Fizzers

float taint_at(vec3 dir) {
	return textureLod(taint, planet_uv(dir), 0.0).r;
}

// The same for something that stands at `place`. Other planets in the sky share
// these looks, but nothing on them is as near to the middle as on our own.
float taint_on(vec3 place) {
	float far = length(place);
	return tainted > 0.5 && abs(far - 1.0) < 0.3 ? taint_at(place / far) : 0.0;
}
