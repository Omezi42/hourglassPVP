shader_type canvas_item;
// 生き写し(ドッペル)。GameDesign.md 9章 / Architecture.md 10.19節。
// 柱は縦の溝を彫った磨いた銀の柱と、斜めの照りが走る鏡硝子の柱。板は銀と鏡硝子を継いだ板に銀縁の鏡の帯。
// 天板の上に、同じ向きの横顔の胸像が2つ重なって立つ。後ろは夜の藍、前は鏡の銀で、間に金の星がきらめく。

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

const vec3 POLISHED = vec3(0.84, 0.86, 0.90);
const vec3 MIRROR_POST = vec3(0.70, 0.84, 0.96);
const vec3 NIGHT = vec3(0.20, 0.18, 0.36);
const vec3 SILVER_BUST = vec3(0.86, 0.92, 1.0);
const vec2 SLAB_HALF = vec2(0.82, 0.088);
const float POST_R = 0.056;
const float BUST_WIDEN = 1.22;

// 縦の溝を彫った磨いた銀の柱
void fluted_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		float u = clamp(lx / POST_R, -1.0, 1.0);
		float flute = sin(u * 3.1416 * 2.5);
		vec3 n = normalize(lathe_normal(u, 0.0) + vec3(flute * 0.25, 0.0, 0.0));
		part(acc, d, ink_of(POLISHED), shade_mat(POLISHED, n, 1.0, 1.0, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), GOLD, 1.0);
	draw_band(acc, f, vec2(cx, f.side * 0.13), vec2(0.072, 0.020), GOLD, 1.0);
}

// 斜めの照りが走る鏡硝子の柱
void glass_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float s = fract((f.p.y + lx * 1.6) / 0.30);
		float glare = max(cov(abs(s - 0.30) * 0.30 - 0.010, f.px), cov(abs(s - 0.40) * 0.30 - 0.004, f.px) * 0.7);
		vec3 col = MIRROR_POST * (0.85 + 0.25 * f.p.y / POST_H * f.side);
		part(acc, d, ink_of(MIRROR_POST), mix(shade_mat(col, n, 0.6, 1.0, f.ao), vec3(1.0), glare * 0.8), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), POLISHED, 1.0);
}

void doppel_slab(inout vec4 acc, Px f, float cy) {
	mirror_slab(acc, f, cy, SLAB_HALF, POLISHED, 1.0, MIRROR_POST, 0.6);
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

void doubles(inout vec4 acc, Px f) {
	vec2 q = f.p;
	if (abs(q.x) > 0.36 || q.y < PLATE_Y + 0.07) {
		return;
	}
	vec2 base_back = vec2(-0.110, PLATE_Y + 0.094);
	vec2 base_front = vec2(0.085, PLATE_Y + 0.094);
	float back = bust_dist(q, base_back);
	vec3 bn = normalize(vec3(clamp((q.x - base_back.x) / 0.09, -1.0, 1.0) * 0.5, 0.3, 0.8));
	part(acc, back, ink_of(NIGHT), shade_mat(NIGHT, bn, 0.0, 0.8, 1.0), f.ow, f.px);
	float front = bust_dist(q, base_front);
	vec3 fn = normalize(vec3(clamp((q.x - base_front.x) / 0.09, -1.0, 1.0) * 0.5, 0.3, 0.8));
	float s = q.x - base_front.x + (q.y - base_front.y) * 1.3;
	float glare = max(cov(abs(s - 0.02) - 0.012, f.px), cov(abs(s + 0.03) - 0.005, f.px) * 0.7);
	part(acc, front, ink_of(SILVER_BUST) * 1.4, mix(shade_mat(SILVER_BUST, fn, 0.8, 1.0, 1.0), vec3(1.0), glare * 0.7), f.ow, f.px);
	for (int k = 0; k < 3; k++) {
		vec2 sp = k == 0 ? vec2(-0.290, 1.320) : (k == 1 ? vec2(0.290, 1.290) : vec2(-0.010, 1.368));
		float sz = k == 2 ? 0.040 : 0.056;
		add_light(acc, KINTSUGI, star4(q - sp, sz) * 0.95);
	}
}

void art_back(inout vec4 acc, Px f) {
	vec2 d = vec2(f.p.x * 0.9, f.p.y - 1.29);
	add_light(acc, vec3(0.70, 0.82, 1.0), exp(-dot(d, d) / 0.020) * 0.26 * canvas_window(f.p));
}

void art_frame(inout vec4 acc, Px f) {
	fluted_post(acc, f, -POST_X);
	glass_post(acc, f, POST_X);
	draw_collars(acc, f, GOLD, 1.0);
	doppel_slab(acc, f, f.side * PLATE_Y);
	if (f.p.y > PLATE_Y) {
		doubles(acc, f);
	}
}

#include "res://resources/shaders/hourglass/art_main.gdshaderinc"
