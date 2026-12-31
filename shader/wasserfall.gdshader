shader_type spatial;
// Kleiner Wasserfall: weisse Straehnen laufen nach unten, oben glatt und blau, unten Schaum.
render_mode diffuse_lambert, specular_schlick_ggx, shadows_disabled, cull_disabled;

uniform sampler2D rauschen : repeat_enable, filter_linear_mipmap;
varying vec2 m;      // Meter: quer, von oben
varying float h;

void vertex() {
	float b = length(MODEL_MATRIX[0].xyz);
	h = length(MODEL_MATRIX[1].xyz);
	m = vec2(VERTEX.x * b, -VERTEX.y * h);
	// unten etwas vor, wie ein Bogen
	VERTEX.z += 0.14 * VERTEX.y * VERTEX.y;
}

void fragment() {
	float v = m.y;
	float a = texture(rauschen, vec2(m.x * 0.42, v * 0.09 - TIME * 0.34)).r;
	float b = texture(rauschen, vec2(m.x * 1.1 + 0.37, v * 0.16 - TIME * 0.55)).r;
	float weiss = smoothstep(0.5, 0.78, a * 0.6 + b * 0.55 + v / h * 0.14);
	weiss = max(weiss, smoothstep(0.72, 1.0, v / h + b * 0.22) * 0.9);
	ALBEDO = mix(vec3(0.34, 0.62, 0.7), vec3(0.93, 0.97, 0.98), clamp(weiss, 0.0, 1.0));
	ROUGHNESS = 0.25;
	SPECULAR = 0.5;
}
