shader_type spatial;
// 박자마다 치는 바닥 무늬(foes/attacks/beats.gd, moonlit.gd): 칠 곳이 차오르고, 다음에 칠 곳은 옅은 줄무늬로 미리 보인다.
// 0 원이나 띠(a~b), 1 바둑판(칸 a, 짝 b), 2 반쪽(각도 a), 3 부챗살(개수 a, 반각 b, 각도 c, 길이 d)
// 4 빈 쐐기 하나만 남김(반각 a, 각도 b), 5 빈 틈 하나만 남김(각도 a, 반폭 b), 6 가운데와 부챗살(안 a, 개수 b, 반각 c, 각도 d), 7 원들만 남김(spots), 8 삼각형만 남김(꼭짓점까지 a, 각도 b)
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
global uniform float dot_grid;
uniform vec4 tint : source_color = vec4(0.65, 0.2, 1.0, 1.0);
uniform vec2 middle = vec2(0.0);
uniform float turn = 0.0;
uniform int kind = -1;
uniform vec4 args = vec4(0.0);
uniform int next_kind = -1;
uniform vec4 next_args = vec4(0.0);
uniform float progress = 0.0;
uniform float hot = 0.0;
uniform vec3 spots[4];
uniform int spot_count = 0;
varying vec3 world;

vec2 aside(vec2 p) {
	return vec2(p.x * cos(turn) - p.y * sin(turn), p.x * sin(turn) + p.y * cos(turn));
}

float spoke(vec2 p, vec4 a) {
	float share = TAU / max(a.x, 1.0);
	float angle = atan(p.x, p.y) - turn - a.z;
	return abs(mod(angle + share * 0.5, share) - share * 0.5);
}

float between(vec2 p, float angle) {
	return abs(mod(atan(p.x, p.y) - turn - angle + PI, TAU) - PI);
}

// 삼각형의 변에서 바깥으로 나간 거리(안이면 음수)
float beyond(vec2 p, vec4 a) {
	float out_by = -99.0;
	for (int i = 0; i < 3; i++) {
		float at = a.y + PI + TAU * float(i) / 3.0;
		out_by = max(out_by, dot(p, vec2(sin(at), cos(at))) - a.x * 0.5);
	}
	return out_by;
}

// 가장 가까운 원의 둘레까지(안이면 음수)
float from_spots(vec2 p) {
	float near = 99.0;
	for (int i = 0; i < spot_count; i++) {
		near = min(near, distance(p + middle, spots[i].xy) - spots[i].z);
	}
	return near;
}

bool inside(int which, vec4 a, vec2 p) {
	float far = length(p);
	if (which == 0) { return far >= a.x && far <= a.y; }
	if (which == 1) {
		vec2 cell = floor(aside(p) / a.x);
		return abs(mod(cell.x + cell.y, 2.0) - a.y) < 0.5;
	}
	if (which == 2) { return dot(p, vec2(sin(turn + a.x), cos(turn + a.x))) >= 0.0; }
	if (which == 4) { return between(p, a.y) > a.x; }
	if (which == 5) { return abs(dot(p, vec2(cos(turn + a.x), -sin(turn + a.x)))) > a.y; }
	if (which == 6) { return far <= a.x || spoke(p, vec4(a.y, a.z, a.w, 99.0)) <= a.z; }
	if (which == 7) { return from_spots(p) > 0.0; }
	if (which == 8) { return beyond(p, a) > 0.0; }
	return far <= a.w && spoke(p, a) <= a.y;
}

float rim(int which, vec4 a, vec2 p) {
	float far = length(p);
	if (which == 0) { return min(a.x > 0.0 ? abs(far - a.x) : 9.0, abs(far - a.y)); }
	if (which == 1) {
		vec2 cell = abs(fract(aside(p) / a.x + 0.5) - 0.5) * a.x;
		return min(cell.x, cell.y);
	}
	if (which == 2) { return abs(dot(p, vec2(sin(turn + a.x), cos(turn + a.x)))); }
	if (which == 4) { return far * abs(between(p, a.y) - a.x); }
	if (which == 5) { return abs(abs(dot(p, vec2(cos(turn + a.x), -sin(turn + a.x)))) - a.y); }
	if (which == 6) { return far <= a.x ? a.x - far : min(far - a.x + (spoke(p, vec4(a.y, a.z, a.w, 99.0)) <= a.z ? 9.0 : 0.0), far * abs(spoke(p, vec4(a.y, a.z, a.w, 99.0)) - a.z)); }
	if (which == 7) { return abs(from_spots(p)); }
	if (which == 8) { return abs(beyond(p, a)); }
	return far > a.w + 0.1 ? 9.0 : min(abs(far - a.w) + (spoke(p, a) <= a.y ? 0.0 : 9.0), far * abs(spoke(p, a) - a.y));
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float grid = max(dot_grid, 16.0);
	vec2 p = (floor(world.xz * grid) + 0.5) / grid - middle;
	vec3 color = tint.rgb;
	float alpha = 0.0;
	if (next_kind >= 0 && inside(next_kind, next_args, p) && fract((p.x + p.y) * 0.8) < 0.16) {
		alpha = 0.3;
	}
	if (kind >= 0 && inside(kind, args, p)) {
		float fill = step(fract(length(p) * 0.35), progress);
		alpha = max(alpha, 0.2 + 0.24 * fill * progress + 0.2 * hot);
		color = mix(color, vec3(1.0, 0.82, 0.6), 0.3 * fill * progress);
		color = mix(color, vec3(1.0), 0.55 * hot);
	}
	if (kind >= 0 && rim(kind, args, p) < 0.09) { color = vec3(1.0, 0.92, 1.0); alpha = 0.8; }
	ALBEDO = color;
	ALPHA = clamp(alpha, 0.0, 0.9);
}
