shader_type canvas_item;
// 剣士(フェンサー)。GameDesign.md 9章 / Architecture.md 10.19節。
// 柱は菱形に刺し子を縫った白い稽古着の柱と、縦に樋を彫った剣の鋼の柱。板は稽古着と鋼を継いだ板に、交差した細剣と紅白・緑の盾。
// 天板の上に、網の面を張った紅い胸当て付きの面(マスク)が立ち、後ろで2本の練習剣が交差して先端の留め玉が覗く(切っ先は受けるためにもある)。

#include "res://resources/shaders/hourglass/hourglass_lib.gdshaderinc"
#include "res://resources/shaders/hourglass/frame_parts.gdshaderinc"

// 第3弾の土台: 借り物の部材の寄せ集め。左右の柱は同じ寸法で素材が違い、板は斜めの継ぎ目で左右の部材が違う。
// 継ぎ目は金継ぎの線でふさぎ、鉄の鎹2本で留める
const vec3 KINTSUGI = vec3(1.0, 0.76, 0.24);
const vec3 STAPLE = vec3(0.32, 0.31, 0.34);
const float SEAM_X = 0.36;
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


// 決闘の刻の印: 板の中央で交差した2本の細剣と、両端に向かい合う2人の色を塗り分けた小さな盾(一対一で器を割る)
const vec3 RAPIER_STEEL = vec3(0.84, 0.87, 0.92);
const vec3 HILT_GOLD = vec3(0.94, 0.74, 0.32);
const vec3 GRIP_LEATHER = vec3(0.40, 0.22, 0.12);
const vec2 RAPIER_HILT = vec2(0.215, -0.050);
const float GUARD_AT = 0.074;
const float SHIELD_X = 0.585;
const vec2 SHIELD_HALF = vec2(0.048, 0.060);

// 上辺が平らで、下が2つの弧で尖る盾
float sd_heater(vec2 p, vec2 hs) {
	vec2 a = vec2(abs(p.x), p.y);
	float y0 = -hs.y + 1.7320508 * hs.x;
	float d = max(a.x - hs.x, a.y - hs.y);
	if (a.y < y0) {
		d = max(d, length(a - vec2(-hs.x, y0)) - 2.0 * hs.x);
	}
	return d;
}

// 細剣1本。柄頭 hilt から切っ先 tip へ。刃・握り・鍔(十字の鍔と椀)・柄頭の順に重ねる
void rapier(inout vec4 acc, Px f, vec2 q, vec2 hilt, vec2 tip, float size) {
	vec2 dir = normalize(tip - hilt);
	vec2 nrm = vec2(-dir.y, dir.x);
	vec2 r = vec2(dot(q - hilt, dir), dot(q - hilt, nrm)) / size;
	float len = length(tip - hilt) / size;
	if (r.x < -0.04 || r.x > len + 0.03 || abs(r.y) > 0.06) {
		return;
	}
	float px = f.px / size;
	float ow = f.ow / size * 0.7;
	float s = clamp((r.x - GUARD_AT) / (len - GUARD_AT), 0.0, 1.0);
	float blade = max(abs(r.y) - mix(0.0105, 0.0022, s), max(GUARD_AT - r.x, r.x - len));
	vec3 bn = normalize(vec3(nrm * clamp(r.y / 0.0105, -1.0, 1.0) * 0.6, 0.75));
	part(acc, blade, ink_of(RAPIER_STEEL), shade_mat(RAPIER_STEEL, bn, 1.0, 1.0, 1.0), ow, px);
	float glint = cov(abs(r.y + 0.0015) - 0.0016, px) * step(GUARD_AT + 0.012, r.x) * step(r.x, len - 0.05);
	over(acc, vec3(1.0, 0.99, 0.95), glint * 0.7);
	float grip = sd_round_box(r - vec2(0.044, 0.0), vec2(0.023, 0.0088), 0.004);
	vec3 gn = normalize(vec3(nrm * clamp(r.y / 0.0088, -1.0, 1.0) * 0.8, 0.6));
	vec3 gcol = GRIP_LEATHER * (0.82 + 0.36 * step(0.5, fract(r.x * 95.0 + r.y * 40.0)));
	part(acc, grip, ink_of(GRIP_LEATHER), shade_mat(gcol, gn, 0.0, 0.6, 1.0), ow, px);
	float quillon = sd_segment(r, vec2(GUARD_AT, -0.034), vec2(GUARD_AT, 0.034)) - 0.0068;
	float cup = sd_ellipse(r - vec2(GUARD_AT + 0.005, 0.0), vec2(0.0080, 0.019));
	float pommel = length(r - vec2(0.012, 0.0)) - 0.0135;
	float hilt_d = min(min(quillon, cup), pommel);
	vec3 hn = normalize(vec3(nrm * clamp(r.y / 0.03, -1.0, 1.0) * 0.5 + dir * clamp((r.x - 0.04) / 0.05, -1.0, 1.0) * 0.2, 0.75));
	part(acc, hilt_d, ink_of(HILT_GOLD), shade_mat(HILT_GOLD, hn, 1.0, 1.0, 1.0), ow, px);
}

// 金の縁の小さな盾。field の地に、明るい斜めの帯(flip で向きを変え、左右の盾が向かい合う)
void duel_shield(inout vec4 acc, Px f, vec2 s, vec2 hs, vec3 field, float flip) {
	float d = sd_heater(s, hs);
	if (d > f.pad) {
		return;
	}
	vec3 n = normalize(vec3(s.x / hs.x * 0.35, s.y / hs.y * 0.18 + 0.12, 0.8));
	part(acc, d, ink_of(HILT_GOLD), shade_mat(HILT_GOLD, n, 1.0, 1.0, 1.0), f.ow * 0.8, f.px);
	float inner = d + hs.x * 0.2;
	over(acc, shade_mat(field, n, 0.0, 0.8, 1.0), cov(inner, f.px));
	float bend = abs(dot(s, normalize(vec2(flip, 1.0)))) - hs.x * 0.24;
	over(acc, shade_mat(mix(field, vec3(1.0, 0.97, 0.9), 0.6), n, 0.0, 0.8, 1.0), cov(max(bend, inner), f.px));
}

// 継ぎはぎの板に、継ぎ目と交差した細剣と2枚の盾を重ねる
float duel_slab(inout vec4 acc, Px f, float cy, vec2 hs, vec3 left, float left_metal, vec3 right, float right_metal, vec3 left_field, vec3 right_field) {
	float d = patch_slab(acc, f, cy, hs, left, left_metal, right, right_metal);
	vec2 q = vec2(f.p.x, f.p.y - cy);
	if (abs(q.x) > hs.x + f.pad || abs(q.y) > hs.y + f.pad) {
		return d;
	}
	patch_seam(acc, f, d, q);
	rapier(acc, f, q, vec2(RAPIER_HILT.x, RAPIER_HILT.y), vec2(-RAPIER_HILT.x, -RAPIER_HILT.y), 1.0);
	rapier(acc, f, q, vec2(-RAPIER_HILT.x, RAPIER_HILT.y), vec2(RAPIER_HILT.x, -RAPIER_HILT.y), 1.0);
	duel_shield(acc, f, q - vec2(-SHIELD_X, 0.004), SHIELD_HALF, left_field, 1.0);
	duel_shield(acc, f, q - vec2(SHIELD_X, 0.004), SHIELD_HALF, right_field, -1.0);
	return d;
}

const vec3 JACKET = vec3(0.93, 0.92, 0.87);
const vec3 EPEE_STEEL = vec3(0.64, 0.68, 0.76);
const vec3 SCORE_RED = vec3(0.88, 0.22, 0.20);
const vec3 SCORE_GREEN = vec3(0.24, 0.72, 0.36);
const vec3 MASK_MESH = vec3(0.17, 0.18, 0.22);
const vec3 BIB_RED = vec3(0.70, 0.14, 0.16);
const vec2 SLAB_HALF = vec2(0.82, 0.088);
const float POST_R = 0.056;
const vec2 MESH_HALF = vec2(0.072, 0.077);

// 菱形に刺し子を縫った白い稽古着を巻いた柱
void jacket_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		float u = clamp(lx / POST_R, -1.0, 1.0);
		vec3 n = lathe_normal(u, 0.0);
		vec2 g = vec2(asin(u) * POST_R, f.p.y) / 0.05;
		float seam = min(abs(fract(g.x + g.y) - 0.5), abs(fract(g.x - g.y) - 0.5));
		vec3 col = JACKET * (0.84 + 0.16 * smoothstep(0.0, 0.3, seam));
		float dash = step(0.45, fract((g.x + g.y) * 3.0));
		col = mix(col, JACKET * 0.58, (1.0 - smoothstep(0.025, 0.06, seam)) * dash);
		part(acc, d, ink_of(JACKET * 0.8), shade_mat(col, n, 0.0, 0.3, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), SCORE_RED, 0.0);
}

// 縦に樋を彫った剣の鋼の柱
void epee_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		float u = clamp(lx / POST_R, -1.0, 1.0);
		float a = asin(u);
		vec3 n = normalize(lathe_normal(u, 0.0) + vec3(sin(a * 6.0) * 0.32, 0.0, 0.0));
		vec3 col = EPEE_STEEL * (0.92 + 0.1 * cos(a * 6.0));
		part(acc, d, ink_of(EPEE_STEEL), shade_mat(col, n, 1.0, 1.0, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), SCORE_GREEN, 0.0);
}

// 網の面を張った練習用の面と、白く縁取った紅い胸当て。後ろで2本の練習剣が交差する
void fencing_mask(inout vec4 acc, Px f) {
	vec2 base = vec2(0.0, PLATE_Y + SLAB_HALF.y + 0.078);
	vec2 c = f.p - base;
	if (abs(c.x) > 0.34 || abs(c.y) > 0.12) {
		return;
	}
	rapier(acc, f, c, vec2(-0.31, -0.034), vec2(0.27, 0.088), 1.0);
	rapier(acc, f, c, vec2(0.31, -0.034), vec2(-0.27, 0.088), 1.0);
	for (int k = 0; k < 2; k++) {
		float sx = k == 0 ? -1.0 : 1.0;
		draw_ball(acc, f, base + vec2(sx * 0.27, 0.088), 0.016, sx < 0.0 ? SCORE_GREEN : SCORE_RED, 0.0);
	}
	vec2 m = c - vec2(0.0, 0.020);
	float mesh = sd_ellipse(m, MESH_HALF);
	vec2 b = m - vec2(0.0, -0.070);
	float bib = sd_round_box(b, vec2(0.088, 0.030), 0.026);
	vec3 bn = normalize(vec3(b.x / 0.088 * 0.5, b.y / 0.030 * 0.35, 0.8));
	part(acc, bib, ink_of(BIB_RED), shade_mat(BIB_RED, bn, 0.0, 0.5, 1.0), f.ow, f.px);
	over(acc, JACKET, cov(abs(bib + 0.008) - 0.0035, f.px) * step(b.y, -0.006));
	float rim = mesh - 0.009;
	vec3 rn = normalize(vec3(m / MESH_HALF * 0.6, 0.6));
	part(acc, rim, ink_of(RAPIER_STEEL), shade_mat(RAPIER_STEEL, rn, 1.0, 1.0, 1.0), f.ow * 0.8, f.px);
	vec2 g = m / 0.0125;
	float wire = min(abs(fract(g.x) - 0.5), abs(fract(g.y) - 0.5));
	vec3 mcol = mix(MASK_MESH, vec3(0.62, 0.65, 0.72), (1.0 - smoothstep(0.08, 0.22, wire)) * 0.75);
	mcol += exp(-dot(m - vec2(-0.028, 0.034), m - vec2(-0.028, 0.034)) / 0.0012) * 0.22;
	over(acc, mcol, cov(mesh, f.px));
}

void art_back(inout vec4 acc, Px f) {
	vec2 a = vec2(f.p.x * 1.3, f.p.y - 1.27);
	add_light(acc, vec3(0.80, 0.88, 1.0), exp(-dot(a, a) / 0.012) * 0.22 * canvas_window(f.p));
}

void art_frame(inout vec4 acc, Px f) {
	jacket_post(acc, f, -POST_X);
	epee_post(acc, f, POST_X);
	draw_collars(acc, f, EPEE_STEEL, 1.0);
	duel_slab(acc, f, f.side * PLATE_Y, SLAB_HALF, JACKET, 0.0, EPEE_STEEL, 1.0, SCORE_RED, SCORE_GREEN);
	if (f.p.y > PLATE_Y) {
		fencing_mask(acc, f);
	}
}

#include "res://resources/shaders/hourglass/art_main.gdshaderinc"
