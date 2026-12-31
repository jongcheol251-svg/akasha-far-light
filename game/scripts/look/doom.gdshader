shader_type spatial;
// 방 전체가 위험하다는 바닥의 표시. 안전지대(holes)는 비운다. kind는 Haven과 같은 지역의 번호
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
global uniform float dot_grid;
uniform vec4 tint : source_color = vec4(0.65, 0.2, 1.0, 1.0);
uniform int kind = 0;
uniform float progress = 0.0;
uniform vec2 holes[6];
uniform int count = 0;
uniform float radius = 2.0;
varying vec3 world;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 hash2(vec2 p) { return vec2(hash(p), hash(p + 17.3)); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float grid = max(dot_grid, 16.0);
	vec2 p = (floor(world.xz * grid) + 0.5) / grid;
	float gap = 99.0;
	for (int i = 0; i < count; i++) {
		gap = min(gap, length(p - holes[i]) - radius);
	}
	if (gap < 0.0) { discard; }
	vec3 color = tint.rgb;
	float hot = progress * progress;
	float alpha = 0.2 + 0.26 * progress;
	// 빗금은 어느 지역에서나 같다: '여기는 위험하다'
	float hatch = step(0.6, fract((p.x + p.y) * 0.42 - TIME * (0.35 + progress)));
	alpha += hatch * (0.1 + 0.16 * progress);
	if (kind == 1) {
		float w = sin(p.x * 1.4 + sin(p.y * 0.9 + TIME * 1.4) * 1.5 + TIME * 2.0) * sin(p.y * 1.7 - TIME * 2.3 + sin(p.x * 0.7) * 1.2);
		float foam = smoothstep(0.1, 0.02, abs(w - 0.25)) * (0.35 + 0.65 * progress) + smoothstep(0.93, 1.0, w) * 0.6;
		color = mix(mix(color, vec3(0.05, 0.38, 0.75), 0.45), vec3(0.9, 0.97, 1.0), foam);
		alpha += foam * 0.45;
	} else if (kind == 2) {
		float vein = smoothstep(0.09, 0.0, abs(noise(p * 0.9 + 4.0) - 0.5) - 0.02) * step(noise(p * 0.35), progress + 0.15);
		color = mix(color, vec3(1.0, 0.72, 0.3), vein);
		alpha += vein * 0.4;
	} else if (kind == 3) {
		vec2 c = floor(p * 0.75);
		float a = 9.0;
		float b = 9.0;
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec2 n = c + vec2(float(x), float(y));
				float d = length(n + hash2(n) - p * 0.75);
				if (d < a) { b = a; a = d; } else if (d < b) { b = d; }
			}
		}
		float crack = 1.0 - smoothstep(0.02, 0.05 + 0.1 * hot, b - a);
		color = mix(color, vec3(1.0, 0.6, 0.2), crack);
		alpha += crack * (0.2 + 0.5 * progress);
	} else if (kind == 4) {
		vec2 g = p * 1.6;
		vec2 o = hash2(floor(g));
		float star = step(0.86, o.x) * smoothstep(0.24, 0.0, length(fract(g) - 0.5)) * (0.4 + 0.6 * sin(TIME * (3.0 + 9.0 * progress) + o.y * 40.0));
		color = mix(mix(color, vec3(0.06, 0.02, 0.2), 0.55), vec3(1.0, 0.92, 0.7), clamp(star, 0.0, 1.0));
		alpha = alpha * 1.15 + clamp(star, 0.0, 1.0) * 0.6;
	} else {
		float scan = smoothstep(0.93, 1.0, fract(p.y * 0.12 - TIME * 0.6)) + 0.5 * step(0.95, max(fract(p.x), fract(p.y)));
		color = mix(color, vec3(1.0, 0.75, 0.6), clamp(scan, 0.0, 1.0));
		alpha += scan * 0.25;
	}
	// 터지기 직전에는 빠르게 깜박인다
	float blink = step(0.72, progress) * step(0.5, fract(TIME * 7.0));
	color = mix(color, tint.rgb * 1.5 + 0.15, blink * 0.55);
	alpha += blink * 0.12;
	float edge = 1.0 - smoothstep(0.0, 0.3, gap);
	color = mix(color, vec3(1.0, 0.3, 0.3), edge * 0.7);
	alpha = max(alpha, edge * 0.85);
	ALBEDO = color;
	ALPHA = clamp(alpha, 0.0, 0.88);
}
