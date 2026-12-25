shader_type spatial;
// 우주 위에 놓인 유리 바닥: 별자리의 선과, 가운데에서 천천히 퍼지는 물결만 보인다
render_mode unshaded, blend_mix, shadows_disabled, fog_disabled, depth_draw_opaque;
varying vec3 world;

float rand(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

vec2 star(vec2 cell) {
	return (cell + 0.2 + 0.6 * vec2(rand(cell), rand(cell + 5.3))) * 3.2;
}

float line(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0));
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 q = (floor(world.xz * 16.0) + 0.5) / 16.0;
	float r = length(q);
	vec3 color = vec3(0.10, 0.09, 0.27);
	float alpha = 0.42;
	vec2 cell = floor(q / 3.2);
	float near = 10.0;
	float cord = 10.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 c = cell + vec2(float(x), float(y));
			vec2 a = star(c);
			near = min(near, length(q - a));
			if (rand(c + 2.2) > 0.42) {
				cord = min(cord, line(q, a, star(c + vec2(1.0, 0.0))));
			}
			if (rand(c + 8.8) > 0.62) {
				cord = min(cord, line(q, a, star(c + vec2(0.0, 1.0))));
			}
		}
	}
	if (cord < 0.04) {
		color = vec3(0.42, 0.45, 0.9);
		alpha = 0.5;
	}
	if (near < 0.13) {
		color = vec3(0.95, 0.94, 1.0);
		alpha = 0.9;
	}
	float wave = abs(fract((r - TIME * 1.1) / 9.0) * 9.0 - 0.5);
	float ripple = step(wave, 0.09) * smoothstep(13.0, 3.0, r);
	color = mix(color, vec3(0.72, 0.6, 1.0), ripple * 0.7);
	alpha = max(alpha, ripple * 0.6);
	ALBEDO = color;
	ALPHA = alpha;
}
