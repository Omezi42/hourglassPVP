shader_type canvas_item;
// 笛吹き(パイパー)。GameDesign.md 9章 / Architecture.md 10.19節。
// 柱は縦に紅と黄で塗り分けたまだらの柱と、金の輪を並べた深緑の柱。板は紅と黄の漆を継いだ板(継ぎ目がそのまま、まだらの衣の塗り分けになる)に紅い操り糸。
// 天板の上に、金の輪を嵌めた長い木の笛が斜めに載り、まだらのリボンがはためき、笛の口から金の音符が二つ立ちのぼる。

#include "res://resources/shaders/hourglass/hourglass_lib.gdshaderinc"
#include "res://resources/shaders/hourglass/frame_parts.gdshaderinc"

// 第3弾の土台: 借り物の部材の寄せ集め。左右の柱は同じ寸法で素材が違い、板は斜めの継ぎ目で左右の部材が違う。
// 継ぎ目は金継ぎの線でふさぎ、鉄の鎹2本で留める
const vec3 KINTSUGI = vec3(1.0, 0.76, 0.24);
const vec3 STAPLE = vec3(0.32, 0.31, 0.34);
const float SEAM_X = -0.02;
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

const vec3 PIED_RED = vec3(0.84, 0.18, 0.20);
const vec3 PIED_YELLOW = vec3(0.98, 0.78, 0.22);
const vec3 FOREST = vec3(0.16, 0.38, 0.26);
const vec3 ROSEWOOD = vec3(0.50, 0.26, 0.16);
const vec3 NOTE_GOLD = vec3(1.0, 0.82, 0.30);
const vec2 SLAB_HALF = vec2(0.82, 0.088);
const float POST_R = 0.058;
// 笛の吹き口と開いた口の端、太さ
const vec2 PIPE_A = vec2(-0.300, 1.220);
const vec2 PIPE_B = vec2(0.215, 1.296);
const float PIPE_R = 0.022;

// 縦に紅と黄で塗り分け、金の細い輪で区切ったまだらの柱
void pied_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float row = floor(f.p.y / 0.22);
		float flip = mod(row, 2.0);
		float left = step(lx, 0.0);
		vec3 col = mix(PIED_RED, PIED_YELLOW, abs(left - flip));
		part(acc, d, ink_of(PIED_RED), shade_mat(col, n, 0.0, 1.0, f.ao), f.ow, f.px);
		over(acc, ink_of(PIED_RED), cov(abs(lx) - 0.0018, f.px) * 0.8);
		over(acc, KINTSUGI, cov(abs(fract(f.p.y / 0.22) - 0.0) * 0.22 - 0.004, f.px) * step(abs(lx), POST_R));
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), KINTSUGI, 1.0);
}

// 笛の指穴の金具のように金の輪を並べた深緑の柱
void forest_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		part(acc, d, ink_of(FOREST), shade_mat(FOREST, n, 0.0, 1.0, f.ao), f.ow, f.px);
		vec2 hole = vec2(lx, (fract(f.p.y / 0.15) - 0.5) * 0.15);
		over(acc, KINTSUGI, cov(abs(length(hole) - 0.016) - 0.004, f.px) * step(0.2, f.ay) * step(f.ay, 0.84));
		over(acc, vec3(0.05, 0.08, 0.06), cov(length(hole) - 0.010, f.px) * step(0.2, f.ay) * step(f.ay, 0.84));
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), FOREST, 0.0);
	draw_band(acc, f, vec2(cx, f.side * 0.12), vec2(0.074, 0.020), KINTSUGI, 1.0);
}

void piper_slab(inout vec4 acc, Px f, float cy) {
	turn_slab(acc, f, cy, SLAB_HALF, PIED_RED, 0.0, PIED_YELLOW, 0.0);
	for (int k = 0; k < 2; k++) {
		draw_ball(acc, f, vec2(k == 0 ? -0.76 : 0.76, cy), 0.020, KINTSUGI, 1.0);
	}
}

// 八分音符(玉・符尾・旗)
float note_sdf(vec2 q, vec2 at, float s) {
	vec2 h = rot(q - at, 0.45);
	float head = sd_ellipse(h, vec2(0.021, 0.014) * s);
	vec2 st = q - at - vec2(0.018 * s, 0.0);
	float stem = max(abs(st.x) - 0.0045 * s, max(-st.y, st.y - 0.064 * s));
	vec2 fl = q - at - vec2(0.018 * s, 0.064 * s);
	float flag = max(abs(length(fl - vec2(0.010, -0.032) * s) - 0.030 * s) - 0.0055 * s, max(-fl.x, fl.y - 0.002));
	flag = max(flag, -(fl.y + 0.030 * s));
	return min(head, min(stem, flag));
}

// 斜めの笛、結んだまだらのリボン、立ちのぼる金の音符
void pipe(inout vec4 acc, Px f) {
	vec2 q = f.p;
	if (q.x < -0.42 || q.x > 0.50 || q.y > 1.40) {
		return;
	}
	vec2 dir = normalize(PIPE_B - PIPE_A);
	vec2 nrm = vec2(-dir.y, dir.x);
	float len = length(PIPE_B - PIPE_A);
	vec2 rel = q - PIPE_A;
	float u = dot(rel, dir);
	float v = dot(rel, nrm);
	float s = clamp(u / len, 0.0, 1.0);
	float r = PIPE_R * mix(0.72, 1.0, smoothstep(0.0, 0.08, s)) + 0.026 * pow(smoothstep(0.80, 1.0, s), 2.0);
	float d = max(abs(v) - r, max(-u, u - len));
	float vv = clamp(v / max(r, 0.001), -1.0, 1.0);
	vec3 n = normalize(vec3(nrm * vv, sqrt(1.0 - vv * vv) + 0.05));
	float ring = step(abs(s - 0.20), 0.016) + step(abs(s - 0.64), 0.016) + step(0.95, s);
	vec3 col = mix(ROSEWOOD * mix(0.9, 1.06, vnoise(vec2(u * 50.0, v * 300.0))), KINTSUGI, min(ring, 1.0));
	part(acc, d, ink_of(ROSEWOOD), shade_mat(col, n, min(ring, 1.0), 1.0, 1.0), f.ow, f.px);
	for (int k = 0; k < 5; k++) {
		vec2 c = PIPE_A + dir * len * (0.32 + 0.065 * float(k)) + nrm * 0.006;
		over(acc, vec3(0.08, 0.05, 0.04), cov(length(q - c) - 0.0075, f.px) * cov(d, f.px));
	}
	vec2 bell = PIPE_B - dir * 0.004;
	over(acc, vec3(0.08, 0.05, 0.04), cov(sd_ellipse(rot(q - bell, -atan(dir.y, dir.x)), vec2(0.008, 0.040)), f.px) * cov(d, f.px));
	vec2 knot = PIPE_A + dir * len * 0.12;
	for (int k = 0; k < 2; k++) {
		float t = float(k);
		vec2 base = knot + vec2(-0.010 - 0.010 * t, 0.012);
		vec2 lq = q - base;
		float along = -lq.x;
		float wave = 0.012 * sin(along * 30.0 + t * 1.6);
		float yc = along * (0.42 + 0.22 * t) + wave;
		float tail = max(abs(lq.y - yc) - 0.011, max(-along, along - 0.11 + t * 0.02));
		tail = max(tail, -(along - 0.11 + t * 0.02 + 0.026 - abs(lq.y - yc) * 1.2));
		vec3 rib = k == 0 ? PIED_RED : PIED_YELLOW;
		part(acc, tail, ink_of(rib), shade_mat(rib, normalize(vec3(0.0, cos(along * 30.0 + t * 1.6) * 0.5, 0.85)), 0.0, 0.7, 1.0), f.ow * 0.6, f.px);
	}
	part(acc, length(q - knot) - 0.017, ink_of(PIED_RED), shade_mat(PIED_RED, normalize(vec3((q - knot) * 25.0, 0.8)), 0.0, 0.8, 1.0), f.ow * 0.7, f.px);
	for (int k = 0; k < 2; k++) {
		vec2 at = k == 0 ? vec2(0.292, 1.318) : vec2(0.392, 1.276);
		float sc = k == 0 ? 1.0 : 0.85;
		float nd = note_sdf(q, at, sc);
		add_light(acc, NOTE_GOLD, exp(-max(nd, 0.0) / 0.018) * 0.35);
		part(acc, nd, ink_of(NOTE_GOLD), shade_mat(NOTE_GOLD, vec3(0.0, 0.5, 0.86), 1.0, 1.0, 1.0), f.ow * 0.6, f.px);
	}
	over(acc, vec3(1.0, 0.97, 0.86), star4(q - vec2(0.330, 1.375), 0.040) * 0.9);
}

void art_back(inout vec4 acc, Px f) {
	vec2 d = vec2((f.p.x - 0.08) * 1.0, f.p.y - 1.29);
	add_light(acc, vec3(1.0, 0.82, 0.30), exp(-dot(d, d) / 0.020) * 0.30 * canvas_window(f.p));
}

void art_frame(inout vec4 acc, Px f) {
	pied_post(acc, f, -POST_X);
	forest_post(acc, f, POST_X);
	draw_collars(acc, f, KINTSUGI, 1.0);
	piper_slab(acc, f, f.side * PLATE_Y);
	turn_marks(acc, f);
	if (f.p.y > PLATE_Y) {
		pipe(acc, f);
	}
}

#include "res://resources/shaders/hourglass/art_main.gdshaderinc"
