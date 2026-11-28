shader_type canvas_item;
// 魅了の心(チャーム)。GameDesign.md 9章 / Architecture.md 10.19節。
// 柱は金のリボンを螺旋に巻いた薔薇色の漆の柱と、黒い皮目の残る白樺の柱。板は薔薇色の漆と白樺を継いだ板に紅い操り糸。
// 天板の上で、金で縁取った薔薇色の心の飾りが先端で金の小さな台に立ち、脇できらめく。

#include "res://resources/shaders/hourglass/hourglass_lib.gdshaderinc"
#include "res://resources/shaders/hourglass/frame_parts.gdshaderinc"

// 第3弾の土台: 借り物の部材の寄せ集め。左右の柱は同じ寸法で素材が違い、板は斜めの継ぎ目で左右の部材が違う。
// 継ぎ目は金継ぎの線でふさぎ、鉄の鎹2本で留める
const vec3 KINTSUGI = vec3(1.0, 0.76, 0.24);
const vec3 STAPLE = vec3(0.32, 0.31, 0.34);
const float SEAM_X = 0.12;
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

const vec3 ROSE_LACQUER = vec3(0.84, 0.36, 0.50);
const vec3 BIRCH = vec3(0.92, 0.89, 0.82);
const vec3 BIRCH_MARK = vec3(0.22, 0.19, 0.19);
const vec3 HEART_PINK = vec3(1.0, 0.50, 0.66);
const vec2 SLAB_HALF = vec2(0.82, 0.088);
const float POST_R = 0.058;
// 心の先端の位置と大きさ(横へ少し広げる)
const vec2 HEART_TIP = vec2(0.0, 1.196);
const vec2 HEART_S = vec2(0.235, 0.168);

float dot2(vec2 v) {
	return dot(v, v);
}

// 先端を原点に、上端がおよそ1.1の心の形
float sd_heart(vec2 p) {
	p.x = abs(p.x);
	if (p.y + p.x > 1.0) {
		return sqrt(dot2(p - vec2(0.25, 0.75))) - sqrt(2.0) / 4.0;
	}
	return sqrt(min(dot2(p - vec2(0.0, 1.0)), dot2(p - 0.5 * max(p.x + p.y, 0.0)))) * sign(p.x - p.y);
}

// 金のリボンを螺旋に巻いた薔薇色の漆の柱
void rose_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float wrap = abs(fract((f.p.y - lx * 0.9) / 0.13) - 0.5);
		float ribbon = step(wrap, 0.10) * step(0.16, f.ay) * step(f.ay, 0.88);
		part(acc, d, ink_of(ROSE_LACQUER), shade_mat(mix(ROSE_LACQUER, KINTSUGI, ribbon), n, ribbon * 0.9, 1.0, f.ao), f.ow, f.px);
		over(acc, ink_of(KINTSUGI), cov(abs(wrap - 0.10) * 0.13 - 0.0018, f.px) * step(0.16, f.ay) * step(f.ay, 0.88) * step(abs(lx), POST_R));
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), KINTSUGI, 1.0);
	draw_band(acc, f, vec2(cx, f.side * 0.12), vec2(0.074, 0.020), KINTSUGI, 1.0);
}

// 黒い皮目が横に走る白樺の柱
void birch_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float row = floor(f.p.y / 0.085);
		float h = hash21(vec2(row, cx));
		float yy = (fract(f.p.y / 0.085) - 0.5) * 0.085;
		float mark = max(abs(yy) - 0.005, abs(lx - (h - 0.5) * 0.06) - 0.016 - 0.012 * h);
		part(acc, d, ink_of(BIRCH), shade_mat(BIRCH, n, 0.0, 0.4, f.ao), f.ow, f.px);
		over(acc, BIRCH_MARK, cov(mark, f.px) * step(abs(lx), POST_R) * 0.9);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), BIRCH * 0.9, 0.0);
}

void charm_slab(inout vec4 acc, Px f, float cy) {
	turn_slab(acc, f, cy, SLAB_HALF, ROSE_LACQUER, 0.0, BIRCH, 0.0);
	for (int k = 0; k < 2; k++) {
		draw_ball(acc, f, vec2(k == 0 ? -0.76 : 0.76, cy), 0.020, KINTSUGI, 1.0);
	}
}

// 先端で天板に立つ心の飾り。金の縁取りに薔薇色の七宝、上の窪みに金の留め玉、脇にきらめき
void charm_heart(inout vec4 acc, Px f) {
	vec2 q = f.p;
	if (abs(q.x) > 0.26 || q.y > 1.40) {
		return;
	}
	vec2 sq = q - vec2(0.0, 1.196);
	float stand = sd_round_box(sq, vec2(0.040 - (sq.y + 0.010) * 1.2, 0.010), 0.004);
	part(acc, stand, ink_of(KINTSUGI), shade_mat(KINTSUGI, normalize(vec3(sq.x / 0.04 * 0.6, 0.5, 0.7)), 1.0, 1.0, 1.0), f.ow * 0.8, f.px);
	vec2 hp = (q - HEART_TIP) / HEART_S;
	float dh = sd_heart(hp) * HEART_S.y;
	vec2 e = vec2(0.01, 0.0);
	vec2 g = vec2(sd_heart(hp + e.xy) - sd_heart(hp - e.xy), sd_heart(hp + e.yx) - sd_heart(hp - e.yx));
	g = g / max(length(g), 0.0001);
	float h = sqrt(1.0 - pow(1.0 - clamp(-dh / 0.06, 0.0, 1.0), 2.0));
	vec3 n = normalize(vec3(g * (1.0 - h) * 1.3, h + 0.12));
	part(acc, dh, ink_of(HEART_PINK), shade_mat(KINTSUGI, n, 1.0, 1.0, 1.0), f.ow, f.px);
	over(acc, ink_of(KINTSUGI), cov(abs(dh + 0.014) - 0.003, f.px));
	over(acc, shade_mat(HEART_PINK, n, 0.0, 1.0, 1.0), cov(dh + 0.016, f.px));
	vec2 hl = rot(q - (HEART_TIP + vec2(-0.068, 0.122)), 0.7);
	over(acc, vec3(1.0, 0.95, 0.97), cov(sd_ellipse(hl, vec2(0.028, 0.012)), f.px) * 0.85);
	over(acc, vec3(1.0, 0.95, 0.97), cov(length(q - (HEART_TIP + vec2(-0.030, 0.140))) - 0.006, f.px) * 0.8);
	draw_ball(acc, f, HEART_TIP + vec2(0.0, 0.166), 0.016, KINTSUGI, 1.0);
	over(acc, vec3(1.0, 0.97, 0.92), star4(q - vec2(0.185, 1.335), 0.045) * 0.9);
	over(acc, vec3(1.0, 0.97, 0.92), star4(q - vec2(-0.200, 1.255), 0.032) * 0.8);
}

void art_back(inout vec4 acc, Px f) {
	vec2 d = vec2(f.p.x * 1.2, f.p.y - 1.29);
	add_light(acc, vec3(1.0, 0.45, 0.66), exp(-dot(d, d) / 0.014) * 0.26 * canvas_window(f.p));
}

void art_frame(inout vec4 acc, Px f) {
	rose_post(acc, f, -POST_X);
	birch_post(acc, f, POST_X);
	draw_collars(acc, f, KINTSUGI, 1.0);
	charm_slab(acc, f, f.side * PLATE_Y);
	turn_marks(acc, f);
	if (f.p.y > PLATE_Y) {
		charm_heart(acc, f);
	}
}

#include "res://resources/shaders/hourglass/art_main.gdshaderinc"
