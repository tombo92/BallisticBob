shader_type spatial;
render_mode diffuse_lambert, specular_disabled, depth_draw_never;
// A trodden path of dry earth: UV.x runs across (-1..1), UV.y along it in
// tiles. The edges are ragged, and `laid` rolls it out.
uniform float laid = 1000.0;

#include "res://world/bump.gdshaderinc"
uniform sampler2DArray grain : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2DArray bumps : filter_linear_mipmap, repeat_enable, hint_normal;
uniform bool bumpy = true;  // slow phones go without (Stage)
uniform vec3 mean[5];

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float ragged = (noise(vec2(UV.x * 1.5, UV.y * 5.0)) - 0.5) * 0.55 + (noise(vec2(UV.x * 5.0, UV.y * 21.0)) - 0.5) * 0.3;
	float edge = abs(UV.x) + ragged;
	float worn = noise(vec2(UV.x * 2.5 + 3.0, UV.y * 8.0)) * 0.6 + noise(vec2(UV.x * 9.0, UV.y * 40.0)) * 0.4;
	vec3 earth = mix(vec3(0.68, 0.54, 0.36), vec3(0.87, 0.75, 0.53), worn);
	// Two ruts where most feet go, and dark earth towards the grass.
	earth *= 1.0 - 0.1 * (1.0 - smoothstep(0.05, 0.2, abs(abs(UV.x) - 0.3)));
	earth = mix(earth, vec3(0.55, 0.44, 0.28), 0.6 * smoothstep(0.35, 0.75, edge));
	vec3 where = vec3(vec2(UV.x * 0.19, UV.y * 0.83), 4.0);
	ALBEDO = earth * texture(grain, where).rgb / mean[4];
	if (bumpy) {
		NORMAL = bump(NORMAL, VERTEX, where.xy, texture(bumps, where).xyz * 2.0 - 1.0);
	}
	AO = 0.4 + 0.6 * open_sky(NORMAL, VERTEX, VIEW_MATRIX);
	ROUGHNESS = 1.0;
	ALPHA = (1.0 - smoothstep(0.55, 0.85, edge)) * step(UV.y, laid);
}

void light() {
	float soft = smoothstep(-0.35, 1.0, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += soft * mix(0.3, 1.0, ATTENUATION) * LIGHT_COLOR / PI;
}
