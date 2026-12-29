shader_type canvas_item;
// 渦を巻く砂の柱(`SandWhirl`)。追加の値: x=高さ(0〜1) y=回り始めの角度(0〜1) z=半径のばらつき w=粒の大きさ

uniform float clock = 0.0;
uniform float rise = 1.0;
uniform float fade = 1.0;
uniform float height = 130.0;
// 底と頂の半径
uniform vec2 waist = vec2(9.0, 42.0);
uniform float spin = 13.0;
const float FLAT = 0.30;
const float SWAY = 9.0;
const float STREAK = 1.5;

void vertex() {
	vec4 more = INSTANCE_CUSTOM;
	float h = more.x;
	float angle = TAU * more.y + clock * spin / (0.55 + h);
	float r = mix(waist.x, waist.y, h * h) * more.z;
	vec2 at = vec2(cos(angle), sin(angle) * FLAT) * r;
	at += vec2(sin(clock * 9.0 + h * 4.0) * SWAY * h, -height * h * rise);
	// 進む向き(横)へ伸びた粒にする
	float side = abs(sin(angle));
	VERTEX = vec2(VERTEX.x * more.w * (1.0 + STREAK * side), VERTEX.y * more.w) + at;
	// 向こう側の粒は暗く沈める
	COLOR.rgb *= sin(angle) > 0.0 ? 1.0 : 0.66;
	COLOR.a *= fade * min(rise * 3.0 - h * 2.0, 1.0);
}
