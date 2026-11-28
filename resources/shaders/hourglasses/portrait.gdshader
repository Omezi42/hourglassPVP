shader_type canvas_item;
// 肖像画(ポートレイト)。GameDesign.md 9章 / Architecture.md 10.19節。
// 柱は珠を連ねて彫った金の額縁の柱と、絵の具の跡が残る画布を巻いた柱。板は金の額縁と画布を継いだ板に銀縁の鏡の帯。
// 天板の上に、四隅を飾った金の額縁が立ち、深い緑の地に生成りの横顔の胸像が描かれている。

#include "res://resources/shaders/hourglass/hourglass_lib.gdshaderinc"
#include "res://resources/shaders/hourglass/frame_parts.gdshaderinc"

// 第3弾の土台: 借り物の部材の寄せ集め。左右の柱は同じ寸法で素材が違い、板は斜めの継ぎ目で左右の部材が違う。
// 継ぎ目は金継ぎの線でふさぎ、鉄の鎹2本で留める
const vec3 KINTSUGI = vec3(1.0, 0.76, 0.24);
const vec3 STAPLE = vec3(0.32, 0.31, 0.34);
const float SEAM_X = -0.50;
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

const vec3 GILT = vec3(0.88, 0.66, 0.30);
const vec3 LINEN = vec3(0.90, 0.85, 0.74);
const vec3 CANVAS_GROUND = vec3(0.16, 0.36, 0.30);
const vec3 SITTER = vec3(0.96, 0.88, 0.74);
const vec3 PAINT_RED = vec3(0.86, 0.24, 0.22);
const vec3 PAINT_BLUE = vec3(0.24, 0.42, 0.82);
const vec2 SLAB_HALF = vec2(0.82, 0.088);
const float POST_R = 0.056;
const vec2 FRAME = vec2(0.0, 1.290);
const vec2 FRAME_HALF = vec2(0.250, 0.098);
const float SITTER_SCALE = 1.30;
const vec3 HAIR = vec3(0.30, 0.18, 0.14);
const float FRAME_W = 0.030;

// 珠を連ねて彫った金の額縁の柱
void gilt_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + 0.012 + f.pad && f.ay <= POST_H + f.pad) {
		float y = (fract(f.p.y / 0.07) - 0.5) * 0.07;
		float bead = length(vec2(lx * 0.8, y)) - 0.050;
		float d = max(min(abs(lx) - (POST_R - 0.010), bead), f.ay - POST_H);
		vec3 n = normalize(vec3(clamp(lx / POST_R, -1.0, 1.0), y / 0.035 * 0.6, 0.7));
		part(acc, d, ink_of(GILT), shade_mat(GILT, n, 1.0, 1.0, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), GILT, 1.0);
}

// 絵の具の跡が残る画布を巻いた柱
void canvas_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float weave = 0.94 + 0.06 * step(0.5, fract((lx + f.p.y) / 0.018));
		vec3 col = LINEN * weave;
		float wrap = cov(abs(fract((f.p.y - lx * 0.9) / 0.15) - 0.5) * 0.15 - 0.004, f.px);
		col = mix(col, LINEN * 0.72, wrap);
		vec2 cell = floor(vec2(0.0, f.p.y) / 0.11);
		vec2 h = hash22(cell);
		vec2 c = vec2((h.x - 0.5) * 0.05, (cell.y + 0.5) * 0.11);
		float dab = cov(sd_ellipse(vec2(lx, f.p.y) - c, vec2(0.024, 0.014)), f.px);
		col = mix(col, h.y > 0.5 ? PAINT_RED : PAINT_BLUE, dab * step(0.35, h.y));
		part(acc, d, ink_of(LINEN), shade_mat(col, n, 0.0, 0.4, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), CANVAS_GROUND, 0.0);
	draw_band(acc, f, vec2(cx, f.side * 0.13), vec2(0.072, 0.020), GILT, 1.0);
}

void portrait_slab(inout vec4 acc, Px f, float cy) {
	mirror_slab(acc, f, cy, SLAB_HALF, GILT, 1.0, LINEN, 0.0);
}

// 四隅を飾った金の額縁と、深い緑の地に描いた生成りの横顔の胸像
void framed_portrait(inout vec4 acc, Px f) {
	vec2 c = f.p - FRAME;
	if (abs(c.x) > FRAME_HALF.x + 0.05 || abs(c.y) > FRAME_HALF.y + 0.05) {
		return;
	}
	float outer = sd_round_box(c, FRAME_HALF, 0.010);
	vec2 inner_half = FRAME_HALF - FRAME_W;
	float inner = sd_round_box(c, inner_half, 0.004);
	float edge = clamp(-outer / FRAME_W, 0.0, 1.0);
	vec2 dir = abs(c.x) / FRAME_HALF.x > abs(c.y) / FRAME_HALF.y ? vec2(sign(c.x), 0.0) : vec2(0.0, sign(c.y));
	vec3 n = normalize(vec3(dir * (1.0 - 2.0 * edge) * 0.7, 0.7));
	part(acc, outer, ink_of(GILT), shade_mat(GILT, n, 1.0, 1.0, 1.0), f.ow, f.px);
	over(acc, ink_of(GILT), cov(abs(inner) - 0.004, f.px));
	vec3 ground = CANVAS_GROUND * (1.0 + 0.25 * c.y / inner_half.y);
	over(acc, ground, cov(inner, f.px));
	vec2 b = (c - vec2(-0.016, -0.004)) / SITTER_SCALE;
	float head = sd_ellipse(b - vec2(0.0, 0.020), vec2(0.036, 0.040));
	float nose = sd_ellipse(rot(b - vec2(0.036, 0.016), 0.5), vec2(0.012, 0.008));
	float neck = sd_round_box(b - vec2(-0.004, -0.024), vec2(0.016, 0.020), 0.004);
	float bust = sd_ellipse(b - vec2(-0.008, -0.074), vec2(0.078, 0.044));
	float hair = sd_ellipse(b - vec2(-0.014, 0.034), vec2(0.034, 0.034));
	float sitter = min(min(head, nose), min(neck, bust)) * SITTER_SCALE;
	hair *= SITTER_SCALE;
	bust *= SITTER_SCALE;
	float clip = cov(inner, f.px);
	over(acc, ink_of(SITTER), cov(sitter - 0.006, f.px) * clip);
	over(acc, SITTER, cov(sitter, f.px) * clip);
	over(acc, HAIR, cov(max(hair, -(b.x + 0.002 - b.y * 0.3) * SITTER_SCALE), f.px) * clip);
	over(acc, PAINT_RED, cov(max(bust, (b.y + 0.060) * SITTER_SCALE), f.px) * clip);
	for (int k = 0; k < 4; k++) {
		vec2 corner = vec2(k % 2 == 0 ? -1.0 : 1.0, k < 2 ? -1.0 : 1.0) * (FRAME_HALF - FRAME_W * 0.5);
		draw_ball(acc, f, FRAME + corner, 0.024, GILT, 1.0);
	}
}

void art_back(inout vec4 acc, Px f) {
	vec2 d = vec2(f.p.x * 1.0, f.p.y - 1.29);
	add_light(acc, vec3(1.0, 0.78, 0.36), exp(-dot(d, d) / 0.016) * 0.20 * canvas_window(f.p));
}

void art_frame(inout vec4 acc, Px f) {
	gilt_post(acc, f, -POST_X);
	canvas_post(acc, f, POST_X);
	draw_collars(acc, f, GILT, 1.0);
	portrait_slab(acc, f, f.side * PLATE_Y);
	if (f.p.y > PLATE_Y) {
		framed_portrait(acc, f);
	}
}

#include "res://resources/shaders/hourglass/art_main.gdshaderinc"
