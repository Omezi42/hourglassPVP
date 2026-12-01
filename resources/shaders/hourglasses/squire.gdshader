shader_type canvas_item;
// 従者(スクワイア)。GameDesign.md 9章 / Architecture.md 10.19節。
// 柱は革紐を斜めに巻いて真鍮の留め具を付けたトネリコの柱と、黒い皮目の走る白樺の柱。板はトネリコと白樺を継いだ板に、交差した細剣と革色・緑の盾。
// 天板の上に、鉄の縁と鉄の鋲を付けた木の丸盾が立ち、後ろに鞘に収めた主の剣が斜めに渡る(主の剣を持って先に走る)。

#include "res://resources/shaders/hourglass/hourglass_lib.gdshaderinc"
#include "res://resources/shaders/hourglass/frame_parts.gdshaderinc"

// 第3弾の土台: 借り物の部材の寄せ集め。左右の柱は同じ寸法で素材が違い、板は斜めの継ぎ目で左右の部材が違う。
// 継ぎ目は金継ぎの線でふさぎ、鉄の鎹2本で留める
const vec3 KINTSUGI = vec3(1.0, 0.76, 0.24);
const vec3 STAPLE = vec3(0.32, 0.31, 0.34);
const float SEAM_X = -0.34;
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

const vec3 ASH = vec3(0.80, 0.62, 0.40);
const vec3 STRAP = vec3(0.46, 0.27, 0.14);
const vec3 BUCKLE = vec3(0.88, 0.70, 0.34);
const vec3 BIRCH = vec3(0.93, 0.91, 0.85);
const vec3 BIRCH_MARK = vec3(0.20, 0.18, 0.17);
const vec3 LIVERY_GREEN = vec3(0.22, 0.56, 0.30);
const vec3 BUCKLER_WOOD = vec3(0.70, 0.46, 0.24);
const vec3 BUCKLER_IRON = vec3(0.46, 0.47, 0.52);
const vec3 SCABBARD = vec3(0.40, 0.21, 0.12);
const vec2 SLAB_HALF = vec2(0.82, 0.088);
const float POST_R = 0.056;
const float BUCKLER_R = 0.090;

// 革紐を斜めに巻いたトネリコの柱と、真ん中の真鍮の留め具
void strapped_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float wrap = fract((f.p.y - lx * 1.1) / 0.13);
		float strap = step(wrap, 0.36) * step(abs(f.p.y), 0.86);
		vec3 wood = ASH * (0.9 + 0.12 * sin(f.p.y * 55.0 + vnoise(f.p * 18.0) * 3.0));
		vec3 col = mix(wood, STRAP * (0.85 + 0.3 * sin(wrap / 0.36 * 3.14159)), strap);
		part(acc, d, ink_of(ASH), shade_mat(col, n, 0.0, 0.5, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, 0.0), vec2(0.072, 0.026), BUCKLE, 1.0);
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), STRAP, 0.0);
}

// 黒い皮目が横に走る白樺の柱
void birch_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		vec2 g = vec2(lx / 0.05, f.p.y / 0.075);
		vec2 cell = floor(g);
		vec2 l = (fract(g) - 0.5) * vec2(0.05, 0.075);
		float w = 0.008 + 0.012 * hash21(cell + 3.0);
		float mark = step(0.45, hash21(cell + vec2(cx, 0.0))) * cov(max(abs(l.x) - w, abs(l.y) - 0.0045), f.px);
		vec3 col = mix(BIRCH * (0.94 + 0.08 * vnoise(f.p * 30.0)), BIRCH_MARK, mark);
		part(acc, d, ink_of(BIRCH * 0.8), shade_mat(col, n, 0.0, 0.3, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), LIVERY_GREEN, 0.0);
}

// 鞘に収めた主の剣(左上に柄、右下に鞘の先)
void sheathed_sword(inout vec4 acc, Px f, vec2 c) {
	vec2 hilt = vec2(-0.255, 0.066);
	vec2 tip = vec2(0.27, -0.040);
	vec2 dir = normalize(tip - hilt);
	vec2 nrm = vec2(-dir.y, dir.x);
	vec2 r = vec2(dot(c - hilt, dir), dot(c - hilt, nrm));
	float len = length(tip - hilt);
	if (r.x < -0.04 || r.x > len + 0.03 || abs(r.y) > 0.06) {
		return;
	}
	float sheath = sd_round_box(r - vec2((0.10 + len) * 0.5, 0.0), vec2((len - 0.10) * 0.5, 0.017), 0.012);
	vec3 sn = normalize(vec3(nrm * clamp(r.y / 0.017, -1.0, 1.0) * 0.7, 0.7));
	part(acc, sheath, ink_of(SCABBARD), shade_mat(SCABBARD, sn, 0.0, 0.6, 1.0), f.ow, f.px);
	float chape = max(sheath, len - 0.05 - r.x);
	over(acc, shade_mat(BUCKLE, sn, 1.0, 1.0, 1.0), cov(chape + 0.004, f.px));
	float throat = max(sheath, abs(r.x - 0.118) - 0.014);
	over(acc, shade_mat(BUCKLE, sn, 1.0, 1.0, 1.0), cov(throat + 0.004, f.px));
	float grip = sd_round_box(r - vec2(0.050, 0.0), vec2(0.030, 0.010), 0.004);
	vec3 gcol = STRAP * (0.8 + 0.4 * step(0.5, fract(r.x * 80.0 + r.y * 30.0)));
	part(acc, grip, ink_of(STRAP), shade_mat(gcol, sn, 0.0, 0.5, 1.0), f.ow * 0.8, f.px);
	float guard = sd_segment(r, vec2(0.090, -0.042), vec2(0.090, 0.042)) - 0.010;
	float pommel = length(r - vec2(0.012, 0.0)) - 0.017;
	part(acc, min(guard, pommel), ink_of(BUCKLE), shade_mat(BUCKLE, sn, 1.0, 1.0, 1.0), f.ow * 0.8, f.px);
}

// 鉄の縁と鉄の鋲を付けた板張りの丸盾
void buckler(inout vec4 acc, Px f, vec2 c) {
	float d = length(c) - BUCKLER_R;
	if (d > f.pad) {
		return;
	}
	vec3 n = normalize(vec3(c / BUCKLER_R * 0.45, 0.8));
	float plank = abs(fract(c.x / 0.036 + 0.5) - 0.5) * 0.036;
	vec3 wood = BUCKLER_WOOD * (0.88 + 0.16 * hash21(vec2(floor(c.x / 0.036 + 0.5), 1.0)) + 0.06 * sin(c.y * 90.0 + c.x * 20.0));
	wood = mix(wood, ink_of(BUCKLER_WOOD), cov(plank - 0.002, f.px) * 0.7);
	part(acc, d, ink_of(BUCKLER_IRON), shade_mat(BUCKLER_IRON, n, 1.0, 0.9, 1.0), f.ow, f.px);
	over(acc, shade_mat(wood, n, 0.0, 0.4, 1.0), cov(d + 0.016, f.px));
	for (int k = 0; k < 8; k++) {
		float a = float(k) * 0.7853982 + 0.39;
		vec2 at = vec2(cos(a), sin(a)) * (BUCKLER_R - 0.008);
		over(acc, shade_mat(BUCKLER_IRON * 1.3, n, 1.0, 1.0, 1.0), cov(length(c - at) - 0.0055, f.px));
	}
	vec2 bc = c - vec2(0.0, 0.0);
	float boss = length(bc) - 0.026;
	vec3 bn = normalize(vec3(bc / 0.026 * 0.8, 0.6));
	part(acc, boss, ink_of(BUCKLER_IRON), shade_mat(BUCKLER_IRON, bn, 1.0, 1.0, 1.0), f.ow * 0.8, f.px);
}

void squire_top(inout vec4 acc, Px f) {
	vec2 c = f.p - vec2(0.03, PLATE_Y + SLAB_HALF.y + BUCKLER_R + 0.002);
	if (abs(c.x) > 0.34 || abs(c.y) > 0.12) {
		return;
	}
	sheathed_sword(acc, f, c);
	buckler(acc, f, c);
}

void art_back(inout vec4 acc, Px f) {
	vec2 a = vec2(f.p.x * 1.3, f.p.y - 1.27);
	add_light(acc, vec3(0.80, 0.94, 0.62), exp(-dot(a, a) / 0.012) * 0.20 * canvas_window(f.p));
}

void art_frame(inout vec4 acc, Px f) {
	strapped_post(acc, f, -POST_X);
	birch_post(acc, f, POST_X);
	draw_collars(acc, f, BUCKLE, 1.0);
	duel_slab(acc, f, f.side * PLATE_Y, SLAB_HALF, ASH, 0.0, BIRCH, 0.0, STRAP, LIVERY_GREEN);
	if (f.p.y > PLATE_Y) {
		squire_top(acc, f);
	}
}

#include "res://resources/shaders/hourglass/art_main.gdshaderinc"
