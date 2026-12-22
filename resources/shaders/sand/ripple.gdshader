shader_type canvas_item;
// 足元に広がる砂の波紋。3重の輪が外へ広がりながら薄れる(Architecture.md 10.24節)。

uniform vec4 dark : source_color;
uniform vec4 lit : source_color;
// 0〜1
uniform float progress = 0.0;
// 1 なら外から足元へ縮む
uniform float inward = 0.0;
// 描く矩形の大きさ(画素)
uniform vec2 box = vec2(200.0, 60.0);
const float FLAT = 0.26;
varying vec4 tint;

float ring(vec2 p, float radius, float width) {
	// 縦につぶれた輪。線の太さは、つぶれた向きでも同じに見えるようにする
	float d = length(vec2(p.x, p.y / FLAT));
	float slope = length(vec2(p.x, p.y / (FLAT * FLAT))) / max(d, 0.001);
	return smoothstep(width * 0.5 + 0.8, width * 0.5 - 0.4, abs(d - radius) / slope);
}

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 p = (UV - 0.5) * box;
	float reach = box.x * 0.5 - 4.0;
	float t = mix(progress, 1.0 - progress, inward);
	float open = mix(0.25, 1.0, 1.0 - pow(1.0 - t, 3.0)) * reach;
	float fade = mix(1.0 - progress, sin(progress * 3.14159), inward);
	float d = 0.0;
	float l = 0.0;
	for (int i = 0; i < 3; i++) {
		float r = open * (1.0 - float(i) * 0.22);
		d = max(d, ring(p - vec2(0.0, 1.5), r, 2.5));
		l = max(l, ring(p, r, 1.8));
	}
	float da = d * 0.55 * fade * dark.a;
	float la = l * 0.80 * fade * lit.a;
	float a = la + da * (1.0 - la);
	COLOR = vec4((lit.rgb * la + dark.rgb * da * (1.0 - la)) / max(a, 0.001), a) * tint;
}
