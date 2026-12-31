shader_type spatial;
// 터지기 직전의 행성: 어두운 껍질의 금이 heat만큼 벌어져 빛이 샌다
render_mode unshaded, shadows_disabled;
uniform vec4 rock : source_color = vec4(0.12, 0.1, 0.3, 1.0);
uniform vec4 glow : source_color = vec4(1.0, 0.82, 0.4, 1.0);
uniform float heat = 0.0;
varying vec3 at;

vec3 hash3(vec3 p) { return fract(sin(vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)))) * 43758.5453); }

void vertex() { at = VERTEX; }

void fragment() {
	vec3 g = normalize(at) * 2.3;
	vec3 c = floor(g);
	float a = 9.0;
	float b = 9.0;
	float who = 0.0;
	for (int z = -1; z <= 1; z++) for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec3 n = c + vec3(float(x), float(y), float(z));
		vec3 o = hash3(n);
		float d = length(n + o - g);
		if (d < a) { b = a; a = d; who = o.x; } else if (d < b) { b = d; }
	}
	float crack = 1.0 - smoothstep(0.01, 0.03 + 0.2 * heat, b - a);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float light = 0.45 + 0.75 * clamp(dot(NORMAL, normalize(vec3(-0.4, 0.8, 0.4))), 0.0, 1.0);
	vec3 color = rock.rgb * (0.7 + 0.7 * who) * light;
	color = mix(color, glow.rgb * (1.0 + heat), crack * (0.35 + 0.65 * heat));
	color += glow.rgb * rim * (0.25 + 0.7 * heat);
	color = mix(color, vec3(1.0, 0.97, 0.88), smoothstep(0.85, 1.0, heat) * 0.7);
	ALBEDO = color;
}
