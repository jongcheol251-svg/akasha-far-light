shader_type spatial;
// 박자마다 치는 바닥 무늬(foes/attacks/beats.gd, moonlit.gd): 칠 곳이 차오르고, 다음에 칠 곳은 옅은 줄무늬로 미리 보인다.
// 0 원이나 띠(a~b), 1 바둑판(칸 a, 짝 b), 2 반쪽(각도 a), 3 부챗살(개수 a, 반각 b, 각도 c, 길이 d)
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
varying vec3 world;

vec2 aside(vec2 p) {
	return vec2(p.x * cos(turn) - p.y * sin(turn), p.x * sin(turn) + p.y * cos(turn));
}

float spoke(vec2 p, vec4 a) {
	float share = TAU / max(a.x, 1.0);
	float angle = atan(p.x, p.y) - turn - a.z;
	return abs(mod(angle + share * 0.5, share) - share * 0.5);
}

bool inside(int which, vec4 a, vec2 p) {
	float far = length(p);
	if (which == 0) { return far >= a.x && far <= a.y; }
	if (which == 1) {
		vec2 cell = floor(aside(p) / a.x);
		return abs(mod(cell.x + cell.y, 2.0) - a.y) < 0.5;
	}
	if (which == 2) { return dot(p, vec2(sin(turn + a.x), cos(turn + a.x))) >= 0.0; }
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
