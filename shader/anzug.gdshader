shader_type spatial;
render_mode cull_back;
// Der Metallanzug (figuren/anzug.gd): Platten, Fugen und Gelenke nach dem Ort in Ruhehaltung (CUSTOM0, Meter,
// Arme ausgestreckt: x = Arm, y = hoch, +z = vorn). Rechter Arm (x < 0) in der Farbe meiner Gang.

uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform vec3 silber : source_color = vec3(0.74, 0.77, 0.81);
uniform vec3 arm : source_color = vec3(0.62, 0.035, 0.085);
uniform float offen = 1.0;      // 0 = steckt im Geraet am Ruecken, 1 = ganz angezogen
uniform float blut = 0.0;
uniform int ab = 0;             // welche Stuecke des Riesen schon abgefallen sind (ein Bit je Stueck, COLOR.a)
uniform vec4 bogen[4];          // Spritzer vom Katana: Hoehe, Steigung, Breite, Staerke (kern/geraet.gd beflecke())

varying vec3 ort;
varying float art;              // nur Platten: 0 dunkel, 0.25 Helm (figuren/riese.gd), 0.5 wie sonst, 1 rot
varying float teil;             // 1 = feste Platte (Schulter, Knie, Stiefel ...), 0 = liegt am Koerper

float strich(float d, float an) {          // Abstand, nur wo an > 0
	return an > 0.0 ? abs(d) : 1.0;
}

// Abstand zur naechsten Fuge; g = Gelenk (dunkel, geriffelt)
float fugen(vec3 p, out float g) {
	float a = abs(p.x);
	float d = 1.0;
	g = 0.0;
	if (a > 0.225 && p.y > 1.2) {
		float y = p.y - 1.455;
		float z = p.z + 0.069;
		d = min(d, min(abs(a - 0.262), min(abs(a - 0.405), abs(a - 0.505))));
		d = min(d, min(abs(a - 0.660), min(abs(a - 0.700), abs(a - 0.815))));
		d = min(d, strich(z, step(0.262, a) * step(a, 0.405) * step(y, 0.0)));
		d = min(d, strich(y + 0.012, step(0.505, a) * step(a, 0.660)));
		d = min(d, strich(a - 0.600 - z * 0.6, step(0.0, y) * step(0.55, a) * step(a, 0.66)));
		g = step(0.405, a) * step(a, 0.505) + step(0.660, a) * step(a, 0.700);
		g += step(0.815, a) * 0.0;
	} else if (p.y > 1.055) {
		float vorn = step(0.0, p.z);
		float brust = 1.262 + a * 0.16 + a * a * 1.6;
		float rippe = 0.078 + (p.y - 1.06) * 0.20;
		// Brust
		d = min(d, strich(p.x, vorn * step(brust, p.y) * step(p.y, 1.50)));
		d = min(d, strich(p.y - brust, vorn));
		d = min(d, strich(p.y - 1.418 - a * 0.10, vorn * step(0.035, a)));
		d = min(d, strich(a - 0.035, vorn * step(1.418 + a * 0.10, p.y)));
		// Bauch: drei Reihen
		float bauch = vorn * step(p.y, brust) * step(a, rippe);
		d = min(d, strich(p.x, bauch * step(1.11, p.y)));
		d = min(d, min(strich(p.y - 1.212 - a * 0.1, bauch), strich(p.y - 1.160 - a * 0.1, bauch)));
		d = min(d, strich(p.y - 1.108 + a * 0.25, bauch));
		d = min(d, strich(a - rippe, vorn * step(p.y, brust)));
		// Ruecken
		float hinten = 1.0 - vorn;
		d = min(d, strich(a - 0.030 - max(p.y - 1.3, 0.0) * 0.25, hinten));
		d = min(d, min(strich(p.y - 1.215 - a * 0.35, hinten), strich(p.y - 1.395 + a * 0.30, hinten * step(0.05, a))));
		d = min(d, strich(p.y - 1.13 + a * 0.2, hinten));
		// Flanke: biegsam
		float flanke = min(a - rippe - 0.022, brust - 0.030 - p.y);
		flanke = min(flanke, 0.088 - abs(p.z - 0.004));
		g = step(0.0, flanke) * step(p.y, 1.25);
		d = min(d, abs(flanke) + step(1.25, p.y));
	} else {
		float b = a - 0.114;
		float z = p.z + 0.036;
		d = min(d, min(abs(p.y - 1.055), abs(p.y - 1.008)));
		float leiste = p.y - 0.800 - a * 0.95;       // vom Schritt schraeg zur Huefte
		d = min(d, strich(leiste * 0.72, step(p.y, 1.008)));
		d = min(d, min(abs(p.y - 0.735 + z * 0.35), abs(p.y - 0.612)));
		d = min(d, min(abs(p.y - 0.482), min(abs(p.y - 0.405 - z * 0.3), abs(p.y - 0.165))));
		d = min(d, strich(z, step(0.0, b) * step(0.612, p.y) * step(p.y, 0.80 + a * 0.95)));
		d = min(d, strich(abs(b) - 0.030, step(0.0, z) * step(p.y, 0.405 + z * 0.3) * step(0.165, p.y)));
		d = min(d, strich(b, step(z, 0.0) * step(p.y, 0.405) * step(0.165, p.y)));
		g = step(0.482, p.y) * step(p.y, 0.612);
		g = max(g, step(a, 0.052) * step(0.70, p.y) * step(p.y, 0.95));
	}
	g = min(g, 1.0);
	return d;
}

// Helm des Riesen: Fugen und g (dunkel), auge = Schlitz. Ort in Ruhehaltung, Gesicht bei z > 0
float helm(vec3 p, out float g, out float auge) {
	float a = abs(p.x);
	float vorn = step(0.0, p.z);
	// Augen: schmal, aussen hoeher
	float mitte = 1.697 + (a - 0.02) * 0.22;
	float hoehe = 0.0125 * smoothstep(0.016, 0.050, a) * smoothstep(0.122, 0.098, a) + 0.0015;
	float rand = (hoehe - abs(p.y - mitte)) * step(0.018, a) * step(a, 0.120);
	auge = vorn * smoothstep(0.0, 0.0022, rand);
	// Mund: senkrechte Schlitze
	float im = step(a, 0.052 + (1.600 - p.y) * -0.25) * step(1.566, p.y) * step(p.y, 1.606);
	g = vorn * im * step(0.45, fract(a / 0.0155 + 0.25));
	float d = 1.0;
	// Gesichtsplatte
	float seite = 0.126 - (1.74 - p.y) * 0.22;
	d = min(d, strich(a - seite, vorn * step(p.y, 1.760)));
	d = min(d, strich(p.y - 1.760 + a * 0.10, vorn * step(a, 0.126)));
	d = min(d, strich(p.y - 1.632 - a * 0.35, vorn * step(a, seite)));
	d = min(d, strich(p.y - 1.610, 1.0 - vorn));
	d = min(d, strich(p.z + 0.030, step(1.765, p.y)));
	return d;
}

float zufall(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// Runde Spritzer: je Feld hoechstens einer, unten etwas laenger. > 0 = im Tropfen
float spritzer(vec2 p, float menge) {
	vec2 f = floor(p);
	float z = zufall(f);
	if (z > menge) {
		return 0.0;
	}
	float r = 0.10 + 0.24 * zufall(f + 7.3) * zufall(f + 2.1);
	vec2 m = vec2(0.36) + 0.28 * vec2(zufall(f + 3.7), zufall(f + 9.1));
	vec2 d = fract(p) - m;
	d.y *= d.y > 0.0 ? 0.55 : 1.0;
	return smoothstep(r, r * 0.6, length(d));
}

// Wie dick klebt hier Blut? Grosse Flatschen, Laufspuren nach unten, runde Spritzer. Haende, Arme, Brust und Stiefel zuerst.
float blutig(vec3 p) {
	float a = abs(p.x);
	bool am_arm = a > 0.225 && p.y > 1.2;
	// einmal herum um Arm, Rumpf oder Bein, und entlang (dorthin laeuft es)
	vec2 h;
	if (am_arm) {
		h = vec2(atan(p.y - 1.455, p.z + 0.069) * 0.055 + sign(p.x) * 0.5, a);
	} else if (p.y > 0.95) {
		h = vec2(atan(p.x, p.z + 0.01) * 0.14, -p.y);
	} else {
		h = vec2(atan(a - 0.114, p.z + 0.036) * 0.085 + sign(p.x) * 0.7, -p.y);
	}
	float stufe = log2(max(length(fwidth(p)) * 128.0, 1e-4));        // die Naht hinten bekommt so keinen Strich
	float gross = textureLod(rauschen, h * 1.5, max(stufe + 0.6, 0.0)).r;
	float fein = textureLod(rauschen, h * vec2(7.0, 4.5), max(stufe + 2.5, 0.0)).r;
	float mehr = 0.22 * smoothstep(0.42, 0.70, a) + 0.08 * smoothstep(-0.02, 0.08, p.z)
			+ 0.06 * smoothstep(1.0, 1.25, p.y) + 0.07 * smoothstep(0.35, 0.05, p.y);
	float flaeche = gross * 0.88 + fein * 0.12 - (0.85 - 0.27 * blut - mehr);
	// Laufspuren: schmale Bahnen, jede anders lang
	float bahn = h.x * 34.0 + (gross - 0.5) * 1.2;
	float nr = floor(bahn);
	float z1 = zufall(vec2(nr, 1.0));
	float z2 = zufall(vec2(nr, 5.0));
	float weg = fract(h.y * 1.9 + z1);                   // 0 = oben, laeuft bis "ende"
	float ende = (0.25 + 0.7 * z2) * min(1.0, blut * 1.3);
	float breit = 0.20 - 0.09 * weg / max(ende, 0.01) + 0.10 * smoothstep(0.05, 0.0, abs(weg - ende + 0.04));
	float spur = step(zufall(vec2(nr, 9.0)), blut * 0.75) * smoothstep(ende, ende - 0.02, weg) * smoothstep(breit, breit * 0.6, abs(fract(bahn) - 0.5));
	float nah = 1.0 - smoothstep(0.010, 0.030, length(fwidth(p)));      // weit weg keine Troepfchen: sonst flimmert es
	float tropfen = max(spritzer(h * 20.0, blut * 0.6), spritzer(h * 43.0 + 0.37, blut * 0.35)) * nah;
	float quer = 0.0;
	if (p.z > -0.05) {
		for (int i = 0; i < 4; i++) {
			if (bogen[i].w > 0.0) {
				// eine gerade Bahn quer ueber den Koerper, innen nass, am Rand zerrissen in Tropfen
				float d = abs(p.y - bogen[i].x - p.x * bogen[i].y) / sqrt(1.0 + bogen[i].y * bogen[i].y);
				float laengs = p.x + (p.y - bogen[i].x) * bogen[i].y;
				float riss = textureLod(rauschen, vec2(laengs * 2.3 + float(i) * 0.37, d * 5.0 + float(i) * 0.21), max(stufe + 1.5, 0.0)).r;
				float breit_ = bogen[i].z * (0.15 + 1.5 * smoothstep(0.34, 0.66, riss));
				quer = max(quer, 0.20 * smoothstep(breit_, breit_ * 0.55, d));
				quer = max(quer, 0.16 * nah * spritzer(vec2(laengs * 20.0, d * 34.0) + float(i) * 3.1, 0.62 * smoothstep(0.17, 0.05, d)));
			}
		}
	}
	return max(max(flaeche, quer), max(spur * 0.22, tropfen * 0.16));
}

void vertex() {
	ort = CUSTOM0.xyz;
	teil = COLOR.g;
	art = COLOR.r;
	if (ab > 0 && (ab & (1 << int(round((1.0 - COLOR.a) * 20.0)))) > 1) {
		VERTEX = vec3(0.0);      // alle Ecken an einer Stelle = nichts zu sehen
	}
	VERTEX += NORMAL * (1.0 - teil) * 0.011;
}

void fragment() {
	// waechst vom Geraet am Ruecken aus ueber den Koerper, Schuppe fuer Schuppe
	float weg = distance(ort, vec3(0.0, 1.32, -0.18)) * 0.62;
	vec2 schuppe = floor(ort.xy * 42.0 + ort.z * 20.0);
	weg += fract(sin(dot(schuppe, vec2(12.99, 78.23))) * 43758.5) * 0.055;
	if (teil > 0.5 && abs(art - 0.25) < 0.05) {
		weg += 0.60;             // der Helm schliesst sich zuletzt
	}
	float rand = offen * 1.02 - weg;
	if (rand < 0.0) {
		discard;
	}
	if (teil < 0.5 && (ort.y < 0.10 || ort.y > 1.590 || (ort.y > 1.535 && length(vec2(ort.x, ort.z + 0.035)) < 0.078))) {
		discard;             // Stiefel und Kopf haben eigene Netze
	}
	float g = 0.0;
	float auge = 0.0;
	float d = teil > 0.5 ? (abs(art - 0.25) < 0.05 && abs(COLOR.b - 0.5) < 0.01 ? helm(ort, g, auge) : COLOR.b * 0.1) : fugen(ort, g);
	float breit = max(0.0018, fwidth(d) * 0.75);
	float fein = 1.0 - smoothstep(0.004, 0.012, fwidth(d));       // weit weg keine Fugen: sonst flimmert es
	float fuge = (1.0 - smoothstep(breit * 0.5, breit * 1.5, d)) * mix(0.35, 1.0, fein);
	// Kante der Platte faellt zur Fuge hin ab
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 hin = dx * dFdx(d) / max(dot(dx, dx), 1e-9) + dy * dFdy(d) / max(dot(dy, dy), 1e-9);
	float kante = (1.0 - smoothstep(0.002, 0.011, d)) * fein * (1.0 - g);
	vec3 n = normalize(NORMAL - clamp(hin, vec3(-1.0), vec3(1.0)) * kante * 0.55);
	NORMAL = n;
	float riffel = 0.5 + 0.5 * sin((abs(ort.x) > 0.225 && ort.y > 1.2 ? ort.x : ort.y) * 620.0);
	vec3 farbe = (art > 0.9 || art > 0.4 && ort.x < -0.225 && ort.y > 1.2) ? arm : silber;
	g = max(g, max(auge, step(art, 0.1)));
	float korn = texture(rauschen, ort.xy * vec2(3.0, 9.0) + ort.z * 2.0).r;
	farbe *= 0.93 + 0.12 * korn;
	farbe = mix(farbe, vec3(0.17, 0.18, 0.20) * mix(0.9, 0.55 + 0.75 * riffel, fein), g);
	farbe *= 1.0 - 0.72 * step(art, 0.1);          // unter den Platten des Riesen: fast schwarz
	farbe = mix(farbe, vec3(0.035, 0.037, 0.042), fuge * 0.92);
	// Spiegelbild wie bei blankem Stahl: heller Himmel, dunkler Streifen am Horizont, Boden. Ohne Textur, auch im Bunker
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	float well = (korn - 0.5) * 0.10;
	float bild = mix(0.42, 0.10, smoothstep(-0.75, -0.05, r.y + well));
	bild = mix(bild, 1.0, smoothstep(-0.02, 0.20, r.y + well));
	bild = mix(bild, 0.34, smoothstep(0.30, 0.85, r.y + well));
	float blank = (1.0 - g * 0.85) * (1.0 - fuge);
	ALBEDO = mix(farbe * 0.9, farbe * (0.10 + 0.62 * bild), blank);
	METALLIC = 0.55 * blank;
	ROUGHNESS = mix(0.55, 0.27 + 0.10 * korn, blank);
	SPECULAR = 0.5;
	EMISSION = farbe * bild * blank * 0.13;
	ALBEDO = mix(ALBEDO, vec3(0.01), auge);
	EMISSION += vec3(0.85, 0.035, 0.02) * auge;
	if (offen < 1.0) {
		EMISSION += vec3(0.9, 0.95, 1.0) * (1.0 - smoothstep(0.0, 0.03, rand)) * 0.8;
	}
	if (blut > 0.01) {
		float nass = blutig(ort);
		// duenn verschmiert: dunkelrot; dick: fast schwarzrot, nass und glatt
		float film = smoothstep(0.0, 0.05, nass);
		float dick = smoothstep(0.05, 0.30, nass);
		vec3 rot = mix(vec3(0.13, 0.002, 0.003), vec3(0.048, 0.001, 0.001), dick);
		ALBEDO = mix(ALBEDO, rot * (0.70 + 0.45 * bild), film * 0.97);
		EMISSION = mix(EMISSION, rot * bild * 0.06, film);
		// dicht daneben verwischt, sonst bleibt das Metall blank (ein Schleier ueberall sah rosa aus)
		float hauch = smoothstep(-0.055, 0.02, nass) * (1.0 - film) * blut * 0.5;
		ALBEDO = mix(ALBEDO, ALBEDO * vec3(0.42, 0.06, 0.05), hauch);
		EMISSION = mix(EMISSION, EMISSION * vec3(0.25, 0.02, 0.02), hauch);
		METALLIC *= 1.0 - film;
		SPECULAR = mix(SPECULAR, 0.28, film);
		ROUGHNESS = mix(ROUGHNESS, mix(0.42, 0.24, dick), film);
	}
}
