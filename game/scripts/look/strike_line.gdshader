shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// 줄을 때리는 순간(strike_line.gd). UV.x는 줄을 따라, UV.y는 위로
uniform vec4 tone : source_color = vec4(1.0, 0.6, 0.2, 1.0);
uniform int kind = 0;
uniform float long = 10.0;
uniform float age = 0.0;
uniform float seed = 0.0;
uniform bool flat_one = false;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float z = UV.x * long;
	// 이 자리가 맞은 뒤로 흐른 몫(0~1)
	float t = clamp((age - UV.x * 0.2) / 0.8, 0.0, 1.0);
	float born = step(UV.x * 0.2, age + 0.02);
	float fade = pow(1.0 - t, 1.6);
	float shine = 0.0;
	float core = 0.0;
	if (flat_one) {
		float mid = abs(UV.y - 0.5) * 2.0;
		float jag = noise(vec2(z * 2.2, seed)) * 0.35;
		shine = smoothstep(1.0, 0.2, mid + jag) * 0.75;
		core = smoothstep(0.3 * (1.0 - t) + 0.02, 0.0, mid) * 1.1;
	} else if (kind == 0) {
		// 한 발씩 솟는 폭발
		float cell = z / 1.5;
		float one = hash(vec2(floor(cell), seed));
		float side = abs(fract(cell) - 0.5) * 2.0;
		float high = (0.55 + 0.45 * one) * smoothstep(0.0, 0.18, t);
		float lick = noise(vec2(z * 3.2, UV.y * 5.0 - age * 9.0) + seed);
		float body = 1.0 - (UV.y / max(high, 0.01)) - side * 0.45 + (lick - 0.5) * 0.8;
		shine = smoothstep(0.0, 0.3, body);
		core = smoothstep(0.45, 0.9, body);
	} else if (kind == 1) {
		// 하늘에서 꽂히는 빛의 날
		float streak = 0.45 + 0.55 * noise(vec2(z * 5.0 + seed, age * 3.0));
		float drop = smoothstep(1.0 - t * 9.0, 1.05 - t * 9.0, UV.y);
		shine = drop * streak * (1.0 - UV.y * 0.75) * 0.95;
		core = smoothstep(0.3 * (1.0 - t), 0.0, UV.y) * 1.2 + drop * smoothstep(0.82, 1.0, streak) * 0.6;
	} else if (kind == 2) {
		// 비스듬히 스친 칼자국
		float a = abs(fract(z * 0.42 + UV.y * 0.55 + seed) - 0.5) * 2.0;
		float thin = mix(0.34, 0.05, t);
		shine = smoothstep(thin * 2.6, 0.0, a) * (1.0 - UV.y * 0.6);
		core = smoothstep(thin, 0.0, a) * (1.0 - UV.y * 0.5);
	} else {
		// 흔들리며 타오르는 여우불
		float high = (0.45 + 0.55 * noise(vec2(z * 1.4, seed + age * 2.0))) * smoothstep(0.0, 0.2, t);
		float lick = noise(vec2(z * 2.6 + sin(UV.y * 5.0 + age * 14.0) * 0.4, UV.y * 4.0 - age * 11.0) + seed);
		float body = 1.0 - UV.y / max(high, 0.01) + (lick - 0.5) * 0.9;
		shine = smoothstep(0.0, 0.35, body);
		core = smoothstep(0.5, 1.0, body);
	}
	ALBEDO = tone.rgb * shine * 1.25 + mix(tone.rgb, vec3(1.0), 0.75) * core;
	ALPHA = clamp(fade * born, 0.0, 1.0);
}
