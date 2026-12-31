shader_type spatial;
// 안전지대를 덮는 반투명한 둥근 지붕. kind: 0 육각 방벽, 1 물거품, 2 스테인드글라스, 3 부적의 결계, 4 금빛 구
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tone : source_color = vec4(0.5, 1.0, 0.9, 1.0);
uniform int kind = 0;
uniform float up = 1.0;
varying vec3 spot;

vec2 hash2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }

void vertex() {
	spot = normalize(VERTEX);
}

void fragment() {
	float rim = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	float turn = atan(spot.x, spot.z) / 6.28318;
	float high = clamp(spot.y, 0.0, 1.0);
	vec3 color = tone.rgb;
	float alpha = 0.1 + pow(rim, 2.2) * 0.55;
	if (kind == 0) {
		vec2 g = vec2(turn * 26.0, high * 7.0);
		g.x += mod(floor(g.y), 2.0) * 0.5;
		vec2 f = abs(fract(g) - 0.5);
		float edge = smoothstep(0.38, 0.47, max(f.x * 0.9 + f.y * 0.5, f.y));
		float pulse = smoothstep(0.12, 0.0, abs(fract(high - TIME * 0.45) - 0.5) - 0.06);
		alpha += edge * (0.28 + 0.4 * pulse);
		color = mix(color, vec3(1.0), edge * 0.35);
	} else if (kind == 1) {
		float w = sin(turn * 60.0 + TIME * 2.0 + sin(high * 9.0 - TIME * 3.0) * 1.6) * sin(high * 14.0 - TIME * 2.4);
		float foam = smoothstep(0.55, 0.9, w);
		vec2 g = vec2(turn * 22.0, high * 6.0 - TIME * 0.5);
		vec2 c = floor(g);
		vec2 o = hash2(c);
		float d = length((fract(g) - 0.25 - o * 0.5) * vec2(1.0, 1.0));
		float bubble = smoothstep(0.05, 0.0, abs(d - 0.12 - 0.1 * o.x)) * step(0.45, o.y);
		alpha += foam * 0.3 + bubble * 0.55 + smoothstep(0.16, 0.0, high) * 0.4;
		color = mix(color, vec3(1.0), foam * 0.6 + bubble);
	} else if (kind == 2) {
		vec2 g = vec2(turn * 14.0, high * 4.5);
		vec2 c = floor(g);
		float a = 9.0;
		float b = 9.0;
		vec2 who = vec2(0.0);
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec2 n = c + vec2(float(x), float(y));
				float d = length(n + 0.15 + 0.7 * hash2(n) - g);
				if (d < a) { b = a; a = d; who = n; } else if (d < b) { b = d; }
			}
		}
		float lead = 1.0 - smoothstep(0.04, 0.1, b - a);
		float pick = hash2(who + 3.1).x;
		vec3 pane = pick < 0.4 ? tone.rgb : (pick < 0.7 ? vec3(1.0, 0.86, 0.4) : vec3(0.45, 0.85, 1.0));
		color = mix(pane * (0.8 + 0.35 * sin(TIME * 1.6 + pick * 20.0)), vec3(0.05, 0.1, 0.06), lead);
		alpha = 0.26 + 0.5 * lead + pow(rim, 2.0) * 0.3;
	} else if (kind == 3) {
		float n = 10.0;
		float g = fract(turn * n + TIME * 0.12) - 0.5;
		float paper = step(abs(g), 0.19) * step(0.24, high) * step(high, 0.74);
		float border = paper * (1.0 - step(abs(g), 0.15) * step(0.29, high) * step(high, 0.69));
		float mark = paper * step(abs(g), 0.035) * step(0.33, high) * step(high, 0.65);
		mark = max(mark, paper * step(abs(g), 0.1) * step(abs(fract(high * 9.0) - 0.5), 0.16) * step(0.33, high) * step(high, 0.65));
		float rope = smoothstep(0.035, 0.015, abs(high - 0.8 - 0.02 * sin(turn * 6.28318 * n)));
		alpha += paper * 0.5 + border * 0.2 + rope * 0.7;
		color = mix(color, vec3(1.0, 0.98, 0.9), paper);
		color = mix(color, vec3(0.75, 0.16, 0.12), max(mark, border));
		color = mix(color, vec3(0.95, 0.8, 0.45), rope);
	} else {
		float lines = smoothstep(0.03, 0.0, abs(fract(turn * 12.0 + TIME * 0.05) - 0.5)) + smoothstep(0.05, 0.0, abs(fract(high * 4.0) - 0.5));
		vec2 g = vec2(turn * 30.0, high * 10.0);
		vec2 o = hash2(floor(g));
		float star = step(0.82, o.x) * smoothstep(0.22, 0.0, length(fract(g) - 0.5)) * (0.5 + 0.5 * sin(TIME * 5.0 + o.y * 40.0));
		alpha += 0.12 + lines * 0.22 + star;
		color = mix(color, vec3(1.0, 1.0, 0.9), clamp(star + pow(rim, 3.0) * 0.6, 0.0, 1.0));
	}
	// 아래에서부터 덮인다
	alpha *= smoothstep(up * 1.15, up * 1.15 - 0.15, high);
	ALBEDO = color;
	EMISSION = color * 0.4;
	ALPHA = clamp(alpha, 0.0, 0.92);
}
