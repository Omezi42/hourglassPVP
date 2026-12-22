shader_type canvas_item;
// 全カード共通のガラスと砂(Architecture.md 10.19節)。ガラスの形は半分の幅の並びと首の位置・部屋の高さで受け取る。
// 座標は器の設計図(横440 x 縦560、x の中央が 0)。

// 首から部屋の端までの半分の幅(HourglassFormData.glass_widths)
uniform float widths[49];
uniform vec2 neck = vec2(0.0, 300.0);
uniform float room = 150.0;
// この矩形が覆う設計図の範囲(左上と大きさ)
uniform vec4 box = vec4(-220.0, 0.0, 440.0, 560.0);
uniform vec3 sand;
uniform vec3 sky;
uniform vec3 deep;
// 砂の質感(HourglassForms.KINDS の並び)
uniform int kind = 0;
// 首を落ちる筋の濃さ
uniform float flow = 0.0;
// 部屋ごとの砂。xy=重力の向き z=面の位置 w=山の傾き(HourglassSandLevels が作る)
uniform vec4 upper = vec4(0.0, 1.0, 1e5, 0.0);
uniform vec4 lower = vec4(0.0, 1.0, 1e5, 0.0);
uniform float flash = 0.0;

const int KIND_GRAIN = 1;
const int KIND_LIQUID = 2;
const int KIND_CRYSTAL = 3;
const int KIND_GLOW = 4;
const int KIND_STARDUST = 5;
const float WIDTH_STEPS = 48.0;

varying vec4 tint_all;
void vertex() {
	tint_all = COLOR;
}

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float wide(float y) {
	float u = clamp(abs(y) / room, 0.0, 1.0) * WIDTH_STEPS;
	int i = int(min(floor(u), WIDTH_STEPS - 1.0));
	return mix(widths[i], widths[i + 1], u - float(i));
}

// 砂の深さ(正なら砂の中)。式は tools/forms/build.py の _level() と対になっている
float surface(vec2 p, vec4 s) {
	float side = dot(p, vec2(-s.y, s.x));
	return dot(p, s.xy) - s.w * (sqrt(side * side + 60.0) - 7.7) - s.z;
}

vec3 sand_color(vec2 p, float depth, float u, vec3 lit, vec3 mid, vec3 shade, float px) {
	float cut = smoothstep(-0.04, 0.04, u - 0.24 - 0.10 * sin(p.y * 0.05));
	vec3 c = mix(mid, shade, cut);
	c = mix(c, shade, 0.35 * smoothstep(20.0, 150.0, depth));
	float fine = smoothstep(2.2, 0.8, px);
	if (kind == KIND_LIQUID) { // 液
		float wave = 5.0 + 3.0 * sin(p.x * 0.09 + TIME * 2.0);
		c = mix(c, lit, 0.55 * smoothstep(1.2, 0.0, abs(depth - wave - 7.0) - 2.0));
		vec2 cell = floor(p / 26.0);
		float r = 2.0 + 3.0 * hash(cell + 9.0);
		float d = abs(length(p - (cell + 0.3 + 0.4 * hash(cell)) * 26.0) - r);
		c = mix(c, lit, step(0.62, hash(cell + 5.0)) * smoothstep(1.6, 0.4, d) * 0.8);
	} else if (kind == KIND_CRYSTAL) { // 結晶
		vec2 g = p / 21.0;
		vec2 gi = floor(g);
		float d1 = 9.0;
		float d2 = 9.0;
		vec2 near = vec2(0.0);
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec2 o = gi + vec2(float(x), float(y));
				float d = length(g - o - vec2(hash(o), hash(o + 7.7)));
				if (d < d1) { d2 = d1; d1 = d; near = o; } else if (d < d2) { d2 = d; }
			}
		}
		float f = hash(near + 2.0);
		c = mix(f > 0.66 ? lit : mid, shade, f < 0.33 ? 0.9 : cut * 0.4);
		c = mix(c, lit, 0.7 * smoothstep(0.09, 0.03, d2 - d1));
	} else if (kind == KIND_STARDUST) { // 星屑
		c = mix(c, deep, 0.42);
		vec2 cell = floor(p / 9.0);
		float d = length(p - (cell + 0.2 + 0.6 * vec2(hash(cell), hash(cell + 3.0))) * 9.0);
		c = mix(c, vec3(1.0, 0.97, 0.88), step(0.68, hash(cell + 4.0)) * smoothstep(1.9, 0.5, d));
	} else {
		float size = kind == KIND_GRAIN ? 6.0 : 3.0;
		float n = hash(floor(p / size) + 1.0);
		c = mix(c, n > 0.5 ? lit : shade, (kind == KIND_GRAIN ? 0.55 : 0.20) * abs(n - 0.5) * 2.0 * mix(0.45, 1.0, fine));
		if (kind == KIND_GLOW) {
			c = mix(c, lit, 0.40 + 0.12 * sin(TIME * 2.0));
		}
	}
	c = mix(c, lit, 0.85 * smoothstep(9.0, 6.0, depth + 3.0 * u));
	return c;
}

void fragment() {
	vec2 p = box.xy + UV * box.zw - neck;
	float px = max(length(vec2(dFdx(p.x), dFdy(p.x))), 0.0001);
	float r = wide(p.y);
	float slope = (wide(abs(p.y) + 2.0) - wide(abs(p.y) - 2.0)) / 4.0;
	float n = sqrt(1.0 + slope * slope);
	float d = max((abs(p.x) - r) / n, abs(p.y) - room);
	float cover = clamp(0.5 - d / px, 0.0, 1.0);
	float ink = clamp(0.5 - (d - 5.0) / px, 0.0, 1.0);
	if (ink <= 0.0) {
		discard;
	}
	vec3 lit = mix(sand, vec3(1.0, 0.97, 0.88), 0.48);
	vec3 mid = sand;
	vec3 shade = mix(sand * sand, deep, 0.22) * 0.92;
	// 光はいつも画面の左上から来る。ガラスが傾いても、重力の向きから画面の左右と上下を出して当てる
	vec2 local = vec2(p.x / max(r, 1.0), p.y / room);
	vec2 g = upper.xy;
	float u = local.x * g.y - local.y * g.x;
	float down = dot(local, g);
	float way = g.y < 0.0 ? -1.0 : 1.0;
	// 中の空気: 奥は暗く、右下から光が抜ける
	vec3 c = mix(deep * 1.05, mix(deep, sky, 0.50), smoothstep(-0.2, 1.0, u * 0.7 + down * 0.25));
	float a = 0.80;
	float inner = (abs(p.x) - r + 7.0) / n;
	float in_cov = clamp(0.5 - inner / px, 0.0, 1.0);
	float depth = p.y < 0.0 ? surface(p, upper) : surface(p, lower);
	float on = clamp(0.5 + depth / px, 0.0, 1.0) * in_cov;
	vec3 sc = sand_color(p, depth, u, lit, mid, shade, px);
	c = mix(c, sc, on);
	a = mix(a, 1.0, on);
	if (kind == KIND_GLOW) { // 光る砂は、まわりの空気も照らす
		c = mix(c, sand, (1.0 - on) * 0.45 * exp(min(depth, 0.0) / 34.0));
	}
	// 落ちる筋
	float run = flow * step(0.0, p.y + 3.0) * step(depth, 0.0) * step(0.3, hash(vec2(floor(p.y / 5.0 - TIME * 60.0), 3.0)) + step(p.y, 40.0));
	c = mix(c, lit, run * clamp(0.5 - (abs(p.x) - mix(3.4, 1.8, p.y / room)) / px, 0.0, 1.0));
	// 厚み
	vec3 wall = mix(mix(sky, vec3(1.0), 0.72), mix(sky, deep, 0.25), smoothstep(-0.6, 0.7, u));
	c = mix(wall, c, in_cov);
	a = mix(0.94, a, in_cov);
	// 映り込みは、左に1本の硬い帯と右に細い線。横倒しのあいだは消える
	float v = abs(p.y) / room;
	float across = p.x * way;
	bool top = p.y * way < 0.0;
	float upright = smoothstep(0.0, 0.6, abs(g.y));
	float bandy = smoothstep(0.27, 0.31, v) * smoothstep(0.90, 0.86, v);
	float band = clamp(0.5 - (abs(across + r * 0.66) - r * 0.085) / px, 0.0, 1.0) * bandy * upright;
	float gap = 1.0 - clamp(0.5 - (abs(v - (top ? 0.52 : 0.70)) * room - 4.0) / px, 0.0, 1.0);
	c = mix(c, vec3(1.0), band * gap * (top ? 0.62 : 0.42));
	float hair = clamp(0.5 - (abs(across - r * 0.80) - 1.6) / px, 0.0, 1.0) * upright * smoothstep(0.42, 0.48, v) * smoothstep(0.86, 0.80, v);
	c = mix(c, vec3(1.0), hair * 0.45);
	c = mix(c, vec3(1.0), flash);
	vec3 edge = deep * 0.55;
	COLOR = vec4(mix(edge, c, cover), max(ink * 0.92, cover * a) * mix(1.0, a, cover)) * tint_all;
}
