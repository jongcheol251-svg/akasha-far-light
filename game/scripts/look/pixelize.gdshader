shader_type canvas_item;
render_mode unshaded, blend_disabled;
// 작게 찍은 인형을 도트로 바꾼다: 색 수를 줄이고, 어두울수록 보라 쪽으로, 바깥에 짙은 남보라 외곽선
uniform vec3 ink = vec3(0.1, 0.06, 0.16);

vec3 to_hsv(vec3 c) {
	vec4 k = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, k.wz), vec4(c.gb, k.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-6)), d / (q.x + 1e-6), q.x);
}
vec3 to_rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (c.a > 0.5) {
		vec3 h = to_hsv(c.rgb / c.a);
		float v = max(floor(h.z * 9.0 + 0.5) / 9.0, 0.16);
		float s = floor(h.y * 7.0 + 0.5) / 7.0;
		COLOR = vec4(mix(to_rgb(vec3(h.x, s, v)), vec3(0.24, 0.15, 0.42), (1.0 - v) * 0.28), 1.0);
	} else {
		float near = 0.0;
		near = max(near, texture(TEXTURE, UV + vec2(TEXTURE_PIXEL_SIZE.x, 0.0)).a);
		near = max(near, texture(TEXTURE, UV - vec2(TEXTURE_PIXEL_SIZE.x, 0.0)).a);
		near = max(near, texture(TEXTURE, UV + vec2(0.0, TEXTURE_PIXEL_SIZE.y)).a);
		near = max(near, texture(TEXTURE, UV - vec2(0.0, TEXTURE_PIXEL_SIZE.y)).a);
		COLOR = near > 0.5 ? vec4(ink, 1.0) : vec4(0.0);
	}
}
