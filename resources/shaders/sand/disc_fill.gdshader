shader_type canvas_item;
// 日の中に下から溜まる砂。昇格の場面で段位の徽章の後ろを満たし(Architecture.md 10.16節)、戦績では勝率を示す(10.7節)。
#include "res://resources/shaders/sand/disc_level.gdshaderinc"

uniform vec4 lit : source_color;
uniform vec4 deep : source_color;
// 溜まっていない所の色(透明なら日のまま)
uniform vec4 empty : source_color = vec4(0.0);
// 0〜1。溜まった高さ
uniform float level = 0.0;

float grain(vec2 p) {
	return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float top = disc_top(p.x, level);
	float edge = fwidth(p.y) * 1.5;
	float inside = smoothstep(1.0, 1.0 - fwidth(length(p)) * 2.0, length(p));
	float body = smoothstep(top - edge, top + edge, p.y);
	float depth = clamp((p.y - top) * 0.7, 0.0, 1.0);
	vec3 c = mix(lit.rgb, deep.rgb, depth);
	c *= 0.95 + 0.1 * grain(UV / fwidth(UV) * 0.5);
	c = mix(c, vec3(1.0), 0.35 * smoothstep(0.05, 0.0, p.y - top));
	COLOR = mix(empty, vec4(c, 1.0), body) * vec4(1.0, 1.0, 1.0, inside) * COLOR;
}
