shader_type spatial;
// 움직이는 틈: 바닥이 찢어져 먼 아래의 별이 비친다. 가장자리로 갈수록 보랏빛으로 타오르고, 가운데로 빨려 든다
render_mode unshaded, shadows_disabled, fog_disabled;
varying vec3 world;
varying vec2 inner;

float rand(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// 꼭짓점의 UV: 가운데 0, 가장자리 1
	inner = UV;
}

void fragment() {
	float edge = inner.x;
	vec2 q = (floor(world.xz * 10.0) + 0.5) / 10.0;
	vec3 color = mix(vec3(0.03, 0.012, 0.1), vec3(0.09, 0.03, 0.24), smoothstep(0.1, 0.8, edge));
	// 안으로 말려 드는 줄
	float pull = fract(edge * 3.0 + TIME * 0.7 + rand(floor(vec2(inner.y * 18.0, 0.0))) * 0.6);
	color += vec3(0.38, 0.2, 0.85) * smoothstep(0.82, 1.0, pull) * smoothstep(0.15, 0.9, edge) * 0.7;
	vec2 cell = floor(q * 2.6);
	float luck = rand(cell);
	vec2 at = (cell + 0.2 + 0.6 * vec2(rand(cell + 3.1), rand(cell + 7.7))) / 2.6;
	vec2 off = abs(q - at);
	color += vec3(0.8, 0.85, 1.0) * step(max(off.x, off.y), 0.06) * step(0.55, luck) * (0.6 + 0.4 * sin(TIME * (1.0 + luck * 3.0) + luck * 40.0));
	color += vec3(0.75, 0.45, 1.0) * smoothstep(0.86, 1.0, edge) * (1.1 + 0.4 * sin(TIME * 5.0));
	ALBEDO = color;
}
