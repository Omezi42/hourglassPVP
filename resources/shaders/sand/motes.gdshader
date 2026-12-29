shader_type canvas_item;
// 空にまばらに舞う砂粒(Architecture.md 10.24節)。1度だけ描いた小さな四角を、頂点の計算だけで落とし続ける。
// UV = 粒の置き場所の種(0〜1)。4つの角が同じ値を持つ

uniform vec2 area = vec2(1280.0, 440.0);
const vec2 FALL = vec2(0.012, 0.034);
const float SWAY = 9.0;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	float size = hash(UV * 91.0 + 3.0);
	float phase = hash(UV * 57.0 + 11.0) * 6.2832;
	float y = fract(UV.y + TIME * mix(FALL.x, FALL.y, size));
	vec2 at = vec2(UV.x * area.x + sin(TIME * 0.7 + phase) * SWAY, y * area.y);
	VERTEX += at;
	// 地平線へ近づくほど薄れ、上の端では現れる
	float edge = smoothstep(0.0, 0.10, y) * smoothstep(1.0, 0.72, y);
	COLOR.a *= edge * mix(0.16, 0.55, size) * (0.75 + 0.25 * sin(TIME * 2.0 + phase));
}
