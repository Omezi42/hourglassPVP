shader_type canvas_item;
// 砂に立つ物の足元。0 = 日と反対の側へ落ちる影 / 1 = 裾に吹き寄せた砂(Architecture.md 10.24節)。
#include "res://resources/shaders/sand/front_lib.gdshaderinc"

uniform int part = 0;
// xy=足元 z=半幅 w=高さ
uniform vec4 one = vec4(0.0);
uniform float seed = 0.0;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 p = box.xy + UV * box.zw;
	vec4 m = one;
	if (part == 0) {
		vec2 sh = (p - vec2(m.x + m.z * 0.36, m.y + m.w * 0.35)) / vec2(m.z * 0.60, m.w * 1.05);
		COLOR = vec4(sand_low * 0.60, 0.62 * exp(-dot(sh, sh) * 1.7)) * tint;
	} else {
		vec3 c = sand(p, front_y);
		float u = (p.x - m.x) / m.z;
		float inside = smoothstep(1.0, 0.86, abs(u));
		float bump = m.w * exp(-pow((u + 0.42) / 0.40, 2.0)) + m.w * 0.35 * exp(-pow((u - 0.55) / 0.30, 2.0));
		float y = m.y - bump + 3.0 * scale * (vnoise(vec2(p.x * 0.045 / scale, seed * 7.0)) - 0.5);
		// 足元より手前は下の地形へ溶かす(砂に描いた輪を隠さないため)
		float hit = smoothstep(-0.7, 0.7, p.y - y) * step(abs(u), 1.0) * smoothstep(m.y + m.w * 0.8, m.y + m.w * 0.35, p.y);
		c = mix(c, vec3(1.0), 0.26 * smoothstep(5.0 * scale, 0.0, p.y - y) * step(y, p.y) * inside * smoothstep(0.5, -0.5, u));
		COLOR = vec4(c, hit) * tint;
	}
}
