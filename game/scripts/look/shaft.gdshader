shader_type spatial;
// 비스듬히 내려오는 빛줄기. 아주 옅다
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 tint : source_color = vec4(0.6, 0.95, 0.9, 1.0);
uniform float power = 0.12;
uniform float shift = 0.0;

void fragment() {
	float side = sin(UV.x * PI);
	float beams = 0.6 + 0.4 * sin(UV.x * 23.0 + shift + TIME * 0.15) * sin(UV.x * 9.0 - TIME * 0.1);
	float along = smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.45, UV.y);
	ALBEDO = tint.rgb * power * side * side * beams * along * (0.85 + 0.15 * sin(TIME * 0.4 + shift));
}
