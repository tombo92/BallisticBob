shader_type spatial;
render_mode diffuse_lambert, specular_disabled, depth_draw_never, shadows_disabled;
// High summits that stand out of the clouds over unknown land. The clouds do not
// know what is inside them and cover it all, so these are drawn once more on top,
// and only what is higher than the clouds.
#define OUT_OF_CLOUDS
#include "res://world/fog.gdshaderinc"
const float LOW = 1.165; // here the rock sinks into the clouds
const float SOFT = 0.045;
varying vec3 spot;
varying float shut; // there are clouds on it or right beside it

float above(vec3 p, float clouded) {
	float wisp = puff(p * 2.3 + vec3(TIME * 0.012, TIME * 0.005, TIME * 0.008));
	return clouded * smoothstep(LOW, LOW + SOFT, length(p) - (wisp - 0.4) * 0.06);
}
#include "res://world/solid.gdshaderinc"
