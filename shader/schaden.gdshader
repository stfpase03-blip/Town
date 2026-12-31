shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
// Krater in Boden und Wand, Risse im Glas: ein Netz je Stelle (kern/schaden.gd), das Muster rechnet der Shader.
// UV = Meter ab der Mitte, UV2.x = 0 wo nichts dahinter ist, COLOR = Farbe des Mauerwerks
// CUSTOM0 = Halbmesser, Zufall, Staerke, Muster (-1 = nur Stein, 0..7 Fassade mit gemalten Fenstern,
// 20..27 ebenso, aber nur das Glas springt, 9 Scheibe)
// CUSTOM1 = Meter vom linken Wandrand, Wandbreite

varying flat vec4 was;
varying vec2 wand;
varying vec3 ort;
varying flat vec3 nor;

// wie in welt.gdshader
const float ACHSE[9] = float[](4.2, 2.4, 1.6, 3.2, 3.0, 2.8, 3.6, 2.2, 3.0);
const float BREIT[9] = float[](0.72, 0.5, 0.88, 0.94, 0.62, 0.46, 0.6, 0.66, 0.56);
const float UNTEN[9] = float[](0.22, 0.14, 0.08, 0.05, 0.26, 0.2, 0.04, 0.16, 0.3);
const float OBEN[9] = float[](0.82, 0.9, 0.94, 0.95, 0.80, 0.84, 0.82, 0.86, 0.84);
const float NISCHE[9] = float[](0.35, 0.4, 0.14, 0.08, 0.3, 0.45, 0.35, 0.3, 0.16);
const vec3 SONNE = vec3(0.45, 0.75, 0.55);

void vertex() {
	was = CUSTOM0;
	wand = CUSTOM1.xy;
	ort = VERTEX;
	nor = NORMAL;
	// ein wenig zur Kamera, damit es nie mit der Flaeche flimmert
	// an Waenden liegt es vor dem Blut (im Loch haengt kein Blut), am Boden darunter
	bool steil = abs(NORMAL.y) < 0.5;
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX + (steil ? NORMAL * 0.012 : vec3(0.0)), 1.0);
	v.xyz *= steil ? 0.9945 : 0.997;
	POSITION = PROJECTION_MATRIX * v;
}

vec2 zz2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

float welle(float a, float z) {
	return sin(a * 3.0 + z * 40.0) * 0.5 + sin(a * 5.0 - z * 71.0) * 0.32 + sin(a * 9.0 + z * 23.0) * 0.18;
}

// Bruchstuecke: xy = Zufall des Stuecks, z = Abstand zum Rand
vec3 stuecke(vec2 p) {
	vec2 g = floor(p);
	vec2 f = p - g;
	float d1 = 9.0;
	vec2 r1 = vec2(0.0);
	vec2 id = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 q = vec2(float(i), float(j));
			vec2 r = q + zz2(g + q) * 0.9 - f;
			float d = dot(r, r);
			if (d < d1) { d1 = d; r1 = r; id = g + q; }
		}
	}
	float rand = 9.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 q = vec2(float(i), float(j));
			vec2 r = q + zz2(g + q) * 0.9 - f;
			vec2 u = r - r1;
			if (dot(u, u) > 0.0001) rand = min(rand, dot(0.5 * (r1 + r), normalize(u)));
		}
	}
	return vec3(zz2(id + 17.0), rand);
}

// Strahlenrisse: > 0 im Riss. zahl = Risse ringsum
float zacke(float x) {
	return abs(fract(x) - 0.5) * 2.0 - 0.5;
}

float strahlen(float l, float a, float zahl, float dick, float z, float knick) {
	float w = a / 6.28318 * zahl + zahl;
	float nr = mod(floor(w), zahl);
	vec2 zu = zz2(vec2(nr, z * 91.0));
	// der Riss laeuft in geraden Stuecken mit Knicken nach aussen
	float weg = knick * (zacke(l * 2.3 + zu.x * 7.0) + 0.45 * zacke(l * 6.1 + zu.y * 9.0));
	float quer = abs(fract(w) - 0.3 - 0.4 * zu.x - weg) / zahl * 6.28318 * l;
	float weit = 0.55 + 0.5 * zu.y;
	return dick * (1.0 - l / weit) - quer;
}

void fragment() {
	float radius = was.x;
	float stark = was.z;
	vec2 p = UV;
	bool nur_glas = was.w > 19.5;
	float muster = nur_glas ? was.w - 20.0 : was.w;
	float glas = muster > 8.5 ? 1.0 : 0.0;
	if (muster > -0.5 && muster < 8.5) {
		// Fenster aussparen: dort springt das Glas, das ein Stueck tiefer sitzt
		int m = int(muster + 0.5);
		float ac = ACHSE[m];
		float zahl = floor((wand.y - 1.2) / ac);
		float x = (wand.x - (wand.y - zahl * ac) * 0.5) / ac;
		float stock = m == 8 ? 3.0 : 3.8;
		float y = (ort.y - (m == 8 ? 0.0 : 6.0)) / stock;
		float rand = (1.0 - BREIT[m]) * 0.5;
		if (x > 0.0 && x < zahl && y > 0.0 && fract(x) > rand && fract(x) < 1.0 - rand && fract(y) > UNTEN[m] && fract(y) < OBEN[m]) {
			vec3 n = normalize(nor);
			vec3 v = normalize(ort - CAMERA_POSITION_WORLD);
			vec2 weg = vec2(dot(v, vec3(n.z, 0.0, -n.x)), v.y) * (NISCHE[m] / max(-dot(v, n), 0.06));
			vec2 q = vec2(fract(x) * ac, fract(y) * stock) + weg;
			if (q.x < rand * ac + 0.07 || q.x > (1.0 - rand) * ac - 0.07 || q.y < UNTEN[m] * stock + 0.07 || q.y > OBEN[m] * stock - 0.07) discard;
			p += weg;
			glas = 1.0;
		} else if (nur_glas) {
			discard;
		}
	}
	float l = length(p) / radius;
	float a = atan(p.y, p.x);
	float unscharf = max(fwidth(p.x), fwidth(p.y));
	float px = max(unscharf, 0.002);
	vec3 farbe = vec3(0.0);
	float deckt = 0.0;
	if (glas > 0.5) {
		// Glas: helle Sprungstrahlen und Ringe, bei viel Wucht ein Loch
		float riss = strahlen(l, a, 19.0, 0.009, was.y, 0.12) * radius;
		float w = floor((a / 6.28318 + 1.0) * 19.0);
		float ring = 0.007 - abs(fract(l * 4.5 + 0.35 * zz2(vec2(w, was.y)).x) - 0.5) / 4.5 * radius;
		if (l > 0.12 + 0.5 * zz2(vec2(w, floor(l * 4.5))).y) ring = -1.0;
		float d = max(riss, ring);
		deckt = smoothstep(-px, px, d) * 0.8;
		farbe = vec3(0.72, 0.8, 0.84);
		// matt gesplittert um die Mitte
		float nebel = (1.0 - smoothstep(0.1, 0.45, l)) * 0.28;
		if (nebel > deckt) { deckt = nebel; }
		float loch = (0.05 + 0.24 * stark) * (1.0 + 0.45 * welle(a, was.y)) - l;
		if (loch > 0.0 && stark > 0.25) {
			farbe = loch * radius < 0.03 ? vec3(0.8, 0.88, 0.9) : vec3(0.015, 0.02, 0.025);
			deckt = 0.92;
		}
		ROUGHNESS = 0.3;
	} else {
		float rl = l / (1.0 + 0.22 * welle(a, was.y));
		// drei Zonen: Mulde mit Schutt, gekippte Platten, einzelne Risse
		float mulde = 0.24 + 0.12 * stark;
		float platten = 0.5 + 0.16 * stark;
		vec3 gross = stuecke(p * 1.9 + was.y * 40.0);
		// am Rand brechen die Platten entlang ihrer Fugen, nicht im Kreis
		float hier = rl + (gross.x - 0.5) * 0.22;
		vec3 t = normalize(vec3(nor.z, 0.0001, -nor.x));
		if (abs(nor.y) > 0.6) t = vec3(1.0, 0.0, 0.0);
		vec3 b = cross(nor, t);
		vec2 licht = vec2(dot(SONNE, t), abs(nor.y) > 0.6 ? dot(SONNE, vec3(0.0, 0.0, 1.0)) : SONNE.y);
		vec2 aussen = p / max(length(p), 0.001);
		float hell = 0.0;
		float riss = strahlen(l, a, 13.0, 0.022 + 0.014 * stark, was.y, 0.42) * radius;
		if (hier < platten) {
			riss = max(riss, 0.016 + 0.024 * (1.0 - rl) - gross.z / 1.9);
			// jede Platte kippt zur Mitte
			hell = dot(-aussen * (0.35 + 0.4 * gross.x) + (gross.xy - 0.5) * 0.9, licht) * 0.55 - 0.08;
		}
		deckt = abs(hell);
		farbe = hell > 0.0 ? COLOR.rgb * 0.8 + 0.25 : vec3(0.0);
		if (hier < mulde) {
			vec3 k = stuecke(p * 5.5 + was.y * 13.0);
			float tief = smoothstep(mulde, mulde * 0.4, hier);
			float sch = 0.75 + 0.5 * k.x + dot(-aussen * 0.5 + (k.xy - 0.5), licht) * 0.6;
			farbe = mix(COLOR.rgb * 0.55 + 0.03, COLOR.rgb * 0.22 + 0.012, tief) * max(sch, 0.2);
			farbe *= smoothstep(0.0, 0.09, k.z) * 0.75 + 0.25;
			deckt = 0.96;
			// Schattenkante der Mulde
			farbe *= 1.0 - 0.55 * (1.0 - smoothstep(0.0, 0.05, mulde - hier)) * step(dot(aussen, licht), 0.2);
			riss = -1.0;
		}
		float r = smoothstep(-px, px * 0.7, riss) * mix(1.0, 0.5, smoothstep(0.02, 0.06, px));
		farbe = mix(farbe, vec3(0.012, 0.01, 0.009), r);
		deckt = max(deckt, r * 0.9);
		// Staub ringsum
		float staub = (1.0 - smoothstep(0.35, 1.0, rl)) * 0.16;
		if (staub > deckt) { deckt = staub; farbe = COLOR.rgb * 0.6 + 0.12; }
		ROUGHNESS = 0.95;
	}
	SPECULAR = 0.15;
	ALBEDO = farbe;
	NORMAL = normalize((VIEW_MATRIX * vec4(nor, 0.0)).xyz);
	ALPHA = clamp(deckt, 0.0, 1.0) * smoothstep(0.4, 0.9, UV2.x) * (1.0 - smoothstep(0.92, 1.0, max(abs(UV.x), abs(UV.y)) / (radius * 1.1)));
	if (ALPHA < 0.01) discard;
}
