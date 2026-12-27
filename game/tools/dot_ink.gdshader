shader_type spatial;
// 인형을 찍을 때 쓰는 재질. 색 대신 '몇 번째 색인가', 부위 번호, 깊이를 적는다. 실제 색은 fine_doll.gd의 표가 정한다
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec3 tones = vec3(7.0, 7.0, 8.0);
uniform float part = 1.0;
uniform float bias = 0.0;

vec3 raw(vec3 c) {
	return mix(pow((c + vec3(0.055)) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void fragment() {
	vec3 n = normalize(NORMAL);
	n *= dot(n, VIEW) < 0.0 ? -1.0 : 1.0;
	// 빛은 화면의 왼쪽 위에서 온다. 인형이 돌아도 바뀌지 않는다
	float lit = dot(n, normalize(vec3(-0.55, 0.62, 0.56))) + bias;
	float tone = lit > 0.80 ? tones.x : (lit > 0.34 ? tones.y : tones.z);
	float depth = clamp((-VERTEX.z - 98.0) / 4.0, 0.0, 1.0);
	ALBEDO = raw(vec3(tone * 8.0 / 255.0, part * 4.0 / 255.0, depth));
}
