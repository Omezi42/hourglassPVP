shader_type canvas_item;
// 手前の砂の面。上の縁で抜く(Architecture.md 10.24節)。
#include "res://resources/shaders/sand/front_lib.gdshaderinc"

const int DRIFTS = 12;
const int CRESTS = 12;
// 砂の盛り上がり x=位置 y=高さ z=幅
uniform vec3 drift[DRIFTS];
// 斜面 xy=低い側 zw=高い側(z<=xなら使わない)
uniform vec4 slope = vec4(0.0);
// 尾根。左から順の点をなめらかに結ぶ
uniform vec2 crest[CRESTS];
uniform int crest_n = 0;

float front_top(float x) {
	float base = slope.z > slope.x ? mix(slope.y, slope.w, smoothstep(slope.x, slope.z, x)) : front_y;
	if (crest_n > 0) {
		base = crest[0].y;
		for (int i = 0; i < crest_n - 1; i++) {
			if (x >= crest[i].x) {
				base = mix(crest[i].y, crest[i + 1].y, smoothstep(crest[i].x, crest[i + 1].x, x));
			}
		}
	}
	float y = base + 7.0 * scale * (vnoise(vec2(x * 0.0078 / scale, 4.0)) - 0.5) + 3.0 * scale * (vnoise(vec2(x * 0.031 / scale, 8.0)) - 0.5);
	for (int i = 0; i < DRIFTS; i++) {
		if (drift[i].z > 0.0) {
			y -= drift[i].y * pow(max(1.0 - abs(x - drift[i].x) / drift[i].z, 0.0), 2.0);
		}
	}
	return y;
}

void fragment() {
	vec2 p = box.xy + UV * box.zw;
	float top = front_top(p.x);
	vec3 c = sand(p, slope.z > slope.x ? slope.w : front_y);
	c = mix(c, vec3(1.0), 0.22 * smoothstep(7.0 * scale, 0.0, p.y - top));
	COLOR = vec4(c, smoothstep(-0.7, 0.7, p.y - top));
}
