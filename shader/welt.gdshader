shader_type spatial;
render_mode cull_back;
// Ein Material fuer alles Gebaute: Farbe aus den Ecken, Struktur aus dem Textur-Stapel.
// Fassaden bekommen ihre Fenster hier.

uniform sampler2DArray tex : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 mp;
varying vec3 mn;
varying flat int schicht;
varying flat int art;

const float MASS[13] = float[](1.0, 0.35, 0.55, 0.5, 0.45, 0.6, 0.3, 0.5, 1.2, 0.2, 0.5, 0.25, 0.35);

// je Muster: Achsabstand, Stockwerk, Fensterbreite (Anteil), unten, oben (Anteil des Stockwerks)
const float ACHSE[6] = float[](4.2, 2.4, 1.6, 3.2, 3.0, 5.0);
const float BREIT[6] = float[](0.72, 0.5, 0.88, 0.94, 0.62, 0.86);
const float UNTEN[6] = float[](0.22, 0.14, 0.08, 0.05, 0.26, 0.06);
const float OBEN[6] = float[](0.82, 0.9, 0.94, 0.95, 0.80, 0.82);

void vertex() {
	mp = VERTEX;
	mn = NORMAL;
	schicht = int(UV.x + 0.5);
	art = int(UV.y + 0.5);
}

float zz(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// weiche Kante, damit ferne Fenster nicht flimmern
float streifen(float x, float a, float b, float w) {
	return smoothstep(a - w, a + w, x) - smoothstep(b - w, b + w, x);
}

void fragment() {
	vec3 an = abs(mn);
	vec2 uv = an.y > 0.6 ? mp.xz : (an.x > an.z ? vec2(mp.z, -mp.y) : vec2(mp.x, -mp.y));
	vec3 d = texture(tex, vec3(uv * MASS[schicht], float(schicht))).rgb * 2.0;
	vec3 grund = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = grund * pow(d, vec3(1.3));
	ROUGHNESS = schicht == 9 ? 0.92 : 0.85;
	SPECULAR = 0.3;
	if (art == 12) {
		int m = int(COLOR.a * 8.0 + 0.5);
		float u = UV2.x;
		float breite = UV2.y;
		float stock = m == 5 ? 6.0 : 3.8;
		float ab = m == 5 ? 0.0 : 6.0;
		// ganze Achsen, mittig auf der Wand, an den Ecken bleibt Mauerwerk
		float achse = ACHSE[m];
		float zahl = floor((breite - 1.2) / achse);
		float x = (u - (breite - zahl * achse) * 0.5) / achse;
		float y = (mp.y - ab) / stock;
		float wx = max(fwidth(u) / achse, 0.001);
		float wy = max(fwidth(mp.y) / stock, 0.001);
		float rand = (1.0 - BREIT[m]) * 0.5;
		float fx = streifen(fract(x), rand, 1.0 - rand, wx);
		float fy = streifen(fract(y), UNTEN[m], OBEN[m], wy);
		// in der Ferne nur noch der Mittelwert
		fx = mix(fx, BREIT[m], smoothstep(0.25, 0.6, wx));
		fy = mix(fy, OBEN[m] - UNTEN[m], smoothstep(0.25, 0.6, wy));
		float innen = step(0.0, x) * step(x, zahl);
		float glas = fx * fy * innen;
		vec2 nr = vec2(floor(x), floor(y)) + floor(mp.xz * 0.05);
		float z = mix(zz(nr), 0.5, smoothstep(0.2, 0.5, max(wx, wy)));
		vec3 scheibe = mix(vec3(0.015, 0.03, 0.05), vec3(0.09, 0.15, 0.22), z);
		if (m == 3) {
			scheibe = mix(vec3(0.03, 0.09, 0.14), grund * 0.45, 0.5 + 0.4 * z);
		}
		// Jalousien hinter manchen Scheiben
		float zu = step(0.8, zz(nr + 7.0)) * step(0.35 + 0.4 * zz(nr + 3.0), (fract(y) - UNTEN[m]) / (OBEN[m] - UNTEN[m])) * (1.0 - smoothstep(0.1, 0.3, max(wx, wy)));
		scheibe = mix(scheibe, vec3(0.45, 0.42, 0.36), zu * float(m != 2 && m != 3));
		// schmaler Schatten unter dem Sturz
		scheibe *= 1.0 - 0.5 * streifen(fract(y), OBEN[m] - 0.07, OBEN[m], wy);
		ALBEDO = mix(ALBEDO, scheibe, glas);
		ROUGHNESS = mix(ROUGHNESS, 0.08, glas);
		METALLIC = glas * 0.55;
		SPECULAR = mix(SPECULAR, 0.6, glas);
	}
}
