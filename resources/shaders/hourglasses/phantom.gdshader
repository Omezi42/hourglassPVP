shader_type canvas_item;
// 怪盗(ファントム)。GameDesign.md 9章 / Architecture.md 10.19節。
// 柱は灰の筋が走る白大理石の柱と、銀の細い縁を巻いた黒いビロードの柱。板は白大理石と黒いビロードを継いだ板に、真鍮の覗き窓。
// 天板の上に、紅い帯の黒い絹の山高帽が斜めに据わり、その前に金縁の片眼鏡が鎖を垂らして浮かび、レンズが青白く光る(一番欲しいものを選ぶのは見た者の特権だ)。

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

const vec3 MARBLE = vec3(0.92, 0.92, 0.94);
const vec3 VELVET = vec3(0.12, 0.10, 0.16);
const vec3 TRIM_SILVER = vec3(0.84, 0.86, 0.92);
const vec3 HAT = vec3(0.14, 0.13, 0.18);
const vec3 HAT_BAND = vec3(0.78, 0.12, 0.20);
const vec3 MONO_GOLD = vec3(0.98, 0.78, 0.34);
const vec3 MONO_LENS = vec3(0.70, 0.94, 1.0);
const vec2 SLAB_HALF = vec2(0.82, 0.088);
const float POST_R = 0.056;
const vec2 MONOCLE = vec2(0.118, 0.100);
const float MONO_R = 0.050;

// 灰の筋が走る白大理石の柱
void marble_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float w = vnoise(f.p * 8.0 + cx) * 3.0 + f.p.y * 6.0 + lx * 20.0;
		float vein = cov(abs(fract(w) - 0.5) * 0.08 - 0.003, f.px);
		vec3 col = MARBLE * (0.94 + 0.06 * vnoise(f.p * 30.0));
		col = mix(col, vec3(0.52, 0.54, 0.62), vein * 0.8);
		part(acc, d, ink_of(VELVET) * 2.5, shade_mat(col, n, 0.0, 1.0, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), TRIM_SILVER, 1.0);
}

// 銀の細い縁を巻いた黒いビロードの柱
void velvet_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		float u = clamp(lx / POST_R, -1.0, 1.0);
		vec3 n = lathe_normal(u, 0.0);
		vec3 col = VELVET * (1.0 + 1.4 * pow(abs(u), 3.0)) + vec3(0.04, 0.02, 0.06) * vnoise(f.p * 60.0);
		float trim = abs(fract(f.p.y / 0.25) - 0.5) * 0.25 - 0.008;
		part(acc, d, ink_of(VELVET), mix(shade_lite(col, n), shade_mat(TRIM_SILVER, n, 1.0, 1.0, f.ao), cov(trim, f.px)), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), TRIM_SILVER, 1.0);
}

// 紅い帯の黒い絹の山高帽と、鎖を垂らした金縁の片眼鏡
void top_hat(inout vec4 acc, Px f) {
	vec2 c = f.p - vec2(0.0, PLATE_Y + SLAB_HALF.y);
	if (abs(c.x) > 0.36 || c.y > 0.23 || c.y < -0.02) {
		return;
	}
	vec2 h = rot(c - vec2(-0.060, 0.0), -0.12);
	float brim = sd_ellipse(h - vec2(0.0, 0.026), vec2(0.150, 0.024));
	float crown = sd_round_box(h - vec2(0.0, 0.110), vec2(0.084 + (h.y - 0.110) * 0.10, 0.086), 0.010);
	float hat = min(brim, crown);
	float u = clamp(h.x / 0.09, -1.0, 1.0);
	vec3 n = normalize(vec3(u * 0.8, 0.2, sqrt(max(1.0 - u * u, 0.0)) + 0.2));
	vec3 col = HAT * (1.0 + 1.2 * smoothstep(0.4, 0.0, abs(u + 0.45)));
	part(acc, hat, ink_of(HAT) * 0.6, shade_mat(col, n, 0.0, 1.0, 1.0), f.ow, f.px);
	float band = max(crown, abs(h.y - 0.054) - 0.020);
	over(acc, shade_mat(HAT_BAND, n, 0.0, 1.0, 1.0), cov(band, f.px));
	over(acc, ink_of(HAT_BAND), cov(max(abs(abs(h.y - 0.054) - 0.020) - 0.002, crown), f.px) * 0.8);
	vec2 m = c - MONOCLE;
	vec2 ch0 = MONOCLE + vec2(0.036, -0.036);
	float chain = min(sd_segment(c, ch0, vec2(0.196, 0.012)), sd_segment(c, vec2(0.196, 0.012), vec2(0.276, 0.034))) - 0.0045;
	float links = step(0.5, fract((c.x + c.y) / 0.016));
	over(acc, ink_of(MONO_GOLD), cov(chain - 0.003, f.px));
	over(acc, shade_mat(MONO_GOLD * (0.8 + 0.3 * links), vec3(0.0, 0.5, 0.86), 1.0, 1.0, 1.0), cov(chain, f.px));
	float lens = length(m) - MONO_R;
	over(acc, MONO_LENS * 0.55, cov(lens, f.px) * 0.75);
	add_light(acc, MONO_LENS, exp(-dot(m, m) / 0.0016) * 0.5 * cov(lens, f.px));
	float s = m.x + m.y * 1.2;
	over(acc, vec3(1.0), cov(abs(s + 0.012) - 0.007, f.px) * cov(lens + 0.006, f.px) * 0.8);
	float ring = abs(lens) - 0.010;
	vec3 rn = normalize(vec3(m / MONO_R * 0.7, 0.6));
	part(acc, ring, ink_of(MONO_GOLD), shade_mat(MONO_GOLD, rn, 1.0, 1.0, 1.0), f.ow * 0.8, f.px);
	add_light(acc, vec3(1.0), star4(m - vec2(-0.024, 0.026), 0.07) * 0.95);
}

void art_back(inout vec4 acc, Px f) {
	vec2 a = vec2(f.p.x * 0.9, f.p.y - 1.29);
	add_light(acc, vec3(0.72, 1.0, 0.90), exp(-dot(a, a) / 0.022) * 0.32 * canvas_window(f.p));
}

void art_frame(inout vec4 acc, Px f) {
	marble_post(acc, f, -POST_X);
	velvet_post(acc, f, POST_X);
	draw_collars(acc, f, TRIM_SILVER, 1.0);
	peek_slab(acc, f, f.side * PLATE_Y, SLAB_HALF, MARBLE, 0.0, VELVET, 0.2);
	if (f.p.y > PLATE_Y) {
		top_hat(acc, f);
	}
}

#include "res://resources/shaders/hourglass/art_main.gdshaderinc"
