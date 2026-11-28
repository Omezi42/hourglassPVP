shader_type canvas_item;
// 木馬(トレイター)。GameDesign.md 9章 / Architecture.md 10.19節。
// 柱は縦溝を彫った金張りの柱と、黒い外套の布を斜めに巻きつけた柱。板は金張りと黒檀を継いだ板に紅い操り糸。
// 天板の上に、車輪の台に載った板張りの木馬が相手の旗のほうを向いて立ち、胴の脇の隠し扉がわずかに開いている。

#include "res://resources/shaders/hourglass/hourglass_lib.gdshaderinc"
#include "res://resources/shaders/hourglass/frame_parts.gdshaderinc"

// 第3弾の土台: 借り物の部材の寄せ集め。左右の柱は同じ寸法で素材が違い、板は斜めの継ぎ目で左右の部材が違う。
// 継ぎ目は金継ぎの線でふさぎ、鉄の鎹2本で留める
const vec3 KINTSUGI = vec3(1.0, 0.76, 0.24);
const vec3 STAPLE = vec3(0.32, 0.31, 0.34);
const float SEAM_X = 0.22;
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

const vec3 GILT = vec3(0.94, 0.74, 0.32);
const vec3 CLOAK = vec3(0.24, 0.18, 0.30);
const vec3 EBONY = vec3(0.20, 0.15, 0.14);
const vec3 HORSE = vec3(0.76, 0.54, 0.32);
const vec3 HORSE_DARK = vec3(0.44, 0.28, 0.16);
const vec3 IRON = vec3(0.26, 0.26, 0.29);
const vec2 SLAB_HALF = vec2(0.82, 0.088);
const float POST_R = 0.058;
// 台の中心と半幅、車輪のx、胴の中心と半幅
const vec2 CART = vec2(0.0, 1.220);
const vec2 CART_HALF = vec2(0.200, 0.013);
const float WHEEL_X = 0.135;
const float WHEEL_R = 0.024;
const vec2 BODY = vec2(-0.020, 1.286);
const vec2 BODY_HALF = vec2(0.132, 0.034);

// 縦溝を彫った金張りの柱
void gilt_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		float u = clamp(lx / POST_R, -1.0, 1.0);
		float flute = abs(fract(asin(u) / 3.1416 * 6.0) - 0.5);
		vec3 n = lathe_normal(u, 0.0);
		n = normalize(n + vec3((flute - 0.25) * 0.8, 0.0, 0.0));
		part(acc, d, ink_of(GILT), shade_mat(GILT, n, 1.0, 1.0, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), GILT, 1.0);
	draw_band(acc, f, vec2(cx, f.side * 0.12), vec2(0.074, 0.020), GILT, 1.0);
}

// 黒い外套の布を斜めに巻きつけた柱。布の重なりに影
void cloak_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float fold = fract((f.p.y + lx * 1.4) / 0.16);
		vec3 col = CLOAK * mix(0.70, 1.15, smoothstep(0.0, 0.8, fold));
		part(acc, d, ink_of(CLOAK), shade_mat(col, n, 0.0, 0.5, f.ao), f.ow, f.px);
		over(acc, ink_of(CLOAK), cov(abs(fold - 0.005) * 0.16 - 0.0018, f.px) * step(abs(lx), POST_R));
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), EBONY, 0.0);
	draw_band(acc, f, vec2(cx, f.side * 0.12), vec2(0.074, 0.020), GILT, 1.0);
}

void traitor_slab(inout vec4 acc, Px f, float cy) {
	turn_slab(acc, f, cy, SLAB_HALF, GILT, 1.0, EBONY, 0.0);
	for (int k = 0; k < 2; k++) {
		draw_ball(acc, f, vec2(k == 0 ? -0.76 : 0.76, cy), 0.020, k == 0 ? EBONY : GILT, k == 0 ? 0.0 : 1.0);
	}
}

void wood(inout vec4 acc, Px f, float d, vec3 col, vec2 n2) {
	part(acc, d, ink_of(HORSE_DARK), shade_mat(col, normalize(vec3(n2, 0.8)), 0.0, 0.7, 1.0), f.ow * 0.8, f.px);
}

// 車輪の台、四本の脚、板張りの胴と隠し扉、首・頭・耳・たてがみ・尾
void trojan(inout vec4 acc, Px f) {
	vec2 q = f.p;
	if (abs(q.x) > 0.30 || q.y > 1.40) {
		return;
	}
	vec2 tq = q - (BODY + vec2(-BODY_HALF.x - 0.004, 0.010));
	float tail = sd_segment(tq, vec2(0.0, 0.0), vec2(-0.030, -0.046)) - 0.010;
	wood(acc, f, tail, HORSE_DARK, vec2(-0.3, 0.2));
	for (int k = 0; k < 4; k++) {
		float x = k == 0 ? -0.120 : (k == 1 ? -0.070 : (k == 2 ? 0.045 : 0.092));
		float leg = sd_round_box(q - vec2(x, 1.244), vec2(0.012, 0.018), 0.003);
		wood(acc, f, leg, HORSE * 0.9, vec2(0.0, 0.2));
	}
	float cart = sd_round_box(q - CART, CART_HALF, 0.006);
	wood(acc, f, cart, HORSE_DARK, vec2(0.0, clamp((q.y - CART.y) / 0.013, -1.0, 1.0) * 0.5));
	for (int k = 0; k < 2; k++) {
		vec2 c = vec2(k == 0 ? -WHEEL_X : WHEEL_X, 1.208);
		vec2 w = q - c;
		part(acc, length(w) - WHEEL_R, ink_of(IRON), shade_mat(HORSE_DARK, normalize(vec3(w * 18.0, 0.8)), 0.0, 0.6, 1.0), f.ow * 0.8, f.px);
		over(acc, ink_of(IRON), cov(abs(length(w) - WHEEL_R * 0.55) - 0.002, f.px));
		over(acc, ink_of(HORSE_DARK), cov(min(abs(w.x), abs(w.y)) - 0.0018, f.px) * step(length(w), WHEEL_R * 0.55));
		draw_ball(acc, f, c, 0.007, IRON, 1.0);
	}
	vec2 nk = q - BODY;
	float neck = sd_segment(nk, vec2(0.100, 0.014), vec2(0.142, 0.064)) - 0.026;
	float head = sd_segment(nk, vec2(0.142, 0.070), vec2(0.204, 0.052)) - 0.019;
	float ear = max(abs(nk.x - 0.128) * 1.6 + (nk.y - 0.104), 0.080 - nk.y);
	float body = sd_round_box(nk, BODY_HALF, 0.022);
	float horse = min(min(body, neck), min(head, ear));
	vec3 n = normalize(vec3(clamp(nk.x / BODY_HALF.x, -1.0, 1.0) * 0.2, clamp(nk.y / BODY_HALF.y, -1.0, 1.0) * 0.5, 0.8));
	float plank = abs(fract(nk.y / 0.017) - 0.5) * 0.017;
	vec3 col = HORSE * mix(0.92, 1.04, vnoise(vec2(nk.x * 40.0, floor(nk.y / 0.017) * 3.0)));
	part(acc, horse, ink_of(HORSE_DARK), shade_mat(col, n, 0.0, 0.6, 1.0), f.ow, f.px);
	over(acc, ink_of(HORSE), cov(plank - 0.0016, f.px) * cov(body + 0.004, f.px) * 0.7);
	for (int k = 0; k < 9; k++) {
		vec2 m = nk - mix(vec2(0.086, 0.040), vec2(0.122, 0.092), float(k) / 8.0);
		float tuft = sd_round_box(rot(m, -0.6), vec2(0.009, 0.004), 0.002);
		part(acc, tuft, ink_of(HORSE_DARK), HORSE_DARK, f.ow * 0.4, f.px);
	}
	over(acc, vec3(0.08, 0.06, 0.05), cov(length(nk - vec2(0.170, 0.072)) - 0.006, f.px));
	vec2 hd = nk - vec2(-0.030, -0.002);
	float door = sd_round_box(hd, vec2(0.032, 0.022), 0.003);
	over(acc, ink_of(HORSE_DARK), cov(abs(door) - 0.0025, f.px));
	over(acc, vec3(0.06, 0.04, 0.04), cov(max(abs(hd.x - 0.029) - 0.005, abs(hd.y) - 0.020), f.px));
	over(acc, vec3(1.0, 0.82, 0.40), cov(max(abs(hd.x - 0.029) - 0.0018, abs(hd.y) - 0.016), f.px) * 0.8);
	for (int k = 0; k < 2; k++) {
		draw_ball(acc, f, BODY + vec2(-0.062, k == 0 ? 0.012 : -0.012), 0.0055, IRON, 1.0);
	}
}

void art_back(inout vec4 acc, Px f) {
	vec2 d = vec2(f.p.x * 1.1, f.p.y - 1.28);
	add_light(acc, vec3(0.62, 0.40, 0.86), exp(-dot(d, d) / 0.014) * 0.22 * canvas_window(f.p));
}

void art_frame(inout vec4 acc, Px f) {
	gilt_post(acc, f, -POST_X);
	cloak_post(acc, f, POST_X);
	draw_collars(acc, f, GILT, 1.0);
	traitor_slab(acc, f, f.side * PLATE_Y);
	turn_marks(acc, f);
	if (f.p.y > PLATE_Y) {
		trojan(acc, f);
	}
}

#include "res://resources/shaders/hourglass/art_main.gdshaderinc"
