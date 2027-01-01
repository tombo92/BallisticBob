// What grows on the planet: like solid.gdshader, but it sways: the higher a
// vertex, the further, each plant in its own rhythm (custom r, g). Custom b is
// 0 for stones and ice. With LEAFY it also shows leaves and needles that are
// cut out of a picture (UV2.x from 10 on).
#include "res://world/bump.gdshaderinc"
#include "res://world/snow.gdshaderinc"
uniform mat3 to_planet = mat3(1.0);
varying float white;  // snow on this plant

uniform vec3 sky = vec3(0.45, 0.6, 1.0);
uniform float sway = 0.16;
uniform vec3 mossy = vec3(0.3, 0.4, 0.16);
uniform float mossy_much = 0.85;
uniform sampler2DArray grain : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2DArray bumps : filter_linear_mipmap, repeat_enable, hint_normal;
uniform bool bumpy = true;  // slow phones go without (Stage)
#ifdef LEAFY
uniform sampler2DArray green : filter_linear_mipmap, repeat_disable, hint_default_white;
#endif
varying flat float layer;
varying float much;

void vertex() {
	vec3 root = INSTANCE_CUSTOM.rgb;
	float beat = TIME * 1.5 + root.r * 40.0;
	float gust = 0.6 + 0.4 * sin(TIME * 0.4 + root.g * 9.0);
	float h = max(VERTEX.y, 0.0) * root.b;
	VERTEX.x += sin(beat) * h * sway * gust;
	VERTEX.z += cos(beat * 0.8) * h * sway * 0.6 * gust;
	white = snowy > 0.5 ? snow_at(normalize(to_planet * MODEL_MATRIX[3].xyz)) : 0.0;
	layer = floor(UV2.x + 0.5);
	much = UV2.y;
	// No two plants of one kind have quite the same green.
	COLOR.rgb *= mix(vec3(1.0), vec3(0.86 + 0.28 * root.g, 0.9 + 0.2 * root.r, 0.82 + 0.26 * root.r), root.b);
}

void fragment() {
	vec3 paint = COLOR.rgb;
	float leaf = 0.0;
#ifdef LEAFY
	if (layer > 9.5) {
		vec4 cut = texture(green, vec3(UV, layer - 10.0));
		if (cut.a < 0.42) {
			discard;
		}
		paint *= cut.rgb * 1.35;
		leaf = 1.0;
		NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	}
#endif
	float glow = 1.0 - COLOR.a;
	if (leaf < 0.5) {
		float cover = much * (1.0 - glow);
		vec3 where = vec3(UV, layer);
		paint *= mix(1.0, texture(grain, where).r / 0.6, cover);
		if (bumpy) {
			NORMAL = bump(NORMAL, VERTEX, UV, mix(vec3(0.0, 0.0, 1.0), texture(bumps, where).xyz * 2.0 - 1.0, cover));
		}
	}
	float open = open_sky(NORMAL, VERTEX, VIEW_MATRIX);
	if (leaf < 0.5 && layer > 6.5 && layer < 7.5) {
		// Moss and snow lie where rain falls on a stone.
		paint = mix(paint, mossy, mossy_much * smoothstep(0.74, 0.9, open + 0.25 * (texture(grain, vec3(UV * 0.6, 7.0)).r - 0.5)));
	}
	paint = mix(paint, vec3(0.86, 0.92, 1.0), white * (leaf > 0.5 ? 0.72 : smoothstep(0.35, 0.75, open)));
	glow *= 1.0 - 0.5 * white;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = paint;
	AO = 0.35 + 0.65 * open;
	ROUGHNESS = leaf;
	EMISSION = paint * glow * 0.9 + sky * rim * 0.1 * (1.0 - leaf);
}

void light() {
	float d = dot(NORMAL, LIGHT);
	float soft = smoothstep(-0.35, 1.0, d);
	// Leaves let some light through.
	float through = ROUGHNESS * 0.35 * pow(max(dot(VIEW, -LIGHT), 0.0), 2.0);
	DIFFUSE_LIGHT += (soft + through) * mix(0.3, 1.0, ATTENUATION) * LIGHT_COLOR / PI;
}
