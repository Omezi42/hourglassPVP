shader_type canvas_item;
// 砂術の模様を、盤面の砂へ寝かせて刻む(GameDesign.md 9章「紋章の出どころ」)。
// 現れるときは中心から外へ、消えるときは回りながら外から崩れる。
uniform sampler2D sdf : filter_linear;
uniform float show = 0.0;
uniform float turn = 0.0;
uniform vec3 hi : source_color;
uniform vec3 low : source_color;

const vec2 PLAN = vec2(440.0, 560.0);
const vec3 SUN = vec3(-0.58, -0.62, 0.62);
const float RADIUS = 235.0;

float distance_to_mark(vec2 p) {
	float c = cos(turn);
	float s = sin(turn);
	p = vec2(c * p.x - s * p.y, s * p.x + c * p.y);
	vec2 uv = p / PLAN + vec2(0.5, 0.382);
	vec2 o = max(abs(uv - 0.5) - 0.497, 0.0) * PLAN;
	return (texture(sdf, clamp(uv, vec2(0.003), vec2(0.997))).r * 255.0 - 128.0) * 1.333 + length(o);
}

float height(vec2 p) {
	float e = distance_to_mark(p);
	float rake = pow(0.5 + 0.5 * cos(e * 6.2832 / 26.0), 1.5) * 6.0;
	return rake * smoothstep(2.0, 12.0, e) * smoothstep(150.0, 40.0, e) + 18.0 * smoothstep(5.0, -12.0, e);
}

void fragment() {
	vec2 p = (UV - 0.5) * RADIUS * 2.0;
	float r = length(p) / RADIUS;
	vec2 e = vec2(3.0, 0.0);
	vec2 g = vec2(height(p + e.xy) - height(p - e.xy), height(p + e.yx) - height(p - e.yx)) / 6.0;
	float lit = dot(normalize(vec3(-g, 1.0)), normalize(SUN)) - 0.59;
	float inside = smoothstep(4.0, -4.0, distance_to_mark(p));
	vec3 c = mix(lit > 0.0 ? hi : low, hi, inside * 0.4);
	float a = clamp(abs(lit) * 1.7 + inside * 0.35, 0.0, 0.92) * 0.78;
	float reveal = smoothstep(0.0, 0.25, show * 1.25 - r);
	COLOR = vec4(c, a * reveal * smoothstep(1.0, 0.82, r));
}
