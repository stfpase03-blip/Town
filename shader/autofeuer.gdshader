shader_type spatial;
// Brennendes Auto (kern/explosion.gd): breite, zerrissene Flammen auf drei gekreuzten Flaechen.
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
	float y = 1.0 - UV.y;
	float t = TIME;
	float w = wer + UV2.x;
	float n = wolke(vec2(x * 2.6 + w, y * 3.6 - t * 3.0)) * 0.55 + wolke(vec2(x * 5.5 - w, y * 8.0 - t * 5.2)) * 0.3 + wolke(vec2(x * 11.0 + w, y * 15.0 - t * 7.5)) * 0.15;
	// mehrere Zungen nebeneinander, oben zerrissen
	float zunge = 0.72 + 0.28 * sin(x * 5.0 + w + sin(t * 1.7 + w) * 0.8);
	float flamme = n * 1.5 - pow(abs(x), 3.0) * 1.1 - y * 1.05 / zunge + 0.24;
	float f = smoothstep(0.30, 0.42, flamme) * smoothstep(0.0, 0.06, y);
	vec3 rot = vec3(0.85, 0.12, 0.015);
	vec3 heiss = mix(rot, vec3(1.0, 0.42, 0.05), smoothstep(0.36, 0.56, flamme));
	heiss = mix(heiss, vec3(1.0, 0.86, 0.38), smoothstep(0.62, 0.92, flamme));
	ALBEDO = heiss;
	ALPHA = f * 0.94;
}
