shader_type canvas_item;
// 盗人(シーフ)。GameDesign.md 9章 / Architecture.md 10.19節。
// 柱は鉄の鋲を縦に打った黒革の柱と、合鍵の刻みを並べた鋼の柱。板は黒革と鋼を継いだ板に、真鍮の覗き窓。
// 天板の上に、夜の紫の盗人の頭巾が肩掛けごと立ち、深い影の奥で2つの目が金色に光る(盗まれたことに気づくのは使おうとした時だ)。

#include "res://resources/shaders/hourglass/hourglass_lib.gdshaderinc"
#include "res://resources/shaders/hourglass/frame_parts.gdshaderinc"

// 第3弾の土台: 借り物の部材の寄せ集め。左右の柱は同じ寸法で素材が違い、板は斜めの継ぎ目で左右の部材が違う。
// 継ぎ目は金継ぎの線でふさぎ、鉄の鎹2本で留める
const vec3 KINTSUGI = vec3(1.0, 0.76, 0.24);
const vec3 STAPLE = vec3(0.32, 0.31, 0.34);
const float SEAM_X = 0.36;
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

const vec3 BLACK_LEATHER = vec3(0.22, 0.19, 0.22);
const vec3 STUD = vec3(0.70, 0.72, 0.76);
const vec3 KEY_STEEL = vec3(0.66, 0.70, 0.76);
const vec3 HOOD = vec3(0.32, 0.22, 0.46);
const vec3 HOOD_SHADOW = vec3(0.05, 0.04, 0.08);
const vec3 EYE_GOLD = vec3(1.0, 0.82, 0.30);
const vec2 SLAB_HALF = vec2(0.82, 0.088);
const float POST_R = 0.056;

// 鉄の鋲を縦に打った黒革の柱
void studded_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		vec3 col = BLACK_LEATHER * (0.85 + 0.3 * vnoise(f.p * 26.0));
		float seam = cov(abs(abs(lx) - POST_R * 0.55) - 0.0025, f.px) * 0.6;
		col = mix(col, ink_of(BLACK_LEATHER), seam);
		part(acc, d, ink_of(BLACK_LEATHER), shade_mat(col, n, 0.0, 0.6, f.ao), f.ow, f.px);
		vec2 s = vec2(lx, fract(f.p.y / 0.085) * 0.085 - 0.0425);
		float stud = length(s) - 0.014;
		vec3 sn = normalize(vec3(s / 0.014 * 0.7, 0.6));
		part(acc, stud, ink_of(STUD), shade_mat(STUD, sn, 1.0, 1.0, f.ao), f.ow * 0.6, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), STUD, 1.0);
}

// 合鍵の刻みを並べた鋼の柱(片側に鍵の歯の段が続く)
void keycut_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	float row = floor(f.p.y / 0.045);
	float notch = 0.010 + 0.014 * hash21(vec2(row, 7.0));
	float rx = POST_R - notch * step(0.0, lx);
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(max(-lx - POST_R, lx - rx), f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		vec3 col = KEY_STEEL * (0.92 + 0.12 * vnoise(vec2(lx * 50.0, f.p.y * 2.0)));
		part(acc, d, ink_of(KEY_STEEL), shade_mat(col, n, 1.0, 1.0, f.ao), f.ow, f.px);
		over(acc, ink_of(KEY_STEEL) * 1.6, cov(abs(lx + POST_R * 0.35) - 0.004, f.px) * cov(d + f.ow, f.px));
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), KEY_STEEL, 1.0);
}

// 肩掛けごと立つ盗人の頭巾と、影の奥の2つの目
void thief_hood(inout vec4 acc, Px f) {
	vec2 c = f.p - vec2(0.0, PLATE_Y + SLAB_HALF.y);
	if (abs(c.x) > 0.34 || c.y > 0.23 || c.y < -0.02) {
		return;
	}
	float cape = max(sd_ellipse(c - vec2(0.0, -0.004), vec2(0.176, 0.070)), -c.y);
	float cowl = sd_ellipse(c - vec2(0.0, 0.098), vec2(0.100, 0.100));
	float tip = sd_tri(c, vec2(-0.050, 0.170), vec2(0.040, 0.192), vec2(0.070, 0.222));
	float hood = min(min(cape, cowl), max(tip, -c.y));
	vec2 hc = c - vec2(0.0, 0.090);
	vec3 n = normalize(vec3(hc.x / 0.12 * 0.7, hc.y / 0.12 * 0.5 + 0.1, 0.6));
	float folds = 0.5 + 0.5 * sin(c.x * 70.0 + c.y * 10.0);
	vec3 col = HOOD * (0.84 + 0.22 * folds * smoothstep(0.06, 0.0, c.y));
	part(acc, hood, ink_of(HOOD), shade_mat(col, n, 0.0, 0.6, 1.0), f.ow, f.px);
	vec2 o = c - vec2(0.0, 0.086);
	float opening = sd_ellipse(o, vec2(0.064, 0.072));
	over(acc, mix(HOOD_SHADOW, ink_of(HOOD), smoothstep(-0.02, 0.0, opening)), cov(opening, f.px));
	float rim = abs(opening - 0.006) - 0.006;
	over(acc, shade_mat(HOOD * 1.25, normalize(vec3(o.x / 0.07 * 0.7, o.y / 0.07 * 0.4, 0.6)), 0.0, 0.8, 1.0), cov(max(rim, -opening - 0.0), f.px));
	for (int k = 0; k < 2; k++) {
		float s = k == 0 ? -1.0 : 1.0;
		vec2 e = c - vec2(s * 0.028, 0.080);
		float eye = sd_ellipse(rot(e, s * -0.25), vec2(0.016, 0.0075));
		add_light(acc, EYE_GOLD, exp(-dot(e, e) / 0.0005) * 0.6);
		over(acc, EYE_GOLD, cov(eye, f.px));
		over(acc, vec3(1.0, 0.98, 0.86), cov(length(e - vec2(-0.004, 0.002)) - 0.0035, f.px));
	}
}

void art_back(inout vec4 acc, Px f) {
	vec2 a = vec2(f.p.x * 1.2, f.p.y - 1.28);
	add_light(acc, vec3(0.62, 0.48, 0.96), exp(-dot(a, a) / 0.016) * 0.26 * canvas_window(f.p));
}

void art_frame(inout vec4 acc, Px f) {
	studded_post(acc, f, -POST_X);
	keycut_post(acc, f, POST_X);
	draw_collars(acc, f, KEY_STEEL, 1.0);
	peek_slab(acc, f, f.side * PLATE_Y, SLAB_HALF, BLACK_LEATHER, 0.0, KEY_STEEL, 1.0);
	if (f.p.y > PLATE_Y) {
		thief_hood(acc, f);
	}
}

#include "res://resources/shaders/hourglass/art_main.gdshaderinc"
