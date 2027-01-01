shader_type spatial;
render_mode cull_back;
// Das Katana (figuren/katana.gd). UV: x = quer (-1 Ruecken, 1 Schneide), y = laengs (0 Knauf, 1 Spitze).
// COLOR.r: 0 = Klinge, 0.5 = Griff, 1 = Stichblatt und Knauf

uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform float blut = 0.0;
uniform float offen = 1.0;          // waechst aus der Hand

varying float teil;

void vertex() {
	teil = COLOR.r;
}

void fragment() {
	if (UV.y > 0.23 + offen) {
		discard;
	}
	vec3 n = normalize(NORMAL);
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	float bild = mix(0.40, 0.12, smoothstep(-0.75, -0.05, r.y));       // gespiegelt wie im Anzug: Himmel, Horizont, Boden
	bild = mix(bild, 1.0, smoothstep(-0.02, 0.20, r.y));
	bild = mix(bild, 0.42, smoothstep(0.35, 0.9, r.y));
	if (teil < 0.25) {
		float fein = textureLod(rauschen, vec2(UV.y * 2.2, 0.3), 1.0).r;
		float haerte = smoothstep(-0.02, 0.05, UV.x - 0.18 - (fein - 0.5) * 0.5);      // die helle Linie an der Schneide
		vec3 stahl = mix(vec3(0.50, 0.53, 0.58), vec3(0.86, 0.89, 0.93), haerte);
		ALBEDO = stahl * (0.16 + 0.66 * bild);
		METALLIC = 0.5;
		ROUGHNESS = mix(0.20, 0.34, haerte);
		EMISSION = stahl * (0.10 + bild * 0.22);
		if (blut > 0.01) {
			// von der Schneide her, an der Spitze mehr, mit Laufspuren zum Griff
			float a = textureLod(rauschen, vec2(UV.y * 1.3 + 0.17, UV.x * 0.09 + 0.6), 0.0).r;
			float b = textureLod(rauschen, vec2(UV.y * 6.0, UV.x * 0.35), 1.0).r;
			float nass = a * 0.62 + b * 0.38 + 0.16 * UV.x + 0.22 * (UV.y - 0.6) - (0.90 - 0.44 * blut);
			float film = smoothstep(0.0, 0.035, nass);
			float dick = smoothstep(0.03, 0.22, nass);
			vec3 rot = mix(vec3(0.30, 0.004, 0.006), vec3(0.11, 0.001, 0.003), dick);
			ALBEDO = mix(ALBEDO, rot * (0.65 + 0.6 * bild), film * 0.97);
			EMISSION = mix(EMISSION, rot * bild * 0.10, film);
			METALLIC *= 1.0 - film;
			ROUGHNESS = mix(ROUGHNESS, 0.24, film);
		}
	} else if (teil < 0.75) {
		// schwarz gewickelt, in den Rauten dazwischen meine Farbe
		vec2 p = vec2(UV.x * 0.9, UV.y * 46.0);
		float raute = abs(fract(p.x * 0.5 + p.y * 0.5) - 0.5) + abs(fract(p.x * 0.5 - p.y * 0.5) - 0.5);
		float fern = clamp(fwidth(p.y) * 1.2, 0.0, 1.0);
		float rot = mix(smoothstep(0.62, 0.70, raute), 0.22, fern);
		ALBEDO = mix(vec3(0.022, 0.022, 0.026), vec3(0.50, 0.02, 0.05), rot);
		ROUGHNESS = 0.62;
		SPECULAR = 0.35;
	} else {
		vec3 eisen = vec3(0.13, 0.13, 0.15);
		ALBEDO = eisen * (0.35 + 0.8 * bild);
		METALLIC = 0.4;
		ROUGHNESS = 0.38;
	}
}
