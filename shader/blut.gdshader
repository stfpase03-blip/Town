shader_type spatial;
render_mode cull_disabled;
// Blutflecken: ein flaches Viereck je Fleck, die Form rechnet der Shader.
// INSTANCE_CUSTOM: Zufall, Zeit der Entstehung, Art (0 Tropfen, 1 Spritzer, 2 Lache), Wachszeit

uniform float jetzt = 0.0;
uniform float halten = 90.0;      // Sekunden, danach trocknet er weg

varying flat vec4 was;
varying vec2 p;

void vertex() {
	was = INSTANCE_CUSTOM;
	p = VERTEX.xz * 2.0;
	// ein wenig zur Kamera, damit er nie mit dem Boden flimmert; jeder Fleck anders, sonst flimmern sie
	// untereinander. Reihenfolge: Krater im Boden < Blut < Loch in Scheibe und Wand (schaden.gdshader)
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	v.xyz *= 0.9965 - 0.00001 * float(INSTANCE_ID);
	POSITION = PROJECTION_MATRIX * v;
}

float zz(vec2 q) {
	return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453);
}

float welle(float a, float z) {
	return sin(a * 3.0 + z * 40.0) * 0.5 + sin(a * 5.0 - z * 71.0) * 0.32 + sin(a * 9.0 + z * 23.0) * 0.18;
}

void fragment() {
	float alter = jetzt - was.y;
	float gross = was.w > 0.01 ? mix(0.25, 1.0, 1.0 - pow(1.0 - clamp(alter / was.w, 0.0, 1.0), 2.0)) : 1.0;
	gross *= 1.0 - smoothstep(halten - 12.0, halten, alter);
	vec2 q = p / max(gross, 0.001);
	float l = length(q);
	float a = atan(q.y, q.x);
	float d;                          // > 0 = im Fleck
	if (was.z > 1.5) {
		d = 0.78 + 0.16 * welle(a, was.x) - l;
	} else if (was.z > 0.5) {
		// Kern mit Strahlen und einzelnen Tropfen darum
		// verzogener Winkel: die Strahlen stehen ungleich dicht und sind verschieden lang
		float w = (a + 0.7 * sin(a + was.x * 50.0) + 0.3 * sin(a * 2.0 + was.x * 90.0)) * 13.0 / 6.28318 + 6.5;
		float nr = mod(floor(w), 13.0);
		float lang = zz(vec2(nr, was.x));
		float strahl = pow(1.0 - abs(fract(w) - 0.5) * 2.0, 2.5) * lang * lang * lang * 0.62;
		d = 0.3 + 0.1 * welle(a, was.x) + strahl - l;
		vec2 g = q * 5.0;
		vec2 i = floor(g);
		float z = zz(i + was.x * 17.0);
		vec2 o = vec2(zz(i + 3.1 + was.x), zz(i + 7.7 + was.x)) * 0.5 + 0.25;
		if (z > 0.45 + l * 0.4 && l < 0.95) d = max(d, (0.3 * (z - 0.4) - length(fract(g) - o)) / 5.0);
	} else {
		d = 0.8 + 0.1 * welle(a, was.x) - l;
	}
	if (d < 0.0 || gross < 0.02) discard;
	float trocken = clamp(alter / 45.0, 0.0, 1.0);
	float rand = smoothstep(0.0, 0.12, d);
	ALBEDO = mix(vec3(0.13, 0.002, 0.003), vec3(0.045, 0.005, 0.005), trocken) * mix(0.7, 1.0, rand);
	ROUGHNESS = mix(0.38, 0.85, trocken);
	SPECULAR = mix(0.3, 0.1, trocken);
}
