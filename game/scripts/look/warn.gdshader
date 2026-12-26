shader_type spatial;
// 적의 공격 예고. 닿는 범위(fill 0)는 어두운 바탕과 굵은 테두리, 차오르는 부분(fill 1)은 진한 색과 밝은 앞머리로 그린다
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
global uniform float dot_grid;
uniform vec4 tint : source_color = vec4(1.0);
uniform float fill = 0.0;
// 1이면 자리가 굳었다: 테두리가 하얗게 깜박인다
uniform float locked = 0.0;
// 바닥을 많이 덮는 예고는 옅게
uniform float strength = 1.0;
// 띠의 반폭. 0이면 부채꼴이나 원
uniform float strip = 0.0;
varying vec3 at;
varying vec3 bounds;
varying float long_half;

void vertex() {
	float wide = length(MODEL_MATRIX[0].xyz);
	float deep = length(MODEL_MATRIX[2].xyz);
	at = VERTEX * vec3(wide, 1.0, deep);
	bounds = vec3(UV2 * wide, UV.x);
	long_half = deep * 0.5;
}

void fragment() {
	vec2 p = at.xz;
	float grid = max(dot_grid, 1.0);
	if (dot_grid > 0.0) {
		p = (floor(p * dot_grid) + 0.5) / dot_grid;
	}
	// rim: 가장자리까지, front: 차오르는 앞머리까지
	float rim;
	float front;
	if (strip > 0.0) {
		rim = min(strip - abs(p.x), long_half - abs(p.y));
		front = long_half - p.y;
	} else {
		float r = length(p);
		float turn = atan(p.x, p.y);
		if (r > bounds.x || r < bounds.y || (bounds.z < 3.13 && abs(turn) > bounds.z)) {
			discard;
		}
		rim = bounds.x - r;
		front = rim;
		if (bounds.z < 3.13) {
			rim = min(rim, (bounds.z - abs(turn)) * r);
		}
	}
	// 좁은 범위에서는 테두리도 얇아져 안쪽이 보인다. 도트 한 줄보다는 얇아지지 않는다
	float room = strip > 0.0 ? strip : min(bounds.x - bounds.y, bounds.x * max(bounds.z, 0.3));
	float line = max(1.0 / grid, min(max(2.0 / grid, 0.09), room * 0.075));
	vec3 hot = mix(tint.rgb, vec3(1.0, 0.95, 0.7), 0.75);
	vec3 color;
	float alpha;
	if (fill > 0.5) {
		// 앞머리로 갈수록 밝아지고 끝은 거의 흰색이다
		float lead = clamp(1.0 - front / 0.55, 0.0, 1.0);
		color = mix(tint.rgb, hot, floor(lead * 4.0) / 4.0);
		alpha = mix(0.5, 0.95, lead) * strength;
		if (front < line * 1.4) {
			color = vec3(1.0, 0.98, 0.86) * 1.25;
			alpha = 0.98;
		}
	} else {
		// 빗금이 안쪽으로 흐른다
		float hatch = step(0.5, fract((p.x + p.y) * 1.1 - TIME * 0.9));
		color = tint.rgb * mix(0.35, 0.75, hatch);
		alpha = mix(0.3, 0.38, hatch) * strength;
		if (rim < line * 1.5) {
			float blink = locked * step(0.5, fract(TIME * 7.0));
			color = mix(tint.rgb * 1.3, vec3(1.35, 1.3, 1.1), max(blink, locked * 0.35));
			alpha = 0.95;
		} else if (rim < line * 2.4) {
			// 밝은 바닥에서도 테두리가 떠 보이게 어두운 선을 덧댄다
			color = vec3(0.05, 0.0, 0.03);
			alpha = 0.55 * strength;
		}
	}
	ALBEDO = color;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
