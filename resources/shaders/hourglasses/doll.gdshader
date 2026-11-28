shader_type canvas_item;
// 入れ子人形(ドール)。GameDesign.md 9章 / Architecture.md 10.19節。
// 柱は白い水玉を散らした桃色の塗り木の柱と、桃色のリボンを斜めに巻いたレースの柱。板は桃色の塗り木とレースを継いだ板に銀縁の鏡の帯。
// 天板の上に、同じ顔を描いた大・中・小の入れ子人形(紅い頭巾と胴、金の花の前掛け)が背の順に並んで立つ。

#include "res://resources/shaders/hourglass/hourglass_lib.gdshaderinc"
#include "res://resources/shaders/hourglass/frame_parts.gdshaderinc"

// 第3弾の土台: 借り物の部材の寄せ集め。左右の柱は同じ寸法で素材が違い、板は斜めの継ぎ目で左右の部材が違う。
// 継ぎ目は金継ぎの線でふさぎ、鉄の鎹2本で留める
const vec3 KINTSUGI = vec3(1.0, 0.76, 0.24);
const vec3 STAPLE = vec3(0.32, 0.31, 0.34);
const float SEAM_X = 0.48;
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

// 写し身の刻の印: 板の中央に嵌めた銀縁の鏡の帯。鏡には左右の部材が入れ替わって映り、斜めの照りが2本走る
const vec3 MIRROR_GLASS = vec3(0.74, 0.86, 0.96);
const vec3 MIRROR_RIM = vec3(0.86, 0.88, 0.93);
const vec2 MIRROR_HALF = vec2(0.30, 0.054);

float mirror_dist(vec2 r) {
	return max(abs(r.y) - MIRROR_HALF.y, (abs(r.x) + abs(r.y) * 0.9 - MIRROR_HALF.x) * 0.74);
}

void mirror_inlay(inout vec4 acc, Px f, float d, vec2 q, vec3 left, vec3 right) {
	if (abs(q.x) > MIRROR_HALF.x + 0.05) {
		return;
	}
	float m = mirror_dist(q);
	inlay(acc, d, ink_of(MIRROR_RIM), cov(m - 0.019, f.px), f);
	vec3 rn = normalize(vec3(q.x / MIRROR_HALF.x * 0.3, clamp(q.y / MIRROR_HALF.y, -1.0, 1.0) * 0.5, 0.8));
	inlay(acc, d, shade_mat(MIRROR_RIM, rn, 1.0, 1.0, 1.0), cov(m - 0.012, f.px), f);
	vec3 seen = q.x < 0.0 ? right : left;
	float v = clamp(q.y / MIRROR_HALF.y, -1.0, 1.0);
	vec3 glass = mix(seen * 0.85, MIRROR_GLASS, 0.42) * (1.0 + 0.16 * v);
	inlay(acc, d, glass, cov(m, f.px), f);
	inlay(acc, d, MIRROR_RIM * 0.55, cov(abs(q.x) - 0.0035, f.px) * cov(m, f.px) * 0.8, f);
	float s = q.x + q.y * 1.4;
	float glare = max(cov(abs(s + 0.10) - 0.014, f.px), cov(abs(s + 0.155) - 0.006, f.px) * 0.8);
	glare = max(glare, cov(abs(s - 0.16) - 0.008, f.px) * 0.6);
	inlay(acc, d, vec3(1.0), glare * cov(m + 0.006, f.px) * 0.85, f);
}

// 継ぎはぎの板に、鏡の帯と継ぎ目を重ねる
float mirror_slab(inout vec4 acc, Px f, float cy, vec2 hs, vec3 left, float left_metal, vec3 right, float right_metal) {
	float d = patch_slab(acc, f, cy, hs, left, left_metal, right, right_metal);
	vec2 q = vec2(f.p.x, f.p.y - cy);
	if (abs(q.x) > hs.x + f.pad || abs(q.y) > hs.y + f.pad) {
		return d;
	}
	mirror_inlay(acc, f, d, q, left, right);
	patch_seam(acc, f, d, q);
	for (int k = 0; k < 2; k++) {
		draw_ball(acc, f, vec2((k == 0 ? -1.0 : 1.0) * (MIRROR_HALF.x + 0.030), cy), 0.016, MIRROR_RIM, 1.0);
	}
	return d;
}

const vec3 DOLL_PINK = vec3(0.96, 0.58, 0.68);
const vec3 LACE = vec3(0.97, 0.94, 0.88);
const vec3 DOLL_RED = vec3(0.86, 0.20, 0.24);
const vec3 DOLL_FACE = vec3(0.99, 0.90, 0.80);
const vec3 DOLL_CHEEK = vec3(0.98, 0.52, 0.56);
const vec3 DOLL_INK = vec3(0.16, 0.10, 0.10);
const vec2 SLAB_HALF = vec2(0.82, 0.088);
const float POST_R = 0.056;

// 白い水玉を散らした桃色の塗り木の柱
void dotted_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float row = floor(f.p.y / 0.07);
		float off = mod(row, 2.0) * 0.5;
		vec2 c = vec2((fract(lx / 0.056 + off) - 0.5) * 0.056, (fract(f.p.y / 0.07) - 0.5) * 0.07);
		float dots = cov(length(c) - 0.011, f.px);
		part(acc, d, ink_of(DOLL_PINK), shade_mat(mix(DOLL_PINK, LACE, dots), n, 0.0, 1.0, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), DOLL_RED, 0.0);
	draw_band(acc, f, vec2(cx, f.side * 0.13), vec2(0.072, 0.020), GOLD, 1.0);
}

// 桃色のリボンを斜めに巻いたレースの柱。縁に小さな波の透かし
void lace_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float u = fract((f.p.y + lx * 0.8) / 0.16);
		float ribbon = cov(abs(u - 0.5) * 0.16 - 0.022, f.px);
		vec2 h = vec2((fract(lx / 0.028) - 0.5) * 0.028, (fract(f.p.y / 0.032) - 0.5) * 0.032);
		float holes = cov(length(h) - 0.006, f.px) * 0.35;
		vec3 col = mix(LACE * (1.0 - holes), DOLL_PINK, ribbon);
		part(acc, d, ink_of(DOLL_PINK), shade_mat(col, n, 0.0, 0.7, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), LACE, 0.0);
	draw_band(acc, f, vec2(cx, f.side * 0.13), vec2(0.072, 0.020), DOLL_PINK, 0.0);
}

void doll_slab(inout vec4 acc, Px f, float cy) {
	mirror_slab(acc, f, cy, SLAB_HALF, DOLL_PINK, 0.0, LACE, 0.0);
}

// 入れ子人形1体。base は足元の中心、s は大きさ(高さ約 0.2 * s)
void nesting_doll(inout vec4 acc, Px f, vec2 base, float s) {
	vec2 c = (f.p - base) / s;
	if (abs(c.x) > 0.14 || c.y < -0.02 || c.y > 0.24) {
		return;
	}
	float body = sd_ellipse(c - vec2(0.0, 0.076), vec2(0.100, 0.080));
	body = max(body, -c.y);
	float head = length(c - vec2(0.0, 0.150)) - 0.064;
	float k = 0.03;
	float h = clamp(0.5 + 0.5 * (head - body) / k, 0.0, 1.0);
	float shape = mix(head, body, h) - k * h * (1.0 - h);
	float d = shape * s;
	vec3 n = normalize(vec3(c.x / 0.09 * 0.6, (c.y - 0.1) / 0.12 * 0.3, 0.8));
	part(acc, d, ink_of(DOLL_RED), shade_mat(DOLL_RED, n, 0.0, 1.0, 1.0), f.ow, f.px);
	float apron = sd_ellipse(c - vec2(0.0, 0.060), vec2(0.064, 0.058));
	over(acc, ink_of(LACE), cov(apron * s - 0.004, f.px) * cov(d, f.px));
	over(acc, shade_mat(LACE, n, 0.0, 1.0, 1.0), cov(apron * s, f.px) * cov(d, f.px));
	vec2 fl = c - vec2(0.0, 0.060);
	float petals = length(fl) - 0.028 - 0.009 * cos(atan(fl.y, fl.x) * 5.0);
	over(acc, GOLD, cov(petals * s, f.px));
	over(acc, DOLL_RED, cov((length(fl) - 0.010) * s, f.px));
	vec2 fc = c - vec2(0.0, 0.148);
	float face = sd_ellipse(fc, vec2(0.046, 0.040));
	over(acc, ink_of(DOLL_FACE), cov(face * s - 0.003, f.px));
	over(acc, DOLL_FACE, cov(face * s, f.px));
	vec2 fm = vec2(abs(fc.x), fc.y);
	over(acc, DOLL_INK, cov((length(fm - vec2(0.016, 0.006)) - 0.0075) * s, f.px));
	over(acc, DOLL_CHEEK, cov((length(fm - vec2(0.024, -0.014)) - 0.009) * s, f.px) * 0.85);
	over(acc, DOLL_RED, cov((sd_ellipse(fc - vec2(0.0, -0.020), vec2(0.008, 0.005))) * s, f.px));
	over(acc, ink_of(DOLL_RED), cov((abs(face) - 0.002) * s, f.px) * 0.5);
}

void art_back(inout vec4 acc, Px f) {
	vec2 d = vec2(f.p.x * 1.1, f.p.y - 1.29);
	add_light(acc, vec3(1.0, 0.56, 0.70), exp(-dot(d, d) / 0.015) * 0.22 * canvas_window(f.p));
}

void art_frame(inout vec4 acc, Px f) {
	dotted_post(acc, f, -POST_X);
	lace_post(acc, f, POST_X);
	draw_collars(acc, f, GOLD, 1.0);
	doll_slab(acc, f, f.side * PLATE_Y);
	if (f.p.y > PLATE_Y) {
		nesting_doll(acc, f, vec2(0.300, PLATE_Y + 0.088), 0.50);
		nesting_doll(acc, f, vec2(0.130, PLATE_Y + 0.088), 0.70);
		nesting_doll(acc, f, vec2(-0.090, PLATE_Y + 0.088), 0.92);
	}
}

#include "res://resources/shaders/hourglass/art_main.gdshaderinc"
