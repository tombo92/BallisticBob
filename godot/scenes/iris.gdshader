shader_type canvas_item;
// Night blue with a round opening; see scenes/iris.gd.
uniform vec2 centre = vec2(640.0, 360.0);
uniform float open = 0.0;
uniform vec4 night : source_color = vec4(0.05, 0.07, 0.16, 1.0);
uniform vec4 rim : source_color = vec4(1.0, 0.86, 0.45, 1.0);
varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float d = distance(at, centre) - open;
	float shut = smoothstep(-2.0, 2.0, d);
	float glow = exp(-max(d, 0.0) / 14.0) * 0.45;
	COLOR = vec4(mix(night.rgb, rim.rgb, glow), shut);
}
