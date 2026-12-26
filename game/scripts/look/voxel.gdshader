shader_type spatial;
// 작은 정육면체로 이루어진 이펙트. 조각마다 COLOR(r 뜨거움, gba 날아가는 방향과 거리), INSTANCE_CUSTOM(태어나는 때, 수명, 솟는 높이, 꼬리표)을 갖는다.
// 반투명을 쓰지 않는다. 사라질 때는 옅어지지 않고 작아져서 도트처럼 또렷하다
render_mode unshaded, shadows_disabled, fog_disabled, cull_back;
instance uniform float progress = 0.0;
instance uniform vec4 tint : source_color = vec4(1.0);
// 1이면 사라지지 않고 일렁인다(막기, 결계, 광선)
instance uniform float idle = 0.0;
// 1이면 일정한 빠르기로 퍼진다(규칙이 정한 고리의 자리와 맞춘다)
instance uniform float even = 0.0;
// 꼬리표가 이보다 큰 조각은 그리지 않는다(기둥에 막힌 광선)
instance uniform float clip = 1000.0;
instance uniform float power = 1.15;
// 고리가 지나지 못하는 방향(꼬리표가 각도)
uniform vec2 shades[8];
uniform int shade_count = 0;
varying flat vec3 paint;
varying vec3 side;

void vertex() {
	float age = clamp((progress - INSTANCE_CUSTOM.x) / max(INSTANCE_CUSTOM.y, 0.001), -0.01, 1.01);
	float size = (age < 0.0 || age > 1.0) ? 0.0 : min(age * 9.0 + 0.4, 1.0) * (1.0 - age * age * age * age);
	float heat = COLOR.r - age * 0.6;
	if (idle > 0.5) {
		float beat = sin(TIME * 7.0 + INSTANCE_CUSTOM.w * 5.0 + COLOR.r * 9.0);
		size = 0.78 + 0.22 * beat;
		heat = COLOR.r + 0.16 * beat;
		age = progress;
	} else if (even > 0.5) {
		size = 1.0;
		heat = COLOR.r + 0.12 * sin(TIME * 20.0 + INSTANCE_CUSTOM.w * 11.0);
	}
	if (INSTANCE_CUSTOM.w > clip) {
		size = 0.0;
	}
	for (int i = 0; i < shade_count; i++) {
		float gap = abs(mod(INSTANCE_CUSTOM.w - shades[i].x + PI, TAU) - PI);
		if (gap < shades[i].y) {
			size = 0.0;
		}
	}
	size = floor(size * 6.0 + 0.5) / 6.0;
	float unit = max(length(MODEL_MATRIX[0].xyz), 0.0001);
	float go = even > 0.5 ? age : 1.0 - (1.0 - age) * (1.0 - age);
	VERTEX = VERTEX * size + (COLOR.gba * go + vec3(0.0, INSTANCE_CUSTOM.z * sin(clamp(age, 0.0, 1.0) * PI), 0.0)) / unit;
	// 네 단계의 색: 흰빛, 밝은 색, 제 색, 보라로 식은 색
	vec3 t = tint.rgb;
	// 흰 바탕에 가까운 색도 제 빛깔이 남게 진하게 만든다
	float gray = dot(t, vec3(0.3, 0.55, 0.15));
	vec3 deep = max(mix(vec3(gray), t, 1.35), vec3(0.0));
	paint = heat > 0.9 ? mix(t, vec3(1.0, 0.98, 0.92), 0.7) * power : heat > 0.6 ? mix(deep, t, 0.4) * power : heat > 0.3 ? deep * 0.62 : mix(deep * 0.26, vec3(0.07, 0.025, 0.16), 0.45);
	// 아주 어두운 색(브린의 검은 덩굴): 속은 검고 가장자리만 잿빛으로 빛난다
	if (max(t.r, max(t.g, t.b)) < 0.3) {
		paint = heat > 0.9 ? vec3(0.86, 0.8, 0.9) : heat > 0.6 ? vec3(0.3, 0.24, 0.35) : heat > 0.3 ? vec3(0.07, 0.05, 0.09) : vec3(0.02, 0.012, 0.03);
	}
	side = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec3 n = normalize(side);
	// 윗면은 밝고 옆면은 어두워 작은 조각도 덩어리로 보인다
	ALBEDO = paint * (n.y > 0.6 ? 1.12 : n.x > 0.25 ? 0.5 : 0.72);
}
