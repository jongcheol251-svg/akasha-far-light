shader_type canvas_item;
// 전장을 덮는 어둠. holes의 둘레만 보인다: xy 화면의 자리, z 반지름, w 가장자리가 흐려지는 폭(모두 픽셀)
uniform vec4 shade : source_color = vec4(0.02, 0.01, 0.06, 1.0);
uniform float dark = 0.0;
uniform vec4 holes[8];
uniform int count = 0;
uniform vec2 screen = vec2(1280.0, 720.0);
uniform float squash = 0.72;

void fragment() {
	vec2 p = UV * screen;
	float open = 0.0;
	for (int i = 0; i < count; i++) {
		vec2 d = p - holes[i].xy;
		// 바닥의 원은 내려다본 만큼 납작하게 보인다
		d.y /= squash;
		open = max(open, 1.0 - smoothstep(holes[i].z - holes[i].w, holes[i].z + holes[i].w, length(d)));
	}
	COLOR = vec4(shade.rgb, dark * (1.0 - open));
}
