shader_type canvas_item;
render_mode skip_vertex_transform;
// 砂粒(Architecture.md 10.24節)。動きは頂点の計算だけで出すので、出した後のCPUの仕事は時計を進めるだけ。
//
// 1粒の中身は `SandGrains` が詰める。
//   飛んで落ちる粒: 原点=出た位置 X軸=速さ Y軸=(出た時刻, 重さ) / 追加=(寿命, 着地までの時間, 大きさ, 0)
//   行き先のある粒: 原点=出た位置 X軸=途中の点 Y軸=(出た時刻, かかる時間) / 追加=(行き先x, 行き先y, 大きさ, 1)

uniform float clock = 0.0;
// 層の置き場所(xy=倍率 zw=原点)。詰めた値を取り出すときに外し、描くときに掛ける
uniform vec4 place = vec4(1.0, 1.0, 0.0, 0.0);
const float DRAG = 1.6;
const float STREAK = 0.012;

vec2 flown(vec2 v0, float g, float t) {
	float k = (1.0 - exp(-DRAG * t)) / DRAG;
	return vec2(v0.x * k, v0.y * k + g / DRAG * (t - k));
}

void vertex() {
	vec2 at = (MODEL_MATRIX[3].xy - place.zw) / place.xy;
	vec2 a = MODEL_MATRIX[0].xy / place.xy;
	vec2 b = MODEL_MATRIX[1].xy / place.xy;
	vec4 more = INSTANCE_CUSTOM;
	float age = clock - b.x;
	vec2 corner = VERTEX;
	vec2 p = at;
	float alpha = 0.0;
	if (more.w < 0.5) {
		if (age >= 0.0 && age < more.x) {
			float t = min(age, more.y);
			p += flown(a, b.y, t);
			float k = clamp((more.x - age) / (more.x * 0.45), 0.0, 1.0);
			float s = more.z * (0.5 + 0.5 * k);
			// 飛んでいるあいだは進む向きへ伸びる
			vec2 v = age < more.y ? flown(a, b.y, t + 0.01) - flown(a, b.y, t) : vec2(0.0);
			vec2 tail = v * 100.0 * STREAK;
			vec2 along = normalize(tail + vec2(0.0001, 0.0));
			p += along * (corner.x * (s + length(tail))) + vec2(-along.y, along.x) * corner.y * s;
			alpha = k;
		}
	} else if (age >= 0.0 && age < b.y) {
		float t = smoothstep(0.0, 1.0, age / b.y);
		p = mix(mix(at, a, t), mix(a, more.xy, t), t) + corner * more.z;
		alpha = min(1.0, (1.0 - t) * 6.0 + 0.2);
	}
	COLOR.a *= alpha;
	VERTEX = p * place.xy + place.zw;
}
