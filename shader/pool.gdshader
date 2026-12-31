shader_type spatial;
// Schwimmbecken: undurchsichtig (billig), der gekachelte Boden wird dazugerechnet, Lichtnetze wandern darueber.
render_mode diffuse_lambert, specular_schlick_ggx, shadows_disabled;

uniform sampler2D wellen : hint_normal, repeat_enable, filter_linear_mipmap;
varying vec3 wp;

float linie(vec2 p, float breit) {
	vec2 w = fwidth(p) + 0.001;
	vec2 d = abs(fract(p + 0.5) - 0.5);
	vec2 s = (1.0 - smoothstep(vec2(breit), vec2(breit) + w, d)) * clamp(0.12 / w, 0.0, 1.0);
	return max(s.x, s.y);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 weg = wp - CAMERA_POSITION_WORLD;
	float weit = length(weg);
	vec3 blick = weg / weit;
	vec2 a = texture(wellen, wp.xz * 0.11 + vec2(TIME * 0.02, TIME * 0.016)).xy * 2.0 - 1.0;
	vec2 b = texture(wellen, wp.xz * 0.23 - vec2(TIME * 0.027, TIME * -0.012)).xy * 2.0 - 1.0;
	vec2 w = (a + b * 0.6) * mix(0.16, 0.04, smoothstep(15.0, 120.0, weit));
	NORMAL = normalize((VIEW_MATRIX * vec4(w.x, 1.0, w.y, 0.0)).xyz);
	// Blick gebrochen bis zum Boden, 1,2 m tief
	vec3 unten = refract(blick, normalize(vec3(w.x, 1.0, w.y)), 0.75);
	vec2 p = wp.xz + unten.xz / max(-unten.y, 0.35) * 1.2;
	float kachel = linie(p * 3.0, 0.035);
	float netz = pow(clamp(1.0 - abs(a.x + b.y) * 1.6, 0.0, 1.0), 3.0);
	vec3 f = mix(vec3(0.10, 0.46, 0.58), vec3(0.24, 0.66, 0.74), clamp(0.5 + a.y * 0.7, 0.0, 1.0));
	f = mix(f, f * 0.72, kachel * (1.0 - smoothstep(12.0, 45.0, weit)));
	f += vec3(0.16, 0.2, 0.18) * netz;
	ALBEDO = f;
	float flach = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ROUGHNESS = 0.08;
	METALLIC = 0.1 + 0.5 * flach;
	SPECULAR = 0.6;
}
