shader_type spatial;
// 바닥 표시와 이펙트. 더하기 섞기는 밝은 바닥에서 색이 날아가므로 보통 섞기에 빛 번짐만 더한다
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// 0이면 매끈한 예전 모양, 크면 1m를 나눈 칸 수
global uniform float dot_grid;
uniform vec4 tint : source_color = vec4(1.0);
// 0이 아니면 휘두른 자국. 부호가 휘두르는 방향
uniform float slash = 0.0;
// 1이면 위험이 아닌 표시(물): 테두리를 강조하지 않고 옅게
uniform float calm = 0.0;
varying vec3 at;
// 바깥 반지름, 안쪽 반지름, 반각. 메시가 UV에 적어 둔다(Shapes.sector_mesh). 0이면 모양을 자르지 않는다
varying vec3 bounds;

void vertex() {
	float wide = length(MODEL_MATRIX[0].xyz);
	at = VERTEX * vec3(wide, 1.0, length(MODEL_MATRIX[2].xyz));
	bounds = vec3(UV2 * wide, UV.x);
}

void fragment() {
	vec2 p = at.xz;
	if (dot_grid > 0.0) {
		p = (floor(p * dot_grid) + 0.5) / dot_grid;
	}
	vec3 color = tint.rgb;
	float alpha = tint.a;
	if (bounds.x > 0.0) {
		float r = length(p);
		float turn = atan(p.x, p.y);
		if (r > bounds.x || r < bounds.y || (bounds.z < 3.13 && abs(turn) > bounds.z)) {
			discard;
		}
		if (dot_grid > 0.0 && slash != 0.0) {
			float along = clamp((turn * sign(slash) + bounds.z) / (2.0 * bounds.z), 0.0, 1.0);
			float thick = mix(bounds.x - 0.12, mix(bounds.x, bounds.y, 0.62), along);
			if (r < thick) { discard; }
			float v = floor((r - thick) / (bounds.x - thick + 0.01) * along * 4.0 + 0.5) / 4.0;
			color = mix(color * vec3(1.0, 0.62, 0.68), vec3(1.1, 1.05, 1.0), v * v);
			alpha = clamp(0.15 + v * 0.75, 0.0, 0.85);
		} else if (dot_grid > 0.0 && calm > 0.0) {
			// 물결: 안쪽으로 옅은 고리가 움직인다
			float wave = sin(r * 7.0 - TIME * 1.6 + sin(turn * 3.0) * 0.6);
			alpha *= wave > 0.75 ? 0.95 : 0.6;
		} else if (dot_grid > 0.0) {
			// 범위의 끝은 진하게 그려 어디까지인지 한눈에 보인다
			float line = 2.0 / dot_grid;
			if (r > bounds.x - line || (bounds.z < 3.13 && (bounds.z - abs(turn)) * r < line)) {
				alpha = clamp(alpha * 1.5 + 0.25, 0.0, 0.95);
				color *= 1.15;
			}
		}
	}
	ALBEDO = color;
	ALPHA *= alpha;
}
