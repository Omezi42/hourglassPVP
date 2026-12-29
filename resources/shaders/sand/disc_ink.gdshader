shader_type canvas_item;
// 日の中に置く字。砂に浸かった所だけが墨の色になる(戦績の勝率。Architecture.md 10.7節)。原点は日の中心。
#include "res://resources/shaders/sand/disc_level.gdshaderinc"

uniform vec4 dry : source_color;
uniform vec4 wet : source_color;
uniform float level = 0.0;
uniform float radius = 100.0;

varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 p = at / radius;
	float edge = 1.0 / radius;
	COLOR.rgb = mix(dry.rgb, wet.rgb, smoothstep(-edge, edge, p.y - disc_top(p.x, level)));
}
