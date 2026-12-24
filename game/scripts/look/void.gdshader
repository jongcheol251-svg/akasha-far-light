shader_type spatial;
// 외우주의 허공: 먼 아래에 깔린 별과 성운, 그리고 느리게 도는 먼 빛
render_mode unshaded, shadows_disabled, fog_disabled;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec2 heart = vec2(0.0, -46.0);
varying vec3 world;

float rand(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 q = (floor(world.xz * 4.0) + 0.5) / 4.0;
	float t = TIME;
	float cloud = texture(noise, q * 0.006 + t * 0.0004).r;
	float wisp = texture(noise, q * 0.017 - t * 0.0007).r;
	vec3 color = vec3(0.006, 0.008, 0.028);
	color += vec3(0.026, 0.019, 0.085) * smoothstep(0.42, 0.8, cloud * 0.65 + wisp * 0.35);
	color += vec3(0.006, 0.034, 0.07) * smoothstep(0.5, 0.85, 1.0 - cloud) * wisp;
	// 먼 빛: 소용돌이치는 원반
	vec2 d = (q - heart) * vec2(1.0, 1.35);
	float r = length(d);
	float turn = atan(d.y, d.x);
	float arms = 0.5 + 0.5 * sin(turn * 2.0 + log(r + 1.0) * 5.0 - t * 0.05);
	float disc = exp(-r * 0.075) * (0.25 + 0.75 * arms * (0.5 + wisp));
	color += mix(vec3(0.2, 0.2, 0.6), vec3(0.75, 0.8, 1.0), exp(-r * 0.12)) * floor(disc * 7.0 + wisp) / 7.0 * 0.75;
	color += vec3(0.9, 0.93, 1.0) * exp(-r * r * 0.02);
	// 별: 칸마다 하나씩, 드물게
	for (int i = 0; i < 2; i++) {
		float size = i == 0 ? 2.0 : 5.0;
		vec2 cell = floor(q / size);
		float luck = rand(cell + float(i) * 17.0);
		vec2 at = (cell + 0.2 + 0.6 * vec2(rand(cell + 3.1), rand(cell + 7.7))) * size;
		vec2 off = abs(q - at);
		float star = i == 0 ? step(max(off.x, off.y), 0.13) : step(min(off.x, off.y), 0.13) * step(off.x + off.y, 0.8);
		float beat = 0.65 + 0.35 * sin(t * (0.4 + luck) + luck * 40.0);
		color += mix(vec3(0.6, 0.7, 1.0), vec3(1.0, 0.9, 0.8), rand(cell + 1.3)) * star * step(i == 0 ? 0.8 : 0.9, luck) * beat * (i == 0 ? 0.45 : 0.8);
	}
	ALBEDO = color;
}
