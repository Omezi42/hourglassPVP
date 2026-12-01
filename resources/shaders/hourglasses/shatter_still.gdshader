shader_type canvas_item;
// 砕氷(シャッター)。GameDesign.md 9章 / Architecture.md 10.19節。
// 柱はひびの走る淡い水色の氷の柱と、槌の跡を打ち込んだ鉄の柱。板は氷と鉄を継いだ板に、鉄の鎖と真鍮の錠前。
// 天板の上に尖った氷の結晶の塊が立ち、真ん中をジグザグのひびが縦に割って、欠けた破片が2つ左右へ飛んでいる(凍ったものは一番よく割れる)。

#include "res://resources/shaders/hourglass/hourglass_lib.gdshaderinc"
#include "res://resources/shaders/hourglass/frame_parts.gdshaderinc"

// 第3弾の土台: 借り物の部材の寄せ集め。左右の柱は同じ寸法で素材が違い、板は斜めの継ぎ目で左右の部材が違う。
// 継ぎ目は金継ぎの線でふさぎ、鉄の鎹2本で留める
const vec3 KINTSUGI = vec3(1.0, 0.76, 0.24);
const vec3 STAPLE = vec3(0.32, 0.31, 0.34);
const float SEAM_X = 0.40;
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

const vec3 ICE = vec3(0.72, 0.92, 1.0);
const vec3 ICE_DEEP = vec3(0.36, 0.66, 0.86);
const vec3 HAMMERED = vec3(0.36, 0.38, 0.44);
const vec2 SLAB_HALF = vec2(0.82, 0.088);
const float POST_R = 0.056;

// ひびの走る淡い水色の氷の柱
void ice_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float seg = floor(f.p.y / 0.22);
		float y = f.p.y - seg * 0.22;
		float crack = abs(y - 0.11 - lx * (mod(seg, 2.0) < 0.5 ? 0.9 : -0.9) - 0.02 * sin(lx * 90.0));
		vec3 col = mix(ICE, ICE_DEEP, 0.35 + 0.35 * vnoise(vec2(lx * 30.0, f.p.y * 8.0)));
		col = mix(col, vec3(1.0), cov(crack - 0.004, f.px) * 0.9);
		part(acc, d, ink_of(ICE_DEEP), shade_mat(col, n, 0.0, 1.0, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), SILVER, 1.0);
}

// 槌の跡を打ち込んだ鉄の柱
void hammered_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		float row = floor(f.p.y / 0.06);
		vec2 s = vec2(fract(lx / 0.05 + mod(row, 2.0) * 0.5) - 0.5, fract(f.p.y / 0.06) - 0.5);
		vec3 n = normalize(lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0) + vec3(s.x * 0.6, s.y * 0.6, 0.0));
		part(acc, d, ink_of(HAMMERED), shade_mat(HAMMERED, n, 1.0, 0.9, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), SILVER, 1.0);
}

// 結晶1本(底の中心 b、高さ h、半幅 w、傾き t)
float shard(vec2 p, vec2 b, float h, float w, float t) {
	vec2 q = rot(p - b, t);
	float body = max(abs(q.x) - w, -q.y);
	float point = (abs(q.x) * h / w * 0.32 + q.y - h) * 0.7;
	return max(body, point);
}

// 尖った氷の結晶の塊と縦のひび、飛び散る2つの破片
void ice_cluster(inout vec4 acc, Px f) {
	float base = PLATE_Y + SLAB_HALF.y - 0.010;
	vec2 c = f.p - vec2(0.0, base);
	if (abs(c.x) > 0.40 || c.y < -0.01 || c.y > 0.20) {
		return;
	}
	float big = shard(c, vec2(0.0, 0.0), 0.172, 0.072, 0.0);
	float left = shard(c, vec2(-0.100, 0.0), 0.125, 0.054, 0.40);
	float right = shard(c, vec2(0.100, 0.0), 0.118, 0.052, -0.40);
	for (int k = 0; k < 3; k++) {
		float d = k == 0 ? left : (k == 1 ? right : big);
		float facet = k == 0 ? -0.4 : (k == 1 ? 0.4 : 0.0);
		vec3 n = normalize(vec3(facet + c.x * 2.0, 0.3, 0.8));
		float side = step(0.0, c.x - (k == 0 ? -0.100 : (k == 1 ? 0.100 : 0.0)));
		vec3 col = mix(ICE, ICE_DEEP, side * 0.45);
		part(acc, d, ink_of(ICE_DEEP), shade_mat(col, n, 0.0, 1.0, 1.0), f.ow, f.px);
	}
	float zig = abs(c.x - 0.020 * (abs(fract(c.y / 0.050) - 0.5) * 4.0 - 1.0));
	over(acc, ink_of(ICE_DEEP) * 1.3, cov(zig - 0.007, f.px) * cov(big + 0.004, f.px) * step(0.02, c.y));
	over(acc, vec3(1.0), cov(abs(c.x + 0.030) - 0.006, f.px) * cov(big + 0.010, f.px) * step(0.03, c.y) * step(c.y, 0.11) * 0.8);
	for (int k = 0; k < 2; k++) {
		float sx = k == 0 ? -1.0 : 1.0;
		vec2 at = vec2(sx * 0.245, 0.110 - float(k) * 0.025);
		float chip = sd_tri(c, at + vec2(-0.026, -0.016), at + vec2(0.028, -0.010), at + vec2(sx * 0.008, 0.030));
		part(acc, chip, ink_of(ICE_DEEP), shade_mat(ICE, vec3(0.3, 0.4, 0.86), 0.0, 1.0, 1.0), f.ow * 0.8, f.px);
		over(acc, vec3(1.0), star4(c - at - vec2(sx * 0.050, 0.025), 0.030) * 0.9);
	}
}

void art_back(inout vec4 acc, Px f) {
	vec2 a = vec2(f.p.x * 1.2, f.p.y - 1.28);
	add_light(acc, ICE, exp(-dot(a, a) / 0.014) * 0.26 * canvas_window(f.p));
}

void art_frame(inout vec4 acc, Px f) {
	ice_post(acc, f, -POST_X);
	hammered_post(acc, f, POST_X);
	draw_collars(acc, f, SILVER, 1.0);
	seal_slab(acc, f, f.side * PLATE_Y, SLAB_HALF, ICE, 0.0, HAMMERED, 1.0);
	if (f.p.y > PLATE_Y) {
		ice_cluster(acc, f);
	}
}

#include "res://resources/shaders/hourglass/art_main.gdshaderinc"
