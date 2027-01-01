shader_type spatial;
// 떼 지어 달리는 도트. 한 장의 그림을 여럿이 나누어 쓰고, 보일 칸은 한 마리마다 다르다(INSTANCE_CUSTOM.xy)
render_mode cull_disabled, shadows_disabled, diffuse_lambert, specular_disabled, ambient_light_disabled;
uniform sampler2D sheet : source_color, filter_linear, repeat_disable;
uniform vec2 cell = vec2(1.0);
uniform vec4 flash : source_color = vec4(0.0);
uniform float self_light = 0.5;

void vertex() {
	UV = (UV + INSTANCE_CUSTOM.xy) * cell;
	// 누운 판이 바닥에 파묻히지 않게 깊이만 카메라 쪽으로 당긴다(dot_actor.gdshader와 같다)
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 clip = PROJECTION_MATRIX * view;
	vec4 near = PROJECTION_MATRIX * (view + vec4(0.0, 0.0, 0.7, 0.0));
	clip.z = near.z / near.w * clip.w;
	POSITION = clip;
}

void fragment() {
	vec2 size = vec2(textureSize(sheet, 0));
	vec2 px = UV * size;
	vec2 seam = floor(px + 0.5);
	px = seam + clamp((px - seam) / max(fwidth(px), vec2(0.0001)), -0.5, 0.5);
	vec4 c = texture(sheet, px / size);
	if (c.a < 0.5) { discard; }
	ALBEDO = mix(c.rgb, flash.rgb, flash.a);
	NORMAL = normalize(vec3(0.0, 0.55, 0.85));
	EMISSION = ALBEDO * (self_light + flash.a * 0.8);
	ROUGHNESS = 1.0;
}
