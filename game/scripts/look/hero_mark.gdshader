shader_type spatial;
// 훈장으로 얻은 발밑의 문양. 전투의 예고와 헷갈리지 않게 가늘고 옅게 그린다
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform int look = 0;
uniform vec4 tone : source_color = vec4(1.0);
uniform vec4 spark : source_color = vec4(1.0);
uniform float power = 0.55;

float ring(float r, float at, float wide) { return smoothstep(wide, 0.0, abs(r - at)); }
float hash(float n) { return fract(sin(n * 127.1) * 43758.5); }

void fragment() {
	vec2 p = (floor((UV * 2.0 - 1.0) * 26.0) + 0.5) / 26.0;
	float r = length(p);
	float turn = atan(p.y, p.x) + TIME * (look == 2 ? 0.7 : 0.35);
	float a = 0.0;
	float b = 0.0;
	if (look == 0) {
		a = ring(r, 0.88, 0.05) + ring(r, 0.62, 0.03) * 0.7;
		float four = abs(cos(turn * 2.0));
		b = step(0.93, four) * step(r, 0.84) * step(0.3, r) + step(0.86, abs(cos(turn * 12.0))) * ring(r, 0.76, 0.06) * 0.6;
	} else if (look == 1) {
		a = ring(r, 0.86, 0.035) * 0.8;
		vec2 q = mat2(vec2(cos(TIME * 0.35), sin(TIME * 0.35)), vec2(-sin(TIME * 0.35), cos(TIME * 0.35))) * p;
		vec2 last = vec2(0.0);
		for (int i = 0; i < 7; i++) {
			float f = float(i);
			float way = f * 0.9 + hash(f) * 0.5;
			vec2 at = vec2(cos(way), sin(way)) * (0.42 + hash(f + 9.0) * 0.36);
			b += smoothstep(0.08, 0.0, length(q - at)) * 1.3;
			if (i > 0) {
				vec2 along = at - last;
				float t = clamp(dot(q - last, along) / dot(along, along), 0.0, 1.0);
				a += smoothstep(0.03, 0.0, length(q - last - along * t)) * 0.7;
			}
			last = at;
		}
	} else if (look == 3) {
		// 네 방향에서 안을 겨누는 화살촉
		a = ring(r, 0.9, 0.04) * step(0.28, abs(sin(turn * 2.0))) + ring(r, 0.5, 0.03) * 0.7;
		float part = mod(turn + 0.7854, 1.5708) - 0.7854;
		b = step(abs(part) * r, (r - 0.52) * 0.42) * step(r, 0.84) * step(0.55, r);
	} else if (look == 4) {
		// 왕관을 닮은 빛살: 긴 것과 짧은 것이 번갈아 선다
		a = ring(r, 0.56, 0.05) + ring(r, 0.44, 0.03) * 0.6;
		float wave = abs(mod(turn * 5.0 / 3.14159, 1.0) - 0.5) * 2.0;
		float tall = mod(floor(turn * 5.0 / 3.14159), 2.0) < 0.5 ? 0.94 : 0.76;
		b = step(0.58, r) * step(r, mix(0.6, tall, wave)) * 0.9 + ring(r, 0.95, 0.025) * 0.5;
	} else {
		a = ring(r, 0.9, 0.05) + ring(r, 0.7 + sin(TIME * 1.6) * 0.03, 0.04);
		b = smoothstep(0.55, 1.0, cos(turn * 8.0)) * smoothstep(0.95, 0.5, r) * step(0.36, r);
	}
	ALBEDO = tone.rgb * a + spark.rgb * b;
	ALPHA = clamp(a + b, 0.0, 1.0) * power * step(r, 0.98);
}
