shader_type canvas_item;
// 封蝋(シール)。GameDesign.md 9章 / Architecture.md 10.19節。
// 柱は紅い紐を巻いて留めた羊皮紙の巻物の柱と、紅い蝋の垂れた黒漆の柱。板は羊皮紙と黒漆を継いだ板に、鉄の鎖と真鍮の錠前。
// 天板の上に、縁の波打つ大きな紅い封蝋が立ち、砂時計の紋が押されている。封蝋の下から紅いリボンが2本垂れる。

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

// 封じの刻の印: 板を横切る鉄の鎖と、中央に掛けた真鍮の錠前(対局画面の台座の鎖・檻の印と同じ言葉)
const vec3 SEAL_IRON = vec3(0.46, 0.47, 0.52);
const vec3 SEAL_BRASS = vec3(0.86, 0.66, 0.30);
const float LINK_STEP = 0.15;
const vec2 LINK_FACE = vec2(0.094, 0.044);
const float LINK_WIRE = 0.019;
const vec2 LINK_EDGE = vec2(0.090, 0.015);
const float CHAIN_END = 0.70;

// 板の前を横切る鎖。正面を向いた環と横を向いた環が交互に並ぶ
void seal_chain(inout vec4 acc, Px f, vec2 q) {
	if (abs(q.y) > LINK_FACE.y + f.pad || abs(q.x) > CHAIN_END + LINK_FACE.x + f.pad) {
		return;
	}
	float n0 = floor(q.x / LINK_STEP + 0.5);
	for (int pass = 0; pass < 2; pass++) {
		for (int k = -1; k <= 1; k++) {
			float n = n0 + float(k);
			bool face = mod(n, 2.0) < 0.5;
			if (face != (pass == 0) || abs(n * LINK_STEP) > CHAIN_END) {
				continue;
			}
			vec2 r = q - vec2(n * LINK_STEP, 0.0);
			if (face) {
				float ring = abs(sd_round_box(r, LINK_FACE - LINK_WIRE * 0.5, LINK_FACE.y - LINK_WIRE * 0.5)) - LINK_WIRE * 0.5;
				vec3 nn = normalize(vec3(r.x / LINK_FACE.x * 0.4, r.y / LINK_FACE.y * 0.7, 0.6));
				part(acc, ring, ink_of(SEAL_IRON), shade_mat(SEAL_IRON, nn, 1.0, 1.0, 1.0), f.ow * 0.8, f.px);
			} else {
				float bar = sd_round_box(r, LINK_EDGE, LINK_EDGE.y);
				vec3 nn = normalize(vec3(r.x / LINK_EDGE.x * 0.3, r.y / LINK_EDGE.y * 0.8, 0.6));
				part(acc, bar, ink_of(SEAL_IRON), shade_mat(SEAL_IRON, nn, 1.0, 1.0, 1.0), f.ow * 0.8, f.px);
			}
		}
	}
}

// 真鍮の錠前。弦(つる)が鎖に掛かり、胴に鍵穴
void seal_padlock(inout vec4 acc, Px f, vec2 q) {
	if (abs(q.x) > 0.09 || abs(q.y) > 0.11) {
		return;
	}
	vec2 s = q - vec2(0.0, 0.022);
	float shackle = max(abs(length(s) - 0.036) - 0.011, -s.y);
	shackle = min(shackle, max(abs(abs(s.x) - 0.036) - 0.011, max(s.y, -s.y - 0.03)));
	vec3 sn = normalize(vec3(s.x / 0.05, 0.3, 0.7));
	part(acc, shackle, ink_of(SEAL_IRON), shade_mat(SEAL_IRON * 1.15, sn, 1.0, 1.0, 1.0), f.ow * 0.8, f.px);
	vec2 b = q - vec2(0.0, -0.030);
	float body = sd_round_box(b, vec2(0.060, 0.044), 0.014);
	vec3 bn = normalize(vec3(b.x / 0.060 * 0.5, b.y / 0.044 * 0.35, 0.75));
	part(acc, body, ink_of(SEAL_BRASS), shade_mat(SEAL_BRASS, bn, 1.0, 1.0, 1.0), f.ow, f.px);
	float hole = min(length(b - vec2(0.0, 0.010)) - 0.012, sd_round_box(b - vec2(0.0, -0.010), vec2(0.005, 0.016), 0.003));
	over(acc, ink_of(SEAL_BRASS), cov(hole, f.px));
}

// 継ぎはぎの板に、継ぎ目と鎖と錠前を重ねる
float seal_slab(inout vec4 acc, Px f, float cy, vec2 hs, vec3 left, float left_metal, vec3 right, float right_metal) {
	float d = patch_slab(acc, f, cy, hs, left, left_metal, right, right_metal);
	vec2 q = vec2(f.p.x, f.p.y - cy);
	if (abs(q.x) > hs.x + f.pad || abs(q.y) > hs.y + f.pad) {
		return d;
	}
	patch_seam(acc, f, d, q);
	seal_chain(acc, f, q);
	for (int k = 0; k < 2; k++) {
		draw_ball(acc, f, vec2((k == 0 ? -1.0 : 1.0) * (CHAIN_END + LINK_FACE.x * 0.4), cy), 0.024, SEAL_IRON, 1.0);
	}
	seal_padlock(acc, f, q);
	return d;
}

const vec3 PARCHMENT = vec3(0.93, 0.86, 0.68);
const vec3 LACQUER = vec3(0.17, 0.14, 0.16);
const vec3 WAX_RED = vec3(0.80, 0.12, 0.16);
const vec3 RIBBON = vec3(0.62, 0.10, 0.16);
const vec2 SLAB_HALF = vec2(0.82, 0.088);
const float POST_R = 0.056;
const float SEAL_R = 0.090;

// 紅い紐を巻いて留めた羊皮紙の巻物の柱
void scroll_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float layer = fract(lx / POST_R * 2.2 + 0.3);
		vec3 paper = PARCHMENT * (0.88 + 0.12 * smoothstep(0.0, 0.2, layer) * (1.0 - 0.3 * vnoise(f.p * 25.0)));
		float y = (fract(f.p.y / 0.34) - 0.5) * 0.34;
		float tie = cov(abs(y) - 0.018, f.px);
		part(acc, d, ink_of(PARCHMENT), shade_mat(mix(paper, WAX_RED, tie), n, 0.0, 0.5, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), WAX_RED, 0.0);
}

// 紅い蝋の垂れた黒漆の柱
void lacquer_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float from_top = POST_H - f.ay;
		float drip_len = 0.10 + 0.16 * fract(sin(floor((lx + 0.06) / 0.03) * 12.9898) * 43758.5);
		float drip = step(from_top, drip_len) * step(0.0, from_top);
		drip = max(drip, cov(length(vec2(lx - (floor((lx + 0.06) / 0.03) * 0.03 - 0.045), from_top - drip_len)) - 0.013, f.px));
		vec3 col = mix(LACQUER, WAX_RED, drip * step(abs(lx), POST_R));
		part(acc, d, ink_of(LACQUER) + 0.02, shade_mat(col, n, 0.0, 1.0, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), GOLD, 1.0);
}

// 縁の波打つ紅い封蝋と、下へ垂れる2本のリボン。面に砂時計の紋
void wax_seal(inout vec4 acc, Px f) {
	vec2 c = f.p - vec2(0.0, PLATE_Y + SLAB_HALF.y + SEAL_R - 0.012);
	if (abs(c.x) > 0.30 || abs(c.y) > SEAL_R + 0.06) {
		return;
	}
	for (int k = 0; k < 2; k++) {
		float sx = k == 0 ? -1.0 : 1.0;
		vec2 r = c - vec2(sx * 0.105, -0.052);
		r = rot(r, sx * 0.80);
		float tail = max(abs(r.x) - 0.034, abs(r.y) - 0.075);
		tail = max(tail, (0.030 - abs(r.x)) * 0.9 - (r.y + 0.075));
		vec3 rn = normalize(vec3(r.x / 0.034 * 0.4, 0.2, 0.8));
		part(acc, tail, ink_of(RIBBON), shade_mat(RIBBON, rn, 0.0, 0.8, 1.0), f.ow, f.px);
	}
	float a = atan(c.y, c.x);
	float wobble = 0.006 * sin(a * 7.0) + 0.004 * sin(a * 3.0 + 1.3);
	float blob = length(c) - SEAL_R - wobble;
	vec3 n = normalize(vec3(c / SEAL_R * 0.55, 0.7));
	part(acc, blob, ink_of(WAX_RED), shade_mat(WAX_RED, n, 0.0, 1.0, 1.0), f.ow, f.px);
	float well = length(c) - SEAL_R * 0.72;
	over(acc, WAX_RED * 0.62, cov(well, f.px));
	over(acc, vec3(1.0, 0.62, 0.56), cov(abs(well + 0.002) - 0.005, f.px) * step(c.y, -c.x * 0.3) * 0.0 + cov(abs(well) - 0.004, f.px) * 0.55);
	vec2 s = c;
	float glass = max(abs(s.y) - 0.036, abs(s.x) - (0.007 + abs(s.y) * 0.62));
	float plates = sd_round_box(vec2(s.x, abs(s.y) - 0.040), vec2(0.032, 0.007), 0.003);
	over(acc, WAX_RED * 1.25, cov(min(glass, plates), f.px));
	over(acc, vec3(1.0, 0.75, 0.72), cov(length(c - vec2(-0.040, 0.044)) - 0.012, f.px) * 0.7);
}

void art_back(inout vec4 acc, Px f) {
	vec2 a = vec2(f.p.x * 1.3, f.p.y - 1.29);
	add_light(acc, WAX_RED, exp(-dot(a, a) / 0.012) * 0.20 * canvas_window(f.p));
}

void art_frame(inout vec4 acc, Px f) {
	scroll_post(acc, f, -POST_X);
	lacquer_post(acc, f, POST_X);
	draw_collars(acc, f, GOLD, 1.0);
	seal_slab(acc, f, f.side * PLATE_Y, SLAB_HALF, PARCHMENT, 0.0, LACQUER, 0.0);
	if (f.p.y > PLATE_Y) {
		wax_seal(acc, f);
	}
}

#include "res://resources/shaders/hourglass/art_main.gdshaderinc"
