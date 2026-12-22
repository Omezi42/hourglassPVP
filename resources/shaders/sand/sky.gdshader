shader_type canvas_item;
// 空・日・遠くの砂丘(Architecture.md 10.24節)。
#include "res://resources/shaders/sand/sand_lib.gdshaderinc"

uniform vec4 box = vec4(0.0, 0.0, 1280.0, 720.0);
uniform vec3 sky_top : source_color;
uniform vec3 sky_low : source_color;
uniform vec3 haze : source_color;
uniform vec3 far_lit : source_color;
uniform vec3 far_shade : source_color;
uniform vec3 mid_lit : source_color;
uniform vec3 mid_shade : source_color;
uniform vec3 sand_hi : source_color;
uniform vec3 sand_low : source_color;
uniform vec3 disc_color : source_color;
uniform vec2 disc_at = vec2(236.0, 300.0);
uniform float disc_r = 190.0;
// 円の中の砂の高さ(1で満ちる)。負なら使わない
uniform float disc_fill = -1.0;
uniform float horizon = 440.0;
// 砂丘 xy=頂 z=左の傾き w=右の傾き
uniform vec4 dune_a = vec4(930.0, 360.0, 0.20, 0.24);
uniform vec4 dune_b = vec4(420.0, 392.0, 0.17, 0.13);
uniform vec4 dune_c = vec4(1130.0, 418.0, 0.10, 0.2);
uniform float scale = 1.0;

// 頂の近くは丸めず、裾へ向かって緩む
float dune_y(float x, vec4 d) {
	float dx = x - d.x;
	float s = dx < 0.0 ? d.z : d.w;
	float a = abs(dx);
	return d.y + s * a * (1.0 - 0.28 * smoothstep(0.0, 620.0 * scale, a)) + 5.0 * scale * (vnoise(vec2(x * 0.006 / scale, d.x)) - 0.5);
}

vec4 dune(vec2 p, vec4 d, vec3 lit, vec3 shade) {
	float y = dune_y(p.x, d);
	float cover = smoothstep(-0.8, 0.8, p.y - y);
	float t = p.y - d.y;
	float edge = d.x + t * 0.95 + 26.0 * scale * sin(t * 0.026 / scale + d.x) * smoothstep(0.0, 60.0 * scale, t);
	float side = smoothstep(-1.2, 1.2 + t * 0.10, p.x - edge);
	float depth = clamp((p.y - y) / (150.0 * scale), 0.0, 1.0);
	vec3 l = mix(lit, mix(lit, shade, 0.55), depth);
	vec3 s = mix(shade, mix(shade, lit, 0.35), depth);
	return vec4(mix(l, s, side) * (1.0 + 0.045 * grain(p)), cover);
}

void fragment() {
	vec2 p = box.xy + UV * box.zw;
	vec3 c = mix(sky_top, sky_low, pow(clamp(p.y / horizon, 0.0, 1.0), 1.55));
	if (disc_r > 0.0) {
		float d = length(p - disc_at);
		c = mix(c, haze, 0.55 * exp(-pow(d / (disc_r * 2.1), 2.0)));
		vec3 dc = mix(disc_color, sky_low, 0.72 * smoothstep(-disc_r, disc_r, p.y - disc_at.y));
		if (disc_fill >= 0.0) {
			float lv = disc_at.y + disc_r * (1.0 - 2.0 * disc_fill) + 5.0 * sin(p.x * 0.03);
			vec3 full = mix(sand_hi, sand_low, clamp((p.y - lv) / (disc_r * 1.6), 0.0, 1.0)) * (1.0 + 0.10 * grain(p));
			dc = mix(mix(sky_low, disc_color, 0.20), full, smoothstep(-0.8, 0.8, p.y - lv));
		}
		c = mix(c, dc, smoothstep(1.0, -1.0, d - disc_r));
	}
	// 空の階調に縞が出ないように散らす
	c += (hash(p) - 0.5) / 160.0;
	vec4 a = dune(p, dune_a, far_lit, far_shade);
	c = mix(c, a.rgb, a.a);
	vec4 b = dune(p, dune_b, mix(far_lit, mid_lit, 0.45), mix(far_shade, mid_shade, 0.45));
	c = mix(c, b.rgb, b.a);
	vec4 e = dune(p, dune_c, mid_lit, mid_shade);
	COLOR = vec4(mix(c, e.rgb, e.a), 1.0);
}
