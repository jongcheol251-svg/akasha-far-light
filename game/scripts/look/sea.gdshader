shader_type spatial;
// 오숀의 물. 깊은 바다와 걸어서 건너는 얕은 물길이 함께 쓴다. 섬의 테두리까지의 거리로 거품을 만든다
render_mode diffuse_lambert, specular_schlick_ggx, shadows_disabled;
const int MOST = 64;
uniform vec4 edges[MOST];
uniform int count = 0;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
// 1이면 얕은 물: 바닥의 자갈이 비친다
uniform float shallow = 0.0;
// 바다의 빛깔: 깊은 곳, 물가, 깊은 곳에 흐르는 옅은 빛
uniform vec3 deep_tone = vec3(0.004, 0.04, 0.07);
uniform vec3 shore_tone = vec3(0.015, 0.2, 0.23);
uniform vec3 swirl_tone = vec3(0.05, 0.045, 0.17);
varying vec3 world;

float shore(vec2 p) {
	float best = 1e9;
	for (int i = 0; i < count; i++) {
		vec2 a = edges[i].xy;
		vec2 b = edges[i].zw - a;
		vec2 q = p - a - b * clamp(dot(p - a, b) / max(dot(b, b), 0.0001), 0.0, 1.0);
		best = min(best, dot(q, q));
	}
	return sqrt(best);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	// 거품과 물무늬는 바닥과 같은 크기의 도트로 끊는다
	vec2 q = (floor(p * 16.0) + 0.5) / 16.0;
	float t = TIME;
	float a = texture(noise, q * 0.055 + vec2(t * 0.011, t * 0.007)).r;
	float b = texture(noise, q * 0.083 - vec2(t * 0.009, t * 0.013)).r;
	// 물빛의 그물: 군데군데 끊겨 조용하다
	float part = smoothstep(0.44, 0.62, texture(noise, q * 0.034 - t * 0.006).r);
	float web = (1.0 - smoothstep(0.0, 0.05, abs(a + b - 1.0))) * part;
	float d = shore(q);
	float wobble = (texture(noise, q * 0.12 + t * 0.02).r - 0.5) * 0.9;
	if (shallow > 0.5) {
		// 물에 비친 자갈: 물결만큼 흔들린다
		vec2 r = q + vec2(a - 0.5, b - 0.5) * 0.7;
		float pebble = texture(noise, r * 0.42).r;
		vec3 bed = mix(vec3(0.03, 0.13, 0.16), vec3(0.08, 0.22, 0.24), smoothstep(0.35, 0.65, pebble));
		float edge = 1.0 - smoothstep(0.0, 1.3, d);
		vec3 color = mix(bed, vec3(0.07, 0.31, 0.34), 0.3 + edge * 0.25);
		color += web * vec3(0.07, 0.17, 0.17);
		float foam = step(d + wobble * 0.5, 0.1) + step(abs(d + wobble * 0.5 - 0.5 - 0.12 * sin(t * 0.8)), 0.035) * 0.55;
		ALBEDO = mix(color, vec3(0.62, 0.86, 0.84), clamp(foam, 0.0, 1.0) * 0.6);
		EMISSION = ALBEDO * 0.16;
		ROUGHNESS = 0.35;
		SPECULAR = 0.3;
	} else {
		float near = exp(-d * 0.6);
		vec3 color = mix(deep_tone, shore_tone, near);
		// 정화된 바다의 특이한 발색: 깊은 곳에 옅은 보랏빛이 흐른다
		float swirl = smoothstep(0.55, 0.75, texture(noise, q * 0.021 + t * 0.004).r);
		color = mix(color, swirl_tone, swirl * (1.0 - near) * 0.5);
		float foam = step(d + wobble * 0.7, 0.3) + step(abs(d + wobble - 0.95 - 0.25 * sin(t * 0.7)), 0.06) * 0.6;
		ALBEDO = mix(color, vec3(0.7, 0.92, 0.92), clamp(foam, 0.0, 1.0) * 0.85);
		EMISSION = web * mix(vec3(0.01, 0.07, 0.09), vec3(0.03, 0.2, 0.2), near) + color * 0.2;
		NORMAL = normalize((VIEW_MATRIX * vec4((a - 0.5) * 0.5, 1.0, (b - 0.5) * 0.5, 0.0)).xyz);
		ROUGHNESS = 0.22;
		SPECULAR = 0.5;
	}
}
