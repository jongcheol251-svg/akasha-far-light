shader_type spatial;
// 밀려오는 파도. 정점의 자리는 모두 여기서 정한다: UV.x 옆으로, UV.y 뒤의 낮은 물(0)에서 마루를 넘어 앞의 발치(1)까지
render_mode unshaded, blend_mix, cull_disabled, depth_draw_opaque, shadows_disabled;
uniform float wide = 10.0;
uniform float tall = 2.1;
uniform float risen = 1.0;
uniform float ahead = 0.0;
// 기둥에 가려 끊긴 곳: x 옆 자리, y 반폭, z 이 앞머리를 지난 뒤부터
uniform vec3 cover[8];
uniform int covers = 0;
uniform float cue = 0.0;
uniform vec4 tone : source_color = vec4(0.0);
varying float along;
varying float open;
varying float high;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	along = (UV.x - 0.5) * 2.0 * wide;
	open = 1.0;
	for (int i = 0; i < covers; i++) {
		if (ahead > cover[i].z) {
			open = min(open, smoothstep(cover[i].y - 0.1, cover[i].y + 0.55, abs(along - cover[i].x)));
		}
	}
	float h = tall * risen * open * (0.88 + 0.13 * sin(along * 0.55 + TIME * 1.7) + 0.08 * sin(along * 1.7 - TIME * 2.6) + 0.05 * sin(along * 4.1 + TIME * 4.0));
	high = h;
	float v = UV.y;
	float sway = 0.16 * sin(along * 0.8 + TIME * 2.1);
	float curl = 0.42 * h / tall * (0.85 + 0.3 * noise(vec2(along * 0.7, TIME * 1.4)));
	vec2 p;
	if (v < 0.5) {
		float s = v / 0.5;
		p = vec2(mix(-3.0, 0.0, s), h * pow(s, 2.4) + 0.05);
	} else if (v < 0.78) {
		// 마루가 앞으로 말린다
		float a = (v - 0.5) / 0.28 * 2.55;
		p = vec2(curl * 1.5 * sin(a) + curl * 0.35 * a, h - curl + curl * cos(a) + 0.05);
	} else {
		// 말린 끝에서 우묵한 앞면을 지나 발치로
		float s = (v - 0.78) / 0.22;
		vec2 lip = vec2(curl * 1.5 * sin(2.55) + curl * 0.35 * 2.55, h - curl + curl * cos(2.55) + 0.05);
		vec2 deep = vec2(-0.35, h * 0.3);
		vec2 foot = vec2(0.75, 0.03);
		p = mix(mix(lip, deep, s), mix(deep, foot, s), s);
	}
	VERTEX = vec3(along, p.y, p.x + sway * risen);
}

void fragment() {
	float v = UV.y;
	float t = TIME;
	// 물살은 언제나 마루 쪽으로 빨려 올라간다
	float flow = noise(vec2(along * 1.6, v * 9.0 - t * 3.2)) * 0.6 + noise(vec2(along * 4.2, v * 20.0 - t * 5.4)) * 0.4;
	float streak = noise(vec2(along * 5.5, v * 4.0 - t * 2.2));
	vec3 deep = vec3(0.015, 0.13, 0.33);
	vec3 mid = vec3(0.03, 0.40, 0.62);
	vec3 thin = vec3(0.32, 0.88, 0.92);
	float up = v < 0.5 ? v / 0.5 : (v < 0.78 ? 1.0 : 1.0 - (v - 0.78) / 0.22);
	vec3 color = mix(deep, mid, smoothstep(0.0, 0.75, up + flow * 0.25 - 0.1));
	color = mix(color, thin, smoothstep(0.72, 1.05, up) * (0.45 + 0.5 * flow));
	color += vec3(0.1, 0.22, 0.24) * smoothstep(0.62, 0.8, flow);
	// 거품: 마루, 말린 끝, 발치, 뒤에 끌리는 줄
	float crest = smoothstep(0.42, 0.56, v) * (1.0 - smoothstep(0.72, 0.84, v));
	float lip = smoothstep(0.70, 0.77, v) * (1.0 - smoothstep(0.78, 0.86, v));
	float foot = smoothstep(0.9, 0.99, v);
	float lace = smoothstep(0.55, 0.72, streak) * (0.35 + 0.65 * smoothstep(0.5, 0.0, v));
	float foam = clamp(crest * smoothstep(0.36, 0.62, flow + 0.12) + lip * (0.55 + 0.6 * flow) + foot * (0.5 + 0.8 * flow) + lace * 0.55, 0.0, 1.0);
	color = mix(color, vec3(0.93, 0.985, 1.0), foam);
	color = mix(color, tone.rgb * (0.2 + dot(color, vec3(0.3, 0.55, 0.15)) * 1.5), step(0.01, tone.a));
	color = mix(color, vec3(1.0, 0.92, 1.0), cue * 0.45);
	float alpha = mix(0.9, 1.0, foam);
	alpha *= smoothstep(0.0, 0.22, v + (flow - 0.5) * 0.16) * smoothstep(0.02, 0.2, high);
	if (alpha < 0.02) { discard; }
	ALBEDO = color;
	ALPHA = alpha;
}
