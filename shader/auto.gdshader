shader_type spatial;
render_mode cull_back;
// Kaputte Autos: Ecken werden an den getroffenen Stellen eingedrueckt, Lack platzt ab, Scheiben springen.
// Unbeschaedigt sieht es genau aus wie shader/welt.gdshader. Grundlage: lack.gdshader aus Trailerpark.

uniform vec3 lack = vec3(0.5);
uniform vec4 delle[8];        // Ort im Auto, Tiefe
uniform vec4 richt[8];        // wohin eingedrueckt, Weite
uniform vec4 riss = vec4(0.0);
uniform float russ = 0.0;     // ausgebrannt
uniform vec2 aus = vec2(0.0); // Lampen vorn, hinten kaputt

#ifdef DURCHBLICK
// wie in welt.gdshader, siehe kern/durchblick.gd
uniform mat4 sicht_kasten[4];           // Dinge dicht vor der Kamera (Autos): Welt -> Kasten
uniform vec4 sicht_halb[4];             // halbe Groesse; w: wie sehr durchsichtig
#endif

varying vec3 ort;
varying vec3 mn;
varying float schaden;
varying flat int art;

void vertex() {
	ort = VERTEX;
	mn = NORMAL;
	art = int(UV.y + 0.5);
	float s = 0.0;
	vec3 weg = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		if (delle[i].w > 0.001) {
			float f = 1.0 - smoothstep(0.12 * richt[i].w, richt[i].w, distance(ort, delle[i].xyz));
			float k = sin(ort.x * 13.0 + ort.y * 17.0) * sin(ort.z * 11.0 - ort.y * 19.0 + ort.x * 7.0);
			weg += (richt[i].xyz * delle[i].w * (1.0 + 0.6 * k) + vec3(k * 0.12, -0.2 * k, k * 0.1) * delle[i].w) * f;
			s = max(s, f * clamp(delle[i].w * 4.0, 0.0, 1.0));
		}
	}
	VERTEX += clamp(weg, vec3(-0.6), vec3(0.6));
	schaden = s;
}

float zz(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

float rauschen(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(zz(i), zz(i + vec3(1, 0, 0)), f.x), mix(zz(i + vec3(0, 1, 0)), zz(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(zz(i + vec3(0, 0, 1)), zz(i + vec3(1, 0, 1)), f.x), mix(zz(i + vec3(0, 1, 1)), zz(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// Kanten zwischen Scherben (0..1), breit = Bildpunkt im selben Mass
float scherben(vec2 p, float breit) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = 9.0;
	float b = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = vec2(zz(vec3(i + g, 1.0)), zz(vec3(i + g, 2.0)));
			float d = length(g + o - f);
			if (d < a) { b = a; a = d; } else if (d < b) { b = d; }
		}
	}
	float w = 0.02 + breit * 0.8;
	return (1.0 - smoothstep(w * 0.5, w * 1.5, b - a)) * clamp(0.05 / w, 0.15, 1.0);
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
#endif
	bool gemalt = COLOR.a < 0.75;
	vec3 grund = pow(gemalt ? COLOR.rgb * lack : COLOR.rgb, vec3(2.2));
	ALBEDO = grund;
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
	if (art == 3) {
		METALLIC = 0.6;
		ROUGHNESS = 0.4;
		if (riss.w > 0.01) {
			// Spruenge: Scherben (klein an der getroffenen Stelle, gross weiter weg), ganz innen ein Loch
			vec2 f = abs(mn.x) > 0.7 ? ort.zy : ort.xy;
			vec2 m = abs(mn.x) > 0.7 ? riss.zy : riss.xy;
			float l = length(ort - riss.xyz);
			float weit = 0.5 + riss.w * 2.6;
			vec2 r = f - m;
			vec2 pol = vec2(atan(r.y, abs(r.x) < 0.0001 ? 0.0001 : r.x) * 3.2, log(length(r) + 0.06) * 3.0);
			float nah = 1.0 - smoothstep(0.5, 1.1, l);
			float breit = max(length(fwidth(ort)), 0.002);
			float linie = max(scherben(pol, breit / (length(r) + 0.06) * 3.0) * nah, scherben(f * 3.4, breit * 3.4));
			float splitter = linie * (1.0 - smoothstep(weit * 0.6, weit, l));
			float trueb = (1.0 - smoothstep(0.0, 0.5 + riss.w * 0.5, l)) * 0.22;
			float loch = 1.0 - smoothstep(0.0, 0.03, l - riss.w * 0.75 + rauschen(ort * 7.0) * 0.55);
			splitter = max(splitter * 0.9, trueb);
			ALBEDO = mix(ALBEDO, vec3(0.62, 0.68, 0.7), splitter * 0.8);
			ALBEDO = mix(ALBEDO, vec3(0.006), loch);
			METALLIC *= 1.0 - max(loch, splitter);
			ROUGHNESS = mix(ROUGHNESS, 0.95, loch);
			SPECULAR *= 1.0 - loch;
		}
	} else if (art == 2) {
		float tot = ort.y > 1.3 ? step(0.6, schaden) : (ort.z > 0.0 ? aus.x : aus.y);
		EMISSION = grund * 0.8 * (1.0 - tot);
		ALBEDO *= 1.0 - tot * 0.85;
	}
	if (schaden > 0.02) {
		// Falten sichtbar machen: Normale aus den Flaechen selbst; Schrammen und blankes Blech
		vec3 flach = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
		if (dot(flach, VIEW) < 0.0) flach = -flach;
		NORMAL = normalize(mix(NORMAL, flach, clamp(schaden * 1.6, 0.0, 0.9)));
		if (gemalt) {
			float kratz = rauschen(vec3(ort.x * 4.0, ort.y * 55.0 + ort.z * 6.0, ort.z * 4.0));
			float blank = smoothstep(0.62, 0.78, kratz) * smoothstep(0.1, 0.5, schaden);
			float nackt = smoothstep(0.5, 0.95, schaden) * smoothstep(0.42, 0.7, rauschen(ort * 9.0));
			float b = max(blank, nackt * 0.85);
			ALBEDO = mix(ALBEDO, vec3(0.2, 0.2, 0.215), b);
			METALLIC = b * 0.4;
			ROUGHNESS = mix(ROUGHNESS, 0.5, b);
		}
		ALBEDO *= 1.0 - smoothstep(0.3, 1.0, schaden) * 0.45 * rauschen(ort * 6.0);
	}
	if (russ > 0.01) {
		float f = rauschen(ort * 3.1) * 0.6 + rauschen(ort * 11.0) * 0.4;
		vec3 kohle = mix(vec3(0.010, 0.009, 0.009), vec3(0.075, 0.040, 0.026), smoothstep(0.52, 0.75, f));
		ALBEDO = mix(ALBEDO, kohle, russ * 0.96);
		ROUGHNESS = mix(ROUGHNESS, 0.95, russ);
		METALLIC *= 1.0 - russ;
		SPECULAR *= 1.0 - 0.7 * russ;
		EMISSION *= 1.0 - russ;
	}
}
