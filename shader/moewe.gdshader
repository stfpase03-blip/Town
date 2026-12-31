shader_type spatial;
// Moewen: jede zieht ihren eigenen Kreis, schlaegt ein paar Mal mit den Fluegeln und segelt dann.
render_mode unshaded, cull_disabled, shadows_disabled;

varying vec3 farbe;

void vertex() {
	vec4 z = INSTANCE_CUSTOM;
	float r = 14.0 + z.x * 42.0;
	float w = TIME * (5.0 + z.y * 3.0) / r * (z.w > 0.5 ? 1.0 : -1.0) + z.z * 6.283;
	float schlag = sin(TIME * (7.0 + z.x * 2.0) + z.y * 20.0) * smoothstep(-0.2, 0.4, sin(TIME * 0.45 + z.z * 30.0));
	vec3 p = VERTEX * 1.15;
	p.y += abs(VERTEX.x) * (0.18 + schlag * 0.55);
	// in die Kurve legen, Nase nach vorn
	float s = z.w > 0.5 ? 1.0 : -1.0;
	p.y += VERTEX.x * 0.3 * s;
	float a = -w - (s > 0.0 ? 3.14159 : 0.0);
	mat2 d = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a)));
	p.xz = d * p.xz;
	VERTEX = p + vec3(cos(w) * r, 2.0 + z.y * 17.0 + sin(w * 1.7) * 2.0, sin(w) * r);
	farbe = COLOR.rgb;
}

void fragment() {
	ALBEDO = farbe * 0.92;
}
