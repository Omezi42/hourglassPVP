shader_type canvas_item;
// 間者(スパイ)。GameDesign.md 9章 / Architecture.md 10.19節。
// 柱は細い木目の走る磨いた黒檀の柱と、金の点を型押しした深緑の革の柱。板は黒檀と深緑の革を継いだ板に、真鍮の覗き窓。
// 天板の上に、紅い封蝋が割れて開いた封筒が立ち、中から字の行の並んだ手紙が半ば抜き出されている(明日の手紙を今日のうちに開ける)。

#include "res://resources/shaders/hourglass/hourglass_lib.gdshaderinc"
#include "res://resources/shaders/hourglass/frame_parts.gdshaderinc"

// 第3弾の土台: 借り物の部材の寄せ集め。左右の柱は同じ寸法で素材が違い、板は斜めの継ぎ目で左右の部材が違う。
// 継ぎ目は金継ぎの線でふさぎ、鉄の鎹2本で留める
const vec3 KINTSUGI = vec3(1.0, 0.76, 0.24);
const vec3 STAPLE = vec3(0.32, 0.31, 0.34);
const float SEAM_X = 0.32;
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

// 盗み見の刻の印: 板の中央に開いた真鍮の縁の切れ長の覗き窓。上半分を真鍮の覗き戸が半ば塞ぎ、奥の闇に青白い光が灯って、
// 窓の両端から細い光の筋が板を伝って漏れる(相手の未来を覗く)
const vec3 PEEK_BRASS = vec3(0.90, 0.70, 0.34);
const vec3 PEEK_DARK = vec3(0.05, 0.05, 0.12);
const vec3 PEEK_LIGHT = vec3(0.70, 0.92, 1.0);
const vec2 PEEK_EYE = vec2(0.150, 0.046);
const float PEEK_RIM = 0.016;
const float PEEK_LID = 0.010;
const float PEEK_LEAK = 0.44;

// 横に寝た切れ長の形(2つの弧で尖る)。hh.x は尖りまで、hh.y は真ん中の厚み
float sd_almond(vec2 p, vec2 hh) {
	float r = (hh.x * hh.x + hh.y * hh.y) / (2.0 * hh.y);
	float d = r - hh.y;
	p = abs(p);
	if ((p.x - hh.x) * d > p.y * hh.x) {
		return length(p - vec2(hh.x, 0.0));
	}
	return length(p + vec2(0.0, d)) - r;
}

void peek_window(inout vec4 acc, Px f, float slab_d, vec2 q) {
	if (abs(q.x) > PEEK_EYE.x + PEEK_LEAK + f.pad || abs(q.y) > PEEK_EYE.y + PEEK_RIM + f.pad) {
		return;
	}
	float ax = abs(q.x);
	float run = clamp((ax - PEEK_EYE.x) / PEEK_LEAK, 0.0, 1.0);
	float beam = exp(-q.y * q.y / (0.00008 + run * 0.0005)) * (1.0 - run) * (1.0 - run) * step(PEEK_EYE.x * 0.6, ax);
	add_light(acc, PEEK_LIGHT, beam * 1.0 * cov(slab_d + f.ow * 0.6, f.px));
	float d = sd_almond(q, PEEK_EYE);
	vec3 rn = normalize(vec3(q.x / PEEK_EYE.x * 0.35, q.y / PEEK_EYE.y * 0.6, 0.72));
	part(acc, d - PEEK_RIM, ink_of(PEEK_BRASS), shade_mat(PEEK_BRASS, rn, 1.0, 1.0, 1.0), f.ow * 0.8, f.px);
	float hole = d;
	over(acc, ink_of(PEEK_BRASS), cov(hole, f.px));
	over(acc, PEEK_DARK, cov(hole + f.px * 1.2, f.px));
	vec2 iris = q - vec2(0.0, -0.010);
	add_light(acc, PEEK_LIGHT, exp(-dot(iris, iris) / 0.0009) * 0.95 * cov(hole, f.px));
	add_light(acc, vec3(1.0), star4(iris, 0.050) * 0.9 * cov(hole, f.px));
	float lid = max(hole, PEEK_LID - q.y);
	vec3 ln = normalize(vec3(0.0, 0.55, 0.8));
	float groove = cov(abs(fract((q.y - PEEK_LID) / 0.014) - 0.5) * 0.014 - 0.0022, f.px) * 0.45;
	vec3 lcol = mix(PEEK_BRASS * 0.86, ink_of(PEEK_BRASS), groove);
	part(acc, lid, ink_of(PEEK_BRASS), shade_mat(lcol, ln, 1.0, 0.9, 1.0), f.ow * 0.6, f.px);
}

// 継ぎはぎの板に、継ぎ目と覗き窓を重ねる
float peek_slab(inout vec4 acc, Px f, float cy, vec2 hs, vec3 left, float left_metal, vec3 right, float right_metal) {
	float d = patch_slab(acc, f, cy, hs, left, left_metal, right, right_metal);
	vec2 q = vec2(f.p.x, f.p.y - cy);
	if (abs(q.x) > hs.x + f.pad || abs(q.y) > hs.y + f.pad) {
		return d;
	}
	patch_seam(acc, f, d, q);
	peek_window(acc, f, d, q);
	return d;
}

const vec3 EBONY = vec3(0.20, 0.16, 0.16);
const vec3 GREEN_LEATHER = vec3(0.16, 0.38, 0.30);
const vec3 TOOL_GOLD = vec3(0.94, 0.76, 0.36);
const vec3 ENVELOPE = vec3(0.92, 0.86, 0.70);
const vec3 LETTER = vec3(0.98, 0.96, 0.90);
const vec3 WAX = vec3(0.78, 0.12, 0.14);
const vec2 SLAB_HALF = vec2(0.82, 0.088);
const float POST_R = 0.056;

// 細い木目の走る磨いた黒檀の柱
void ebony_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float grain = vnoise(vec2(lx * 90.0 + vnoise(f.p * 5.0) * 4.0, f.p.y * 4.0));
		vec3 col = EBONY * (0.75 + 0.5 * grain);
		part(acc, d, ink_of(EBONY), shade_mat(col, n, 0.2, 1.0, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), TOOL_GOLD, 1.0);
}

// 金の点を型押しした深緑の革の柱
void tooled_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		vec2 g = vec2(lx, f.p.y) / 0.05;
		vec2 l = fract(g + vec2(0.5 * mod(floor(g.y), 2.0), 0.0)) - 0.5;
		float dot_d = length(l) * 0.05 - 0.007;
		vec3 col = mix(GREEN_LEATHER * (0.9 + 0.15 * vnoise(f.p * 30.0)), TOOL_GOLD, cov(dot_d, f.px) * step(abs(lx), POST_R * 0.8));
		part(acc, d, ink_of(GREEN_LEATHER), shade_mat(col, n, cov(dot_d, f.px), 0.6, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), TOOL_GOLD, 1.0);
}

// 封蝋を割って開けた封筒と、抜き出しかけの手紙
void opened_letter(inout vec4 acc, Px f) {
	vec2 c = f.p - vec2(0.0, PLATE_Y + SLAB_HALF.y);
	if (abs(c.x) > 0.36 || c.y > 0.22 || c.y < -0.02) {
		return;
	}
	vec2 e = rot(c - vec2(-0.010, 0.060), -0.10);
	vec2 lt = rot(c - vec2(0.030, 0.118), 0.12);
	float paper = sd_round_box(lt, vec2(0.090, 0.074), 0.004);
	float back = sd_round_box(e, vec2(0.150, 0.060), 0.008);
	float flap = sd_tri(e, vec2(-0.150, 0.056), vec2(0.150, 0.056), vec2(0.0, 0.148));
	vec3 en = vec3(0.0, 0.3, 0.95);
	part(acc, min(back, flap), ink_of(ENVELOPE), shade_mat(ENVELOPE * 0.86, en, 0.0, 0.4, 1.0), f.ow, f.px);
	float lines = abs(fract((lt.y + 0.004) / 0.022) - 0.5) * 0.022 - 0.0028;
	lines = max(lines, abs(lt.x + 0.008 * step(0.5, fract(lt.y / 0.044))) - 0.064);
	vec3 lcol = mix(LETTER, vec3(0.20, 0.22, 0.36), cov(lines, f.px) * 0.85);
	part(acc, paper, ink_of(ENVELOPE), shade_mat(lcol, vec3(0.0, 0.2, 0.98), 0.0, 0.3, 1.0), f.ow * 0.8, f.px);
	float front = sd_round_box(e - vec2(0.0, -0.012), vec2(0.150, 0.048), 0.008);
	vec3 pn = normalize(vec3(0.0, 0.2, 0.95));
	part(acc, front, ink_of(ENVELOPE), shade_mat(ENVELOPE, pn, 0.0, 0.4, 1.0), f.ow, f.px);
	float fold = min(sd_segment(e, vec2(-0.150, 0.036), vec2(0.0, -0.016)), sd_segment(e, vec2(0.150, 0.036), vec2(0.0, -0.016)));
	over(acc, ink_of(ENVELOPE) * 1.8, cov(fold - 0.0025, f.px) * cov(front, f.px) * 0.7);
	vec2 w = e - vec2(0.0, 0.004);
	float seal = length(w) - 0.032 - 0.004 * sin(atan(w.y, w.x) * 7.0);
	vec3 wn = normalize(vec3(w / 0.032 * 0.5, 0.75));
	part(acc, seal, ink_of(WAX), shade_mat(WAX, wn, 0.0, 1.0, 1.0), f.ow * 0.7, f.px);
	over(acc, ink_of(WAX) * 1.4, cov(abs(length(w) - 0.018) - 0.003, f.px) * cov(seal, f.px));
	float crack = abs(w.x - 0.008 * sin(w.y * 200.0) - w.y * 0.3) - 0.0035;
	over(acc, ink_of(WAX) * 0.5, cov(crack, f.px) * cov(seal + 0.002, f.px));
	add_light(acc, vec3(1.0, 0.98, 0.9), star4(c - vec2(0.100, 0.176), 0.05) * 0.6);
}

void art_back(inout vec4 acc, Px f) {
	vec2 a = vec2(f.p.x * 1.2, f.p.y - 1.28);
	add_light(acc, vec3(0.62, 0.96, 0.92), exp(-dot(a, a) / 0.014) * 0.22 * canvas_window(f.p));
}

void art_frame(inout vec4 acc, Px f) {
	ebony_post(acc, f, -POST_X);
	tooled_post(acc, f, POST_X);
	draw_collars(acc, f, EBONY, 0.2);
	peek_slab(acc, f, f.side * PLATE_Y, SLAB_HALF, EBONY, 0.2, GREEN_LEATHER, 0.0);
	if (f.p.y > PLATE_Y) {
		opened_letter(acc, f);
	}
}

#include "res://resources/shaders/hourglass/art_main.gdshaderinc"
