shader_type canvas_item;
// 風見(ディフェクト)。GameDesign.md 9章 / Architecture.md 10.19節。
// 柱は緑青の吹いた銅の柱と、風雨にさらされた灰色の板を鉄の帯で束ねた柱。板は緑青の銅と灰色の木を継いだ板に紅い操り糸。
// 天板の上で、四方の腕を張った鉄の心棒に矢羽根付きの金の矢が載り、矢の上の金の雄鶏が風上から向きを変えかけている。

#include "res://resources/shaders/hourglass/hourglass_lib.gdshaderinc"
#include "res://resources/shaders/hourglass/frame_parts.gdshaderinc"

// 第3弾の土台: 借り物の部材の寄せ集め。左右の柱は同じ寸法で素材が違い、板は斜めの継ぎ目で左右の部材が違う。
// 継ぎ目は金継ぎの線でふさぎ、鉄の鎹2本で留める
const vec3 KINTSUGI = vec3(1.0, 0.76, 0.24);
const vec3 STAPLE = vec3(0.32, 0.31, 0.34);
const float SEAM_X = -0.10;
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

const vec3 VERDIGRIS = vec3(0.38, 0.66, 0.58);
const vec3 COPPER_BARE = vec3(0.62, 0.38, 0.22);
const vec3 GREY_WOOD = vec3(0.60, 0.58, 0.54);
const vec3 IRON = vec3(0.26, 0.26, 0.29);
const vec3 GILT = vec3(0.96, 0.74, 0.28);
const vec2 SLAB_HALF = vec2(0.82, 0.088);
const float POST_R = 0.058;
// 矢の軸の高さと傾き、雄鶏の胴の中心
const float ARROW_Y = 1.272;
const float ARROW_TILT = -0.10;
const vec2 HEN = vec2(0.004, 1.310);

// 銅の地がところどころのぞく、緑青の吹いた柱
void verdigris_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float bare = smoothstep(0.62, 0.70, vnoise(vec2(lx * 40.0, f.p.y * 14.0) + cx * 7.0));
		vec3 col = mix(VERDIGRIS * mix(0.86, 1.06, vnoise(f.p * vec2(60.0, 24.0))), COPPER_BARE, bare);
		part(acc, d, ink_of(VERDIGRIS), shade_mat(col, n, 0.35 + bare * 0.5, 0.8, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), VERDIGRIS, 0.4);
	draw_band(acc, f, vec2(cx, f.side * 0.12), vec2(0.074, 0.020), COPPER_BARE, 0.8);
}

// 灰色の細い板を鉄の帯で束ねた柱
void plank_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float grain = vnoise(vec2(lx * 90.0, f.p.y * 5.0));
		vec3 col = GREY_WOOD * mix(0.82, 1.04, grain);
		part(acc, d, ink_of(GREY_WOOD), shade_mat(col, n, 0.0, 0.3, f.ao), f.ow, f.px);
		float seam = abs(abs(lx) - POST_R * 0.42) - 0.0018;
		over(acc, ink_of(GREY_WOOD), cov(seam, f.px) * step(abs(lx), POST_R) * 0.8);
	}
	for (int k = 0; k < 3; k++) {
		draw_band(acc, f, vec2(cx, f.side * (0.26 + 0.28 * float(k))), vec2(0.066, 0.016), IRON, 1.0);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), IRON, 1.0);
}

void defect_slab(inout vec4 acc, Px f, float cy) {
	turn_slab(acc, f, cy, SLAB_HALF, VERDIGRIS, 0.35, GREY_WOOD, 0.0);
	for (int k = 0; k < 2; k++) {
		draw_ball(acc, f, vec2(k == 0 ? -0.76 : 0.76, cy), 0.020, IRON, 1.0);
	}
}

void gilt_part(inout vec4 acc, Px f, float d, vec2 n2) {
	part(acc, d, ink_of(GILT), shade_mat(GILT, normalize(vec3(n2, 0.75)), 1.0, 1.0, 1.0), f.ow * 0.8, f.px);
}

// 心棒と四方の腕、傾いた矢、矢の上の雄鶏
void vane(inout vec4 acc, Px f) {
	vec2 q = f.p;
	if (abs(q.x) > 0.36 || q.y > 1.40) {
		return;
	}
	float spindle = max(abs(q.x) - 0.010, max(PLATE_Y + 0.08 - q.y, q.y - ARROW_Y));
	part(acc, spindle, ink_of(IRON), shade_mat(IRON, lathe_normal(clamp(q.x / 0.010, -1.0, 1.0), 0.0), 1.0, 1.0, 1.0), f.ow * 0.7, f.px);
	float arm = max(abs(q.x) - 0.175, abs(q.y - 1.222) - 0.0065);
	part(acc, arm, ink_of(IRON), shade_mat(IRON, vec3(0.0, 0.5, 0.86), 1.0, 1.0, 1.0), f.ow * 0.7, f.px);
	for (int k = 0; k < 2; k++) {
		draw_ball(acc, f, vec2(k == 0 ? -0.178 : 0.178, 1.222), 0.018, GILT, 1.0);
	}
	draw_ball(acc, f, vec2(0.0, 1.222), 0.016, GILT, 1.0);
	vec2 a = rot(q - vec2(0.0, ARROW_Y), -ARROW_TILT);
	float shaft = max(abs(a.y) - 0.009, abs(a.x + 0.015) - 0.245);
	float head = max(abs(a.y) * 0.95 + (a.x - 0.315) * 0.48, 0.228 - a.x);
	float fx = a.x + 0.262;
	float tail = max(abs(a.y) - 0.050 + abs(fx) * 0.55, abs(fx) - 0.050);
	tail = max(tail, -max(abs(a.y) - 0.010, abs(fx + 0.050) - 0.020));
	gilt_part(acc, f, min(shaft, min(head, tail)), vec2(0.0, clamp(a.y / 0.03, -1.0, 1.0) * 0.4));
	over(acc, ink_of(GILT), cov(abs(abs(a.y) - 0.024 + abs(fx) * 0.3) - 0.0025, f.px) * step(abs(fx), 0.045) * step(0.012, abs(a.y)) * 0.8);
	vec2 b = q - HEN;
	float body = sd_ellipse(rot(b, 0.15), vec2(0.060, 0.030));
	float neck = sd_segment(b, vec2(0.036, 0.010), vec2(0.058, 0.030)) - 0.014;
	float headc = length(b - vec2(0.064, 0.034)) - 0.017;
	float comb = min(length(b - vec2(0.056, 0.054)) - 0.008, min(length(b - vec2(0.067, 0.056)) - 0.008, length(b - vec2(0.078, 0.050)) - 0.007));
	float beak = max(abs(b.y - 0.033) - 0.006 + (b.x - 0.080) * 0.4, max(0.074 - b.x, b.x - 0.098));
	float feather = 9.0;
	for (int k = 0; k < 3; k++) {
		float t = float(k);
		vec2 c = vec2(-0.050 - 0.006 * t, 0.010 + 0.006 * t);
		feather = min(feather, max(abs(length(b - c) - 0.034 - 0.006 * t) - 0.006, -(b.y - c.y + 0.004)));
	}
	feather = max(feather, b.x + 0.030);
	float legs = min(sd_segment(b, vec2(-0.006, -0.024), vec2(-0.010, ARROW_Y - HEN.y + 0.004)), sd_segment(b, vec2(0.016, -0.024), vec2(0.018, ARROW_Y - HEN.y + 0.006))) - 0.004;
	float hen = min(min(min(body, neck), min(headc, comb)), min(min(beak, feather), legs));
	gilt_part(acc, f, hen, clamp(b / 0.06, -1.0, 1.0) * 0.5);
	over(acc, ink_of(GILT), cov(abs(sd_ellipse(rot(b - vec2(-0.004, 0.002), 0.4), vec2(0.026, 0.013))) - 0.0022, f.px) * cov(body, f.px) * 0.8);
	over(acc, vec3(0.10, 0.07, 0.06), cov(length(b - vec2(0.068, 0.037)) - 0.0045, f.px));
	over(acc, TURN_CORD, cov(length(b - vec2(0.074, 0.022)) - 0.006, f.px));
}

void art_back(inout vec4 acc, Px f) {
	vec2 d = vec2(f.p.x * 1.1, f.p.y - 1.30);
	add_light(acc, vec3(0.55, 0.80, 0.86), exp(-dot(d, d) / 0.016) * 0.18 * canvas_window(f.p));
}

void art_frame(inout vec4 acc, Px f) {
	verdigris_post(acc, f, -POST_X);
	plank_post(acc, f, POST_X);
	draw_collars(acc, f, IRON, 1.0);
	defect_slab(acc, f, f.side * PLATE_Y);
	turn_marks(acc, f);
	if (f.p.y > PLATE_Y) {
		vane(acc, f);
	}
}

#include "res://resources/shaders/hourglass/art_main.gdshaderinc"
