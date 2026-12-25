shader_type spatial;
// 가르간투아: 에메랄드해, 붉은 숲과 푸른 숲, 옅은 구름. 가장자리는 공기로 빛난다
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;

void fragment() {
	vec2 q = floor(UV * vec2(420.0, 210.0)) / vec2(420.0, 210.0);
	float land = texture(noise, q * vec2(3.0, 1.6)).r * 0.7 + texture(noise, q * vec2(9.0, 5.0)).r * 0.3;
	float kind = texture(noise, q * vec2(4.0, 2.0) + 0.37).r;
	float cloud = texture(noise, q * vec2(5.0, 9.0) + TIME * 0.0006).r;
	vec3 color = mix(vec3(0.02, 0.32, 0.3), vec3(0.08, 0.56, 0.47), smoothstep(0.38, 0.52, land));
	vec3 ground = mix(vec3(0.16, 0.36, 0.17), vec3(0.55, 0.2, 0.14), step(0.5, kind));
	color = mix(color, vec3(0.8, 0.7, 0.48), step(0.535, land));
	color = mix(color, ground, step(0.54, land));
	color = mix(color, vec3(0.95, 0.93, 0.9), smoothstep(0.62, 0.7, cloud) * 0.7);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = color;
	EMISSION = color * 0.12 + vec3(0.45, 0.85, 0.85) * rim * 0.8;
}
