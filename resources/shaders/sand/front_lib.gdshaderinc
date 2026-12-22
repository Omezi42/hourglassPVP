// 手前の砂の面。地形(front)と、器の足元に吹き寄せた砂(foot)が同じ模様になるように分け合う。
#include "res://resources/shaders/sand/sand_lib.gdshaderinc"

uniform vec3 sand_hi : source_color;
uniform vec3 sand_mid : source_color;
uniform vec3 sand_low : source_color;
// 砂の面が始まる高さと、画面の下端
uniform float front_y = 552.0;
uniform float bottom_y = 720.0;
// 模様の大きさ(縦画面は大きくする)
uniform float scale = 1.0;
// 描く矩形(画面の上の位置と大きさ)
uniform vec4 box = vec4(0.0, 0.0, 1280.0, 720.0);
// 砂のきらめき(字の下に敷く面では消す)
uniform float spark = 0.55;

float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		s += a * vnoise(p);
		p = p * 2.03 + 17.1;
		a *= 0.5;
	}
	return s;
}

// 風紋。奥ほど詰まって見える
float ripple(vec2 p, float top) {
	float persp = pow(max(p.y - top, 0.0) / (200.0 * scale) + 0.10, 0.62);
	float warp = 2.6 * vnoise(vec2(p.x * 0.0052 / scale, persp * 2.6)) + 0.9 * vnoise(vec2(p.x * 0.021 / scale, persp * 7.0));
	float w = persp * 17.0 + warp * 1.5 + p.x * 0.0016 / scale;
	float f = fract(w);
	float r = smoothstep(0.0, 0.72, f) * (1.0 - smoothstep(0.72, 1.0, f));
	float fade = smoothstep(0.10, 0.75, fbm(vec2(p.x * 0.0036 / scale + 9.0, persp * 1.6)));
	return (r - 0.45) * fade;
}

vec3 sand(vec2 p, float top) {
	float t = clamp((p.y - top) / (bottom_y - top), 0.0, 1.0);
	vec3 c = mix(sand_hi, sand_mid, smoothstep(0.0, 0.55, t));
	c = mix(c, sand_low, smoothstep(0.45, 1.15, t));
	float roll = fbm(vec2(p.x * 0.0030 / scale, p.y * 0.0085 / scale) + 3.0);
	c = mix(c, sand_low, smoothstep(0.42, 0.80, roll) * 0.50);
	c = mix(c, sand_hi, smoothstep(0.50, 0.22, roll) * 0.55);
	c *= 1.0 + 0.085 * ripple(p, top);
	c *= 1.0 + 0.085 * grain(p);
	return mix(c, vec3(1.0), step(0.9972, hash(floor(p) + 71.0)) * spark);
}
