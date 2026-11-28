shader_type canvas_item;
// 疑似餌(ルアー)。GameDesign.md 9章 / Architecture.md 10.19節。
// 柱は節の並ぶ竹の竿と、コルクを巻いた握りの柱。板は竹とコルクを継いだ板に紅い操り糸。
// 天板の上で、斑の入った夕焼け色の太った疑似餌が透けた舌を下げて横たわり、腹から三本鉤が二つ下がり、鼻の輪から釣り糸が上へ張る。

#include "res://resources/shaders/hourglass/hourglass_lib.gdshaderinc"
#include "res://resources/shaders/hourglass/frame_parts.gdshaderinc"

// 第3弾の土台: 借り物の部材の寄せ集め。左右の柱は同じ寸法で素材が違い、板は斜めの継ぎ目で左右の部材が違う。
// 継ぎ目は金継ぎの線でふさぎ、鉄の鎹2本で留める
const vec3 KINTSUGI = vec3(1.0, 0.76, 0.24);
const vec3 STAPLE = vec3(0.32, 0.31, 0.34);
const float SEAM_X = 0.30;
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

// 寝返りの刻の印: 板の左寄りを2巻きして結んだ紅い操り糸(天板の結び目からは糸が上へ吊られていく)と、
// 天板の右端に立てた相手の色の小旗(器ごと連れ去られた先の旗印)
const vec3 TURN_CORD = vec3(0.80, 0.14, 0.22);
const vec3 TURN_FLAG = vec3(0.86, 0.22, 0.26);
const vec3 TURN_FLAG_BAND = vec3(0.97, 0.91, 0.78);
const vec3 TURN_POLE = vec3(0.30, 0.22, 0.18);
const float CORD_X = -0.50;
const float CORD_SLANT = 0.34;
const float FLAG_X = 0.71;

// 板を斜めに2巻きした操り糸と結び目。巻きは板の上下の縁から少しはみ出して、巻きついて見える
void turn_lashing(inout vec4 acc, Px f, float d, vec2 q, vec2 hs) {
	if (abs(q.x - CORD_X) > 0.12) {
		return;
	}
	for (int k = 0; k < 2; k++) {
		float u = q.x - CORD_X - (k == 0 ? -0.036 : 0.036) + q.y * CORD_SLANT;
		float band = max(abs(u) - 0.013, abs(q.y) - hs.y - 0.008);
		float twist = abs(fract((q.y * 1.4 - u) / 0.024) - 0.5);
		vec3 n = normalize(vec3(u / 0.013 * 0.6, 0.25, 0.8));
		part(acc, band, ink_of(TURN_CORD), shade_mat(TURN_CORD * mix(0.70, 1.10, smoothstep(0.08, 0.34, twist)), n, 0.0, 0.6, 1.0), f.ow * 0.55, f.px);
	}
	vec2 kq = (q - vec2(CORD_X + 0.004, -0.012)) / vec2(0.032, 0.026);
	float knot = (length(kq) - 1.0) * 0.026;
	vec3 kn = normalize(vec3(kq * 0.75, 0.75));
	part(acc, knot, ink_of(TURN_CORD), shade_mat(TURN_CORD, kn, 0.0, 0.9, 1.0), f.ow * 0.6, f.px);
	for (int j = 0; j < 2; j++) {
		vec2 tq = q - vec2(CORD_X + (j == 0 ? -0.020 : 0.024), -0.040 - 0.020);
		float tail = max(abs(tq.x + tq.y * (j == 0 ? 0.35 : -0.30)) - 0.007, abs(tq.y) - 0.024);
		part(acc, tail, ink_of(TURN_CORD), TURN_CORD * 0.9, f.ow * 0.5, f.px);
	}
}

// 天板の結び目から上へ吊られていく糸(キャンバスの上端で途切れる)
void turn_thread(inout vec4 acc, Px f) {
	float y0 = PLATE_Y - 0.012;
	if (f.p.y < y0 || abs(f.p.x - CORD_X) > 0.05) {
		return;
	}
	float x = CORD_X + 0.004 + 0.012 * sin((f.p.y - y0) * 9.0);
	float s = abs(f.p.x - x);
	float fade = 1.0 - smoothstep(1.33, 1.395, f.p.y);
	over(acc, ink_of(TURN_CORD), cov(s - 0.0095, f.px) * fade);
	over(acc, TURN_CORD * 1.15, cov(s - 0.0052, f.px) * fade);
}

// 天板の右端の小旗。細い竿の先に金の玉、燕尾の紅い旗に生成りの斜めの帯
void turn_flag(inout vec4 acc, Px f) {
	vec2 q = f.p - vec2(FLAG_X, 0.0);
	if (q.x < -0.04 || q.x > 0.25 || f.p.y < PLATE_Y + 0.07) {
		return;
	}
	float pole = max(abs(q.x) - 0.009, max(PLATE_Y + 0.08 - f.p.y, f.p.y - 1.352));
	part(acc, pole, ink_of(TURN_POLE), shade_mat(TURN_POLE, lathe_normal(clamp(q.x / 0.009, -1.0, 1.0), 0.0), 0.0, 0.8, 1.0), f.ow * 0.7, f.px);
	float x = q.x - 0.009;
	float wave = 0.012 * sin(x * 26.0 - 0.4);
	float dy = f.p.y - (1.306 + wave - x * 0.10);
	float half_h = mix(0.042, 0.028, clamp(x / 0.19, 0.0, 1.0));
	float x_end = 0.195 - 0.060 * (1.0 - clamp(abs(dy) / half_h, 0.0, 1.0));
	float flag = max(abs(dy) - half_h, max(-x, x - x_end));
	vec3 n = normalize(vec3(0.25 - 0.35 * cos(x * 26.0 - 0.4), 0.35, 0.86));
	float band = abs(x - 0.085 + dy * 0.9) - 0.020;
	vec3 cloth = mix(TURN_FLAG, TURN_FLAG_BAND, cov(band, f.px));
	part(acc, flag, ink_of(TURN_FLAG), shade_mat(cloth, n, 0.0, 0.5, 1.0), f.ow * 0.8, f.px);
	draw_ball(acc, f, vec2(FLAG_X, 1.362), 0.017, KINTSUGI, 1.0);
}

// 継ぎはぎの板に、継ぎ目と操り糸を重ねる(板へ模様を足す札は patch_slab → 模様 → patch_seam → turn_lashing と自分で呼ぶ)
float turn_slab(inout vec4 acc, Px f, float cy, vec2 hs, vec3 left, float left_metal, vec3 right, float right_metal) {
	float d = patch_slab(acc, f, cy, hs, left, left_metal, right, right_metal);
	vec2 q = vec2(f.p.x, f.p.y - cy);
	if (abs(q.x) > hs.x + f.pad || abs(q.y) > hs.y + 0.02 + f.pad) {
		return d;
	}
	patch_seam(acc, f, d, q);
	turn_lashing(acc, f, d, q, hs);
	return d;
}

// 天板の上に立つ印(糸と小旗)。art_frame の最後、天板の上の飾りより先に呼ぶ
void turn_marks(inout vec4 acc, Px f) {
	if (f.p.y > PLATE_Y) {
		turn_thread(acc, f);
		turn_flag(acc, f);
	}
}

const vec3 BAMBOO = vec3(0.74, 0.72, 0.38);
const vec3 CORK = vec3(0.80, 0.62, 0.42);
const vec3 LURE_BACK = vec3(0.98, 0.44, 0.12);
const vec3 LURE_BELLY = vec3(1.0, 0.86, 0.38);
const vec3 LURE_SPOT = vec3(0.16, 0.10, 0.10);
const vec3 LURE_LIP = vec3(0.78, 0.90, 0.96);
const vec3 HOOK_STEEL = vec3(0.70, 0.72, 0.78);
const vec3 LINE = vec3(0.90, 0.94, 0.96);
const vec2 SLAB_HALF = vec2(0.82, 0.088);
const float POST_R = 0.056;
// 疑似餌の胴の中心と半径(頭は左)、鼻の輪
const vec2 LURE_C = vec2(0.030, 1.290);
const vec2 LURE_R = vec2(0.205, 0.082);
const vec2 NOSE = vec2(-0.180, 1.318);

// 節の膨らみが並ぶ竹の竿
void bamboo_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	float k = abs(fract(f.p.y / 0.19 + 0.5) - 0.5) * 0.19;
	float node = exp(-k * k / 0.00006);
	float r = POST_R - 0.006 + 0.012 * node;
	if (abs(lx) <= POST_R + 0.008 + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - r, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / r, -1.0, 1.0), 0.0);
		vec3 col = BAMBOO * mix(1.0, 0.80, node) * mix(0.94, 1.04, vnoise(vec2(lx * 120.0, f.p.y * 3.0)));
		part(acc, d, ink_of(BAMBOO), shade_mat(col, n, 0.0, 0.9, f.ao), f.ow, f.px);
		over(acc, ink_of(BAMBOO), cov(k - 0.0024, f.px) * step(abs(lx), r) * 0.9);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), BAMBOO * 0.85, 0.0);
}

// 斑のコルクを巻いた握りの柱。両端に金属の口金
void cork_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		vec2 cell = floor(vec2(lx, f.p.y) / 0.014);
		float h = hash21(cell);
		vec3 col = CORK * mix(0.86, 1.06, vnoise(vec2(lx, f.p.y) * 70.0)) * mix(1.0, 0.55, step(0.86, h));
		part(acc, d, ink_of(CORK), shade_mat(col, n, 0.0, 0.3, f.ao), f.ow, f.px);
		float ring = abs(fract(f.p.y / 0.07) - 0.5) * 0.07;
		over(acc, ink_of(CORK), cov(ring - 0.0016, f.px) * step(abs(lx), POST_R) * 0.35);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), HOOK_STEEL, 1.0);
	draw_band(acc, f, vec2(cx, f.side * 0.13), vec2(0.072, 0.024), HOOK_STEEL, 1.0);
}

void lure_slab(inout vec4 acc, Px f, float cy) {
	turn_slab(acc, f, cy, SLAB_HALF, BAMBOO, 0.0, CORK, 0.0);
	for (int k = 0; k < 2; k++) {
		draw_ball(acc, f, vec2(k == 0 ? -0.76 : 0.76, cy), 0.020, HOOK_STEEL, 1.0);
	}
}

// 胴の下から下がる三本鉤(輪・軸・左右と手前の三つの鉤)
void treble(inout vec4 acc, Px f, vec2 top) {
	vec2 h = f.p - top;
	if (abs(h.x) > 0.06 || h.y > 0.02 || h.y < -0.08) {
		return;
	}
	float eye = abs(length(h) - 0.008) - 0.0028;
	float shank = max(abs(h.x) - 0.0028, max(h.y + 0.040, -h.y - 0.002));
	float hooks = 9.0;
	for (int k = 0; k < 2; k++) {
		float sx = k == 0 ? -1.0 : 1.0;
		vec2 c = h - vec2(sx * 0.013, -0.040);
		hooks = min(hooks, max(abs(length(c) - 0.013) - 0.0028, c.y));
		hooks = min(hooks, max(abs(c.x - sx * 0.013) - 0.0028, max(-c.y, c.y - 0.012)));
	}
	vec2 c0 = h - vec2(0.0, -0.046);
	hooks = min(hooks, max(abs(length(c0) - 0.008) - 0.0026, c0.y));
	float d = min(eye, min(shank, hooks));
	part(acc, d, ink_of(HOOK_STEEL), shade_mat(HOOK_STEEL, vec3(0.0, 0.5, 0.86), 1.0, 1.0, 1.0), f.ow * 0.45, f.px);
}

float lure_sdf(vec2 q) {
	vec2 e = q - LURE_C;
	e.y /= mix(1.0, 0.58, smoothstep(-0.02, LURE_R.x, e.x));
	return sd_ellipse(e, LURE_R) * 0.9;
}

void lure_body(inout vec4 acc, Px f) {
	vec2 q = f.p;
	if (q.x < -0.40 || q.x > 0.26 || q.y > 1.40) {
		return;
	}
	float line = sd_segment(q, NOSE, vec2(-0.300, 1.400));
	over(acc, ink_of(LINE), cov(line - 0.0050, f.px));
	over(acc, LINE, cov(line - 0.0024, f.px));
	treble(acc, f, vec2(-0.050, 1.214));
	treble(acc, f, vec2(0.120, 1.226));
	vec2 lp = rot(q - vec2(-0.198, 1.250), 0.80);
	float lip = sd_round_box(lp, vec2(0.046, 0.012), 0.008);
	part(acc, lip, ink_of(LURE_LIP), mix(LURE_LIP, vec3(1.0), 0.25 * step(lp.y, 0.0)), f.ow * 0.7, f.px);
	float d = lure_sdf(q);
	vec2 e = q - LURE_C;
	float yn = clamp(e.y / (LURE_R.y * mix(1.0, 0.58, smoothstep(-0.02, LURE_R.x, e.x))), -1.0, 1.0);
	vec3 n = normalize(vec3(clamp(e.x / LURE_R.x, -1.0, 1.0) * 0.3, yn * 0.8, sqrt(max(1.0 - yn * yn, 0.0)) + 0.2));
	vec3 skin = mix(LURE_BELLY, LURE_BACK, smoothstep(-0.5, 0.4, yn));
	vec2 cell = floor((q - LURE_C) / 0.030);
	vec2 jit = hash22(cell) * 0.018 + 0.006;
	float spot = length(q - LURE_C - (cell * 0.030 + jit)) - 0.0065 * step(0.45, hash21(cell + 3.0));
	skin = mix(skin, LURE_SPOT, cov(spot, f.px) * step(-0.2, yn));
	part(acc, d, ink_of(LURE_BACK), shade_mat(skin, n, 0.15, 1.0, 1.0), f.ow, f.px);
	float gill = abs(length((q - vec2(-0.150, 1.294)) / vec2(0.9, 1.0)) - 0.072) - 0.005;
	over(acc, vec3(0.80, 0.12, 0.16), cov(gill, f.px) * step(-0.100, q.x) * step(q.x, -0.060) * cov(d + 0.006, f.px));
	vec2 ey = q - vec2(-0.112, 1.302);
	over(acc, ink_of(LURE_BACK), cov(length(ey) - 0.020, f.px));
	over(acc, vec3(1.0, 0.92, 0.40), cov(length(ey) - 0.016, f.px));
	over(acc, vec3(0.05, 0.04, 0.05), cov(length(ey - vec2(-0.002, 0.0)) - 0.0085, f.px));
	over(acc, vec3(1.0), cov(length(ey - vec2(-0.006, 0.005)) - 0.003, f.px));
	vec2 hl = rot(q - vec2(0.010, 1.338), -0.08);
	over(acc, vec3(1.0, 0.96, 0.86), cov(sd_ellipse(hl, vec2(0.100, 0.010)), f.px) * 0.65);
	part(acc, abs(length(q - NOSE) - 0.009) - 0.003, ink_of(HOOK_STEEL), HOOK_STEEL, f.ow * 0.45, f.px);
	part(acc, abs(length(q - vec2(0.240, 1.288)) - 0.010) - 0.0032, ink_of(HOOK_STEEL), HOOK_STEEL, f.ow * 0.45, f.px);
}

void art_back(inout vec4 acc, Px f) {
	vec2 d = vec2(f.p.x * 1.1, f.p.y - 1.28);
	add_light(acc, vec3(1.0, 0.62, 0.20), exp(-dot(d, d) / 0.014) * 0.24 * canvas_window(f.p));
}

void art_frame(inout vec4 acc, Px f) {
	bamboo_post(acc, f, -POST_X);
	cork_post(acc, f, POST_X);
	draw_collars(acc, f, HOOK_STEEL, 1.0);
	lure_slab(acc, f, f.side * PLATE_Y);
	turn_marks(acc, f);
	if (f.p.y > PLATE_Y) {
		lure_body(acc, f);
	}
}

#include "res://resources/shaders/hourglass/art_main.gdshaderinc"
