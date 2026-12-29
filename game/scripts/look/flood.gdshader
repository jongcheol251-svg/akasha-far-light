shader_type spatial;
// 오숀의 밀물. front보다 바다 쪽만 물에 잠긴다. warn은 들어올 자리를 알리는 거품 줄
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
global uniform float dot_grid;
// 알파가 0보다 크면 이 색으로 물들인다(외우주)
uniform vec4 tone : source_color = vec4(0.0);
uniform vec2 side = vec2(1.0, 0.0);
uniform float front = 99.0;
uniform float mark = 99.0;
uniform float warn = 0.0;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	float grid = max(dot_grid, 8.0);
	p = (floor(p * grid) + 0.5) / grid;
	float along = dot(p, vec2(-side.y, side.x));
	float wave = sin(along * 1.3 + TIME * 1.7) * 0.22 + sin(along * 3.1 - TIME * 2.3) * 0.12;
	float deep = dot(p, side) - front - wave;
	float ahead = dot(p, side) - mark - wave;
	vec3 color = vec3(0.0);
	float alpha = 0.0;
	if (deep > 0.0) {
		float ripple = sin(p.x * 2.6 + sin(p.y * 1.9 + TIME) * 1.3 + TIME * 0.8) * sin(p.y * 2.9 - TIME * 1.1);
		color = mix(vec3(0.03, 0.30, 0.42), vec3(0.02, 0.16, 0.30), clamp(deep / 6.0, 0.0, 1.0));
		color += vec3(0.10, 0.24, 0.26) * step(0.78, ripple);
		alpha = 0.66;
		if (deep < 0.32) {
			color = vec3(0.86, 0.98, 1.0);
			alpha = 0.92;
		} else if (deep < 0.62) {
			color = vec3(0.35, 0.78, 0.86);
			alpha = 0.8;
		}
	} else if (warn > 0.0 && ahead > 0.0) {
		// 곧 잠길 곳: 물빛 빗금과 경계선
		float lines = step(0.62, fract((p.x + p.y) * 0.6 - TIME * 0.5));
		color = vec3(0.25, 0.75, 0.95);
		alpha = (ahead < 0.22 ? 0.85 : 0.16 + 0.22 * lines) * warn;
	}
	if (alpha <= 0.0) { discard; }
	color = mix(color, tone.rgb * (0.25 + dot(color, vec3(0.3, 0.6, 0.1)) * 1.4), step(0.01, tone.a));
	ALBEDO = color;
	ALPHA = alpha;
}
