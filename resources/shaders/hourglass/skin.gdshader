shader_type canvas_item;
// 全カード共通の仕上げ(Architecture.md 10.19節)。器の部品の面へ、粒・日の当たり・足元の陰・上の縁に積もった砂を乗せる。
// 部品の絵は乗算済みアルファで受け取る(HourglassForms.layer())。
uniform vec3 dust = vec3(0.95, 0.78, 0.5);
uniform vec3 deep = vec3(0.12, 0.06, 0.14);
uniform float dusty = 1.0;
uniform float flash = 0.0;
// 手前の部品とガラス(後ろの面へ落とす影の元)
uniform sampler2D over_tex : filter_linear;
uniform float over = 0.0;
// xy=首の位置 zw=影の大きさ
uniform vec4 glass_at = vec4(0.0);
// 0=立っている 1=砂に崩れきった
uniform float crumble = 0.0;
uniform vec3 crumble_to = vec3(0.9, 0.7, 0.3);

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

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec2 p = UV * vec2(440.0, 560.0);
	vec3 c = t.rgb / max(t.a, 0.004);
	float n = noise(p * 0.028) * 0.6 + noise(p * 0.09) * 0.4;
	c *= 0.93 + 0.14 * n;
	c *= 1.0 + 0.09 * (hash(floor(p * 0.8)) - 0.5);
	c = mix(c, c * 1.10 + 0.02, smoothstep(0.55, 0.0, UV.y));
	c = mix(c, mix(c * c, deep, 0.25), 0.42 * smoothstep(0.60, 1.0, UV.y));
	// 手前の部品とガラスが、後ろの面へ影を落とす
	if (over > 0.0) {
		float sh = 0.0;
		for (int i = 0; i < 5; i++) {
			vec2 o = vec2(7.0 + 3.5 * float(i), 9.0 + 4.5 * float(i)) / vec2(440.0, 560.0);
			sh += texture(over_tex, UV - o).a * (1.0 - float(i) * 0.15);
		}
		vec2 q = (p - vec2(220.0, 0.0) - glass_at.xy - vec2(16.0, 14.0)) / glass_at.zw;
		float gs = smoothstep(1.25, 0.75, length(q * vec2(1.0, 0.92)));
		c = mix(c, mix(c * c, deep, 0.45), clamp(0.16 * sh + 0.30 * gs, 0.0, 0.62));
	}
	// 上を向いた縁に砂が積もる
	float up = texture(TEXTURE, UV - vec2(0.0, (5.0 + 7.0 * noise(vec2(p.x * 0.05, 3.0))) / 560.0)).a;
	c = mix(c, dust, dusty * 0.62 * (1.0 - smoothstep(0.1, 0.6, up)));
	c = mix(c, vec3(1.0), flash);
	float a = t.a;
	if (crumble > 0.0) {
		float k = UV.y + 0.16 * (n - 0.5) + 0.05 * hash(floor(p * 0.4));
		float gone = crumble * 1.25 - 0.1;
		c = mix(c, crumble_to, smoothstep(gone + 0.16, gone + 0.02, k));
		a *= step(gone, k);
	}
	COLOR = vec4(c, a) * tint_all;
}
