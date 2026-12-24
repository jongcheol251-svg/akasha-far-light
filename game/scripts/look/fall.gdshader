shader_type spatial;
// 떨어지는 물과 쇳물. 위에서 아래로 흐르는 하얀 줄무늬
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D noise : filter_nearest, repeat_enable;
// 가로와 세로(m)
uniform vec2 size = vec2(3.0, 5.0);
uniform float speed = 1.0;
uniform vec4 deep : source_color = vec4(0.07, 0.33, 0.38, 1.0);
uniform vec4 bright : source_color = vec4(0.72, 0.95, 0.96, 1.0);

void fragment() {
	vec2 p = floor(UV * size * 12.0) / 12.0;
	float drop = texture(noise, vec2(p.x * 0.35, p.y * 0.05 - TIME * 0.16 * speed)).r;
	float fine = texture(noise, vec2(p.x * 0.9 + 0.3, p.y * 0.09 - TIME * 0.27 * speed)).r;
	float white = smoothstep(0.42, 0.72, drop * 0.6 + fine * 0.4);
	float low = smoothstep(0.7, 1.0, UV.y);
	float side = smoothstep(0.0, 0.06, UV.x) * smoothstep(1.0, 0.94, UV.x);
	ALBEDO = mix(deep.rgb, bright.rgb, clamp(white + low * 0.5, 0.0, 1.0));
	ALPHA = (0.62 + white * 0.38) * step(0.3, side + fine * 0.5);
}
