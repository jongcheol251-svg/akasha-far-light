shader_type spatial;
// 더하기 섞기는 밝은 바닥에서 색이 하얗게 날아가 위험 색을 읽을 수 없다. 보통 섞기에 빛 번짐만 더한다
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// 같은 베기와 충격파를 매끈하게(grid 0) 또는 도트처럼(grid = 1m를 나눈 칸 수) 그린다
uniform float grid = 0.0;
uniform float tones = 4.0;
uniform float progress = 0.5;
uniform float outer = 2.4;
uniform float inner = 1.2;
uniform float spread = 2.4;
uniform float strength = 1.0;
uniform vec3 core : source_color = vec3(1.0, 0.95, 1.0);
uniform vec3 edge : source_color = vec3(1.0, 0.2, 0.45);
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	vec2 p = at.xz;
	if (grid > 0.0) { p = (floor(p * grid) + 0.5) / grid; }
	float r = length(p);
	float a = atan(p.x, p.y);
	float along = (a + spread * 0.5) / spread;
	float head = smoothstep(0.0, 0.9, along / max(progress, 0.01)) * step(along, progress) * step(0.0, along);
	if (spread > 6.0) { head = 1.0; }
	float thick = mix(outer - 0.12, inner, head);
	float body = smoothstep(thick - 0.05, mix(thick, outer, 0.6), r) * step(r, outer);
	float v = body * head;
	if (grid > 0.0) { v = floor(v * tones + 0.35) / tones; }
	ALBEDO = mix(edge, core, smoothstep(0.7, 1.0, v) * 0.85) * (0.75 + v * 0.55);
	ALPHA = clamp(v * 1.2, 0.0, 1.0) * strength;
}
