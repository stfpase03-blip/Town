shader_type spatial;
render_mode cull_back;
// Ein Material fuer alles Gebaute: Farbe aus den Ecken, Struktur aus dem Textur-Stapel.
// Fassaden bekommen hier ihre Fensternischen und die Raeume dahinter.

uniform sampler2DArray tex : filter_linear_mipmap_anisotropic, repeat_enable;

#ifdef DURCHBLICK
// kern/durchblick.gd: was zwischen Kamera und Figur steht, loest sich in feine Punkte auf
uniform vec4 ich = vec4(0.0);     // Kopf der Figur; w: nur was hoeher liegt (der Boden bleibt)
uniform float frei = 0.0;
uniform mat4 sicht_kasten[4];           // Dinge dicht vor der Kamera (Autos): Welt -> Kasten
uniform vec4 sicht_halb[4];             // halbe Groesse; w: wie sehr durchsichtig
#endif

varying vec3 mp;
varying vec3 mn;
varying flat int schicht;
varying flat int art;

const float MASS[14] = float[](1.0, 0.35, 0.55, 0.5, 0.45, 0.6, 0.3, 0.5, 1.2, 0.2, 0.5, 0.25, 0.35, 0.11);

// je Muster: Achsabstand, Fensterbreite (Anteil), unten, oben (Anteil des Stockwerks), Nischentiefe (m)
// Die ersten vier stehen genauso in stadt/hochhaus.gd.
const float ACHSE[9] = float[](4.2, 2.4, 1.6, 3.2, 3.0, 2.8, 3.6, 2.2, 3.0);
const float BREIT[9] = float[](0.72, 0.5, 0.88, 0.94, 0.62, 0.46, 0.6, 0.66, 0.56);
const float UNTEN[9] = float[](0.22, 0.14, 0.08, 0.05, 0.26, 0.2, 0.04, 0.16, 0.3);
const float OBEN[9] = float[](0.82, 0.9, 0.94, 0.95, 0.80, 0.84, 0.82, 0.86, 0.84);
const float NISCHE[9] = float[](0.35, 0.4, 0.14, 0.08, 0.3, 0.45, 0.35, 0.3, 0.16);
const float STOCK_HOCH = 3.8;
const float SOCKEL = 6.0;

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

// Raum hinter der Scheibe: Strahl gegen eine Kiste.
// o = Eintritt (x ab Raummitte, y ab Boden), d = Blickrichtung (rechts, hoch, hinein)
vec3 zimmer(vec2 o, vec3 d, float halb, float hoch, float z) {
	float tief = 3.0 + zz(vec2(z, 2.0)) * 2.5;
	d.x = abs(d.x) < 0.0001 ? 0.0001 : d.x;
	d.y = abs(d.y) < 0.0001 ? 0.0001 : d.y;
	float tx = (sign(d.x) * halb - o.x) / d.x;
	float ty = ((d.y > 0.0 ? hoch : 0.0) - o.y) / d.y;
	float tz = tief / d.z;
	float s = min(min(tx, ty), tz);
	vec3 h = vec3(o, 0.0) + d * s;
	float wahl = zz(vec2(z, 3.0));
	vec3 wand = wahl < 0.2 ? vec3(0.45, 0.33, 0.2) : (wahl < 0.4 ? vec3(0.2, 0.3, 0.32) : (wahl < 0.65 ? vec3(0.55, 0.52, 0.44) : (wahl < 0.8 ? vec3(0.36, 0.17, 0.14) : vec3(0.32, 0.36, 0.3))));
	vec3 f;
	float mx = (zz(vec2(z, 4.0)) - 0.5) * halb;
	if (s == tz) {
		f = wand;
		if (abs(h.x - mx - halb * 0.45) < 0.45 && h.y < 1.9) {
			// Regal mit Buechern
			f = vec3(0.16, 0.09, 0.05);
			// Faecher (feine Buchruecken wuerden in der Ferne funkeln)
			if (fract(h.y * 1.6) > 0.8) f *= 2.2;
		} else if (abs(h.x - mx + halb * 0.35) < 0.75 && h.y < 0.85) {
			f = vec3(zz(vec2(z, 5.0)) * 0.4 + 0.08, 0.14, zz(vec2(z, 6.0)) * 0.35 + 0.06) * (h.y > 0.5 ? 1.25 : 1.0);
		} else if (abs(h.x - mx + halb * 0.35) < 0.35 && abs(h.y - 1.7) < 0.28) {
			f = vec3(0.1, 0.25, 0.4) * (0.6 + 2.0 * zz(vec2(floor(h.y * 9.0), z)));
		}
	} else if (s == tx) {
		f = wand * 0.62;
		if (h.z > tief * 0.55 && h.y < 2.1 && zz(vec2(z, 7.0)) > 0.5) f = vec3(0.13, 0.08, 0.05);
	} else if (d.y > 0.0) {
		f = vec3(0.6, 0.57, 0.5);
		if (length(vec2(h.x, h.z - tief * 0.5)) < 0.25) f = vec3(1.5, 1.3, 0.9);
	} else {
		f = vec3(0.22, 0.12, 0.06);
	}
	return f * mix(1.0, 0.55, clamp(h.z / tief, 0.0, 1.0) * 0.6 + smoothstep(halb * 0.6, halb, abs(h.x)) * 0.4);
}

void fragment() {
#ifdef DURCHBLICK
	if (!IN_SHADOW_PASS) {
		vec3 da = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float punkt = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		for (int i = 0; i < 4; i++) {
			if (sicht_halb[i].w > 0.0 && punkt < sicht_halb[i].w * 0.85) {
				vec3 k = (sicht_kasten[i] * vec4(da, 1.0)).xyz;
				// unten nicht: der Boden bleibt ganz
				if (abs(k.x) < sicht_halb[i].x + 0.15 && abs(k.z) < sicht_halb[i].z + 0.15 && k.y < sicht_halb[i].y + 0.3 && k.y > 0.12 - sicht_halb[i].y) discard;
			}
		}
	}
	if (!IN_SHADOW_PASS && frei > 0.0) {
		vec3 hier = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 kopf = (VIEW_MATRIX * vec4(ich.xyz, 1.0)).xyz;
		float weit = length(kopf);
		vec3 zu = kopf / max(weit, 0.01);
		float vor = dot(VERTEX, zu);
		// Kegel um die Blicklinie, dicht vor der Kamera fast das ganze Bild
		float neben = length(VERTEX - zu * vor) / (0.55 + 0.16 * vor);
		float weg = (1.0 - smoothstep(0.75, 1.25, neben)) * (1.0 - smoothstep(weit - 0.75, weit - 0.45, vor)) * smoothstep(ich.w, ich.w + 0.3, hier.y);
		float p = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (p < weg * frei * 0.88) discard;
	}
#endif
	vec3 an = abs(mn);
	vec2 uv = an.y > 0.6 ? mp.xz : (an.x > an.z ? vec2(mp.z, -mp.y) : vec2(mp.x, -mp.y));
	vec3 d = texture(tex, vec3(uv * MASS[schicht], float(schicht))).rgb * 2.0;
	vec3 grund = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = grund * pow(d, vec3(1.3));
	ROUGHNESS = schicht == 9 ? 0.92 : 0.85;
	SPECULAR = 0.3;
	if (art == 3) {
		METALLIC = 0.6;
		ROUGHNESS = 0.4;
	} else if (art == 2) {
		EMISSION = grund * 0.8;
	} else if (art >= 12) {
		// Blickstrahl im Masssystem der Wand
		vec3 n = normalize(mn);
		vec3 t = vec3(n.z, 0.0, -n.x);
		vec3 weg = mp - CAMERA_POSITION_WORLD;
		float abstand = length(weg);
		vec3 v = weg / abstand;
		vec3 ray = vec3(dot(v, t), v.y, max(-dot(v, n), 0.06));
		float u = UV2.x;
		float breite = UV2.y;
		float glas = 0.0;
		vec3 scheibe = vec3(0.05, 0.09, 0.14);
		vec3 raum = vec3(0.0);
		float raum_an = 0.0;
		if (art == 12) {
			int m = int(COLOR.a * 8.0 + 0.5);
			float achse = ACHSE[m];
			float zahl = floor((breite - 1.2) / achse);
			float x = (u - (breite - zahl * achse) * 0.5) / achse;
			// Muster 8 = Plattenbau (stadt/siedlung.gd): niedrige Stockwerke, Giebel ohne Fenster
			float STOCK = m == 8 ? 3.0 : STOCK_HOCH;
			float y = (mp.y - (m == 8 ? 0.0 : SOCKEL)) / STOCK;
			if (m == 8 && breite < 15.0) zahl = 0.0;
			float wx = max(fwidth(u) / achse, 0.001);
			float wy = max(fwidth(mp.y) / STOCK, 0.001);
			if (m == 8) {
				// Fugen zwischen den Platten, Regenspuren, einzelne geflickte Platten
				float fuge = max(1.0 - smoothstep(0.008, 0.02 + wx, abs(fract(x + 0.5) - 0.5)), 1.0 - smoothstep(0.008, 0.02 + wy, abs(fract(y + 0.5) - 0.5)));
				float dreck = texture(tex, vec3(u * 0.11, mp.y * 0.015 + 0.3, 6.0)).r * 2.0;
				ALBEDO *= mix(1.0, 0.45, fuge * (1.0 - smoothstep(0.1, 0.35, max(wx, wy))));
				ALBEDO *= mix(0.62, 1.08, smoothstep(0.7, 1.15, dreck));
				ALBEDO *= zz(vec2(floor(x), floor(y)) + breite) > 0.93 ? 1.18 : 1.0;
			}
			float rand = (1.0 - BREIT[m]) * 0.5;
			float fx = streifen(fract(x), rand, 1.0 - rand, wx);
			float fy = streifen(fract(y), UNTEN[m], OBEN[m], wy);
			fx = mix(fx, BREIT[m], smoothstep(0.25, 0.6, wx));
			fy = mix(fy, OBEN[m] - UNTEN[m], smoothstep(0.25, 0.6, wy));
			float innen = step(0.0, x) * step(x, zahl);
			glas = zahl > 0.5 ? fx * fy * innen : 0.0;
			// je Wand andere Raeume (ein fester Wert je Wand, sonst flimmert es)
			vec2 nr = vec2(floor(x), floor(y)) + vec2(floor(breite * 4.0 + 0.5), 0.0);
			float z = mix(zz(nr), 0.5, smoothstep(0.2, 0.5, max(wx, wy)));
			scheibe = mix(vec3(0.015, 0.03, 0.05), vec3(0.09, 0.15, 0.22), z);
			if (m == 8 && glas > 0.0) {
				// vernagelt oder ausgeschlagen
				float kaputt = zz(nr + 21.0);
				if (kaputt < 0.07) {
					float brett = fract(mp.y * 4.0 + kaputt * 30.0);
					ALBEDO = mix(ALBEDO, vec3(0.33, 0.24, 0.14) * (0.7 + 0.5 * zz(vec2(floor(mp.y * 4.0 + kaputt * 30.0), nr.x))) * (brett < 0.1 ? 0.4 : 1.0), glas);
					glas = 0.0;
				} else if (kaputt < 0.12) {
					scheibe = vec3(0.004);
				}
			}
			if (m == 3) scheibe = mix(vec3(0.03, 0.09, 0.14), grund * 0.45, 0.5 + 0.4 * z);
			// nah: echte Nische und Raum
			float nah = (1.0 - smoothstep(55.0, 85.0, abstand)) * (1.0 - smoothstep(0.08, 0.2, max(wx, wy)));
			if (nah > 0.0 && innen > 0.0 && glas > 0.5) {
				// Oeffnung in Metern, p = getroffener Punkt
				vec2 lo = vec2(rand * achse, UNTEN[m] * STOCK);
				vec2 hi = vec2((1.0 - rand) * achse, OBEN[m] * STOCK);
				vec2 p = vec2(fract(x) * achse, fract(y) * STOCK);
				vec2 q = p + ray.xy * (NISCHE[m] / ray.z);
				if (any(lessThan(q, lo)) || any(greaterThan(q, hi))) {
					// Laibung: oben dunkel, unten (Fensterbank) hell
					float sx = abs(ray.x) < 0.0001 ? 1e6 : ((ray.x > 0.0 ? hi.x : lo.x) - p.x) / ray.x;
					float sy = abs(ray.y) < 0.0001 ? 1e6 : ((ray.y > 0.0 ? hi.y : lo.y) - p.y) / ray.y;
					float hell = sy < sx ? (ray.y > 0.0 ? 0.35 : 1.25) : 0.6;
					ALBEDO = mix(ALBEDO, ALBEDO * hell, nah);
					glas *= 1.0 - nah;
				} else {
					vec2 gr = hi - lo;
					vec2 c = q - lo;
					// Rahmen und Sprosse
					float rahmen = min(min(c.x, gr.x - c.x), min(c.y, gr.y - c.y));
					float teil = m == 0 ? min(abs(c.x - gr.x * 0.25), abs(c.x - gr.x * 0.75)) : (m == 2 || m == 3 ? 1.0 : abs(c.y - gr.y * 0.55));
					// weiche Kanten: duenne Rahmen funkeln sonst in der Ferne
					float fw = max(fwidth(u), 0.002);
					float holz = max(1.0 - smoothstep(0.07 - fw, 0.07 + fw, rahmen), 1.0 - smoothstep(0.035 - fw, 0.035 + fw, teil));
					if (holz > 0.99) {
						ALBEDO = mix(ALBEDO, (m == 2 || m == 7) ? vec3(0.03) : vec3(0.45, 0.43, 0.38), nah);
						glas *= 1.0 - nah;
					} else {
						float wohnung = zz(nr + 0.37);
						raum = zimmer(vec2(q.x - achse * 0.5, q.y), ray, achse * 0.5 + 0.3, STOCK - 0.25, wohnung);
						raum_an = nah;
						// Vorhaenge und Jalousien
						float wahl = zz(nr + 7.0);
						if (wahl > 0.8 && c.y > gr.y * (0.35 + 0.4 * zz(nr + 3.0)) && m != 2 && m != 3) {
							raum = vec3(0.55, 0.52, 0.44) * mix(1.0, fract(q.y * 7.0) > 0.25 ? 1.0 : 0.6, 1.0 - smoothstep(0.015, 0.05, fw));
						} else if (wahl < 0.25 && abs(c.x / gr.x - 0.5) > 0.26 + 0.18 * zz(nr + 11.0)) {
							raum = mix(vec3(0.6, 0.55, 0.45), vec3(zz(nr + 12.0) * 0.6, 0.18, zz(nr + 13.0) * 0.4), step(0.12, wahl)) * (0.75 + 0.25 * sin(q.x * 14.0));
						}
						// Schatten unter dem Sturz
						raum *= 1.0 - 0.4 * smoothstep(gr.y - 0.3, gr.y, c.y);
						// am Rand weich in den Rahmen uebergehen
						vec3 rahmen_farbe = (m == 2 || m == 7) ? vec3(0.03) : vec3(0.45, 0.43, 0.38);
						ALBEDO = mix(ALBEDO, rahmen_farbe, holz * nah);
						glas *= 1.0 - holz * nah;
					}
				}
			}
		} else {
			// Schaufenster und Tuerscheiben im Erdgeschoss
			// gerundet: sonst wuerfelt jedes Pixel anders und es flimmert
			float z = floor(COLOR.a * 255.0 + 0.5) / 255.0;
			float y0 = floor(COLOR.r * 255.0 + 0.5) / 255.0 * 8.0;
			float hier = mp.y - floor(COLOR.b * 255.0 + 0.5) / 255.0 * 32.0;      // ueber dem Boden (Huegel)
			float teil = breite / max(1.0, floor(breite / 3.5 + 0.5));
			float px = mod(u, teil) - teil * 0.5;
			glas = 1.0;
			scheibe = vec3(0.03, 0.06, 0.09);
			raum_an = 1.0 - smoothstep(60.0, 90.0, abstand);
			if (raum_an > 0.0) {
				raum = zimmer(vec2(px, hier), ray, teil * 0.5 + 0.4, 4.6, fract(z + floor(u / teil) * 0.31)) * 1.15;
				// Ausstellung direkt hinter der Scheibe
				float kasten = zz(vec2(floor(u / 0.7), z));
				if (y0 > 0.4 && hier < y0 + 0.25 + kasten * 0.8 && kasten > 0.35 && fract(u / 0.7) > 0.2) {
					raum = vec3(zz(vec2(kasten, 1.0)), zz(vec2(kasten, 2.0)) * 0.6, zz(vec2(kasten, 3.0))) * 0.5;
				}
			}
		}
		// Glas: je flacher der Blick, desto mehr Spiegelung
		float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		float spiegel = clamp(0.06 + fresnel * 0.8, 0.0, 0.85);
		vec3 innen_farbe = mix(scheibe, mix(raum * 0.6, vec3(0.2, 0.32, 0.45), spiegel), raum_an);
		ALBEDO = mix(ALBEDO, innen_farbe, glas);
		ROUGHNESS = mix(ROUGHNESS, 0.08, glas);
		METALLIC = glas * mix(0.55, spiegel * 0.7, raum_an);
		SPECULAR = mix(SPECULAR, 0.6, glas);
		EMISSION = raum * 0.18 * (1.0 - spiegel) * glas * raum_an;
	}
}
