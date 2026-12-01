shader_type canvas_item;
// 蜃気楼(ミラージュ)。GameDesign.md 9章 / Architecture.md 10.19節。
// 柱は日に焼けた横縞の砂岩の柱と、オアシスの青い彩釉タイルを積んだ柱。板は砂岩と青タイルを継ぎ、中ほどを陽炎の金の波線が揺れて渡る。
// 天板の上に、砂丘に張った白い天幕2つと紅い小旗の陣が立ち、陽炎の帯を挟んだ上に、同じ陣が逆さまに揺らいで淡く浮かぶ(揺らいだ向こうに自分の陣が見える)。

#include "res://resources/shaders/hourglass/hourglass_lib.gdshaderinc"
#include "res://resources/shaders/hourglass/frame_parts.gdshaderinc"

// 第3弾の土台: 借り物の部材の寄せ集め。左右の柱は同じ寸法で素材が違い、板は斜めの継ぎ目で左右の部材が違う。
// 継ぎ目は金継ぎの線でふさぎ、鉄の鎹2本で留める
const vec3 KINTSUGI = vec3(1.0, 0.76, 0.24);
const vec3 STAPLE = vec3(0.32, 0.31, 0.34);
const float SEAM_X = -0.44;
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

const vec3 SANDSTONE = vec3(0.90, 0.66, 0.44);
const vec3 TILE_BLUE = vec3(0.16, 0.46, 0.74);
const vec3 TILE_WHITE = vec3(0.92, 0.94, 0.96);
const vec3 DUNE = vec3(0.96, 0.78, 0.50);
const vec3 TENT = vec3(0.98, 0.95, 0.88);
const vec3 PENNANT = vec3(0.86, 0.20, 0.22);
const vec3 HAZE = vec3(1.0, 0.86, 0.56);
const vec3 GHOST = vec3(0.70, 0.80, 1.0);
const vec2 SLAB_HALF = vec2(0.82, 0.088);
const float POST_R = 0.056;
const float HORIZON = 0.098;

// 日に焼けた横縞の砂岩の柱
void sandstone_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float strata = vnoise(vec2(lx * 6.0, f.p.y * 28.0));
		vec3 col = SANDSTONE * (0.80 + 0.30 * strata) * (0.92 + 0.12 * hash21(floor(f.p * 140.0)));
		part(acc, d, ink_of(SANDSTONE), shade_mat(col, n, 0.0, 0.3, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), SANDSTONE, 0.0);
}

// オアシスの青い彩釉タイルを積んだ柱(白い菱の文様)
void tile_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float v = fract(f.p.y / 0.11) * 0.11 - 0.055;
		float motif = sd_rhombus(vec2(lx, v), vec2(0.030, 0.034));
		vec3 col = mix(TILE_BLUE, TILE_WHITE, cov(abs(motif) - 0.005, f.px));
		col = mix(col, ink_of(TILE_BLUE), cov(abs(abs(v) - 0.055) - 0.003, f.px));
		part(acc, d, ink_of(TILE_BLUE), shade_mat(col, n, 0.0, 1.0, f.ao), f.ow, f.px);
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), TILE_BLUE, 0.0);
}

// 継ぎはぎの板に、継ぎ目と陽炎の金の波線を重ねる
float haze_slab(inout vec4 acc, Px f, float cy) {
	float d = patch_slab(acc, f, cy, SLAB_HALF, SANDSTONE, 0.0, TILE_BLUE, 0.0);
	vec2 q = vec2(f.p.x, f.p.y - cy);
	if (abs(q.x) > SLAB_HALF.x + f.pad || abs(q.y) > SLAB_HALF.y + f.pad) {
		return d;
	}
	patch_seam(acc, f, d, q);
	for (int k = 0; k < 3; k++) {
		float y = (float(k) - 1.0) * 0.030;
		float w = q.y - y - 0.010 * sin(q.x * 26.0 + float(k) * 1.7);
		float fade = 1.0 - smoothstep(0.30, 0.72, abs(q.x));
		inlay(acc, d, ink_of(HAZE), cov(abs(w) - 0.0065, f.px) * fade, f);
		inlay(acc, d, HAZE, cov(abs(w) - 0.0035, f.px) * fade, f);
	}
	return d;
}

// 天幕2つと小旗の陣(base は砂丘の上、flip が -1 なら逆さま)
float camp(vec2 c, float flip) {
	vec2 p = vec2(c.x, c.y * flip);
	float t1 = sd_tri(p, vec2(-0.150, 0.0), vec2(-0.030, 0.0), vec2(-0.090, 0.078));
	float t2 = sd_tri(p, vec2(0.020, 0.0), vec2(0.120, 0.0), vec2(0.070, 0.064));
	float pole = sd_segment(p, vec2(0.0, 0.0), vec2(0.0, 0.086)) - 0.004;
	return min(min(t1, t2), pole);
}

float camp_flag(vec2 c, float flip) {
	vec2 p = vec2(c.x, c.y * flip);
	return sd_tri(p, vec2(0.002, 0.086), vec2(0.002, 0.058), vec2(0.056, 0.074));
}

void mirage_camp(inout vec4 acc, Px f) {
	vec2 c = f.p - vec2(0.0, PLATE_Y + SLAB_HALF.y);
	if (abs(c.x) > 0.38 || c.y > 0.23 || c.y < -0.02) {
		return;
	}
	vec2 h = c - vec2(0.0, HORIZON);
	add_light(acc, HAZE, exp(-h.y * h.y / 0.0012) * exp(-h.x * h.x / 0.05) * 0.55);
	vec2 g = c - vec2(0.0, HORIZON);
	g.x += 0.010 * sin(g.y * 110.0);
	vec2 gp = vec2(g.x, 0.094 - g.y);
	float ghost = camp(gp, 1.0);
	float ghost_flag = camp_flag(gp, 1.0);
	float fade = smoothstep(0.0, 0.03, c.y - HORIZON) * 0.8;
	vec3 gcol = mix(GHOST, vec3(1.0), 0.3 * (0.5 + 0.5 * sin(g.y * 160.0)));
	over(acc, ink_of(GHOST) * 2.0, cov(ghost - 0.006, f.px) * fade * 0.6);
	over(acc, gcol, cov(ghost, f.px) * fade);
	over(acc, mix(PENNANT, GHOST, 0.4), cov(ghost_flag, f.px) * fade);
	for (int k = 0; k < 2; k++) {
		float y = HORIZON - 0.004 + float(k) * 0.012;
		float w = c.y - y - 0.004 * sin(c.x * 60.0 + float(k) * 2.0);
		add_light(acc, HAZE, cov(abs(w) - 0.0025, f.px) * (1.0 - smoothstep(0.12, 0.30, abs(c.x))) * 0.8);
	}
	float dune = c.y - 0.020 - 0.018 * cos(c.x * 9.0) + 0.012 * (c.x + 0.3);
	dune = max(dune, abs(c.x) - 0.30);
	vec3 dn = normalize(vec3(-0.15 * sin(c.x * 9.0), 0.6, 0.8));
	part(acc, max(dune, -c.y - 0.01), ink_of(DUNE), shade_mat(DUNE, dn, 0.0, 0.4, 1.0), f.ow, f.px);
	vec2 b = c - vec2(0.0, 0.016);
	float tents = camp(b, 1.0);
	vec3 tn = normalize(vec3(sign(b.x + 0.09) * 0.3, 0.4, 0.8));
	part(acc, tents, ink_of(DUNE), shade_mat(TENT, tn, 0.0, 0.6, 1.0), f.ow * 0.8, f.px);
	part(acc, camp_flag(b, 1.0), ink_of(PENNANT), shade_mat(PENNANT, vec3(0.0, 0.3, 0.95), 0.0, 0.8, 1.0), f.ow * 0.7, f.px);
	add_light(acc, vec3(1.0, 0.96, 0.86), star4(c - vec2(0.200, 0.170), 0.06) * 0.85);
}

void art_back(inout vec4 acc, Px f) {
	vec2 a = vec2(f.p.x * 0.9, f.p.y - 1.29);
	add_light(acc, vec3(1.0, 0.76, 0.52), exp(-dot(a, a) / 0.024) * 0.34 * canvas_window(f.p));
}

void art_frame(inout vec4 acc, Px f) {
	sandstone_post(acc, f, -POST_X);
	tile_post(acc, f, POST_X);
	draw_collars(acc, f, SANDSTONE, 0.0);
	haze_slab(acc, f, f.side * PLATE_Y);
	if (f.p.y > PLATE_Y) {
		mirage_camp(acc, f);
	}
}

#include "res://resources/shaders/hourglass/art_main.gdshaderinc"
