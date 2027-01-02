// Everything built with Sculpt. The paint comes from the vertices (alpha below
// 1 means "glows by itself", 0 = fully), what it is painted on from Grain:
// UV2.x is the layer, UV2.y how much of it one sees.
#include "res://world/bump.gdshaderinc"

uniform vec3 sky = vec3(0.45, 0.6, 1.0);
uniform float flash = 0.0;
uniform sampler2DArray grain : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2DArray bumps : filter_linear_mipmap, repeat_enable, hint_normal;
uniform bool bumpy = true;  // slow phones go without (Stage)
varying flat float layer;
varying float much;

void vertex() {
	layer = floor(UV2.x + 0.5);
	much = UV2.y;
#ifdef OUT_OF_CLOUDS
	spot = VERTEX;
	shut = closed(most_around(normalize(spot), 0.11));
	// A hair nearer to the camera than the same rock below the clouds.
	VERTEX += ((inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - spot) * 0.0006;
	if (shut == 0.0) {
		VERTEX = vec3(0.0); // no clouds near: nothing to draw again
	}
#endif
}

void fragment() {
#ifdef OUT_OF_CLOUDS
	ALPHA = above(spot, shut);
	if (ALPHA < 0.004) {
		discard;
	}
#endif
	float glow = 1.0 - COLOR.a;
	vec3 where = vec3(UV, layer);
	float cover = much * (1.0 - glow);
	float tone = texture(grain, where).r / 0.6;
	vec3 paint = COLOR.rgb * mix(1.0, tone, cover);
	if (bumpy) {
		NORMAL = bump(NORMAL, VERTEX, UV, mix(vec3(0.0, 0.0, 1.0), texture(bumps, where).xyz * 2.0 - 1.0, cover));
	}
	float metal = step(3.5, layer) * step(layer, 4.5);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float open = open_sky(NORMAL, VERTEX, VIEW_MATRIX);
	ALBEDO = paint;
	AO = 0.35 + 0.65 * open;
	ROUGHNESS = mix(0.85, 0.3, metal * much);
	METALLIC = 0.0;
	EMISSION = paint * glow * 1.1 + sky * rim * mix(0.1, 0.45, metal) * open + vec3(flash);
}

void light() {
	// Wrapped light: the dark side stays soft and readable.
	float d = dot(NORMAL, LIGHT);
	float soft = smoothstep(-0.3, 1.0, d);
	DIFFUSE_LIGHT += soft * mix(0.3, 1.0, ATTENUATION) * LIGHT_COLOR / PI;
	float gloss = 1.0 - ROUGHNESS;
	float shine = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), mix(12.0, 60.0, gloss));
	SPECULAR_LIGHT += shine * gloss * 0.7 * ATTENUATION * LIGHT_COLOR;
}
