shader_type canvas_item;
// 糸繰り人形(マリオネット)。GameDesign.md 9章 / Architecture.md 10.19節。
// 柱は球の関節で継いだ白木の手足の柱と、紅と黒の菱を描いた道化の柱。板は白木と道化の菱を継いだ板に紅い操り糸。
// 天板の上に十字に組んだ白木の操り木が浮かび、両端の紅い握りと金の鋲、4本の白い糸が天板に結ばれて器そのものを踊らせている。

#include "res://resources/shaders/hourglass/hourglass_lib.gdshaderinc"
#include "res://resources/shaders/hourglass/frame_parts.gdshaderinc"

// 第3弾の土台: 借り物の部材の寄せ集め。左右の柱は同じ寸法で素材が違い、板は斜めの継ぎ目で左右の部材が違う。
// 継ぎ目は金継ぎの線でふさぎ、鉄の鎹2本で留める
const vec3 KINTSUGI = vec3(1.0, 0.76, 0.24);
const vec3 STAPLE = vec3(0.32, 0.31, 0.34);
const float SEAM_X = -0.20;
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

const vec3 PINE = vec3(0.90, 0.76, 0.54);
const vec3 JESTER_RED = vec3(0.82, 0.14, 0.26);
const vec3 JESTER_BLACK = vec3(0.18, 0.15, 0.20);
const vec3 STRING = vec3(0.96, 0.94, 0.88);
const vec2 SLAB_HALF = vec2(0.82, 0.088);
const float POST_R = 0.056;
// 操り木(十字に組んだ白木)の中心と半幅、糸を結ぶ点のx、天板へ結ぶ点のx
const vec2 CROSS = vec2(0.0, 1.326);
const float CROSS_HALF = 0.235;
const float CROSS_THICK = 0.030;
const float FOOT_BAR_HALF = 0.046;

// 球の関節で継いだ白木の手足の柱
void limb_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + 0.016 + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - (POST_R - 0.008), f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / (POST_R - 0.008), -1.0, 1.0), 0.0);
		part(acc, d, ink_of(PINE), shade_mat(PINE * mix(0.92, 1.04, vnoise(vec2(lx * 60.0, f.p.y * 8.0))), n, 0.0, 0.7, f.ao), f.ow, f.px);
		for (int k = 0; k < 3; k++) {
			vec2 j = vec2(lx, f.ay - (0.30 + 0.25 * float(k)));
			float r = POST_R + 0.010;
			if (length(j) < r + f.pad) {
				vec3 jn = normalize(vec3(j, sqrt(max(r * r - dot(j, j), 0.0)) + 0.004));
				part(acc, length(j) - r, ink_of(PINE), shade_mat(PINE * 0.96, jn, 0.0, 1.0, f.ao), f.ow, f.px);
			}
		}
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), PINE * 0.9, 0.0);
}

// 紅と黒の菱を描き、継ぎ目に金の細線を引いた道化の柱
void jester_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		vec2 uv = vec2(lx / POST_R * 0.5, f.p.y / 0.11);
		float a = fract(uv.y + uv.x);
		float b = fract(uv.y - uv.x);
		float check = abs(step(0.5, a) - step(0.5, b));
		part(acc, d, ink_of(JESTER_BLACK), shade_mat(mix(JESTER_RED, JESTER_BLACK, check), n, 0.0, 0.9, f.ao), f.ow, f.px);
		float line = min(abs(a - 0.5), abs(b - 0.5)) * 0.11;
		over(acc, KINTSUGI, cov(line - 0.0014, f.px) * step(abs(lx), POST_R) * 0.7);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), JESTER_BLACK, 0.0);
	draw_band(acc, f, vec2(cx, f.side * 0.13), vec2(0.072, 0.020), KINTSUGI, 1.0);
}

void marionette_slab(inout vec4 acc, Px f, float cy) {
	turn_slab(acc, f, cy, SLAB_HALF, PINE, 0.0, JESTER_RED, 0.0);
	for (int k = 0; k < 2; k++) {
		draw_ball(acc, f, vec2(k == 0 ? -0.76 : 0.76, cy), 0.020, KINTSUGI, 1.0);
	}
}

void thread_line(inout vec4 acc, Px f, vec2 a, vec2 b) {
	float d = sd_segment(f.p, a, b);
	over(acc, ink_of(STRING), cov(d - 0.0062, f.px) * 0.8);
	over(acc, STRING, cov(d - 0.0036, f.px));
}

// 十字の操り木と、天板へ結んだ4本の白い糸(器そのものが糸の先で踊らされている)
void control_cross(inout vec4 acc, Px f) {
	vec2 q = f.p;
	if (abs(q.x) > 0.30 || q.y > 1.40) {
		return;
	}
	for (int k = 0; k < 4; k++) {
		float top_x = k == 0 ? -CROSS_HALF + 0.016 : (k == 1 ? -0.090 : (k == 2 ? 0.090 : CROSS_HALF - 0.016));
		vec2 tie = vec2(top_x * 1.12, PLATE_Y + 0.088);
		thread_line(acc, f, vec2(top_x, CROSS.y), tie);
		draw_ball(acc, f, tie, 0.012, TURN_CORD, 0.0);
	}
	vec2 c = q - CROSS;
	float bar = sd_round_box(c, vec2(CROSS_HALF, CROSS_THICK * 0.62), 0.010);
	float foot = sd_round_box(c - vec2(0.0, 0.004), vec2(0.032, FOOT_BAR_HALF), 0.014);
	vec3 bn = normalize(vec3(0.0, clamp(c.y / (CROSS_THICK * 0.62), -1.0, 1.0) * 0.6, 0.8));
	vec3 fn = normalize(vec3(clamp(c.x / 0.032, -1.0, 1.0) * 0.6, 0.15, 0.8));
	vec3 grain = PINE * mix(0.90, 1.04, vnoise(vec2(c.x * 30.0, c.y * 200.0)));
	part(acc, bar, ink_of(PINE), shade_mat(grain, bn, 0.0, 0.8, 1.0), f.ow, f.px);
	part(acc, foot, ink_of(PINE), shade_mat(grain * 0.94, fn, 0.0, 0.8, 1.0), f.ow, f.px);
	draw_ball(acc, f, CROSS + vec2(0.0, 0.004), 0.015, KINTSUGI, 1.0);
	for (int k = 0; k < 2; k++) {
		float sx = k == 0 ? -1.0 : 1.0;
		vec2 cap = q - CROSS - vec2(sx * (CROSS_HALF - 0.006), 0.0);
		part(acc, sd_round_box(cap, vec2(0.022, 0.024), 0.012), ink_of(JESTER_RED), shade_mat(JESTER_RED, normalize(vec3(clamp(cap.x / 0.022, -1.0, 1.0) * 0.6, clamp(cap.y / 0.02, -1.0, 1.0) * 0.4, 0.8)), 0.0, 1.0, 1.0), f.ow * 0.8, f.px);
	}
}

void art_back(inout vec4 acc, Px f) {
	vec2 d = vec2(f.p.x * 1.2, f.p.y - 1.28);
	add_light(acc, vec3(0.96, 0.30, 0.46), exp(-dot(d, d) / 0.013) * 0.20 * canvas_window(f.p));
}

void art_frame(inout vec4 acc, Px f) {
	limb_post(acc, f, -POST_X);
	jester_post(acc, f, POST_X);
	draw_collars(acc, f, JESTER_BLACK, 0.0);
	marionette_slab(acc, f, f.side * PLATE_Y);
	turn_marks(acc, f);
	if (f.p.y > PLATE_Y) {
		control_cross(acc, f);
	}
}

#include "res://resources/shaders/hourglass/art_main.gdshaderinc"
