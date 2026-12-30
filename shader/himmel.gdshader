shader_type sky;
// Himmel: Verlauf, Sonne, Wolken, Sterne und Mond.

uniform vec3 oben : source_color = vec3(0.2, 0.45, 0.85);
uniform vec3 horizont : source_color = vec3(0.7, 0.82, 0.92);
uniform vec3 sonne_farbe : source_color = vec3(1.0, 0.85, 0.6);
uniform vec3 sonne_richtung = vec3(0.0, 1.0, 0.0);
uniform float wolken = 0.35;
uniform float sterne = 0.0;
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;

void sky() {
	vec3 d = EYEDIR;
	float h = max(d.y, 0.0);
	vec3 c = mix(horizont, oben, pow(h, 0.55));
	float s = max(dot(d, sonne_richtung), 0.0);
	c += sonne_farbe * (pow(s, 600.0) * 6.0 + pow(s, 24.0) * 0.35 + pow(s, 4.0) * 0.12) * (1.0 - wolken * 0.7);
	if (d.y > 0.0) {
		vec2 uv = d.xz / (d.y + 0.14);
		float n = texture(rauschen, uv * 0.11 + vec2(TIME * 0.0016, 0.0)).r * 0.65
			+ texture(rauschen, uv * 0.31 + vec2(TIME * 0.004, TIME * 0.001)).r * 0.35;
		float k = smoothstep(0.72 - wolken * 0.55, 0.92 - wolken * 0.4, n) * smoothstep(0.02, 0.22, d.y);
		float schatten = texture(rauschen, uv * 0.11 + vec2(TIME * 0.0016 + 0.012, 0.02)).r;
		vec3 wf = mix(horizont * 1.25 + sonne_farbe * 0.25, horizont * 0.75, smoothstep(0.45, 0.8, schatten));
		c = mix(c, wf * mix(1.0, 0.7, wolken), k * 0.92);
		if (sterne > 0.01) {
			vec2 g = uv * 70.0;
			float z = fract(sin(dot(floor(g), vec2(127.1, 311.7))) * 43758.5);
			float punkt = smoothstep(0.35, 0.05, length(fract(g) - 0.5)) * step(0.975, z);
			c += vec3(punkt * sterne * (1.0 - k) * smoothstep(0.05, 0.3, d.y) * (0.6 + 0.4 * sin(TIME * 2.0 + z * 90.0)));
			float mond = smoothstep(0.9993, 0.9996, dot(d, normalize(vec3(-0.45, 0.55, -0.7))));
			c = mix(c, vec3(0.85, 0.9, 1.0), mond * sterne * (1.0 - k));
		}
	}
	if (d.y < 0.0) {
		c = mix(horizont, horizont * 0.6, clamp(-d.y * 4.0, 0.0, 1.0));
	}
	COLOR = c;
}
