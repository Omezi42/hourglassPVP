shader_type canvas_item;
// 夜番(ウォッチマン)。GameDesign.md 9章 / Architecture.md 10.19節。
// 柱は斜めの格子を組んだ黒鉄の柱と、煤けた樫の柱。板は黒鉄と樫を継いだ板に、真鍮の覗き窓。
// 天板の上に、真鍮の擬宝珠を戴いた黒鉄の角灯が立ち、硝子の中で橙の火が明るく灯って周りを照らす(見られていると砂は急ぐ)。

#include "res://resources/shaders/hourglass/hourglass_lib.gdshaderinc"
#include "res://resources/shaders/hourglass/frame_parts.gdshaderinc"

// 第3弾の土台: 借り物の部材の寄せ集め。左右の柱は同じ寸法で素材が違い、板は斜めの継ぎ目で左右の部材が違う。
// 継ぎ目は金継ぎの線でふさぎ、鉄の鎹2本で留める
const vec3 KINTSUGI = vec3(1.0, 0.76, 0.24);
const vec3 STAPLE = vec3(0.32, 0.31, 0.34);
const float SEAM_X = -0.38;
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

const vec3 BLACK_IRON = vec3(0.30, 0.31, 0.34);
const vec3 SOOT_OAK = vec3(0.40, 0.28, 0.18);
const vec3 LAMP_GLASS = vec3(1.0, 0.84, 0.52);
const vec3 FLAME = vec3(1.0, 0.62, 0.18);
const vec3 LAMP_BRASS = vec3(0.90, 0.70, 0.34);
const vec2 SLAB_HALF = vec2(0.82, 0.088);
const float POST_R = 0.056;

// 斜めの格子を組んだ黒鉄の柱
void lattice_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float a = abs(fract((f.p.y + lx) / 0.09) - 0.5) * 0.09;
		float b = abs(fract((f.p.y - lx) / 0.09) - 0.5) * 0.09;
		float bar = min(a, b) - 0.010;
		vec3 col = mix(ink_of(BLACK_IRON) * 1.6, BLACK_IRON * 1.15, cov(bar, f.px));
		part(acc, d, ink_of(BLACK_IRON), shade_mat(col, n, 0.9, 0.9, f.ao), f.ow, f.px);
		float rivet = length(vec2(lx, fract(f.p.y / 0.09) * 0.09 - 0.045)) - 0.008;
		over(acc, shade_mat(LAMP_BRASS, n, 1.0, 1.0, f.ao), cov(rivet, f.px) * 0.9);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), BLACK_IRON, 0.9);
}

// 煤けた樫の柱
void oak_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float grain = vnoise(vec2(lx * 60.0, f.p.y * 6.0));
		float soot = smoothstep(0.2, 1.0, vnoise(f.p * 9.0 + cx));
		vec3 col = SOOT_OAK * (0.78 + 0.34 * grain) * (1.0 - 0.35 * soot);
		part(acc, d, ink_of(SOOT_OAK), shade_mat(col, n, 0.0, 0.5, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), BLACK_IRON, 0.9);
}

// 吊り輪を付けた黒鉄の角灯と、中の火
void lantern(inout vec4 acc, Px f) {
	vec2 c = f.p - vec2(0.0, PLATE_Y + SLAB_HALF.y);
	if (abs(c.x) > 0.36 || c.y > 0.22 || c.y < -0.02) {
		return;
	}
	const float GY = 0.094;
	const vec2 GH = vec2(0.080, 0.066);
	vec2 g = c - vec2(0.0, GY - 0.010);
	add_light(acc, FLAME, exp(-dot(g, g) / 0.014) * 0.6);
	float base = sd_round_box(c - vec2(0.0, 0.014), vec2(0.098, 0.014), 0.006);
	part(acc, base, ink_of(BLACK_IRON), shade_mat(BLACK_IRON, vec3(0.0, 0.5, 0.86), 0.9, 1.0, 1.0), f.ow, f.px);
	float glass = sd_round_box(c - vec2(0.0, GY), GH, 0.010);
	vec3 gcol = mix(LAMP_GLASS * 0.9, vec3(1.0, 0.97, 0.86), exp(-dot(g, g) / 0.003));
	part(acc, glass, ink_of(BLACK_IRON), gcol, f.ow, f.px);
	vec2 fl = c - vec2(0.0, GY - 0.022);
	float flame = min(sd_ellipse(fl, vec2(0.026, 0.026)), sd_tri(fl, vec2(-0.024, 0.008), vec2(0.024, 0.008), vec2(0.0, 0.064)));
	part(acc, flame, FLAME * 0.8, FLAME, f.ow * 0.5, f.px);
	over(acc, vec3(1.0, 0.97, 0.84), cov(sd_ellipse(fl - vec2(0.0, 0.004), vec2(0.012, 0.018)), f.px));
	float frame_bar = max(abs(abs(c.x) - GH.x) - 0.011, abs(c.y - GY) - GH.y - 0.004);
	frame_bar = min(frame_bar, max(abs(abs(c.y - GY) - GH.y) - 0.009, abs(c.x) - GH.x - 0.010));
	part(acc, frame_bar, ink_of(BLACK_IRON), shade_mat(BLACK_IRON, vec3(sign(c.x) * 0.4, 0.3, 0.86), 0.9, 1.0, 1.0), f.ow * 0.7, f.px);
	vec2 r = c - vec2(0.0, GY + GH.y + 0.004);
	float roof = max(sd_tri(r, vec2(-0.100, 0.0), vec2(0.100, 0.0), vec2(0.0, 0.040)), -r.y - 0.001);
	part(acc, roof, ink_of(BLACK_IRON), shade_mat(BLACK_IRON, normalize(vec3(r.x * 4.0, 0.6, 0.7)), 0.9, 1.0, 1.0), f.ow, f.px);
	draw_ball(acc, f, f.p - c + vec2(0.0, GY + GH.y + 0.046), 0.012, LAMP_BRASS, 1.0);
	add_light(acc, vec3(1.0, 0.95, 0.8), star4(c - vec2(-0.044, 0.130), 0.05) * 0.7);
}

void art_back(inout vec4 acc, Px f) {
	vec2 a = vec2(f.p.x * 1.1, f.p.y - 1.28);
	add_light(acc, vec3(1.0, 0.70, 0.34), exp(-dot(a, a) / 0.018) * 0.30 * canvas_window(f.p));
}

void art_frame(inout vec4 acc, Px f) {
	lattice_post(acc, f, -POST_X);
	oak_post(acc, f, POST_X);
	draw_collars(acc, f, BLACK_IRON, 0.9);
	peek_slab(acc, f, f.side * PLATE_Y, SLAB_HALF, BLACK_IRON, 0.9, SOOT_OAK, 0.0);
	if (f.p.y > PLATE_Y) {
		lantern(acc, f);
	}
}

#include "res://resources/shaders/hourglass/art_main.gdshaderinc"
