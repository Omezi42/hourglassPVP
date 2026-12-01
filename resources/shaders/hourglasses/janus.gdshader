shader_type canvas_item;
// 双面(ヤヌス)。GameDesign.md 9章 / Architecture.md 10.19節。
// 柱は日輪の輪を嵌めた金の柱と、月の満ち欠けを刻んだ銀の柱。板は金と銀を継ぎ、中央に金と銀を半分ずつ合わせた円い牌を嵌める。
// 天板の上に、後頭部を合わせた双面の胸像が立ち、左を向く顔は金、右を向く顔は銀で、合わせ目を金継ぎの線が縦に走る(二つの顔は互いの傷を知らない)。

#include "res://resources/shaders/hourglass/hourglass_lib.gdshaderinc"
#include "res://resources/shaders/hourglass/frame_parts.gdshaderinc"

// 第3弾の土台: 借り物の部材の寄せ集め。左右の柱は同じ寸法で素材が違い、板は斜めの継ぎ目で左右の部材が違う。
// 継ぎ目は金継ぎの線でふさぎ、鉄の鎹2本で留める
const vec3 KINTSUGI = vec3(1.0, 0.76, 0.24);
const vec3 STAPLE = vec3(0.32, 0.31, 0.34);
const float SEAM_X = 0.38;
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

const vec3 SUN_GOLD = vec3(0.96, 0.76, 0.32);
const vec3 MOON_SILVER = vec3(0.82, 0.86, 0.94);
const vec3 DEEP_NIGHT = vec3(0.16, 0.16, 0.30);
const vec2 SLAB_HALF = vec2(0.82, 0.088);
const float POST_R = 0.056;
const float BUST_WIDEN = 1.22;
const float MEDAL_R = 0.064;

// 日輪の輪を嵌めた金の柱
void sun_post(inout vec4 acc, Px f, float cx) {
	draw_column(acc, f, cx, POST_R, -POST_H, POST_H, SUN_GOLD, 1.0);
	for (int k = -2; k <= 2; k++) {
		vec2 c = vec2(cx, float(k) * 0.36);
		draw_band(acc, f, c, vec2(0.066, 0.018), SUN_GOLD * 1.05, 1.0);
		vec2 q = f.p - c;
		if (abs(q.x) > POST_R || abs(q.y) > 0.05) {
			continue;
		}
		float rays = abs(fract(atan(q.y, q.x) / 6.2832 * 12.0) - 0.5) - 0.16;
		over(acc, shade_mat(SUN_GOLD * 1.1, vec3(0.0, 0.3, 0.95), 1.0, 1.0, 1.0), cov(max(max(rays * 0.04, length(q) - 0.048), 0.022 - length(q)), f.px));
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), SUN_GOLD, 1.0);
}

// 月の満ち欠けを刻んだ銀の柱
void moon_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float row = floor(f.p.y / 0.16);
		vec2 m = vec2(lx, fract(f.p.y / 0.16) * 0.16 - 0.08);
		float shift = (fract(row * 0.25) - 0.5) * 0.06;
		float disc = length(m) - 0.026;
		float phase_d = max(disc, -(length(m - vec2(shift, 0.0)) - 0.026));
		vec3 col = MOON_SILVER * (0.92 + 0.1 * vnoise(f.p * 30.0));
		col = mix(col, DEEP_NIGHT, cov(disc, f.px) * 0.7);
		col = mix(col, vec3(1.0, 0.98, 0.9), cov(phase_d, f.px));
		part(acc, d, ink_of(MOON_SILVER), shade_mat(col, n, 1.0, 1.0, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), MOON_SILVER, 1.0);
}

// 継ぎはぎの板に、継ぎ目と金・銀半分ずつの円い牌を重ねる
float janus_slab(inout vec4 acc, Px f, float cy) {
	float d = patch_slab(acc, f, cy, SLAB_HALF, SUN_GOLD, 1.0, MOON_SILVER, 1.0);
	vec2 q = vec2(f.p.x, f.p.y - cy);
	if (abs(q.x) > SLAB_HALF.x + f.pad || abs(q.y) > SLAB_HALF.y + f.pad) {
		return d;
	}
	patch_seam(acc, f, d, q);
	float medal = length(q) - MEDAL_R;
	vec3 n = normalize(vec3(q / MEDAL_R * 0.5, 0.75));
	vec3 col = q.x < 0.0 ? SUN_GOLD : MOON_SILVER;
	part(acc, medal, ink_of(DEEP_NIGHT), shade_mat(col, n, 1.0, 1.0, 1.0), f.ow * 0.8, f.px);
	over(acc, DEEP_NIGHT, cov(length(q) - MEDAL_R * 0.68, f.px));
	float sun = length(q - vec2(-0.020, 0.0)) - 0.020;
	over(acc, SUN_GOLD, cov(max(sun, q.x), f.px));
	float moon = max(length(q - vec2(0.020, 0.0)) - 0.020, -(length(q - vec2(0.030, 0.006)) - 0.017));
	over(acc, MOON_SILVER, cov(max(moon, -q.x), f.px));
	over(acc, KINTSUGI, cov(max(abs(q.x) - 0.004, medal), f.px));
	return d;
}

// 右を向いた横顔の胸像の距離。base は胸の下の中心
float bust_dist(vec2 p, vec2 base) {
	vec2 b = (p - base) / vec2(BUST_WIDEN, 1.0);
	float head = sd_ellipse(b - vec2(0.004, 0.142), vec2(0.046, 0.054));
	float nose = sd_ellipse(rot(b - vec2(0.050, 0.136), 0.6), vec2(0.014, 0.009));
	float chin = sd_ellipse(b - vec2(0.030, 0.108), vec2(0.020, 0.016));
	float neck = sd_round_box(b - vec2(0.000, 0.080), vec2(0.022, 0.030), 0.006);
	float chest = max(sd_ellipse(b - vec2(-0.010, 0.010), vec2(0.088, 0.060)), -b.y);
	return min(min(min(head, nose), chin), min(neck, chest)) * BUST_WIDEN * 0.9;
}

// 後頭部を合わせた双面の胸像(左の顔は金、右の顔は銀)
void two_faces(inout vec4 acc, Px f) {
	vec2 c = f.p - vec2(0.0, PLATE_Y + SLAB_HALF.y);
	if (abs(c.x) > 0.36 || c.y > 0.23 || c.y < -0.02) {
		return;
	}
	vec2 base = vec2(0.046, -0.004);
	float right = bust_dist(c, base);
	float left = bust_dist(vec2(-c.x, c.y), base);
	float bust = min(left, right);
	float s = c.x < 0.0 ? -1.0 : 1.0;
	vec2 l = vec2(abs(c.x) - base.x, c.y - 0.13);
	vec3 n = normalize(vec3(s * clamp(l.x / 0.07, -1.0, 1.0) * 0.6, clamp(l.y / 0.08, -1.0, 1.0) * 0.3 + 0.1, 0.75));
	vec3 col = c.x < 0.0 ? SUN_GOLD : MOON_SILVER;
	vec2 eye = vec2(abs(c.x) - base.x - 0.034, c.y - base.y - 0.150);
	part(acc, bust, ink_of(DEEP_NIGHT), shade_mat(col, n, 1.0, 1.0, 1.0), f.ow, f.px);
	over(acc, ink_of(col) * 1.2, cov(sd_ellipse(eye, vec2(0.010, 0.0045)), f.px) * cov(bust, f.px));
	float seam = max(abs(c.x + 0.004 * sin(c.y * 120.0)) - 0.0045, bust);
	over(acc, ink_of(KINTSUGI), cov(seam - 0.002, f.px));
	over(acc, KINTSUGI, cov(seam, f.px));
	add_light(acc, vec3(1.0, 0.94, 0.76), star4(c - vec2(-0.200, 0.160), 0.06) * 0.9);
	add_light(acc, vec3(0.86, 0.92, 1.0), star4(c - vec2(0.210, 0.150), 0.05) * 0.9);
}

void art_back(inout vec4 acc, Px f) {
	vec2 a = vec2(f.p.x * 0.9, f.p.y - 1.29);
	vec3 tint = mix(vec3(1.0, 0.82, 0.50), vec3(0.72, 0.80, 1.0), smoothstep(-0.3, 0.3, f.p.x));
	add_light(acc, tint, exp(-dot(a, a) / 0.024) * 0.34 * canvas_window(f.p));
}

void art_frame(inout vec4 acc, Px f) {
	sun_post(acc, f, -POST_X);
	moon_post(acc, f, POST_X);
	draw_collars(acc, f, SUN_GOLD, 1.0);
	janus_slab(acc, f, f.side * PLATE_Y);
	if (f.p.y > PLATE_Y) {
		two_faces(acc, f);
	}
}

#include "res://resources/shaders/hourglass/art_main.gdshaderinc"
