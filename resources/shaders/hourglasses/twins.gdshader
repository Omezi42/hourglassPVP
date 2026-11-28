shader_type canvas_item;
// 双子(ツインズ)。GameDesign.md 9章 / Architecture.md 10.19節。
// 柱は銀の輪を同じ間隔で嵌めた空色の七宝の柱と珊瑚色の七宝の柱(形も輪も同じで色だけが違う)。板は空色と珊瑚色を継いだ板に銀縁の鏡の帯。
// 天板の上に、同じ形の小さな砂時計が2つ並び、左は空色の枠に珊瑚色の砂、右は珊瑚色の枠に空色の砂を入れている。

#include "res://resources/shaders/hourglass/hourglass_lib.gdshaderinc"
#include "res://resources/shaders/hourglass/frame_parts.gdshaderinc"

// 第3弾の土台: 借り物の部材の寄せ集め。左右の柱は同じ寸法で素材が違い、板は斜めの継ぎ目で左右の部材が違う。
// 継ぎ目は金継ぎの線でふさぎ、鉄の鎹2本で留める
const vec3 KINTSUGI = vec3(1.0, 0.76, 0.24);
const vec3 STAPLE = vec3(0.32, 0.31, 0.34);
const float SEAM_X = 0.50;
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

// 写し身の刻の印: 板の中央に嵌めた銀縁の鏡の帯。鏡には左右の部材が入れ替わって映り、斜めの照りが2本走る
const vec3 MIRROR_GLASS = vec3(0.74, 0.86, 0.96);
const vec3 MIRROR_RIM = vec3(0.86, 0.88, 0.93);
const vec2 MIRROR_HALF = vec2(0.30, 0.054);

float mirror_dist(vec2 r) {
	return max(abs(r.y) - MIRROR_HALF.y, (abs(r.x) + abs(r.y) * 0.9 - MIRROR_HALF.x) * 0.74);
}

void mirror_inlay(inout vec4 acc, Px f, float d, vec2 q, vec3 left, vec3 right) {
	if (abs(q.x) > MIRROR_HALF.x + 0.05) {
		return;
	}
	float m = mirror_dist(q);
	inlay(acc, d, ink_of(MIRROR_RIM), cov(m - 0.019, f.px), f);
	vec3 rn = normalize(vec3(q.x / MIRROR_HALF.x * 0.3, clamp(q.y / MIRROR_HALF.y, -1.0, 1.0) * 0.5, 0.8));
	inlay(acc, d, shade_mat(MIRROR_RIM, rn, 1.0, 1.0, 1.0), cov(m - 0.012, f.px), f);
	vec3 seen = q.x < 0.0 ? right : left;
	float v = clamp(q.y / MIRROR_HALF.y, -1.0, 1.0);
	vec3 glass = mix(seen * 0.85, MIRROR_GLASS, 0.42) * (1.0 + 0.16 * v);
	inlay(acc, d, glass, cov(m, f.px), f);
	inlay(acc, d, MIRROR_RIM * 0.55, cov(abs(q.x) - 0.0035, f.px) * cov(m, f.px) * 0.8, f);
	float s = q.x + q.y * 1.4;
	float glare = max(cov(abs(s + 0.10) - 0.014, f.px), cov(abs(s + 0.155) - 0.006, f.px) * 0.8);
	glare = max(glare, cov(abs(s - 0.16) - 0.008, f.px) * 0.6);
	inlay(acc, d, vec3(1.0), glare * cov(m + 0.006, f.px) * 0.85, f);
}

// 継ぎはぎの板に、鏡の帯と継ぎ目を重ねる
float mirror_slab(inout vec4 acc, Px f, float cy, vec2 hs, vec3 left, float left_metal, vec3 right, float right_metal) {
	float d = patch_slab(acc, f, cy, hs, left, left_metal, right, right_metal);
	vec2 q = vec2(f.p.x, f.p.y - cy);
	if (abs(q.x) > hs.x + f.pad || abs(q.y) > hs.y + f.pad) {
		return d;
	}
	mirror_inlay(acc, f, d, q, left, right);
	patch_seam(acc, f, d, q);
	for (int k = 0; k < 2; k++) {
		draw_ball(acc, f, vec2((k == 0 ? -1.0 : 1.0) * (MIRROR_HALF.x + 0.030), cy), 0.016, MIRROR_RIM, 1.0);
	}
	return d;
}

const vec3 SKY_ENAMEL = vec3(0.46, 0.72, 0.96);
const vec3 CORAL_ENAMEL = vec3(0.98, 0.54, 0.46);
const vec3 TWIN_SILVER = vec3(0.86, 0.88, 0.92);
const vec3 MINI_GLASS = vec3(0.82, 0.90, 0.98);
const vec2 SLAB_HALF = vec2(0.82, 0.088);
const float POST_R = 0.056;

// 銀の輪を同じ間隔で嵌めた七宝の柱
void enamel_post(inout vec4 acc, Px f, float cx, vec3 col) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + 0.010 + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float y = (fract(f.p.y / 0.20) - 0.5) * 0.20;
		float star = sd_rhombus(vec2(lx, y), vec2(0.022, 0.034));
		vec3 c = mix(col, TWIN_SILVER, cov(star, f.px));
		part(acc, d, ink_of(col), shade_mat(c, n, cov(star, f.px), 1.0, f.ao), f.ow, f.px);
		float ry = (fract(f.p.y / 0.20 + 0.5) - 0.5) * 0.20;
		float ring = max(abs(lx) - POST_R - 0.008, abs(ry) - 0.016);
		vec3 rn = normalize(vec3(clamp(lx / (POST_R + 0.008), -1.0, 1.0), ry / 0.016 * 0.6, 0.6));
		part(acc, ring, ink_of(TWIN_SILVER), shade_mat(TWIN_SILVER, rn, 1.0, 1.0, f.ao), f.ow * 0.7, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), TWIN_SILVER, 1.0);
}

void twins_slab(inout vec4 acc, Px f, float cy) {
	mirror_slab(acc, f, cy, SLAB_HALF, SKY_ENAMEL, 0.0, CORAL_ENAMEL, 0.0);
}

// 小さな砂時計1つ。center は中心、frame は枠の色、sand は砂の色
void mini_hourglass(inout vec4 acc, Px f, vec2 center, vec3 frame, vec3 sand) {
	vec2 c = f.p - center;
	if (abs(c.x) > 0.11 || abs(c.y) > 0.12) {
		return;
	}
	const float HH = 0.090;
	const float HW = 0.082;
	float ay = abs(c.y);
	float bulb_r = 0.012 + 0.048 * smoothstep(0.0, HH - 0.026, ay);
	float glass = max(abs(c.x) - bulb_r, ay - (HH - 0.016));
	part(acc, glass, ink_of(MINI_GLASS) * 1.4, mix(MINI_GLASS, vec3(1.0), 0.2) * 0.55, f.ow * 0.8, f.px);
	float top_sand = max(glass + 0.006, max(-c.y + 0.010, c.y - (HH - 0.042)));
	float pile = max(glass + 0.006, c.y + HH - 0.016 - 0.024 + abs(c.x) * 0.5);
	over(acc, sand, cov(min(top_sand, pile), f.px));
	over(acc, sand, cov(max(abs(c.x) - 0.004, max(c.y, -c.y - 0.050)), f.px) * 0.9);
	over(acc, vec3(1.0), cov(max(abs(c.x + bulb_r * 0.55) - 0.005, ay - HH * 0.55), f.px) * step(0.03, ay) * 0.7);
	for (int k = 0; k < 2; k++) {
		float sx = k == 0 ? -1.0 : 1.0;
		float post = max(abs(c.x - sx * (HW - 0.010)) - 0.011, ay - HH);
		vec3 pn = normalize(vec3(clamp((c.x - sx * (HW - 0.010)) / 0.011, -1.0, 1.0), 0.0, 0.7));
		part(acc, post, ink_of(frame), shade_mat(frame, pn, 0.0, 1.0, 1.0), f.ow * 0.8, f.px);
	}
	for (int k = 0; k < 2; k++) {
		float sy = k == 0 ? -1.0 : 1.0;
		vec2 pc = c - vec2(0.0, sy * HH);
		float plate = sd_round_box(pc, vec2(HW + 0.012, 0.016), 0.006);
		vec3 pn = normalize(vec3(pc.x / HW * 0.2, pc.y / 0.016 * 0.6, 0.7));
		part(acc, plate, ink_of(frame), shade_mat(frame, pn, 0.0, 1.0, 1.0), f.ow * 0.8, f.px);
		over(acc, TWIN_SILVER, cov(length(pc - vec2(0.0, 0.0)) - 0.007, f.px));
	}
}

void art_back(inout vec4 acc, Px f) {
	vec2 a = vec2((f.p.x + 0.15) * 1.3, f.p.y - 1.29);
	vec2 b = vec2((f.p.x - 0.15) * 1.3, f.p.y - 1.29);
	add_light(acc, SKY_ENAMEL, exp(-dot(a, a) / 0.010) * 0.18 * canvas_window(f.p));
	add_light(acc, CORAL_ENAMEL, exp(-dot(b, b) / 0.010) * 0.18 * canvas_window(f.p));
}

void art_frame(inout vec4 acc, Px f) {
	enamel_post(acc, f, -POST_X, SKY_ENAMEL);
	enamel_post(acc, f, POST_X, CORAL_ENAMEL);
	draw_collars(acc, f, TWIN_SILVER, 1.0);
	twins_slab(acc, f, f.side * PLATE_Y);
	if (f.p.y > PLATE_Y) {
		mini_hourglass(acc, f, vec2(-0.160, PLATE_Y + 0.186), SKY_ENAMEL, CORAL_ENAMEL);
		mini_hourglass(acc, f, vec2(0.160, PLATE_Y + 0.186), CORAL_ENAMEL, SKY_ENAMEL);
	}
}

#include "res://resources/shaders/hourglass/art_main.gdshaderinc"
