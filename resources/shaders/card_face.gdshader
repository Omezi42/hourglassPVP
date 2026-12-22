shader_type canvas_item;
// 札の面(GameDesign.md 9章)。器の札=その砂の世界の一場面 / 砂術の札=砂に描いた跡 / 裏=夜。
// 座標は、幅を 118 とした札の中の位置。
uniform int mode = 0;
const int MODE_SPELL = 1;
const int MODE_BACK = 2;
const int LEGENDARY = 3;
// 札の大きさ
uniform vec2 px = vec2(118.0, 162.0);
// 1が何画素か
uniform float unit = 1.0;
uniform float seed = 0.0;
uniform vec3 sky_top : source_color;
uniform vec3 sky_low : source_color;
uniform vec3 haze : source_color;
uniform vec3 far_lit : source_color;
uniform vec3 far_shade : source_color;
uniform vec3 sand_hi : source_color;
uniform vec3 sand_mid : source_color;
uniform vec3 sand_low : source_color;
uniform vec3 disc_color : source_color;
uniform vec3 plate : source_color;
// レアリティの金属。-1 は印を持たない札
uniform vec3 metal = vec3(0.86, 0.88, 0.92);
uniform int rarity = -1;
// 砂地が始まる高さ
uniform float ground = 112.0;
// 砂術の模様までの距離の絵(tools/forms/build.py の SDF_*)
uniform sampler2D sdf : filter_linear;
// 砂術の跡が風で消えていく割合
uniform float blow = 0.0;

varying vec4 tint_all;
void vertex() {
	tint_all = COLOR;
}

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float ridge(float x, float at, float y, float l, float r) {
	float d = x - at;
	return y + abs(d) * (d < 0.0 ? l : r) * (1.0 - 0.25 * smoothstep(0.0, 90.0, abs(d)));
}

vec3 grain(vec3 c, vec2 p, float k) {
	return c * (1.0 + k * (hash(floor(p * unit)) - 0.5));
}

float mark_distance(vec2 p) {
	// 設計図(440x560)を、札の絵の高さへ合わせて置く
	vec2 q = (p - vec2(59.0, 4.0)) / 0.262 + vec2(220.0, 0.0);
	vec2 uv = q / vec2(440.0, 560.0);
	float d = (texture(sdf, clamp(uv, vec2(0.003), vec2(0.997))).r * 255.0 - 128.0) * (80.0 / 120.0) * 2.0;
	vec2 o = max(abs(uv - 0.5) - 0.497, 0.0) * vec2(440.0, 560.0);
	return (d + length(o)) * 0.262;
}

float rake(vec2 p) {
	float d = mark_distance(p);
	float far = p.y * 0.9 + 3.0 * sin(p.x * 0.045 + seed) + 2.0 * noise(p * 0.05 + seed);
	float phase = mix(d, far, smoothstep(12.0, 26.0, d));
	float line = 0.5 + 0.5 * cos(phase * 6.2832 / 4.3);
	float h = pow(line, 1.6) * 0.75 * smoothstep(0.4, 2.0, d);
	h += 3.0 * smoothstep(1.0, -2.6, d);
	return h * (1.0 - blow * smoothstep(0.0, 1.0, noise(p * 0.06) + blow - 0.4));
}

void fragment() {
	vec2 p = UV * px;
	float aa = 0.7 / unit;
	vec3 c;
	if (mode == MODE_SPELL) {
		vec2 e = vec2(0.55, 0.0);
		float h = rake(p);
		vec2 g = vec2(rake(p + e.xy) - rake(p - e.xy), rake(p + e.yx) - rake(p - e.yx)) / (2.0 * e.x);
		float l = dot(normalize(vec3(-g * 0.62, 1.0)), normalize(vec3(-0.58, -0.62, 0.62)));
		float d = mark_distance(p);
		c = mix(sand_low * 0.62, sand_mid, smoothstep(0.05, 0.60, l));
		c = mix(c, sand_hi, smoothstep(0.62, 0.92, l));
		float in_mark = smoothstep(0.6, -0.8, d);
		c = mix(c, mix(sand_hi, vec3(1.0), 0.28) * mix(0.72, 1.05, smoothstep(0.2, 0.75, l)), in_mark * 0.62 * (1.0 - blow));
		// 跡のまわりは、日が当たるように明るい
		c *= mix(0.62, 1.0, smoothstep(66.0, 14.0, d));
		c = grain(c, p, 0.17);
		c = mix(c, vec3(1.0), 0.5 * step(0.996, hash(floor(p * unit * 0.8) + 9.0)));
		float foot = smoothstep(ground - 5.0, ground + 1.0, p.y + 1.4 * noise(vec2(p.x * 0.10, seed)));
		c = mix(c, grain(mix(sand_hi, sand_mid, clamp((p.y - ground) / 46.0, 0.0, 1.0)), p, 0.07), foot);
	} else if (mode == MODE_BACK) {
		float t = p.y / px.y;
		c = mix(sky_top * 0.72, sky_low, pow(t, 1.8));
		vec2 at = vec2(59.0, px.y * 0.44);
		float d = length(p - at);
		c = mix(c, haze, 0.35 * exp(-pow(d / 52.0, 2.0)));
		float lv = at.y + 3.0 + 1.3 * sin(p.x * 0.14);
		vec3 dc = mix(mix(sky_low, disc_color, 0.16), mix(sand_hi, sand_low, clamp((p.y - lv) / 40.0, 0.0, 1.0)), smoothstep(-aa, aa, p.y - lv));
		c = mix(c, grain(dc, p, 0.10), smoothstep(aa, -aa, d - 34.0));
		c = mix(c, sand_hi, smoothstep(0.55 + aa, 0.55, abs(d - 38.0)));
		float y = ridge(p.x, 78.0, px.y * 0.80, 0.22, 0.30);
		c = mix(c, mix(far_lit, far_shade, smoothstep(-1.0, 1.0, p.x - 78.0 - (p.y - px.y * 0.80) * 0.9)), smoothstep(-aa, aa, p.y - y));
		c = mix(c, vec3(1.0), 0.6 * step(0.9985, hash(floor(p * 1.4) + 3.0)) * step(p.y, px.y * 0.76) * step(38.0, d));
	} else {
		float t = clamp(p.y / ground, 0.0, 1.0);
		c = mix(sky_top, sky_low, pow(t, 1.35));
		vec2 at = vec2(59.0 + 9.0 * (hash(vec2(seed, 1.0)) - 0.5), ground * (0.47 + 0.10 * (hash(vec2(seed, 2.0)) - 0.5)));
		float R = 40.0;
		float d = length(p - at);
		c = mix(c, haze, 0.6 * exp(-pow(d / 62.0, 2.0)));
		if (rarity == LEGENDARY) { // レジェンドは日から光の筋が出る
			float a = atan(p.y - at.y, p.x - at.x);
			float ray = smoothstep(0.1, 0.9, 0.5 + 0.5 * sin(a * 11.0 + seed)) * smoothstep(95.0, 34.0, d);
			c = mix(c, metal, ray * 0.34);
		}
		vec3 dc = mix(disc_color, sky_low, 0.62 * smoothstep(-R, R * 1.1, p.y - at.y));
		c = mix(c, dc, smoothstep(aa, -aa, d - R));
		float x1 = 118.0 * (0.12 + 0.30 * hash(vec2(seed, 3.0)));
		float x2 = 118.0 * (0.72 + 0.24 * hash(vec2(seed, 4.0)));
		float y1 = ground - 26.0 - 10.0 * hash(vec2(seed, 5.0));
		float y2 = ground - 17.0 - 7.0 * hash(vec2(seed, 6.0));
		float a1 = ridge(p.x, x1, y1, 0.34, 0.27);
		float s1 = smoothstep(-1.0, 1.0, p.x - x1 - (p.y - y1) * 0.8 - 2.0 * sin(p.y * 0.2));
		c = mix(c, grain(mix(mix(far_lit, haze, 0.35), far_shade, s1), p, 0.05), smoothstep(-aa, aa, p.y - a1));
		float a2 = ridge(p.x, x2, y2, 0.20, 0.34);
		float s2 = smoothstep(-1.0, 1.0, p.x - x2 - (p.y - y2) * 0.9 - 2.0 * sin(p.y * 0.17 + 2.0));
		c = mix(c, grain(mix(mix(far_lit, sand_low, 0.45), mix(far_shade, sand_low, 0.12), s2), p, 0.06), smoothstep(-aa, aa, p.y - a2));
		float y = ground - 3.0 + 1.6 * sin(p.x * 0.055 + seed) + 1.2 * noise(vec2(p.x * 0.12, seed));
		float k = p.y - y;
		vec3 s = mix(sand_hi, sand_mid, clamp(k / (px.y - ground) * 0.95, 0.0, 1.0));
		float w = fract(k * 0.16 / (1.0 + k * 0.012) + 0.5 * noise(vec2(p.x * 0.05, k * 0.08 + seed)) + p.x * 0.006);
		s *= 1.0 - 0.05 * smoothstep(0.55, 0.95, w) * smoothstep(3.0, 10.0, k);
		vec2 sh = (p - vec2(72.0, y + 5.0)) / vec2(38.0, 5.2);
		s = mix(s, sand_low * 0.62, 0.60 * exp(-dot(sh, sh) * 1.5));
		s = grain(s, p, 0.08);
		s = mix(s, vec3(1.0), 0.30 * smoothstep(1.6, 0.0, k));
		c = mix(c, s, smoothstep(-aa, aa, k));
	}
	// 縁。内側の細い線がレアリティの金属
	vec2 q = abs(p - px * 0.5) - px * 0.5 + 5.5;
	float b = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 5.5;
	c = mix(c, plate, smoothstep(-2.0 - aa, -2.0 + aa, b));
	if (rarity >= 0) {
		float line = smoothstep(0.55 + aa, 0.55 - aa * 0.5, abs(b + 2.6));
		c = mix(c, metal * mix(1.12, 0.62, clamp((p.x + p.y) / (px.x + px.y), 0.0, 1.0)), line);
	}
	COLOR = vec4(c, smoothstep(aa, -aa, b + 0.2)) * tint_all;
}
