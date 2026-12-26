shader_type canvas_item;
// 얼굴 그림의 아래 끝과 양옆 아래 모서리를 서서히 지워, 잘린 선이 보이지 않게 한다
uniform float start = 0.7;
uniform float corner = 0.16;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float low = 1.0 - smoothstep(start, 0.985, UV.y);
	float side = smoothstep(0.0, corner, min(UV.x, 1.0 - UV.x));
	c.a *= low * mix(1.0, side, smoothstep(0.35, 0.8, UV.y));
	COLOR = c * COLOR;
}
