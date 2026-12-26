shader_type spatial;
// 적이 나타날 자리에 내려오는 빛기둥. 굵은 띠가 아래로 흘러내린다
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 tint : source_color = vec4(1.0, 0.5, 0.12, 1.0);
uniform float power = 0.5;

void fragment() {
	float down = 1.0 - UV.y;
	float fade = pow(1.0 - down, 1.3);
	float band = step(0.55, fract(down * 5.0 + TIME * 2.6));
	ALBEDO = tint.rgb * power * fade * (0.35 + 0.45 * band);
}
