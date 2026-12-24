shader_type spatial;
// 도트 인물. 판은 카메라와 나란하고 그림자는 원래 도형이 따로 만든다
render_mode cull_disabled, shadows_disabled, diffuse_lambert, specular_disabled, ambient_light_disabled;
uniform sampler2D sheet : source_color, filter_linear, repeat_disable;
uniform vec2 cell = vec2(1.0);
uniform vec2 pick = vec2(0.0);
uniform vec4 flash : source_color = vec4(0.0);
uniform float nudge = 0.6;
uniform float self_light = 0.4;

void vertex() {
	UV = (UV + pick) * cell;
	// 누운 판이 바닥이나 뒤의 물체에 파묻히지 않게 깊이만 카메라 쪽으로 당긴다
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 clip = PROJECTION_MATRIX * view;
	vec4 near = PROJECTION_MATRIX * (view + vec4(0.0, 0.0, nudge, 0.0));
	clip.z = near.z / near.w * clip.w;
	POSITION = clip;
}

void fragment() {
	// 도트의 가장자리만 한 픽셀 폭으로 부드럽게: 움직일 때 도트가 들쭉날쭉해지지 않는다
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
