shader_type canvas_item;
// 仮面(マスク)。GameDesign.md 9章 / Architecture.md 10.19節。
// 柱は藍の輪を描いた白磁の柱と、金の箔を散らした黒漆の柱。板は白磁と黒漆を継いだ板に銀縁の鏡の帯。
// 天板の上に、金で縁取った紫の舞踏会の仮面が金の柄で立ち、右の端から白と紫の羽根が跳ね上がる。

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

const vec3 PORCELAIN = vec3(0.95, 0.94, 0.90);
const vec3 COBALT = vec3(0.20, 0.32, 0.72);
const vec3 LACQUER = vec3(0.13, 0.11, 0.14);
const vec3 PLUME = vec3(0.60, 0.32, 0.84);
const vec3 EYE_HOLE = vec3(0.10, 0.08, 0.14);
const vec2 SLAB_HALF = vec2(0.82, 0.088);
const float POST_R = 0.056;
const vec3 MASK_FACE = vec3(0.50, 0.26, 0.74);
const vec2 MASK = vec2(-0.02, 1.290);

// 藍の輪と点を描いた白磁の柱
void porcelain_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float y = fract(f.p.y / 0.17);
		float ring = cov(abs(y - 0.5) * 0.17 - 0.008, f.px);
		float dots = cov(length(vec2(lx, (fract(f.p.y / 0.17 + 0.5) - 0.5) * 0.17)) - 0.014, f.px);
		vec3 col = mix(PORCELAIN, COBALT, max(ring, dots));
		part(acc, d, ink_of(COBALT), shade_mat(col, n, 0.0, 1.0, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), COBALT, 0.0);
	draw_band(acc, f, vec2(cx, f.side * 0.13), vec2(0.072, 0.020), GOLD, 1.0);
}

// 金の箔を散らした黒漆の柱
void lacquer_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		vec2 cell = floor(vec2(lx, f.p.y) / 0.034);
		vec2 h = hash22(cell);
		vec2 c = (cell + 0.25 + h * 0.5) * 0.034;
		float fleck = cov(length(vec2(lx, f.p.y) - c) - 0.006 - 0.004 * h.x, f.px) * step(0.55, h.y);
		vec3 col = mix(LACQUER, GOLD, fleck);
		part(acc, d, ink_of(LACQUER), shade_mat(col, n, fleck, 1.0, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), GOLD, 1.0);
	draw_band(acc, f, vec2(cx, f.side * 0.13), vec2(0.072, 0.020), LACQUER, 0.0);
}

float mask_shape(vec2 c) {
	vec2 m = vec2(abs(c.x), c.y);
	float wing = sd_ellipse(rot(m - vec2(0.140, 0.006), -0.10), vec2(0.165, 0.080));
	float notch_top = length(c - vec2(0.0, 0.098)) - 0.044;
	float notch_nose = sd_ellipse(c - vec2(0.0, -0.084), vec2(0.040, 0.050));
	return max(wing, -min(notch_top, notch_nose));
}

float eye_shape(vec2 c) {
	vec2 m = vec2(abs(c.x), c.y) - vec2(0.105, 0.010);
	m = rot(m, -0.24);
	return sd_ellipse(m, vec2(0.046, 0.019));
}

// 紫の羽根(仮面の右の端から跳ね上がる)
void plume(inout vec4 acc, Px f) {
	vec2 q = rot(f.p - vec2(0.300, 1.318), 0.70);
	if (abs(q.x) > 0.07 || abs(q.y) > 0.11) {
		return;
	}
	float w = 0.042 * sqrt(max(1.0 - pow(q.y / 0.094, 2.0), 0.0)) * (1.0 - 0.25 * q.y / 0.094);
	float d = abs(q.x) - w;
	d = max(d, abs(q.y) - 0.094);
	float barbs = 0.88 + 0.16 * smoothstep(0.3, 0.7, abs(fract((q.y - abs(q.x) * 0.8) / 0.016) - 0.5) * 2.0);
	vec3 n = normalize(vec3(q.x / 0.042 * 0.5, 0.3, 0.8));
	vec3 col = mix(PLUME, PORCELAIN, smoothstep(0.0, 0.05, q.y));
	part(acc, d, ink_of(PLUME), shade_mat(col * barbs, n, 0.0, 0.6, 1.0), f.ow * 0.8, f.px);
	over(acc, GOLD, cov(abs(q.x) - 0.005, f.px) * step(abs(q.y), 0.088));
}

void venetian_mask(inout vec4 acc, Px f) {
	if (abs(f.p.x) > 0.42 || f.p.y < PLATE_Y + 0.05) {
		return;
	}
	float handle = sd_segment(f.p, vec2(-0.250, MASK.y - 0.030), vec2(-0.330, PLATE_Y + 0.094));
	part(acc, handle - 0.013, ink_of(GOLD), shade_mat(GOLD, normalize(vec3(0.5, 0.3, 0.8)), 1.0, 1.0, 1.0), f.ow * 0.8, f.px);
	draw_ball(acc, f, vec2(-0.330, PLATE_Y + 0.100), 0.020, GOLD, 1.0);
	plume(acc, f);
	vec2 c = f.p - MASK;
	float d = mask_shape(c);
	vec3 n = normalize(vec3(c.x / 0.30 * 0.55, c.y / 0.08 * 0.35 + 0.1, 0.8));
	part(acc, d, ink_of(MASK_FACE), shade_mat(MASK_FACE, n, 0.0, 1.0, 1.0), f.ow, f.px);
	float rim = cov(abs(d + 0.013) - 0.009, f.px) * cov(d, f.px);
	over(acc, shade_mat(GOLD, n, 1.0, 1.0, 1.0), rim);
	float e = eye_shape(c);
	over(acc, ink_of(GOLD), cov(e - 0.010, f.px));
	over(acc, GOLD, cov(e - 0.006, f.px));
	over(acc, EYE_HOLE, cov(e, f.px));
	vec2 m = vec2(abs(c.x), c.y);
	over(acc, GOLD, cov(length(m - vec2(0.176, -0.044)) - 0.013, f.px));
	over(acc, PORCELAIN, cov(length(m - vec2(0.046, 0.046)) - 0.010, f.px));
}

void mask_slab(inout vec4 acc, Px f, float cy) {
	mirror_slab(acc, f, cy, SLAB_HALF, PORCELAIN, 0.0, LACQUER, 0.0);
}

void art_back(inout vec4 acc, Px f) {
	vec2 d = vec2(f.p.x * 1.1, f.p.y - 1.29);
	add_light(acc, vec3(0.70, 0.44, 1.0), exp(-dot(d, d) / 0.016) * 0.22 * canvas_window(f.p));
}

void art_frame(inout vec4 acc, Px f) {
	porcelain_post(acc, f, -POST_X);
	lacquer_post(acc, f, POST_X);
	draw_collars(acc, f, GOLD, 1.0);
	mask_slab(acc, f, f.side * PLATE_Y);
	venetian_mask(acc, f);
}

#include "res://resources/shaders/hourglass/art_main.gdshaderinc"
