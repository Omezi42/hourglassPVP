shader_type canvas_item;
// 古強者(ベテラン)。GameDesign.md 9章 / Architecture.md 10.19節。
// 柱は刀傷とへこみだらけの古い鉄の柱と、古傷を太い糸で縫い合わせた革の柱。板は古い鉄と革を継いだ板に、交差した細剣とオリーブ・錆色の盾。
// 天板の上に、金の留め棒から3つの勲章が下がる。真ん中は紅白の綬の金の星章、左右は藍の綬の銀章と緑の綬の銅章(古傷の数だけ器が厚い)。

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

const vec3 OLD_IRON = vec3(0.44, 0.44, 0.46);
const vec3 WORN_LEATHER = vec3(0.52, 0.33, 0.20);
const vec3 STITCH = vec3(0.88, 0.80, 0.62);
const vec3 OLIVE = vec3(0.46, 0.52, 0.26);
const vec3 RUST = vec3(0.70, 0.32, 0.14);
const vec3 MEDAL_GOLD = vec3(0.96, 0.76, 0.30);
const vec3 MEDAL_SILVER = vec3(0.84, 0.86, 0.92);
const vec3 MEDAL_BRONZE = vec3(0.78, 0.50, 0.28);
const vec3 RIBBON_RED = vec3(0.80, 0.16, 0.18);
const vec3 RIBBON_BLUE = vec3(0.20, 0.32, 0.70);
const vec3 RIBBON_GREEN = vec3(0.22, 0.52, 0.30);
const vec2 SLAB_HALF = vec2(0.82, 0.088);
const float POST_R = 0.056;
const float PIN_Y = 0.158;

// 5つの角の星
float sd_star5(vec2 p, float r, float rf) {
	vec2 k1 = vec2(0.809016994, -0.587785252);
	vec2 k2 = vec2(-k1.x, k1.y);
	p.x = abs(p.x);
	p -= 2.0 * max(dot(k1, p), 0.0) * k1;
	p -= 2.0 * max(dot(k2, p), 0.0) * k2;
	p.x = abs(p.x);
	p.y -= r;
	vec2 ba = rf * vec2(-k1.y, k1.x) - vec2(0.0, 1.0);
	float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
	return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}

// 刀傷とへこみだらけの古い鉄の柱
void battered_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec2 g = vec2(lx, f.p.y) / 0.07;
		vec2 cell = floor(g);
		vec2 l = fract(g) - 0.5 - (hash22(cell + cx) - 0.5) * 0.4;
		float dent = step(0.5, hash21(cell + 2.0 + cx)) * smoothstep(0.32, 0.0, length(l));
		vec3 n = normalize(lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0) - vec3(l * dent * 1.2, 0.0));
		float cut = abs(fract((f.p.y + lx * 1.6) / 0.23 + hash21(vec2(cx, 1.0))) - 0.5) * 0.23;
		float scratch = cov(cut - 0.0025, f.px) * step(0.5, hash21(vec2(floor((f.p.y + lx * 1.6) / 0.23), cx)));
		vec3 col = OLD_IRON * (0.9 + 0.12 * vnoise(f.p * 24.0));
		col = mix(col, vec3(0.86, 0.86, 0.84), scratch * 0.7);
		part(acc, d, ink_of(OLD_IRON), shade_mat(col, n, 0.85, 0.7, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), OLD_IRON, 0.85);
}

// 古傷を太い糸で縫い合わせた革の柱
void stitched_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float m = mod(f.p.y + 0.15, 0.30) - 0.15 - lx * 0.55;
		float seam = cov(abs(m) - 0.004, f.px);
		float st = abs(fract(lx / 0.022) - 0.5) * 0.022;
		float stitch = cov(max(st - 0.0035, abs(m) - 0.015), f.px);
		vec3 col = WORN_LEATHER * (0.86 + 0.18 * vnoise(f.p * 20.0));
		col = mix(col, ink_of(WORN_LEATHER), seam);
		col = mix(col, STITCH, stitch);
		part(acc, d, ink_of(WORN_LEATHER), shade_mat(col, n, 0.0, 0.4, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), WORN_LEATHER, 0.0);
}

// 綬(縦縞のリボン)と勲章1つ。top は綬の上端、len は綬の長さ
void medal(inout vec4 acc, Px f, vec2 c, float x, float len, float w, vec3 ribbon, vec3 metal_col, float r, bool star) {
	vec2 q = c - vec2(x, PIN_Y - len * 0.5);
	float band = sd_round_box(q, vec2(w, len * 0.5), 0.003);
	vec3 rcol = ribbon * (0.85 + 0.25 * step(abs(q.x), w * 0.3));
	if (star) {
		rcol = mix(ribbon, vec3(0.96, 0.94, 0.88), step(abs(q.x), w * 0.34));
	}
	part(acc, band, ink_of(ribbon), shade_mat(rcol, vec3(0.0, 0.2, 0.98), 0.0, 0.4, 1.0), f.ow * 0.8, f.px);
	vec2 m = c - vec2(x, PIN_Y - len - r * 0.8);
	float disc = length(m) - r;
	vec3 mn = normalize(vec3(m / r * 0.6, 0.7));
	if (star) {
		float s = sd_star5(m, r * 1.15, 0.48);
		part(acc, s, ink_of(metal_col), shade_mat(metal_col, mn, 1.0, 1.0, 1.0), f.ow * 0.8, f.px);
		over(acc, shade_mat(RIBBON_RED, mn, 0.2, 1.0, 1.0), cov(length(m) - r * 0.36, f.px));
	} else {
		part(acc, disc, ink_of(metal_col), shade_mat(metal_col, mn, 1.0, 1.0, 1.0), f.ow * 0.8, f.px);
		over(acc, ink_of(metal_col), cov(abs(length(m) - r * 0.62) - 0.003, f.px) * 0.7);
	}
}

void medals(inout vec4 acc, Px f) {
	vec2 c = f.p - vec2(0.0, PLATE_Y + SLAB_HALF.y);
	if (abs(c.x) > 0.28 || c.y > 0.20 || c.y < -0.06) {
		return;
	}
	medal(acc, f, c, -0.158, 0.064, 0.034, RIBBON_BLUE, MEDAL_SILVER, 0.050, false);
	medal(acc, f, c, 0.158, 0.064, 0.034, RIBBON_GREEN, MEDAL_BRONZE, 0.050, false);
	medal(acc, f, c, 0.0, 0.058, 0.040, RIBBON_RED, MEDAL_GOLD, 0.068, true);
	float pin = sd_round_box(c - vec2(0.0, PIN_Y + 0.008), vec2(0.215, 0.012), 0.008);
	part(acc, pin, ink_of(MEDAL_GOLD), shade_mat(MEDAL_GOLD, vec3(0.0, 0.5, 0.86), 1.0, 1.0, 1.0), f.ow * 0.8, f.px);
}

void art_back(inout vec4 acc, Px f) {
	vec2 a = vec2(f.p.x * 1.3, f.p.y - 1.28);
	add_light(acc, vec3(1.0, 0.86, 0.54), exp(-dot(a, a) / 0.012) * 0.22 * canvas_window(f.p));
}

void art_frame(inout vec4 acc, Px f) {
	battered_post(acc, f, -POST_X);
	stitched_post(acc, f, POST_X);
	draw_collars(acc, f, OLD_IRON, 0.85);
	duel_slab(acc, f, f.side * PLATE_Y, SLAB_HALF, OLD_IRON, 0.85, WORN_LEATHER, 0.0, OLIVE, RUST);
	if (f.p.y > PLATE_Y) {
		medals(acc, f);
	}
}

#include "res://resources/shaders/hourglass/art_main.gdshaderinc"
