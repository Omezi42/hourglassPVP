shader_type canvas_item;
// 琥珀(アンバー)。GameDesign.md 9章 / Architecture.md 10.19節。
// 柱は濃淡の渦が透ける琥珀の柱と、アンモナイトの渦を刻んだ砂岩の柱。板は琥珀と砂岩を継いだ板に、鉄の鎖と真鍮の錠前。
// 天板の上に、金の台座に据えた大きな琥珀の玉が載り、中に小さな羽虫が閉じ込められている(千年後に見つかるのはこの盤面だ)。

#include "res://resources/shaders/hourglass/hourglass_lib.gdshaderinc"
#include "res://resources/shaders/hourglass/frame_parts.gdshaderinc"

// 第3弾の土台: 借り物の部材の寄せ集め。左右の柱は同じ寸法で素材が違い、板は斜めの継ぎ目で左右の部材が違う。
// 継ぎ目は金継ぎの線でふさぎ、鉄の鎹2本で留める
const vec3 KINTSUGI = vec3(1.0, 0.76, 0.24);
const vec3 STAPLE = vec3(0.32, 0.31, 0.34);
const float SEAM_X = -0.32;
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

const vec3 AMBER_RESIN = vec3(0.94, 0.56, 0.10);
const vec3 AMBER_DEEP = vec3(0.62, 0.26, 0.04);
const vec3 SANDSTONE = vec3(0.82, 0.72, 0.54);
const vec3 BUG_INK = vec3(0.24, 0.12, 0.04);
const vec2 SLAB_HALF = vec2(0.82, 0.088);
const float POST_R = 0.056;
const vec2 GEM = vec2(0.160, 0.088);

// 濃淡の渦が透ける琥珀の柱
void resin_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float swirl = vnoise(vec2(lx * 20.0, f.p.y * 6.0 + sin(lx * 40.0)));
		vec3 col = mix(AMBER_DEEP, AMBER_RESIN, smoothstep(0.25, 0.75, swirl));
		part(acc, d, ink_of(AMBER_DEEP), shade_mat(col, n, 0.0, 1.0, f.ao), f.ow, f.px);
		add_light(acc, AMBER_RESIN, cov(d + 0.03, f.px) * 0.18 * (1.0 - abs(lx / POST_R)));
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), GOLD, 1.0);
}

// アンモナイトの渦を刻んだ砂岩の柱
void fossil_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		vec2 s = vec2(lx, (fract(f.p.y / 0.30 + 0.25) - 0.5) * 0.30);
		float r = length(s);
		float a = atan(s.y, s.x);
		float spiral = abs(fract((log(max(r, 0.002)) * 1.6 - a / 6.28318) ) - 0.5);
		float shell = cov(spiral - 0.12, 0.08) * step(r, 0.044);
		vec3 col = SANDSTONE * (0.9 + 0.12 * vnoise(f.p * 40.0));
		part(acc, d, ink_of(SANDSTONE), shade_mat(mix(col, SANDSTONE * 0.62, shell), n, 0.0, 0.4, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), GOLD, 1.0);
}

// 羽虫: 細い胴、2対の羽、脚
float gnat(vec2 b) {
	float body = sd_segment(b, vec2(-0.050, -0.010), vec2(0.040, 0.008)) - 0.010;
	body = min(body, length(b - vec2(0.050, 0.010)) - 0.013);
	float legs = 1.0;
	for (int i = 0; i < 3; i++) {
		float x = -0.012 + float(i) * 0.022;
		legs = min(legs, sd_segment(b, vec2(x, -0.004), vec2(x - 0.014, -0.040)) - 0.0035);
	}
	return min(body, legs);
}

float gnat_wings(vec2 b) {
	return min(sd_ellipse(rot(b - vec2(-0.004, 0.028), 0.5), vec2(0.040, 0.013)), sd_ellipse(rot(b - vec2(0.010, 0.022), -0.2), vec2(0.034, 0.011)));
}

// 金の台座に据えた琥珀の玉と、中に閉じ込められた羽虫
void amber_gem(inout vec4 acc, Px f) {
	float base = PLATE_Y + SLAB_HALF.y - 0.006;
	vec2 c = f.p - vec2(0.0, base + GEM.y + 0.004);
	if (abs(c.x) > GEM.x + 0.04 || abs(c.y) > GEM.y + 0.04) {
		return;
	}
	float gem = sd_ellipse(c, GEM);
	vec2 e = c / GEM;
	vec3 n = normalize(vec3(e * 0.7, max(1.0 - dot(e, e), 0.0) + 0.3));
	float depth = clamp(1.0 - length(e - vec2(-0.25, 0.3)), 0.0, 1.0);
	vec3 resin = mix(AMBER_DEEP, AMBER_RESIN * 1.08, depth);
	part(acc, gem, ink_of(AMBER_DEEP), shade_mat(resin, n, 0.0, 1.0, 1.0), f.ow, f.px);
	vec2 b = rot(c - vec2(0.012, -0.004), -0.15) / 1.25;
	inlay(acc, gem, mix(resin, vec3(1.0, 0.92, 0.70), 0.45), cov(gnat_wings(b), f.px) * 0.8, f);
	inlay(acc, gem, BUG_INK, cov(gnat(b), f.px), f);
	inlay(acc, gem, vec3(1.0, 0.96, 0.82), cov(sd_ellipse(rot(c - vec2(-0.085, 0.040), 0.5), vec2(0.040, 0.012)), f.px) * 0.8, f);
	add_light(acc, vec3(1.0, 0.80, 0.40), exp(-dot(c - vec2(-0.02, 0.01), c - vec2(-0.02, 0.01)) / 0.004) * 0.35 * cov(gem, f.px));
	inlay(acc, gem, vec3(1.0), cov(length(c - vec2(-0.090, 0.046)) - 0.014, f.px) * 0.9, f);
	float cup = max(sd_round_box(c - vec2(0.0, -GEM.y + 0.004), vec2(0.090, 0.024), 0.012), -gem - 0.002);
	part(acc, cup, ink_of(GOLD), shade_mat(GOLD, vec3(0.2, 0.5, 0.84), 1.0, 1.0, 1.0), f.ow * 0.8, f.px);
}

void art_back(inout vec4 acc, Px f) {
	vec2 a = vec2(f.p.x * 1.0, f.p.y - 1.28);
	add_light(acc, AMBER_RESIN, exp(-dot(a, a) / 0.018) * 0.26 * canvas_window(f.p));
}

void art_frame(inout vec4 acc, Px f) {
	resin_post(acc, f, -POST_X);
	fossil_post(acc, f, POST_X);
	draw_collars(acc, f, GOLD, 1.0);
	seal_slab(acc, f, f.side * PLATE_Y, SLAB_HALF, AMBER_RESIN, 0.0, SANDSTONE, 0.0);
	if (f.p.y > PLATE_Y) {
		amber_gem(acc, f);
	}
}

#include "res://resources/shaders/hourglass/art_main.gdshaderinc"
