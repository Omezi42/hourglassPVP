shader_type canvas_item;
// 鎖(チェイン)。GameDesign.md 9章 / Architecture.md 10.19節。
// 柱はねじりを入れた鍛鉄の柱と、麻縄を斜めに巻いた樫の柱。板は鍛鉄と樫を継いだ板に、鉄の鎖と真鍮の錠前。
// 天板の上に大きな鉄の環が1つ立ち、左右へ横向きの環が垂れて板へ続く。環の中に金の砂粒が一粒、宙に止まっている。

#include "res://resources/shaders/hourglass/hourglass_lib.gdshaderinc"
#include "res://resources/shaders/hourglass/frame_parts.gdshaderinc"

// 第3弾の土台: 借り物の部材の寄せ集め。左右の柱は同じ寸法で素材が違い、板は斜めの継ぎ目で左右の部材が違う。
// 継ぎ目は金継ぎの線でふさぎ、鉄の鎹2本で留める
const vec3 KINTSUGI = vec3(1.0, 0.76, 0.24);
const vec3 STAPLE = vec3(0.32, 0.31, 0.34);
const float SEAM_X = 0.42;
const float SEAM_SLANT = 0.70;

float seam_dist(vec2 q) {
	return q.x - SEAM_X - q.y * SEAM_SLANT - 0.030 * abs(fract(q.y * 9.0 + 0.3) - 0.5);
}

float patch_slab(inout vec4 acc, Px f, float cy, vec2 hs, vec3 left, float left_metal, vec3 right, float right_metal) {
	vec2 q = vec2(f.p.x, f.p.y - cy);
	float d = sd_round_box(q, hs, 0.018);
	if (abs(q.x) > hs.x + f.pad || abs(q.y) > hs.y + f.pad) {
		return d;
	}
	float v = q.y / hs.y;
	float ny = smoothstep(0.38, 0.54, v) * 0.75 - smoothstep(0.42, 0.58, -v) * 0.8;
	float end_round = smoothstep(hs.x - 0.07, hs.x, abs(q.x)) * sign(q.x);
	vec3 n = normalize(vec3(q.x / hs.x * 0.22 + end_round * 0.9, ny, 0.72));
	float k = clamp(0.5 + seam_dist(q) / f.px, 0.0, 1.0);
	vec3 fill = mix(shade_mat(left, n, left_metal, 0.4, 1.0), shade_mat(right, n, right_metal, 0.4, 1.0), k);
	part(acc, d, mix(ink_of(left), ink_of(right), k), fill, f.ow, f.px);
	return d;
}

void patch_seam(inout vec4 acc, Px f, float d, vec2 q) {
	float s = abs(seam_dist(q));
	inlay(acc, d, ink_of(KINTSUGI), cov(s - 0.020, f.px), f);
	inlay(acc, d, KINTSUGI, cov(s - 0.011, f.px), f);
	inlay(acc, d, vec3(1.0, 0.95, 0.76), cov(s - 0.0035, f.px) * 0.9, f);
	for (int k = 0; k < 2; k++) {
		float y = k == 0 ? 0.052 : -0.056;
		vec2 r = q - vec2(SEAM_X + y * SEAM_SLANT, y);
		float bar = sd_round_box(r, vec2(0.054, 0.012), 0.005);
		inlay(acc, d, ink_of(STAPLE), cov(bar - 0.006, f.px), f);
		inlay(acc, d, shade_mat(STAPLE, vec3(0.0, 0.5, 0.86), 1.0, 0.8, 1.0), cov(bar, f.px), f);
		for (int j = 0; j < 2; j++) {
			inlay(acc, d, KINTSUGI * 0.85, cov(length(r - vec2(j == 0 ? -0.042 : 0.042, 0.0)) - 0.0065, f.px), f);
		}
	}
}

// 三角形の距離(飾りの刃・破片に使う)
float sd_tri(vec2 p, vec2 a, vec2 b, vec2 c) {
	vec2 e0 = b - a;
	vec2 e1 = c - b;
	vec2 e2 = a - c;
	vec2 v0 = p - a;
	vec2 v1 = p - b;
	vec2 v2 = p - c;
	vec2 pq0 = v0 - e0 * clamp(dot(v0, e0) / dot(e0, e0), 0.0, 1.0);
	vec2 pq1 = v1 - e1 * clamp(dot(v1, e1) / dot(e1, e1), 0.0, 1.0);
	vec2 pq2 = v2 - e2 * clamp(dot(v2, e2) / dot(e2, e2), 0.0, 1.0);
	float s = sign(e0.x * e2.y - e0.y * e2.x);
	vec2 d = min(min(vec2(dot(pq0, pq0), s * (v0.x * e0.y - v0.y * e0.x)), vec2(dot(pq1, pq1), s * (v1.x * e1.y - v1.y * e1.x))), vec2(dot(pq2, pq2), s * (v2.x * e2.y - v2.y * e2.x)));
	return -sqrt(d.x) * sign(d.y);
}

// 封じの刻の印: 板を横切る鉄の鎖と、中央に掛けた真鍮の錠前(対局画面の台座の鎖・檻の印と同じ言葉)
const vec3 SEAL_IRON = vec3(0.46, 0.47, 0.52);
const vec3 SEAL_BRASS = vec3(0.86, 0.66, 0.30);
const float LINK_STEP = 0.15;
const vec2 LINK_FACE = vec2(0.094, 0.044);
const float LINK_WIRE = 0.019;
const vec2 LINK_EDGE = vec2(0.090, 0.015);
const float CHAIN_END = 0.70;

// 板の前を横切る鎖。正面を向いた環と横を向いた環が交互に並ぶ
void seal_chain(inout vec4 acc, Px f, vec2 q) {
	if (abs(q.y) > LINK_FACE.y + f.pad || abs(q.x) > CHAIN_END + LINK_FACE.x + f.pad) {
		return;
	}
	float n0 = floor(q.x / LINK_STEP + 0.5);
	for (int pass = 0; pass < 2; pass++) {
		for (int k = -1; k <= 1; k++) {
			float n = n0 + float(k);
			bool face = mod(n, 2.0) < 0.5;
			if (face != (pass == 0) || abs(n * LINK_STEP) > CHAIN_END) {
				continue;
			}
			vec2 r = q - vec2(n * LINK_STEP, 0.0);
			if (face) {
				float ring = abs(sd_round_box(r, LINK_FACE - LINK_WIRE * 0.5, LINK_FACE.y - LINK_WIRE * 0.5)) - LINK_WIRE * 0.5;
				vec3 nn = normalize(vec3(r.x / LINK_FACE.x * 0.4, r.y / LINK_FACE.y * 0.7, 0.6));
				part(acc, ring, ink_of(SEAL_IRON), shade_mat(SEAL_IRON, nn, 1.0, 1.0, 1.0), f.ow * 0.8, f.px);
			} else {
				float bar = sd_round_box(r, LINK_EDGE, LINK_EDGE.y);
				vec3 nn = normalize(vec3(r.x / LINK_EDGE.x * 0.3, r.y / LINK_EDGE.y * 0.8, 0.6));
				part(acc, bar, ink_of(SEAL_IRON), shade_mat(SEAL_IRON, nn, 1.0, 1.0, 1.0), f.ow * 0.8, f.px);
			}
		}
	}
}

// 真鍮の錠前。弦(つる)が鎖に掛かり、胴に鍵穴
void seal_padlock(inout vec4 acc, Px f, vec2 q) {
	if (abs(q.x) > 0.09 || abs(q.y) > 0.11) {
		return;
	}
	vec2 s = q - vec2(0.0, 0.022);
	float shackle = max(abs(length(s) - 0.036) - 0.011, -s.y);
	shackle = min(shackle, max(abs(abs(s.x) - 0.036) - 0.011, max(s.y, -s.y - 0.03)));
	vec3 sn = normalize(vec3(s.x / 0.05, 0.3, 0.7));
	part(acc, shackle, ink_of(SEAL_IRON), shade_mat(SEAL_IRON * 1.15, sn, 1.0, 1.0, 1.0), f.ow * 0.8, f.px);
	vec2 b = q - vec2(0.0, -0.030);
	float body = sd_round_box(b, vec2(0.060, 0.044), 0.014);
	vec3 bn = normalize(vec3(b.x / 0.060 * 0.5, b.y / 0.044 * 0.35, 0.75));
	part(acc, body, ink_of(SEAL_BRASS), shade_mat(SEAL_BRASS, bn, 1.0, 1.0, 1.0), f.ow, f.px);
	float hole = min(length(b - vec2(0.0, 0.010)) - 0.012, sd_round_box(b - vec2(0.0, -0.010), vec2(0.005, 0.016), 0.003));
	over(acc, ink_of(SEAL_BRASS), cov(hole, f.px));
}

// 継ぎはぎの板に、継ぎ目と鎖と錠前を重ねる
float seal_slab(inout vec4 acc, Px f, float cy, vec2 hs, vec3 left, float left_metal, vec3 right, float right_metal) {
	float d = patch_slab(acc, f, cy, hs, left, left_metal, right, right_metal);
	vec2 q = vec2(f.p.x, f.p.y - cy);
	if (abs(q.x) > hs.x + f.pad || abs(q.y) > hs.y + f.pad) {
		return d;
	}
	patch_seam(acc, f, d, q);
	seal_chain(acc, f, q);
	for (int k = 0; k < 2; k++) {
		draw_ball(acc, f, vec2((k == 0 ? -1.0 : 1.0) * (CHAIN_END + LINK_FACE.x * 0.4), cy), 0.024, SEAL_IRON, 1.0);
	}
	seal_padlock(acc, f, q);
	return d;
}

const vec3 WROUGHT = vec3(0.38, 0.39, 0.44);
const vec3 OAK = vec3(0.64, 0.44, 0.25);
const vec3 HEMP = vec3(0.86, 0.76, 0.52);
const vec3 GRAIN_GOLD = vec3(1.0, 0.80, 0.34);
const vec2 SLAB_HALF = vec2(0.82, 0.088);
const float POST_R = 0.056;
const vec2 BIG_LINK = vec2(0.100, 0.070);
const float BIG_WIRE = 0.028;
const float BIG_ROUND = 0.066;

// ねじりを入れた鍛鉄の柱
void wrought_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		float u = clamp(lx / POST_R, -1.0, 1.0);
		float twist = sin((f.p.y * 18.0 + asin(u) * 1.6) * 3.14159);
		vec3 n = normalize(lathe_normal(u, 0.0) + vec3(0.0, twist * 0.35, 0.0));
		part(acc, d, ink_of(WROUGHT), shade_mat(WROUGHT * (0.9 + 0.12 * twist), n, 1.0, 0.9, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), WROUGHT, 1.0);
}

// 麻縄を斜めに巻いた樫の柱
void roped_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float band = step(abs(f.p.y), 0.62);
		float wrap = fract((f.p.y + lx * 0.6) / 0.045);
		float rope = band * step(0.12, wrap);
		vec3 wood = OAK * (0.9 + 0.14 * sin(f.p.y * 60.0 + vnoise(f.p * 20.0) * 3.0));
		vec3 col = mix(wood, HEMP * (0.78 + 0.3 * sin(wrap * 3.14159)), rope);
		part(acc, d, ink_of(OAK), shade_mat(col, n, 0.0, 0.5, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), WROUGHT, 1.0);
}

// 天板の上の大きな鉄の環と、左右へ垂れる横向きの環。環の中に宙に止まった金の砂粒
void hanging_link(inout vec4 acc, Px f) {
	vec2 c = f.p - vec2(0.0, PLATE_Y + SLAB_HALF.y + BIG_LINK.y + BIG_WIRE * 0.5 - 0.004);
	if (abs(c.x) > 0.42 || abs(c.y) > BIG_LINK.y + BIG_WIRE) {
		return;
	}
	for (int k = 0; k < 2; k++) {
		float sx = k == 0 ? -1.0 : 1.0;
		for (int j = 0; j < 2; j++) {
			vec2 a = vec2(sx * (0.098 + float(j) * 0.125), -0.004 - float(j) * 0.040);
			vec2 b = a + vec2(sx * 0.135, -0.040);
			float bar = sd_segment(c, a, b) - (j == 0 ? 0.022 : 0.024);
			vec2 dir = normalize(b - a);
			float across = dot(c - a, vec2(-dir.y, dir.x));
			vec3 n = normalize(vec3(0.0, across / 0.024 * 0.8, 0.6));
			if (j == 1) {
				float hole = sd_segment(c, a + dir * 0.035, b - dir * 0.035) - 0.010;
				bar = abs(bar + 0.006) - 0.016;
				bar = max(bar, -hole);
			}
			part(acc, bar, ink_of(SEAL_IRON), shade_mat(SEAL_IRON, n, 1.0, 1.0, 1.0), f.ow, f.px);
		}
	}
	float ring = abs(sd_round_box(c, BIG_LINK, BIG_ROUND)) - BIG_WIRE * 0.5;
	vec3 rn = normalize(vec3(c.x / BIG_LINK.x * 0.5, c.y / BIG_LINK.y * 0.5, 0.6));
	part(acc, ring, ink_of(SEAL_IRON), shade_mat(SEAL_IRON * 1.1, rn, 1.0, 1.0, 1.0), f.ow, f.px);
	vec2 g = c - vec2(0.0, 0.004);
	float grain = sd_ellipse(g, vec2(0.034, 0.040));
	vec3 gn = normalize(vec3(g / 0.04, 0.6));
	part(acc, grain, ink_of(GRAIN_GOLD), shade_mat(GRAIN_GOLD, gn, 0.4, 1.0, 1.0), f.ow * 0.8, f.px);
	add_light(acc, GRAIN_GOLD, exp(-dot(g, g) / 0.004) * 0.35);
}

void art_back(inout vec4 acc, Px f) {
	vec2 a = vec2(f.p.x * 1.4, f.p.y - 1.29);
	add_light(acc, GRAIN_GOLD, exp(-dot(a, a) / 0.010) * 0.22 * canvas_window(f.p));
}

void art_frame(inout vec4 acc, Px f) {
	wrought_post(acc, f, -POST_X);
	roped_post(acc, f, POST_X);
	draw_collars(acc, f, WROUGHT, 1.0);
	seal_slab(acc, f, f.side * PLATE_Y, SLAB_HALF, WROUGHT, 1.0, OAK, 0.0);
	if (f.p.y > PLATE_Y) {
		hanging_link(acc, f);
	}
}

#include "res://resources/shaders/hourglass/art_main.gdshaderinc"
