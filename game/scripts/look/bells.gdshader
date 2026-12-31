shader_type spatial;
// 신악 방울춤의 바닥: 지금 칠 곳은 차오르고, 방울이 먼저 짚어 주는 곳은 금빛으로 잠깐 빛난다.
// 0 가까운 곳, 1 먼 곳, 2 왼쪽, 3 오른쪽
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
global uniform float dot_grid;
uniform vec4 tint : source_color = vec4(0.65, 0.2, 1.0, 1.0);
uniform vec4 gold : source_color = vec4(1.0, 0.8, 0.35, 1.0);
uniform vec2 middle = vec2(0.0);
uniform float radius = 4.4;
uniform int kind = -1;
uniform float progress = 0.0;
uniform float hot = 0.0;
uniform int shown = -1;
uniform float glow = 0.0;
varying vec3 world;

float inside(int which, vec2 p) {
	if (which == 0) { return step(length(p), radius); }
	if (which == 1) { return step(radius, length(p)); }
	if (which == 2) { return step(p.x, 0.0); }
	return step(0.0, p.x);
}

float rim(int which, vec2 p) {
	return which <= 1 ? abs(length(p) - radius) : abs(p.x);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float grid = max(dot_grid, 16.0);
	vec2 p = (floor(world.xz * grid) + 0.5) / grid - middle;
	vec3 color = tint.rgb;
	float alpha = 0.0;
	if (kind >= 0 && inside(kind, p) > 0.5) {
		float reach = kind == 0 ? length(p) / radius : (kind == 1 ? (length(p) - radius) / 14.0 : abs(p.x) / 15.0);
		float fill = step(reach, progress);
		alpha = 0.2 + 0.22 * fill;
		color = mix(color, vec3(1.0, 0.8, 0.5), 0.3 * fill * progress);
		color = mix(color, vec3(1.0), 0.55 * hot);
		alpha += 0.2 * hot;
	}
	if (kind >= 0 && rim(kind, p) < 0.1) { color = vec3(1.0, 0.92, 1.0); alpha = 0.85; }
	if (shown >= 0 && inside(shown, p) > 0.5) {
		float wave = 0.65 + 0.35 * step(0.5, fract((p.x + p.y) * 0.5));
		color = mix(color, gold.rgb, glow);
		alpha = max(alpha, 0.34 * glow * wave);
	}
	if (shown >= 0 && rim(shown, p) < 0.12) { color = gold.rgb; alpha = max(alpha, 0.9 * glow); }
	ALBEDO = color;
	ALPHA = clamp(alpha, 0.0, 0.9);
}
