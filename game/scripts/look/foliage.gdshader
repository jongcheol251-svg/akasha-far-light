shader_type spatial;
// 나뭇잎과 풀. 판의 앞뒤와 상관없이 덩이의 바깥쪽을 향한 것으로 빛을 받아 부드럽게 보이고, 바람에 조금 흔들린다
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform vec4 tone : source_color = vec4(0.3, 0.5, 0.2, 1.0);
uniform sampler2D leaf : source_color, filter_nearest, repeat_disable;
uniform float cards = 1.0;
uniform float sway = 0.05;
uniform float glow = 0.0;
varying vec3 out_dir;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float beat = sin(TIME * 1.1 + at.x * 0.5 + at.z * 0.7) + 0.5 * sin(TIME * 2.3 + at.x * 1.7);
	VERTEX.x += beat * sway * COLOR.a;
	VERTEX.z += cos(TIME * 0.9 + at.z * 0.6) * sway * 0.6 * COLOR.a;
	out_dir = MODELVIEW_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec4 art = texture(leaf, UV);
	if (cards > 0.5 && art.a < 0.5) { discard; }
	vec3 color = tone.rgb * COLOR.r * mix(1.0, art.r, cards) * 1.25;
	ALBEDO = color;
	NORMAL = normalize(out_dir);
	BACKLIGHT = color * 0.35;
	EMISSION = color * glow;
	ROUGHNESS = 1.0;
}
