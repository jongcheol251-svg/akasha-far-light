shader_type spatial;
// 밟으면 다치는 용암 웅덩이. 검게 굳은 바위 테두리와 그 안쪽의 하얗게 달아오른 선이 어디까지 위험한지 또렷하게 보여 준다.
// 배경의 쇳물(melt.gdshader)보다 훨씬 밝고, 굳은 조각이 떠다닌다
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float radius = 2.0;
// 싸우는 동안 1, 아니면 식어서 0
uniform float live = 1.0;
// 알파가 0보다 크면 이 색으로 물들인다(외우주)
uniform vec4 tone : source_color = vec4(0.0);
varying vec3 at;
varying vec3 world;

void vertex() {
	at = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 q = (floor(world.xz * 14.0) + 0.5) / 14.0;
	vec2 near = at.xz + (q - world.xz);
	float ragged = texture(noise, q * 0.11).r - 0.5;
	float far = length(near) + ragged * 0.16;
	if (far > radius + 0.1) {
		discard;
	}
	float t = TIME;
	float deep = radius - far;
	float flow = texture(noise, q * 0.07 + vec2(t * 0.016, -t * 0.011)).r;
	float swirl = texture(noise, q * 0.13 - vec2(t * 0.013, t * 0.017)).r;
	float heat = clamp(0.62 + (flow + swirl - 1.0) * 1.6, 0.0, 1.0);
	heat = floor(heat * 5.0 + 0.5) / 5.0;
	vec3 color = mix(vec3(0.86, 0.12, 0.02), vec3(1.0, 0.42, 0.04), smoothstep(0.15, 0.8, heat));
	color = mix(color, vec3(1.0, 0.82, 0.3), smoothstep(0.86, 1.0, heat));
	// 떠다니는 굳은 껍질
	float plate = smoothstep(0.6, 0.64, texture(noise, q * 0.1 + vec2(-t * 0.007, t * 0.005)).r);
	color = mix(color, vec3(0.2, 0.05, 0.07), plate * step(0.42, deep));
	// 테두리: 바깥은 검은 바위, 안쪽은 숨 쉬듯 밝아지는 선
	float line = step(0.2, deep) * step(deep, 0.36);
	color = mix(color, vec3(1.0, 0.97, 0.74) * (0.9 + 0.35 * sin(t * 5.0)), line);
	float rock = step(deep, 0.2);
	color = mix(color, vec3(0.012, 0.008, 0.016) + 0.03 * step(0.12, ragged), rock);
	if (tone.a > 0.01) {
		color = mix(color, tone.rgb * (0.2 + dot(color, vec3(0.45, 0.45, 0.1)) * 1.5), 1.0 - rock);
	}
	ALBEDO = mix(vec3(0.13, 0.09, 0.12) * (0.7 + heat * 0.5), color * 1.12, live);
}
