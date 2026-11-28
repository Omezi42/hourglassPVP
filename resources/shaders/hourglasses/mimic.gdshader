shader_type canvas_item;
// 化け箱(ミミック)。GameDesign.md 9章 / Architecture.md 10.19節。
// 柱は鉄の帯と鋲で締めた古い樫の柱と、金貨を積み上げた柱。板は樫と金貨の金を継いだ板に銀縁の鏡の帯。
// 天板の上に、鉄の帯と金の錠を付けた宝箱が蓋を開け、白い牙の並ぶ口から紅い舌を垂らし、暗がりで黄色い目が光る。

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

const vec3 OAK_DARK = vec3(0.46, 0.30, 0.18);
const vec3 IRON = vec3(0.34, 0.33, 0.36);
const vec3 COIN = vec3(0.98, 0.76, 0.28);
const vec3 FANG = vec3(0.98, 0.96, 0.88);
const vec3 TONGUE = vec3(0.90, 0.28, 0.40);
const vec3 MAW = vec3(0.10, 0.05, 0.08);
const vec3 EYE_GLOW = vec3(1.0, 0.92, 0.30);
const vec2 SLAB_HALF = vec2(0.82, 0.088);
const float POST_R = 0.056;
const vec2 CHEST = vec2(0.0, 1.220);
const vec2 CHEST_HALF = vec2(0.230, 0.034);
const float LID_Y = 1.336;
const float LID_TILT = 0.0;
const float LID_H = 0.046;

// 鉄の帯と鋲で締めた古い樫の柱
void oak_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + f.pad && f.ay <= POST_H + f.pad) {
		float d = max(abs(lx) - POST_R, f.ay - POST_H);
		vec3 n = lathe_normal(clamp(lx / POST_R, -1.0, 1.0), 0.0);
		float grain = 0.86 + 0.18 * vnoise(vec2(lx * 70.0, f.p.y * 6.0));
		float band_y = (fract(f.p.y / 0.26) - 0.5) * 0.26;
		float band = cov(abs(band_y) - 0.018, f.px);
		vec3 col = mix(OAK_DARK * grain, IRON, band);
		part(acc, d, ink_of(OAK_DARK), shade_mat(col, n, band, 0.6, f.ao), f.ow, f.px);
		float rivet = length(vec2(lx, band_y)) - 0.010;
		over(acc, IRON * 1.5, cov(rivet, f.px) * step(abs(lx), POST_R));
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), IRON, 1.0);
}

// 金貨を積み上げた柱。1枚ずつ縁の溝と影を付ける
void coin_post(inout vec4 acc, Px f, float cx) {
	float lx = f.p.x - cx;
	if (abs(lx) <= POST_R + 0.008 + f.pad && f.ay <= POST_H + f.pad) {
		float y = fract(f.p.y / 0.036);
		float wobble = 0.006 * (hash21(vec2(floor(f.p.y / 0.036), 3.0)) - 0.5);
		float d = max(abs(lx - wobble) - POST_R, f.ay - POST_H);
		vec3 n = normalize(vec3(clamp((lx - wobble) / POST_R, -1.0, 1.0), (y - 0.5) * 1.2, 0.7));
		vec3 col = COIN * mix(0.72, 1.0, smoothstep(0.0, 0.25, y));
		part(acc, d, ink_of(COIN), shade_mat(col, n, 1.0, 1.0, f.ao), f.ow, f.px);
		over(acc, ink_of(COIN), cov(abs(y - 0.02) * 0.036 - 0.0016, f.px) * step(abs(lx - wobble), POST_R));
	}
	draw_band(acc, f, vec2(cx, f.side * 0.955), vec2(0.088, 0.032), OAK_DARK, 0.0);
}

void mimic_slab(inout vec4 acc, Px f, float cy) {
	mirror_slab(acc, f, cy, SLAB_HALF, OAK_DARK, 0.0, COIN, 1.0);
}

// 牙の列。y0 から dir(上へ+1 / 下へ-1)へ伸びる三角を count 本並べる
float fangs(vec2 p, float y0, float dir, float half_w, float h, float count) {
	float pitch = half_w * 2.0 / count;
	float u = (fract((p.x + half_w) / pitch) - 0.5) * pitch;
	float v = (p.y - y0) * dir;
	float tri = max(abs(u) * h / (pitch * 0.36) + v - h, -v);
	return max(tri, abs(p.x) - half_w);
}

void mimic_chest(inout vec4 acc, Px f) {
	vec2 q = f.p;
	if (abs(q.x) > CHEST_HALF.x + 0.06 || q.y < PLATE_Y + 0.07) {
		return;
	}
	float top = CHEST.y + CHEST_HALF.y;
	vec2 hinge = vec2(CHEST_HALF.x, LID_Y);
	vec2 r = rot(q - hinge, LID_TILT) + hinge;
	vec2 lc = r - vec2(0.0, LID_Y);
	float maw = max(abs(q.x) - CHEST_HALF.x + 0.016, max(top - 0.006 - q.y, lc.y + 0.004));
	part(acc, maw, MAW, MAW, f.ow, f.px);
	vec2 em = vec2(abs(q.x), q.y) - vec2(0.150, LID_Y - 0.022);
	float eye = sd_ellipse(rot(em, 0.30), vec2(0.028, 0.012));
	add_light(acc, EYE_GLOW, cov(eye - 0.010, f.px) * 0.35 * cov(maw, f.px));
	over(acc, EYE_GLOW, cov(eye, f.px));
	over(acc, MAW, cov(sd_ellipse(em, vec2(0.005, 0.010)), f.px));
	float lower = fangs(q, top + 0.006, 1.0, CHEST_HALF.x - 0.040, 0.036, 4.0);
	float upper = fangs(r, LID_Y - 0.004, -1.0, 0.100, 0.034, 3.0);
	part(acc, min(lower, upper), ink_of(FANG), FANG, f.ow * 0.6, f.px);
	float lid = max(sd_ellipse(lc, vec2(CHEST_HALF.x, LID_H)), -lc.y);
	lid = min(lid, sd_round_box(lc - vec2(0.0, 0.008), vec2(CHEST_HALF.x, 0.012), 0.004));
	vec3 ln = normalize(vec3(lc.x / CHEST_HALF.x * 0.5, lc.y / LID_H * 0.8, 0.6));
	float lid_band = cov(abs(abs(lc.x) - 0.120) - 0.017, f.px);
	part(acc, lid, ink_of(OAK_DARK), shade_mat(mix(OAK_DARK, IRON, lid_band), ln, lid_band, 0.7, 1.0), f.ow, f.px);
	vec2 bc = q - CHEST;
	float band = cov(abs(abs(q.x) - 0.120) - 0.017, f.px);
	float body = sd_round_box(bc, CHEST_HALF, 0.008);
	vec3 bn = normalize(vec3(bc.x / CHEST_HALF.x * 0.3, bc.y / CHEST_HALF.y * 0.25, 0.8));
	vec3 wood = OAK_DARK * (0.88 + 0.16 * step(0.5, fract(bc.y / 0.034)));
	part(acc, body, ink_of(OAK_DARK), shade_mat(mix(wood, IRON, band), bn, band, 0.6, 1.0), f.ow, f.px);
	vec2 tq = q - vec2(0.050, top - 0.022);
	float tongue = max(sd_ellipse(tq, vec2(0.038, 0.050)), tq.y - 0.026);
	part(acc, tongue, ink_of(TONGUE), shade_mat(TONGUE, normalize(vec3(tq.x / 0.038 * 0.5, 0.2, 0.8)), 0.0, 1.0, 1.0), f.ow * 0.8, f.px);
	over(acc, ink_of(TONGUE), cov(abs(tq.x) - 0.003, f.px) * cov(tongue + 0.014, f.px));
	vec2 lk = q - vec2(-0.060, CHEST.y - 0.004);
	float lock_d = sd_round_box(lk, vec2(0.030, 0.032), 0.008);
	part(acc, lock_d, ink_of(COIN), shade_mat(COIN, normalize(vec3(lk / 0.03 * 0.4, 0.8)), 1.0, 1.0, 1.0), f.ow * 0.8, f.px);
	over(acc, MAW, cov(length(lk - vec2(0.0, 0.007)) - 0.009, f.px));
	over(acc, MAW, cov(sd_round_box(lk - vec2(0.0, -0.010), vec2(0.0035, 0.011), 0.002), f.px));
}

void art_back(inout vec4 acc, Px f) {
	vec2 d = vec2(f.p.x * 1.0, f.p.y - 1.28);
	add_light(acc, vec3(0.62, 1.0, 0.36), exp(-dot(d, d) / 0.016) * 0.20 * canvas_window(f.p));
}

void art_frame(inout vec4 acc, Px f) {
	oak_post(acc, f, -POST_X);
	coin_post(acc, f, POST_X);
	draw_collars(acc, f, COIN, 1.0);
	mimic_slab(acc, f, f.side * PLATE_Y);
	if (f.p.y > PLATE_Y) {
		mimic_chest(acc, f);
	}
}

#include "res://resources/shaders/hourglass/art_main.gdshaderinc"
