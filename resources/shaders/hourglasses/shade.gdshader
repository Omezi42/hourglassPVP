shader_type canvas_item;
// 影法師(シェード)。GameDesign.md 9章 / Architecture.md 10.19節。
// 柱は表を焼いて亀甲の割れ目に熾火の残る炭の柱と、斑の散った灰色の石の柱。板は炭と灰の石を継いだ板に銀縁の鏡の帯。
// 天板の上の黒い影溜まりから、頭巾をかぶった影法師が身を起こし、藤色に光る目でこちらを見ている。

#include "res://resources/shaders/hourglass/hourglass_lib.gdshaderinc"
#include "res://resources/shaders/hourglass/frame_parts.gdshaderinc"

// 第3弾の土台: 借り物の部材の寄せ集め。左右の柱は同じ寸法で素材が違い、板は斜めの継ぎ目で左右の部材が違う。
// 継ぎ目は金継ぎの線でふさぎ、鉄の鎹2本で留める
const vec3 KINTSUGI = vec3(1.0, 0.76, 0.24);
const vec3 STAPLE = vec3(0.32, 0.31, 0.34);
const float SEAM_X = -0.48;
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

const vec3 CHAR = vec3(0.20, 0.18, 0.21);
const vec3 EMBER_LINE = vec3(0.96, 0.46, 0.30);
const vec3 ASH_STONE = vec3(0.72, 0.71, 0.74);
const vec3 SHADOW = vec3(0.17, 0.14, 0.26);
const vec3 SHADOW_RIM = vec3(0.56, 0.46, 0.92);
const vec3 SHADE_EYE = vec3(0.90, 0.84, 1.0);
const vec2 SLAB_HALF = vec2(0.82, 0.088);
const float POST_R = 0.056;
const vec2 HOOD = vec2(0.020, 1.298);

// 表を焼いて亀甲の割れ目に熾火の残る炭の柱
void char_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		vec2 g = vec2(lx / 0.040, f.p.y / 0.046);
		g.x += 0.5 * mod(floor(g.y), 2.0);
		vec2 cell = abs(fract(g) - 0.5);
		float crack = min(0.5 - cell.x, 0.5 - cell.y);
		float ember = cov(crack * 0.040 - 0.0035, f.px);
		vec3 col = mix(CHAR * (0.9 + 0.2 * vnoise(g * 3.0)), EMBER_LINE, ember * 0.45);
		part(acc, d, ink_of(CHAR), shade_mat(col, n, 0.0, 0.5, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), ASH_STONE, 0.0);
}

// 斑の散った灰色の石の柱
void ash_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float speck = step(0.80, vnoise(vec2(lx, f.p.y) * 90.0));
		float course = cov(abs(fract(f.p.y / 0.24) - 0.5) * 0.24 - 0.004, f.px);
		vec3 col = ASH_STONE * (0.9 + 0.12 * vnoise(vec2(lx, f.p.y) * 20.0)) * (1.0 - 0.35 * speck) * (1.0 - 0.3 * course);
		part(acc, d, ink_of(ASH_STONE), shade_mat(col, n, 0.0, 0.2, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), CHAR, 0.0);
	draw_band(acc, f, vec2(cx, f.side * 0.13), vec2(0.072, 0.020), CHAR, 0.0);
}

void shade_slab(inout vec4 acc, Px f, float cy) {
	mirror_slab(acc, f, cy, SLAB_HALF, CHAR, 0.0, ASH_STONE, 0.0);
}

// 天板の影溜まりから身を起こす、頭巾をかぶった影法師。縁に藤色の光が差す
void shade_figure(inout vec4 acc, Px f) {
	vec2 q = f.p;
	if (abs(q.x) > 0.40 || q.y < PLATE_Y + 0.05) {
		return;
	}
	vec2 pq = q - vec2(0.040, PLATE_Y + 0.094);
	float pool = sd_ellipse(pq, vec2(0.340, 0.026));
	vec2 h = q - HOOD;
	float hood = sd_ellipse(h, vec2(0.094, 0.080));
	hood = min(hood, sd_ellipse(rot(h - vec2(-0.056, 0.052), -0.7), vec2(0.030, 0.040)));
	float body_y = clamp((HOOD.y - q.y) / (HOOD.y - PLATE_Y - 0.094), 0.0, 1.0);
	float sway = 0.012 * sin(q.y * 40.0);
	float body = max(abs(q.x - HOOD.x + 0.010 * body_y - sway * body_y) - (0.078 + 0.090 * body_y * body_y), max(q.y - HOOD.y, PLATE_Y + 0.094 - q.y));
	float k = 0.03;
	float a = min(hood, body);
	float mixh = clamp(0.5 + 0.5 * (pool - a) / k, 0.0, 1.0);
	float shape = mix(pool, a, mixh) - k * mixh * (1.0 - mixh);
	float rim = clamp(-(shape) / 0.030, 0.0, 1.0);
	vec3 n = normalize(vec3(clamp(h.x / 0.10, -1.0, 1.0) * 0.6, 0.3, 0.75));
	vec3 col = mix(SHADOW_RIM * 0.75, SHADOW, smoothstep(0.0, 1.0, rim));
	col *= 1.0 + 0.1 * vnoise(q * 40.0);
	part(acc, shape, vec3(0.05, 0.04, 0.08), col, f.ow, f.px);
	vec2 face = h - vec2(0.012, -0.006);
	over(acc, vec3(0.04, 0.03, 0.07), cov(sd_ellipse(face, vec2(0.064, 0.050)), f.px));
	vec2 e = vec2(abs(face.x + 0.002), face.y) - vec2(0.028, 0.004);
	float eye = sd_ellipse(rot(e, -0.35), vec2(0.021, 0.010));
	add_light(acc, SHADOW_RIM, cov(eye - 0.012, f.px) * 0.5);
	over(acc, SHADE_EYE, cov(eye, f.px));
}

void art_back(inout vec4 acc, Px f) {
	vec2 d = vec2(f.p.x * 1.0, f.p.y - 1.29);
	add_light(acc, SHADOW_RIM, exp(-dot(d, d) / 0.018) * 0.26 * canvas_window(f.p));
}

void art_frame(inout vec4 acc, Px f) {
	char_post(acc, f, -POST_X);
	ash_post(acc, f, POST_X);
	draw_collars(acc, f, CHAR, 0.0);
	shade_slab(acc, f, f.side * PLATE_Y);
	if (f.p.y > PLATE_Y) {
		shade_figure(acc, f);
	}
}

#include "res://resources/shaders/hourglass/art_main.gdshaderinc"
