shader_type spatial;
// 도트 인물. 판은 카메라와 나란하고 그림자는 원래 도형이 따로 만든다
render_mode cull_disabled, shadows_disabled, diffuse_lambert, specular_disabled, ambient_light_disabled;
uniform sampler2D sheet : source_color, filter_linear, repeat_disable;
uniform vec2 cell = vec2(1.0);
uniform vec2 pick = vec2(0.0);
uniform vec4 flash : source_color = vec4(0.0);
uniform float nudge = 0.6;
uniform float self_light = 0.4;
// 쓰러질 때: gone이 1로 가면 도트가 하나씩 사라지고, 사라지는 가장자리는 burn 색으로 빛난다. rise면 아래부터 위로 사라진다
uniform float gone = 0.0;
uniform vec4 burn : source_color = vec4(1.0, 0.8, 0.4, 1.0);
uniform float rise = 0.0;
// 강화 적: 윤곽을 두르는 빛. a가 0이면 없다
uniform vec4 rim : source_color = vec4(0.0);
uniform float rim_wide = 2.0;
// 비치는 허깨비: 0이면 또렷하고 1에 가까울수록 도트가 성기게 빠진다
uniform float veil = 0.0;
varying vec2 spot;

void vertex() {
	spot = UV;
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
	if (c.a < 0.5) {
		if (rim.a <= 0.0 || gone > 0.0) { discard; }
		float near = 0.0;
		vec2 step_ = rim_wide / size;
		vec2 low = floor(UV / cell) * cell;
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.785398;
			vec2 q = UV + vec2(cos(a), sin(a)) * step_;
			if (all(greaterThan(q, low)) && all(lessThan(q, low + cell))) { near = max(near, texture(sheet, q).a); }
		}
		if (near < 0.5) { discard; }
		c = vec4(rim.rgb, 1.0);
	}
	if (veil > 0.0) {
		vec2 dot = mod(floor(UV * size * 0.5), 4.0);
		float order = mod(dot.x * 5.0 + dot.y * 7.0 + mod(dot.x + dot.y, 2.0) * 8.0, 16.0);
		if ((order + 0.5) / 16.0 < veil) { discard; }
	}
	vec3 tone = c.rgb;
	float edge = 0.0;
	if (gone > 0.0) {
		vec2 dot = floor(UV * size * 0.5);
		float grain = fract(sin(dot.x * 12.9898 + dot.y * 78.233) * 43758.5453);
		float when = mix(grain, grain * 0.35 + (1.0 - spot.y) * 0.65, rise);
		if (when < gone) { discard; }
		edge = smoothstep(0.24, 0.0, when - gone);
		tone = mix(tone, burn.rgb, edge);
	}
	ALBEDO = mix(tone, flash.rgb, flash.a);
	NORMAL = normalize(vec3(0.0, 0.55, 0.85));
	EMISSION = ALBEDO * (self_light + flash.a * 0.8 + edge * 1.6);
	ROUGHNESS = 1.0;
}
