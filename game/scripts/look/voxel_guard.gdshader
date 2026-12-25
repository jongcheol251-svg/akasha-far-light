shader_type spatial;
// 막기 이펙트의 조각. 조각마다 제 색과 INSTANCE_CUSTOM(돋아나는 차례 0~1, 흔들리는 폭, 박자, 살아 있는 정도)을 갖는다.
// 살아 있는 정도가 1을 넘으면 넘은 만큼의 빠르기로 떠오르며 작아지는 조각(물방울, 김, 불똥)이다
render_mode unshaded, shadows_disabled, fog_disabled, cull_back;
instance uniform float grow = 1.0;
instance uniform float flash = 0.0;
varying flat vec3 paint;
varying vec3 side;

void vertex() {
	float size = clamp((grow * 1.2 - INSTANCE_CUSTOM.x) * 6.0, 0.0, 1.0);
	float beat = INSTANCE_CUSTOM.z;
	float life = INSTANCE_CUSTOM.w;
	vec3 move = vec3(sin(TIME * 5.3 + beat), 0.7 * sin(TIME * 6.7 + beat * 1.7), cos(TIME * 4.7 + beat)) * INSTANCE_CUSTOM.y;
	float glow = 1.0;
	if (life > 1.0) {
		float go = fract(TIME * (life - 1.0) + beat);
		move.y += go * 1.1;
		size *= 1.0 - go * go;
	} else {
		glow += life * 0.4 * sin(TIME * 8.0 + beat * 3.0);
	}
	size = floor(size * 6.0 + 0.5) / 6.0;
	float unit = max(length(MODEL_MATRIX[0].xyz), 0.0001);
	VERTEX = VERTEX * size + move / unit;
	paint = mix(pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) * glow, vec3(1.0, 0.98, 0.92), flash * 0.75);
	side = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec3 n = normalize(side);
	ALBEDO = paint * (n.y > 0.6 ? 1.15 : n.x > 0.25 ? 0.5 : 0.76);
}
