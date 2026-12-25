shader_type spatial;
// 아키츠의 운반대: 어두운 철판 위로 화살 무늬가 흐른다
render_mode unshaded, cull_disabled, shadows_disabled;
global uniform float dot_grid;
uniform vec2 size = vec2(6.0, 2.0);
uniform float drift = 0.0;
uniform float sign = 1.0;
uniform float on = 1.0;

void fragment() {
	float grid = max(dot_grid, 8.0);
	vec2 p = (UV - 0.5) * size;
	p = (floor(p * grid) + 0.5) / grid;
	float rail = size.y * 0.5 - abs(p.y);
	vec3 color = vec3(0.045, 0.04, 0.055);
	float slat = fract((p.x - drift) * 1.6);
	color += vec3(0.03) * step(0.86, slat);
	float arrow = fract((p.x - drift + sign * abs(p.y) * 0.8) / 1.5);
	if (arrow > 0.4 && arrow < 0.62 && rail > 0.3) {
		color = mix(color, vec3(1.0, 0.55, 0.16), 0.75 * on);
	}
	if (rail < 0.18) {
		color = fract(p.x * 1.2) > 0.5 ? vec3(0.62, 0.48, 0.12) : vec3(0.07, 0.06, 0.07);
	}
	ALBEDO = color;
}
