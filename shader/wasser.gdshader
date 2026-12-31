shader_type spatial;
// Fluss: undurchsichtig (billig), zwei wandernde Wellenbilder, Himmel spiegelt sich.
render_mode diffuse_lambert, specular_schlick_ggx, shadows_disabled;

uniform sampler2D wellen : hint_normal, repeat_enable, filter_linear_mipmap;
uniform vec3 tief : source_color = vec3(0.05, 0.16, 0.17);
uniform vec3 hell : source_color = vec3(0.16, 0.33, 0.32);
uniform float ufer_a;      // x-Kanten: dort heller Saum
uniform float ufer_b;
uniform float insel = 0.0;   // 1 = das Meer: Brandung am Strand, Muendung in Flussfarbe
uniform vec2 fluss;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wp.xz;
	float weit = length(wp - CAMERA_POSITION_WORLD);
	vec2 a = texture(wellen, p * 0.045 + vec2(0.0, TIME * 0.022)).xy * 2.0 - 1.0;
	vec2 b = texture(wellen, p * 0.13 + vec2(TIME * 0.013, TIME * 0.035)).xy * 2.0 - 1.0;
	// in der Ferne glatter, sonst funkelt es
	vec2 w = (a * 0.65 + b * 0.5) * mix(0.32, 0.08, smoothstep(20.0, 260.0, weit));
	NORMAL = normalize((VIEW_MATRIX * vec4(w.x, 1.0, w.y, 0.0)).xyz);
	float flach = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float saum = 1.0 - smoothstep(0.1, 0.9 + a.y * 0.8, min(wp.x - ufer_a, ufer_b - wp.x));
	vec3 t1 = tief;
	vec3 h1 = hell;
	if (insel > 0.5) {
		saum *= step(ufer_a, wp.x) * step(abs(wp.z), 322.0);
		float z = abs(wp.z);
		// wie weit draussen (gleich wie Plan.draussen, dazu der Oststrand)
		float d = length(max(vec2(-570.0 - wp.x, z - 570.0), 0.0));
		if (z > 322.0) d = max(d, wp.x - 544.0);
		// zwischen den Molen der Muendung ist es noch Flusswasser
		float m = step(fluss.x, wp.x) * step(wp.x, fluss.y) * (1.0 - smoothstep(600.0, 694.0, z));
		t1 = mix(t1, vec3(0.05, 0.16, 0.17), m);
		h1 = mix(h1, vec3(0.16, 0.33, 0.32), m);
		// am Ufer heller und gruener, Wellen laufen auf den Sand zu
		float ab = d - 99.0 + a.x * 2.2;
		float seicht = (1.0 - smoothstep(0.0, 34.0, ab)) * (1.0 - m) * step(0.5, d) * (1.0 - smoothstep(300.0, 700.0, weit));
		h1 = mix(h1, vec3(0.24, 0.55, 0.54), seicht * 0.8);
		t1 = mix(t1, vec3(0.1, 0.36, 0.4), seicht * 0.8);
		float lauf = fract(ab / 11.0 + TIME * 0.11 + b.x * 0.08);
		float kamm = smoothstep(0.80, 0.93, lauf) * (1.0 - smoothstep(0.95, 1.0, lauf)) * (0.55 + 0.45 * b.y);
		float rand = 1.0 - smoothstep(0.6, 2.6 + 1.2 * sin(TIME * 0.7 + wp.x * 0.05 + wp.z * 0.05), ab + b.y * 1.4);
		saum = max(saum, seicht * max(kamm * 1.5, rand * 1.7));
	}
	ALBEDO = mix(mix(t1, h1, clamp(0.35 + a.x * 0.8 + b.y * 0.5, 0.0, 1.0) * 0.7), mix(vec3(0.55, 0.65, 0.63), vec3(0.86, 0.92, 0.92), insel), clamp(saum * 0.45, 0.0, 0.85));
	ROUGHNESS = 0.12;
	METALLIC = 0.15 + 0.45 * flach;
	SPECULAR = 0.6;
}
