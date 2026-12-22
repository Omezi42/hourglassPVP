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

// 画面の移り変わり(sky.gdshader と同じ)。前の姿の砂の面
uniform float away = 0.0;
uniform float way = 1.0;
uniform vec3 from_drift[DRIFTS];
uniform vec4 from_slope = vec4(0.0);
uniform vec2 from_crest[CRESTS];
uniform int from_crest_n = 0;
uniform float from_y = 552.0;
// いちばん手前なので、遠くの砂丘より長く流れる
const float DRIFT = 380.0;

// 砂の面の上端。姿ごとに uniform の名前だけが違う
#define TOP_OF(NAME, FLAT, SLOPE, CREST, CREST_N, MOUND) \
float NAME(float x) { \
	float base = SLOPE.z > SLOPE.x ? mix(SLOPE.y, SLOPE.w, smoothstep(SLOPE.x, SLOPE.z, x)) : FLAT; \
	if (CREST_N > 0) { \
		base = CREST[0].y; \
		for (int i = 0; i < CREST_N - 1; i++) { \
			if (x >= CREST[i].x) { \
				base = mix(CREST[i].y, CREST[i + 1].y, smoothstep(CREST[i].x, CREST[i + 1].x, x)); \
			} \
		} \
	} \
	float y = base + 7.0 * scale * (vnoise(vec2(x * 0.0078 / scale, 4.0)) - 0.5) + 3.0 * scale * (vnoise(vec2(x * 0.031 / scale, 8.0)) - 0.5); \
	for (int i = 0; i < DRIFTS; i++) { \
		if (MOUND[i].z > 0.0) { \
			y -= MOUND[i].y * pow(max(1.0 - abs(x - MOUND[i].x) / MOUND[i].z, 0.0), 2.0); \
		} \
	} \
	return y; \
}

TOP_OF(front_top, front_y, slope, crest, crest_n, drift)
TOP_OF(from_top, from_y, from_slope, from_crest, from_crest_n, from_drift)

void fragment() {
	vec2 p = box.xy + UV * box.zw;
	vec2 q = p - vec2(way * DRIFT * away, 0.0);
	float top = front_top(q.x);
	vec3 c = sand(q, slope.z > slope.x ? slope.w : front_y);
	if (away > 0.0) {
		vec2 r = p + vec2(way * DRIFT * (1.0 - away), 0.0);
		c = mix(c, sand(r, from_slope.z > from_slope.x ? from_slope.w : from_y), away);
		top = mix(top, from_top(r.x), away);
	}
	c = mix(c, vec3(1.0), 0.22 * smoothstep(7.0 * scale, 0.0, p.y - top));
	COLOR = vec4(c, smoothstep(-0.7, 0.7, p.y - top));
}
