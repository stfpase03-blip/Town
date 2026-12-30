shader_type spatial;
// Fluss: undurchsichtig (billig), zwei wandernde Wellenbilder, Himmel spiegelt sich.
render_mode diffuse_lambert, specular_schlick_ggx, shadows_disabled;

uniform sampler2D wellen : hint_normal, repeat_enable, filter_linear_mipmap;
uniform vec3 tief : source_color = vec3(0.05, 0.16, 0.17);
uniform vec3 hell : source_color = vec3(0.16, 0.33, 0.32);
uniform float ufer_a;      // x-Kanten: dort heller Saum
uniform float ufer_b;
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
	ALBEDO = mix(mix(tief, hell, clamp(0.35 + a.x * 0.8 + b.y * 0.5, 0.0, 1.0) * 0.7), vec3(0.55, 0.65, 0.63), saum * 0.45);
	ROUGHNESS = 0.12;
	METALLIC = 0.15 + 0.45 * flach;
	SPECULAR = 0.6;
}
