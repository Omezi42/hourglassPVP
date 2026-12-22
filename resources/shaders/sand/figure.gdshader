shader_type canvas_item;
// 砂粒を寄せて作る像(Architecture.md 10.10.4節)。粒の並びは `SandShape`、出し入れは `SandFigure`。
// 追加の値: xy=集まる前のずれ z=順番(0〜1) w=粒の大きさ

// 0で散っていて、1で像になる
uniform float gather = 1.0;
// 0で像のまま、1で崩れきる
uniform float loose = 0.0;
// 崩れるときに流れる向きと、落ちる量
uniform vec2 blow = vec2(0.0);
uniform float fall = 0.0;
const float LAG = 0.55;
const float SWIRL = 0.30;
const float SCATTER = 26.0;

void vertex() {
	vec4 more = INSTANCE_CUSTOM;
	float g = clamp(gather * (1.0 + LAG) - more.z * LAG, 0.0, 1.0);
	float left = pow(1.0 - g, 2.0);
	float l = clamp(loose * (1.0 + LAG) - more.z * LAG, 0.0, 1.0);
	vec2 away = more.xy / max(length(more.xy), 0.001);
	vec2 off = more.xy * left + vec2(-more.y, more.x) * SWIRL * sin(g * PI) * left;
	off += blow * l + away * SCATTER * l + vec2(0.0, fall * l * l);
	VERTEX = VERTEX * more.w * (1.0 - 0.5 * l) + off;
	COLOR.a *= min(g * 4.0, 1.0) * (1.0 - l * l);
}
