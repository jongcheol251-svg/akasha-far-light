shader_type spatial;
// 정육면체로 쌓은 물건(방패, 화살, 탄). 조각마다 제 색을 갖는다
render_mode unshaded, shadows_disabled, fog_disabled, cull_back;
instance uniform float power = 1.0;
varying flat vec3 paint;
varying vec3 side;

void vertex() {
	paint = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) * power;
	side = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec3 n = normalize(side);
	ALBEDO = paint * (n.y > 0.6 ? 1.15 : n.x > 0.25 ? 0.5 : 0.75);
}
