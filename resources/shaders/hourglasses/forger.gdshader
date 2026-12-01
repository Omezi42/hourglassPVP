shader_type canvas_item;
// 贋作師(フォージャー)。GameDesign.md 9章 / Architecture.md 10.19節。
// 柱は細い字の行が並ぶ羊皮紙を巻いた柱と、銀の螺鈿を散らした紺の漆の柱。板は羊皮紙と紺の漆を継いだ板に、真鍮の覗き窓。
// 天板の上に、真鍮の口の黒い硝子のインク壺が据わり、差した白い羽根ペンが右上へ大きく反り返る(筆跡まで同じなら本物と何が違う)。

#include "res://resources/shaders/hourglass/hourglass_lib.gdshaderinc"
#include "res://resources/shaders/hourglass/frame_parts.gdshaderinc"

// 第3弾の土台: 借り物の部材の寄せ集め。左右の柱は同じ寸法で素材が違い、板は斜めの継ぎ目で左右の部材が違う。
// 継ぎ目は金継ぎの線でふさぎ、鉄の鎹2本で留める
const vec3 KINTSUGI = vec3(1.0, 0.76, 0.24);
const vec3 STAPLE = vec3(0.32, 0.31, 0.34);
const float SEAM_X = -0.42;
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

const vec3 PARCHMENT = vec3(0.90, 0.82, 0.62);
const vec3 SCRIPT_INK = vec3(0.24, 0.20, 0.30);
const vec3 NAVY_LACQUER = vec3(0.16, 0.20, 0.42);
const vec3 NACRE = vec3(0.80, 0.90, 0.96);
const vec3 INK_GLASS = vec3(0.10, 0.12, 0.20);
const vec3 POT_BRASS = vec3(0.90, 0.70, 0.34);
const vec3 QUILL = vec3(0.97, 0.96, 0.92);
const vec2 SLAB_HALF = vec2(0.82, 0.088);
const float POST_R = 0.056;
const vec2 POT = vec2(-0.110, 0.054);

// 細い字の行が並ぶ羊皮紙を巻いた柱
void parchment_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float line = abs(fract(f.p.y / 0.030) - 0.5) * 0.030 - 0.0035;
		float word = step(0.35, vnoise(vec2(f.p.x * 70.0, floor(f.p.y / 0.030) * 3.1)));
		vec3 col = PARCHMENT * (0.86 + 0.18 * vnoise(f.p * 14.0));
		col = mix(col, SCRIPT_INK, cov(line, f.px) * word * 0.75 * step(abs(lx), POST_R * 0.7));
		float roll = cov(abs(fract(f.p.y / 0.34) - 0.5) * 0.34 - 0.004, f.px);
		col = mix(col, ink_of(PARCHMENT) * 1.5, roll * 0.7);
		part(acc, d, ink_of(PARCHMENT), shade_mat(col, n, 0.0, 0.3, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), POT_BRASS, 1.0);
}

// 銀の螺鈿を散らした紺の漆の柱
void nacre_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		vec2 g = vec2(lx, f.p.y) / 0.034;
		vec2 cell = floor(g);
		vec2 l = fract(g) - 0.5 - (hash22(cell + cx) - 0.5) * 0.5;
		float chip = sd_rhombus(rot(l, hash21(cell) * 3.0), vec2(0.22, 0.12)) * 0.034;
		float on = step(0.55, hash21(cell + 4.0));
		vec3 col = mix(NAVY_LACQUER, NACRE * (0.8 + 0.3 * hash21(cell + 9.0)), cov(chip, f.px) * on);
		part(acc, d, ink_of(NAVY_LACQUER), shade_mat(col, n, 0.2, 1.0, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), POT_BRASS, 1.0);
}

// 白い羽根ペン。軸 a → b の2次曲線(反り c)に沿って羽が付く
void quill(inout vec4 acc, Px f, vec2 q) {
	vec2 a = POT + vec2(0.0, 0.040);
	vec2 b = vec2(0.250, 0.205);
	vec2 dir = normalize(b - a);
	vec2 nrm = vec2(-dir.y, dir.x);
	float len = length(b - a);
	float u = clamp(dot(q - a, dir) / len, 0.0, 1.0);
	float bend = sin(u * 3.14159) * 0.030;
	float v = dot(q - a, nrm) - bend;
	float along = dot(q - a, dir);
	if (along < -0.02 || along > len + 0.02) {
		return;
	}
	float vane_w = smoothstep(0.15, 0.40, u) * (1.0 - smoothstep(0.85, 1.0, u)) * 0.040 + 0.002;
	float vane = abs(v + 0.006) - vane_w;
	vane = max(vane, max(-along + len * 0.15, along - len));
	float barbs = 0.5 + 0.5 * sin((along + abs(v) * 0.8) * 260.0);
	vec3 vn = normalize(vec3(nrm * clamp(v / 0.04, -1.0, 1.0) * 0.5, 0.8));
	vec3 col = QUILL * (0.84 + 0.18 * barbs);
	col = mix(col, vec3(0.60, 0.70, 0.86), smoothstep(0.75, 1.0, u) * 0.5);
	part(acc, vane, ink_of(QUILL) * 2.0, shade_mat(col, vn, 0.0, 0.6, 1.0), f.ow * 0.8, f.px);
	float shaft = max(abs(v) - 0.0045 * (1.0 - u * 0.6), max(-along + 0.01, along - len));
	over(acc, vec3(0.86, 0.82, 0.72), cov(shaft, f.px));
}

// 真鍮の口の黒い硝子のインク壺と、差した羽根ペン
void inkwell(inout vec4 acc, Px f) {
	vec2 c = f.p - vec2(0.0, PLATE_Y + SLAB_HALF.y);
	if (abs(c.x) > 0.36 || c.y > 0.23 || c.y < -0.02) {
		return;
	}
	vec2 p = c - POT;
	float body = sd_ellipse(p, vec2(0.090, 0.054));
	body = max(body, -p.y - 0.054);
	vec3 n = normalize(vec3(p.x / 0.09 * 0.7, p.y / 0.054 * 0.5, 0.6));
	vec3 col = mix(INK_GLASS, vec3(0.30, 0.36, 0.60), smoothstep(0.02, 0.06, -p.x * 0.4 + p.y * 0.6) * 0.4);
	part(acc, body, ink_of(INK_GLASS), shade_mat(col, n, 0.4, 1.0, 1.0), f.ow, f.px);
	float glare = sd_ellipse(rot(p - vec2(-0.040, 0.020), 0.6), vec2(0.020, 0.008));
	over(acc, vec3(0.90, 0.94, 1.0), cov(glare, f.px) * 0.8);
	float neck = sd_round_box(p - vec2(0.0, 0.064), vec2(0.042, 0.014), 0.005);
	part(acc, neck, ink_of(POT_BRASS), shade_mat(POT_BRASS, normalize(vec3(p.x / 0.042 * 0.6, 0.3, 0.75)), 1.0, 1.0, 1.0), f.ow * 0.8, f.px);
	quill(acc, f, c);
	float blot = sd_ellipse(c - vec2(0.070, 0.010), vec2(0.034, 0.008));
	over(acc, INK_GLASS, cov(blot, f.px) * 0.9);
}

void art_back(inout vec4 acc, Px f) {
	vec2 a = vec2((f.p.x - 0.06) * 1.2, f.p.y - 1.28);
	add_light(acc, vec3(0.56, 0.66, 1.0), exp(-dot(a, a) / 0.016) * 0.24 * canvas_window(f.p));
}

void art_frame(inout vec4 acc, Px f) {
	parchment_post(acc, f, -POST_X);
	nacre_post(acc, f, POST_X);
	draw_collars(acc, f, NAVY_LACQUER, 0.2);
	peek_slab(acc, f, f.side * PLATE_Y, SLAB_HALF, PARCHMENT, 0.0, NAVY_LACQUER, 0.2);
	if (f.p.y > PLATE_Y) {
		inkwell(acc, f);
	}
}

#include "res://resources/shaders/hourglass/art_main.gdshaderinc"
