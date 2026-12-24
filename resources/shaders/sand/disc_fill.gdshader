shader_type canvas_item;
// 日の中に下から溜まる砂。昇格の場面で段位の徽章の後ろを満たす(Architecture.md 10.16節)。

uniform vec4 lit : source_color;
uniform vec4 deep : source_color;
// 0〜1。溜まった高さ
uniform float level = 0.0;

float grain(vec2 p) {
	return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float swell = level * (1.0 - level) * 4.0;
	// 溜まりかけの面は中央が盛り、揺れながら上がる
	float top = 1.06 - 2.12 * level;
	top += swell * (0.16 * p.x * p.x - 0.08 + 0.03 * sin(p.x * 6.0 + level * 18.0));
	float edge = fwidth(p.y) * 1.5;
	float inside = smoothstep(1.0, 1.0 - fwidth(length(p)) * 2.0, length(p));
	float body = smoothstep(top - edge, top + edge, p.y);
	float depth = clamp((p.y - top) * 0.7, 0.0, 1.0);
	vec3 c = mix(lit.rgb, deep.rgb, depth);
	c *= 0.95 + 0.1 * grain(UV / fwidth(UV) * 0.5);
	c = mix(c, vec3(1.0), 0.35 * smoothstep(0.05, 0.0, p.y - top));
	COLOR = vec4(c, inside * body) * COLOR;
}
