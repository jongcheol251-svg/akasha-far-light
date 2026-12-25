shader_type spatial;
// 먼 빛이 있는 곳: 발아래와 사방에 가득한 성운과 별. inside가 1이면 균열 틈으로 들여다보는 하늘이다
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float inside = 0.0;
uniform float dim = 1.0;
varying vec3 world;

float rand(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = inside > 0.5 ? vec2(world.x * 9.0, world.y * 9.0) : world.xz;
	vec2 q = (floor(at * 4.0) + 0.5) / 4.0;
	float t = TIME;
	float cloud = texture(noise, q * 0.007 + vec2(t * 0.0006, 0.0)).r;
	float wisp = texture(noise, q * 0.02 - vec2(0.0, t * 0.0012)).r;
	float vein = texture(noise, q * 0.004 + vec2(0.3, t * 0.0004)).r;
	vec3 color = vec3(0.012, 0.008, 0.045);
	color += vec3(0.20, 0.05, 0.34) * smoothstep(0.42, 0.85, cloud * 0.6 + wisp * 0.4);
	color += vec3(0.02, 0.18, 0.30) * smoothstep(0.45, 0.85, 1.0 - cloud) * (0.4 + wisp);
	color += vec3(0.42, 0.14, 0.26) * smoothstep(0.62, 0.9, vein) * wisp;
	color = floor(color * 26.0 + rand(q) * 0.55) / 26.0;
	for (int i = 0; i < 3; i++) {
		float size = i == 0 ? 1.6 : (i == 1 ? 4.0 : 9.0);
		vec2 cell = floor(q / size);
		float luck = rand(cell + float(i) * 17.0);
		vec2 spot = (cell + 0.2 + 0.6 * vec2(rand(cell + 3.1), rand(cell + 7.7))) * size;
		vec2 off = abs(q - spot);
		float star = i == 0 ? step(max(off.x, off.y), 0.13) : step(min(off.x, off.y), 0.13) * step(off.x + off.y, i == 1 ? 0.8 : 1.7);
		float beat = 0.6 + 0.4 * sin(t * (0.6 + luck * 1.6) + luck * 40.0);
		color += mix(vec3(0.62, 0.75, 1.0), vec3(1.0, 0.86, 0.72), rand(cell + 1.3)) * star * step(i == 0 ? 0.72 : 0.84, luck) * beat * (i == 0 ? 0.55 : 1.0);
	}
	ALBEDO = color * dim * (inside > 0.5 ? 1.7 : 1.0);
}
