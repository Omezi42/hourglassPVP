shader_type canvas_item;
// 剣闘士(グラディエイター)。GameDesign.md 9章 / Architecture.md 10.19節。
// 柱は縦に溝を彫った石灰華の柱と、槌目を打って紅い革の帯を巻いた青銅の柱。板は石灰華と青銅を継いだ板に、交差した細剣と紅・藍の盾。
// 天板の上に、つばの広い青銅の兜が右を向いて載り、格子の面頬の上に紅い馬毛の飾りが弧を描いて立つ(闘技場の砂は落ちる暇がない)。

#include "res://resources/shaders/hourglass/hourglass_lib.gdshaderinc"
#include "res://resources/shaders/hourglass/frame_parts.gdshaderinc"

// 第3弾の土台: 借り物の部材の寄せ集め。左右の柱は同じ寸法で素材が違い、板は斜めの継ぎ目で左右の部材が違う。
// 継ぎ目は金継ぎの線でふさぎ、鉄の鎹2本で留める
const vec3 KINTSUGI = vec3(1.0, 0.76, 0.24);
const vec3 STAPLE = vec3(0.32, 0.31, 0.34);
const float SEAM_X = -0.36;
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
	float ow = f.ow / size * 0.85;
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

const vec3 TRAVERTINE = vec3(0.88, 0.82, 0.68);
const vec3 BRONZE = vec3(0.76, 0.52, 0.26);
const vec3 LEGION_RED = vec3(0.76, 0.16, 0.14);
const vec3 TEAM_BLUE = vec3(0.24, 0.36, 0.72);
const vec3 CREST_RED = vec3(0.86, 0.20, 0.16);
const vec3 VISOR_DARK = vec3(0.12, 0.09, 0.08);
const vec2 SLAB_HALF = vec2(0.82, 0.088);
const float POST_R = 0.056;

// 縦に溝を彫り、小さな穴の散った石灰華の柱
void travertine_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		float u = clamp(lx / POST_R, -1.0, 1.0);
		float a = asin(u);
		vec3 n = normalize(lathe_normal(u, 0.0) + vec3(sin(a * 7.0) * 0.3, 0.0, 0.0));
		vec2 g = f.p / 0.022;
		vec2 cell = floor(g);
		float pit = step(0.78, hash21(cell + cx)) * cov(length((fract(g) - 0.5) * vec2(0.022, 0.012)) - 0.0035, f.px);
		vec3 col = TRAVERTINE * (0.92 + 0.08 * cos(a * 7.0) + 0.05 * vnoise(f.p * 14.0));
		col = mix(col, TRAVERTINE * 0.55, pit);
		part(acc, d, ink_of(TRAVERTINE * 0.8), shade_mat(col, n, 0.0, 0.2, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), TRAVERTINE, 0.0);
}

// 槌目を打った青銅の柱に、紅い革の帯を2本
void bronze_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		float u = clamp(lx / POST_R, -1.0, 1.0);
		vec2 h = vec2(vnoise(f.p * 34.0), vnoise(f.p * 34.0 + 7.3)) - 0.5;
		vec3 n = normalize(lathe_normal(u, 0.0) + vec3(h * 0.35, 0.0));
		part(acc, d, ink_of(BRONZE), shade_mat(BRONZE, n, 1.0, 0.9, f.ao), f.ow, f.px);
	}
	for (int k = 0; k < 2; k++) {
		draw_band(acc, f, vec2(cx, k == 0 ? 0.36 : -0.36), vec2(0.066, 0.030), LEGION_RED, 0.0);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), BRONZE, 1.0);
}

// つばの広い青銅の兜(右向き)。格子の面頬と、紅い馬毛の飾り
void gladiator_helm(inout vec4 acc, Px f) {
	vec2 c = f.p - vec2(0.0, PLATE_Y + SLAB_HALF.y + 0.075);
	if (abs(c.x) > 0.24 || c.y > 0.13 || c.y < -0.09) {
		return;
	}
	vec2 k = c - vec2(-0.012, -0.030);
	float ring = length(k) - 0.110;
	float crest = max(abs(ring) - 0.026, 0.050 - k.y + k.x * 0.15);
	float hair = 0.5 + 0.5 * sin(atan(k.y, k.x) * 64.0);
	vec3 cn = normalize(vec3(k / 0.110 * 0.5, 0.7));
	part(acc, crest, ink_of(CREST_RED), shade_mat(CREST_RED * (0.8 + 0.3 * hair), cn, 0.0, 0.6, 1.0), f.ow, f.px);
	vec2 dc = c - vec2(-0.006, -0.034);
	float dome = max(sd_ellipse(dc, vec2(0.100, 0.104)), -dc.y);
	vec3 dn = normalize(vec3(dc / vec2(0.100, 0.104) * 0.6, 0.7));
	part(acc, dome, ink_of(BRONZE), shade_mat(BRONZE, dn, 1.0, 1.0, 1.0), f.ow, f.px);
	float grill = max(dome + 0.010, max(0.004 - dc.x, dc.y - 0.066));
	vec2 g = (dc - vec2(0.0, 0.004)) / vec2(0.016, 0.0145);
	float grid = min(abs(fract(g.x) - 0.5), abs(fract(g.y) - 0.5));
	vec3 vcol = mix(VISOR_DARK, shade_mat(BRONZE * 1.15, dn, 1.0, 1.0, 1.0), 1.0 - smoothstep(0.14, 0.26, grid));
	part(acc, grill, ink_of(BRONZE), vcol, f.ow * 0.6, f.px);
	vec2 b = c - vec2(0.004, -0.036);
	float brim = sd_ellipse(b, vec2(0.165, 0.019));
	vec3 bn = normalize(vec3(b.x / 0.150 * 0.4, b.y / 0.018 * 0.6, 0.7));
	part(acc, brim, ink_of(BRONZE), shade_mat(BRONZE, bn, 1.0, 1.0, 1.0), f.ow, f.px);
}

void art_back(inout vec4 acc, Px f) {
	vec2 a = vec2(f.p.x * 1.3, f.p.y - 1.27);
	add_light(acc, vec3(1.0, 0.78, 0.46), exp(-dot(a, a) / 0.012) * 0.22 * canvas_window(f.p));
}

void art_frame(inout vec4 acc, Px f) {
	travertine_post(acc, f, -POST_X);
	bronze_post(acc, f, POST_X);
	draw_collars(acc, f, BRONZE, 1.0);
	duel_slab(acc, f, f.side * PLATE_Y, SLAB_HALF, TRAVERTINE, 0.0, BRONZE, 1.0, LEGION_RED, TEAM_BLUE);
	if (f.p.y > PLATE_Y) {
		gladiator_helm(acc, f);
	}
}

#include "res://resources/shaders/hourglass/art_main.gdshaderinc"
