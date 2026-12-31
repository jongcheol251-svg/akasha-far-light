shader_type spatial;
// 육등분 회전 폭발의 바닥: 지금 터질 조각은 가운데에서 바깥으로 차오르고, 다음 조각은 옅게 보인다. 화살 무늬가 도는 쪽으로 흐른다
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
global uniform float dot_grid;
uniform vec4 tint : source_color = vec4(0.65, 0.2, 1.0, 1.0);
uniform vec2 middle = vec2(0.0);
uniform float base = 0.0;
uniform float way = 1.0;
uniform int now = 0;
uniform int last = 6;
uniform float progress = 0.0;
uniform bool pair = false;
uniform float hot = 0.0;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float grid = max(dot_grid, 16.0);
	vec2 p = (floor(world.xz * grid) + 0.5) / grid - middle;
	float far = length(p);
	float part = mod((atan(p.x, p.y) - base) * way, TAU) / (TAU / 6.0);
	float inside = fract(part);
	int gap = int(mod(floor(part) - float(now) + 12.0, 6.0));
	if (pair && gap >= 3) { gap -= 3; }
	float edge = min(inside, 1.0 - inside) * far * (TAU / 6.0);
	float line = 1.0 - smoothstep(0.05, 0.12, edge);
	vec3 color = tint.rgb;
	float alpha = 0.05;
	if (gap == 0) {
		float fill = step(far, progress * 24.0);
		float blink = step(0.7, progress) * step(0.5, fract(TIME * 8.0));
		alpha = 0.26 + 0.24 * fill + 0.12 * blink;
		color = mix(color, vec3(1.0, 0.85, 0.5), 0.35 * fill * progress + 0.25 * blink);
		color = mix(color, vec3(1.0), 0.55 * hot);
		alpha += 0.2 * hot;
	} else if (gap == 1 && last >= 1) {
		alpha = 0.16;
	}
	// 도는 쪽을 가리키는 화살 무늬
	float ring = mod(far, 4.0);
	float bend = abs(ring - 2.0) * 0.5;
	float flow = fract(part * 2.0 + bend * 2.4 / max(far * 0.35, 1.0) - TIME * 0.9);
	float arrow = step(flow, 0.1) * step(abs(ring - 2.0), 0.7) * step(2.0, far);
	color = mix(color, vec3(1.0, 0.9, 0.6), max(line * 0.8, arrow * 0.8));
	alpha = max(alpha, max(line * 0.8, arrow * 0.5));
	ALBEDO = color;
	ALPHA = clamp(alpha, 0.0, 0.85);
}
