shader_type canvas_item;
// 呼び子(ホイッスル)。GameDesign.md 9章 / Architecture.md 10.19節。
// 柱は輪を嵌めた真鍮の管と、紅白の編み紐を巻いた胡桃の柱。板は真鍮と胡桃を継いだ板に紅い操り糸。
// 天板の上にニッケルの呼び子が横たわり、丸い胴の穴の奥にコルクの玉がのぞき、吹き口の輪から紅白の編み紐が輪になって垂れる。

#include "res://resources/shaders/hourglass/hourglass_lib.gdshaderinc"
#include "res://resources/shaders/hourglass/frame_parts.gdshaderinc"

// 第3弾の土台: 借り物の部材の寄せ集め。左右の柱は同じ寸法で素材が違い、板は斜めの継ぎ目で左右の部材が違う。
// 継ぎ目は金継ぎの線でふさぎ、鉄の鎹2本で留める
const vec3 KINTSUGI = vec3(1.0, 0.76, 0.24);
const vec3 STAPLE = vec3(0.32, 0.31, 0.34);
const float SEAM_X = 0.20;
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

const vec3 BRASS = vec3(0.86, 0.68, 0.30);
const vec3 WALNUT = vec3(0.40, 0.26, 0.16);
const vec3 CORD_WHITE = vec3(0.95, 0.93, 0.88);
const vec3 NICKEL = vec3(0.80, 0.83, 0.88);
const vec3 CORK_PEA = vec3(0.82, 0.62, 0.38);
const vec2 SLAB_HALF = vec2(0.82, 0.088);
const float POST_R = 0.056;
// 呼び子の丸い胴の中心と半径、吹き口(胴の上端に揃えた角の管)、編み紐の輪
const vec2 BARREL = vec2(0.100, 1.272);
const float BARREL_R = 0.088;
const vec2 MOUTH_C = vec2(-0.060, 1.326);
const vec2 MOUTH_HALF = vec2(0.150, 0.034);
const vec2 LOOP_C = vec2(-0.290, 1.262);
const vec2 LOOP_R = vec2(0.078, 0.062);

// 間を置いて太い輪を嵌めた真鍮の管
void brass_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + 0.010 + f.pad && f.ay <= POST_H + f.pad) {
		float k = abs(fract(f.p.y / 0.21 + 0.5) - 0.5) * 0.21;
		float ring = step(k, 0.016) * step(0.14, f.ay);
		float r = POST_R - 0.008 + 0.016 * ring;
		float d = max(abs(lx) - r, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / r, -1.0, 1.0), 0.0);
		part(acc, d, ink_of(BRASS), shade_mat(BRASS * mix(0.92, 1.0, ring), n, 1.0, 1.0, f.ao), f.ow, f.px);
		over(acc, ink_of(BRASS), cov(abs(k - 0.016) - 0.0022, f.px) * step(abs(lx), r) * step(0.14, f.ay) * 0.8);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), BRASS, 1.0);
}

// 紅白の編み紐を固く巻いた胡桃の柱
void braid_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float on = step(0.18, f.ay) * step(f.ay, 0.86);
		float chev = fract(f.p.y / 0.052 + abs(lx) / POST_R * 0.45);
		vec3 braid = mix(TURN_CORD, CORD_WHITE, step(0.5, fract(f.p.y / 0.104 + abs(lx) / POST_R * 0.225)));
		vec3 col = mix(WALNUT, braid * mix(0.82, 1.06, smoothstep(0.1, 0.5, chev)), on);
		part(acc, d, ink_of(WALNUT), shade_mat(col, n, 0.0, 0.6, f.ao), f.ow, f.px);
		over(acc, ink_of(TURN_CORD), cov(abs(chev - 0.02) * 0.052 - 0.0016, f.px) * on * step(abs(lx), POST_R) * 0.6);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), WALNUT, 0.0);
	draw_band(acc, f, vec2(cx, f.side * 0.15), vec2(0.072, 0.018), BRASS, 1.0);
	draw_band(acc, f, vec2(cx, f.side * 0.89), vec2(0.072, 0.018), BRASS, 1.0);
}

void whistle_slab(inout vec4 acc, Px f, float cy) {
	turn_slab(acc, f, cy, SLAB_HALF, BRASS, 1.0, WALNUT, 0.0);
	for (int k = 0; k < 2; k++) {
		draw_ball(acc, f, vec2(k == 0 ? -0.76 : 0.76, cy), 0.020, BRASS * 0.8, 1.0);
	}
}

float whistle_sdf(vec2 q) {
	float barrel = length(q - BARREL) - BARREL_R;
	vec2 m = q - MOUTH_C;
	float flare = smoothstep(-0.10, -MOUTH_HALF.x, m.x) * 0.006;
	float mouth = sd_round_box(m, MOUTH_HALF + vec2(0.0, flare), 0.012);
	return min(barrel, mouth);
}

// 輪になって垂れる紅白の編み紐、吹き口の輪、ニッケルの呼び子(縁を面取りした平らな面)
void whistle_body(inout vec4 acc, Px f) {
	vec2 q = f.p;
	if (q.x < -0.40 || q.x > 0.22 || q.y > 1.40) {
		return;
	}
	vec2 lq = q - LOOP_C;
	float ring_d = sd_ellipse(lq, LOOP_R);
	float cord = abs(ring_d) - 0.011;
	float a = atan(lq.y, lq.x);
	vec3 braid = mix(TURN_CORD, CORD_WHITE, step(0.5, fract(a * 4.0)));
	vec3 cn = normalize(vec3(normalize(lq) * clamp(ring_d / 0.011, -1.0, 1.0), 0.8));
	part(acc, cord, ink_of(TURN_CORD), shade_mat(braid, cn, 0.0, 0.6, 1.0), f.ow * 0.7, f.px);
	vec2 rq = q - vec2(MOUTH_C.x - MOUTH_HALF.x - 0.012, MOUTH_C.y - 0.004);
	part(acc, abs(length(rq) - 0.024) - 0.0075, ink_of(BRASS), shade_mat(BRASS, normalize(vec3(rq * 20.0, 0.8)), 1.0, 1.0, 1.0), f.ow * 0.7, f.px);
	float d = whistle_sdf(q);
	vec2 e = vec2(0.004, 0.0);
	vec2 g = vec2(whistle_sdf(q + e.xy) - whistle_sdf(q - e.xy), whistle_sdf(q + e.yx) - whistle_sdf(q - e.yx));
	g = g / max(length(g), 0.0001);
	float bevel = clamp(-d / 0.022, 0.0, 1.0);
	vec3 n = normalize(vec3(g * (1.0 - bevel) * 1.4, bevel + 0.25));
	part(acc, d, ink_of(NICKEL), shade_mat(NICKEL, n, 1.0, 1.0, 1.0), f.ow, f.px);
	float hole = length(q - BARREL) - 0.034;
	over(acc, ink_of(NICKEL), cov(hole - 0.006, f.px));
	over(acc, vec3(0.10, 0.07, 0.06), cov(hole, f.px));
	vec2 pq = q - BARREL - vec2(0.008, -0.010);
	over(acc, shade_mat(CORK_PEA, normalize(vec3(pq * 30.0, 0.8)), 0.0, 0.6, 1.0), cov(length(pq) - 0.019, f.px) * cov(hole, f.px));
	float slot = sd_round_box(q - vec2(0.004, 1.350), vec2(0.026, 0.009), 0.003);
	over(acc, vec3(0.10, 0.07, 0.06), cov(slot, f.px));
	over(acc, vec3(1.0, 0.96, 0.84), cov(sd_round_box(q - vec2(-0.090, 1.344), vec2(0.090, 0.004), 0.003), f.px) * 0.6);
}

void art_back(inout vec4 acc, Px f) {
	vec2 d = vec2(f.p.x * 1.2, f.p.y - 1.28);
	add_light(acc, vec3(0.40, 0.95, 0.70), exp(-dot(d, d) / 0.012) * 0.20 * canvas_window(f.p));
}

void art_frame(inout vec4 acc, Px f) {
	brass_post(acc, f, -POST_X);
	braid_post(acc, f, POST_X);
	draw_collars(acc, f, BRASS, 1.0);
	whistle_slab(acc, f, f.side * PLATE_Y);
	turn_marks(acc, f);
	if (f.p.y > PLATE_Y) {
		whistle_body(acc, f);
	}
}

#include "res://resources/shaders/hourglass/art_main.gdshaderinc"
