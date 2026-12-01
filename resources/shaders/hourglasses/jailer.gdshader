shader_type canvas_item;
// 牢番(ジェイラー)。GameDesign.md 9章 / Architecture.md 10.19節。
// 柱は鉄の帯と鋲で締めた牢の扉の樫の柱と、灰色の石を積んだ柱。板は樫と石を継いだ板に、鉄の鎖と真鍮の錠前。
// 天板の上に、太い鉄の輪に通した4本の古い真鍮の鍵が扇に開いて立ち、右に小さな角灯が灯っている(今夜は誰も向きを変えるな)。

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

const vec3 JAIL_OAK = vec3(0.44, 0.29, 0.17);
const vec3 JAIL_STONE = vec3(0.56, 0.56, 0.60);
const vec3 STRAP_IRON = vec3(0.26, 0.26, 0.30);
const vec3 KEY_BRASS = vec3(0.90, 0.70, 0.34);
const vec3 LANTERN_GLOW = vec3(1.0, 0.82, 0.42);
const vec2 SLAB_HALF = vec2(0.82, 0.088);
const float POST_R = 0.056;

// 鉄の帯と鋲で締めた樫の柱
void strapped_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		vec3 wood = JAIL_OAK * (0.86 + 0.18 * sin(lx * 160.0 + vnoise(f.p * vec2(10.0, 60.0)) * 4.0));
		float y = (fract(f.p.y / 0.30) - 0.5) * 0.30;
		float strap = cov(abs(y) - 0.026, f.px);
		float rivet = cov(length(vec2(lx, y)) - 0.012, f.px);
		vec3 col = mix(wood, STRAP_IRON, strap);
		col = mix(col, STRAP_IRON * 2.0, rivet);
		part(acc, d, ink_of(JAIL_OAK), shade_mat(col, n, strap, 0.6, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), STRAP_IRON, 1.0);
}

// 灰色の石を積んだ柱
void stone_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float row = floor(f.p.y / 0.10);
		float y = (fract(f.p.y / 0.10) - 0.5) * 0.10;
		float joint_x = abs(lx - (mod(row, 2.0) < 0.5 ? -0.012 : 0.022));
		float mortar = max(cov(abs(y) - 0.0045, f.px), cov(joint_x - 0.004, f.px));
		vec3 col = JAIL_STONE * (0.84 + 0.2 * hash21(vec2(row, step(0.0, lx - (mod(row, 2.0) < 0.5 ? -0.012 : 0.022)))));
		part(acc, d, ink_of(JAIL_STONE), shade_mat(mix(col, ink_of(JAIL_STONE) * 2.0, mortar), n, 0.0, 0.4, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), STRAP_IRON, 1.0);
}

// 古い鍵1本。輪(bow)の中心から angle の向きへ伸び、先に歯
float old_key(vec2 p, vec2 bow, float angle, float len) {
	vec2 q = rot(p - bow, angle);
	float ring = abs(length(q) - 0.024) - 0.012;
	float shaft = sd_round_box(q - vec2(0.0, len * 0.5 + 0.030), vec2(0.013, len * 0.5), 0.005);
	float bit = sd_round_box(q - vec2(0.024, len + 0.010), vec2(0.020, 0.012), 0.003);
	bit = min(bit, sd_round_box(q - vec2(0.020, len - 0.020), vec2(0.014, 0.010), 0.003));
	return min(ring, min(shaft, bit));
}

// 太い鉄の輪に通した4本の鍵(扇に開く)と、脇の小さな角灯
void key_ring(inout vec4 acc, Px f) {
	float base = PLATE_Y + SLAB_HALF.y - 0.006;
	vec2 c = f.p - vec2(0.0, base);
	if (abs(c.x) > 0.42 || c.y < -0.01 || c.y > 0.20) {
		return;
	}
	vec2 hub = vec2(0.0, 0.026);
	for (int k = 0; k < 4; k++) {
		float a = (k < 2 ? -1.0 : 1.0) * (k == 0 || k == 3 ? 1.20 : 0.46);
		vec2 bow = hub + vec2(sin(a), cos(a)) * 0.046;
		float key = old_key(c, bow, a, 0.088);
		vec2 q = rot(c - bow, a);
		vec3 n = normalize(vec3(q.x / 0.03 * 0.4, 0.3, 0.8));
		part(acc, key, ink_of(KEY_BRASS), shade_mat(KEY_BRASS, n, 1.0, 1.0, 1.0), f.ow * 0.85, f.px);
	}
	float ring = abs(length(c - hub) - 0.034) - 0.010;
	vec2 rq = c - hub;
	part(acc, ring, ink_of(STRAP_IRON), shade_mat(STRAP_IRON * 1.3, normalize(vec3(rq / 0.05, 0.6)), 1.0, 1.0, 1.0), f.ow, f.px);
	vec2 l = c - vec2(0.400, 0.058);
	add_light(acc, LANTERN_GLOW, exp(-dot(l, l) / 0.004) * 0.45);
	float cage = sd_round_box(l, vec2(0.040, 0.050), 0.010);
	part(acc, cage, ink_of(STRAP_IRON), STRAP_IRON, f.ow, f.px);
	float pane = sd_round_box(l, vec2(0.026, 0.036), 0.006);
	over(acc, LANTERN_GLOW, cov(pane, f.px));
	over(acc, vec3(1.0, 0.97, 0.86), cov(sd_ellipse(l - vec2(0.0, -0.004), vec2(0.009, 0.018)), f.px));
	over(acc, STRAP_IRON, cov(abs(l.x) - 0.004, f.px) * cov(pane, f.px));
	float roof = sd_tri(l, vec2(-0.050, 0.046), vec2(0.050, 0.046), vec2(0.0, 0.080));
	part(acc, roof, ink_of(STRAP_IRON), shade_mat(STRAP_IRON * 1.2, vec3(0.2, 0.5, 0.84), 1.0, 1.0, 1.0), f.ow, f.px);
	float handle = max(abs(length(l - vec2(0.0, 0.086)) - 0.016) - 0.005, -(l.y - 0.086));
	part(acc, handle, ink_of(STRAP_IRON), STRAP_IRON * 1.3, f.ow * 0.7, f.px);
	float foot = sd_round_box(l - vec2(0.0, -0.054), vec2(0.046, 0.010), 0.004);
	part(acc, foot, ink_of(STRAP_IRON), shade_mat(STRAP_IRON * 1.2, vec3(0.2, 0.5, 0.84), 1.0, 1.0, 1.0), f.ow, f.px);
}

void art_back(inout vec4 acc, Px f) {
	vec2 a = vec2((f.p.x - 0.40) * 1.5, f.p.y - 1.26);
	vec2 b = vec2(f.p.x * 1.3, f.p.y - 1.30);
	add_light(acc, LANTERN_GLOW, exp(-dot(a, a) / 0.010) * 0.28 * canvas_window(f.p));
	add_light(acc, vec3(0.36, 0.38, 0.80), exp(-dot(b, b) / 0.014) * 0.18 * canvas_window(f.p));
}

void art_frame(inout vec4 acc, Px f) {
	strapped_post(acc, f, -POST_X);
	stone_post(acc, f, POST_X);
	draw_collars(acc, f, STRAP_IRON, 1.0);
	seal_slab(acc, f, f.side * PLATE_Y, SLAB_HALF, JAIL_OAK, 0.0, JAIL_STONE, 0.0);
	if (f.p.y > PLATE_Y) {
		key_ring(acc, f);
	}
}

#include "res://resources/shaders/hourglass/art_main.gdshaderinc"
