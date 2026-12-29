shader_type spatial;
// 쇳물. 식은 껍질이 떠다니고 그 틈으로 빛이 샌다
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float power = 1.0;
// 알파가 0보다 크면 이 색으로 물들인다(외우주)
uniform vec4 tone : source_color = vec4(0.0);
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 q = (floor(world.xz * 16.0) + 0.5) / 16.0;
	float t = TIME;
	float a = texture(noise, q * 0.05 + vec2(t * 0.006, t * 0.004)).r;
	float b = texture(noise, q * 0.09 - vec2(t * 0.005, t * 0.008)).r;
	float crack = 1.0 - smoothstep(0.0, 0.16, abs(a + b - 1.0));
	float pool = smoothstep(0.56, 0.7, texture(noise, q * 0.03 + t * 0.003).r);
	float heat = clamp(crack * 0.75 + pool * 0.8, 0.0, 1.0);
	// 멀리 있는 쇳물은 어둡고 조용하게
	heat *= power < 0.5 ? 0.62 : 1.0;
	heat = floor(heat * 5.0 + 0.5) / 5.0;
	vec3 color = mix(vec3(0.09, 0.02, 0.05), vec3(0.95, 0.24, 0.05), smoothstep(0.0, 0.7, heat));
	color = mix(color, vec3(1.0, 0.66, 0.22), smoothstep(0.7, 1.0, heat));
	color = mix(color, tone.rgb * (0.12 + dot(color, vec3(0.4, 0.5, 0.1)) * 1.5), step(0.01, tone.a));
	ALBEDO = color * power * (0.92 + 0.08 * sin(t * 1.3 + q.x * 0.2));
}
