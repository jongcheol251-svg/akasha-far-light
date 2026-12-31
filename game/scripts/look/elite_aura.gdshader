shader_type spatial;
// 강화 적의 발밑. 특성마다 무늬가 다르다(style): 0 톱니, 1 달리는 줄, 2 차오르는 십자, 3 물결, 4 포자 점, 5 불길, 6 두 겹, 7 안으로 모이는 고리, 8 끊기는 조각, 9 별
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tone : source_color = vec4(1.0, 0.8, 0.3, 1.0);
uniform int style = 9;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x) / 6.28318;
	float t = TIME;
	float ring = smoothstep(0.05, 0.0, abs(r - 0.78));
	float v = ring * 0.9 + smoothstep(0.8, 0.2, r) * 0.16;
	if (style == 0) {
		float beat = 0.5 + 0.5 * sin(t * 9.0);
		v += step(abs(fract(a * 14.0 + t * 0.4) - 0.5), 0.5 * (1.0 - smoothstep(0.78, 0.98, r))) * step(0.78, r) * (0.4 + 0.6 * beat);
	} else if (style == 1) {
		v += smoothstep(0.35, 0.0, fract(a * 3.0 - t * 2.4)) * smoothstep(0.16, 0.0, abs(r - 0.88)) * 1.3;
	} else if (style == 2) {
		float g = fract(r * 2.0 - t * 0.7);
		v += smoothstep(0.12, 0.0, min(abs(p.x), abs(p.y))) * step(r, 0.72) * (0.35 + 0.5 * g);
	} else if (style == 3) {
		v += smoothstep(0.05, 0.0, abs(r - 0.9 - 0.05 * sin(a * 44.0 + t * 5.0))) + smoothstep(0.05, 0.0, abs(r - 0.55 - 0.05 * sin(a * 32.0 - t * 4.0))) * 0.8;
	} else if (style == 4) {
		vec2 g = vec2(a * 12.0 + t * 0.2, 0.0);
		v += smoothstep(0.35, 0.1, length(vec2(fract(g.x) - 0.5, (r - 0.9) * 6.0))) * (0.6 + 0.4 * sin(t * 4.0 + floor(g.x) * 2.0));
	} else if (style == 5) {
		float f = 0.8 + 0.16 * hash(vec2(floor(a * 40.0), floor(t * 12.0)));
		v += smoothstep(f, f - 0.12, r) * step(0.66, r) * 0.9;
	} else if (style == 6) {
		v += smoothstep(0.04, 0.0, abs(length(p - vec2(cos(t * 2.0), sin(t * 2.0)) * 0.2) - 0.6)) + smoothstep(0.04, 0.0, abs(length(p + vec2(cos(t * 2.0), sin(t * 2.0)) * 0.2) - 0.6));
	} else if (style == 7) {
		v += smoothstep(0.75, 1.0, fract(r * 3.0 + t * 1.1)) * step(r, 1.0) * 0.8;
	} else if (style == 8) {
		v *= step(0.3, hash(vec2(floor(a * 12.0), floor(t * 9.0))));
		v += step(0.8, hash(vec2(floor(a * 24.0), floor(t * 14.0) + 3.0))) * step(0.6, r) * step(r, 0.95) * 0.8;
	} else {
		v += smoothstep(0.1, 0.0, abs(fract(a * 8.0 + t * 0.15) - 0.5)) * step(0.55, r) * step(r, 0.95) * 0.6;
	}
	v *= smoothstep(1.0, 0.94, r);
	ALBEDO = tone.rgb;
	ALPHA = clamp(v, 0.0, 1.0) * 0.9;
}
