shader_type spatial;
// Flammen und Rauch der Feuertonnen (kern/feuer.gd): zwei gekreuzte Flaechen, alles gerechnet.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

varying float wer;

float zz(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

float wolke(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(zz(i), zz(i + vec2(1, 0)), f.x), mix(zz(i + vec2(0, 1)), zz(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	wer = fract(MODEL_MATRIX[3].x * 0.37 + MODEL_MATRIX[3].z * 0.71) * 20.0;
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float y = 1.0 - UV.y;                       // 0 = Rand der Tonne
	float t = TIME;
	float n = wolke(vec2(x * 2.2 + wer, y * 7.0 - t * 3.2)) * 0.65 + wolke(vec2(x * 5.0 + wer, y * 14.0 - t * 5.0)) * 0.35;
	float flamme = n * 1.25 - abs(x) * 1.15 - y * 2.1 + 0.55;
	float rauch = wolke(vec2(x * 1.6 + wer - t * 0.2, y * 3.5 - t * 0.9)) - abs(x - y * 0.35) * 1.1 - 0.12;
	float f = smoothstep(0.32, 0.42, flamme);
	float r = smoothstep(0.0, 0.5, rauch) * smoothstep(0.12, 0.35, y) * (1.0 - smoothstep(0.55, 1.0, y)) * 0.42;
	vec3 heiss = mix(vec3(1.0, 0.3, 0.04), vec3(1.0, 0.82, 0.3), smoothstep(0.45, 0.8, flamme));
	ALBEDO = mix(vec3(0.12, 0.115, 0.11), heiss, f);
	ALPHA = max(f, r);
}
