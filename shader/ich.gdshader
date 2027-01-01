shader_type spatial;
render_mode cull_back;
// Die eigene Figur: wie figur.gdshader, aber die Kleidung wird nach dem Ort in Ruhehaltung
// (CUSTOM0, Meter, Arme ausgestreckt) geschnitten: gerade Raender mit schmalem Saum.

uniform sampler2D haut : source_color, filter_linear_mipmap;
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform vec3 hautton : source_color = vec3(1.0);
uniform float blut = 0.0;       // Blut vom Kampf (fremdes und meines)
uniform vec3 hemd : source_color = vec3(0.43, 0.08, 0.15);
uniform vec3 hose : source_color = vec3(0.09, 0.09, 0.1);

varying vec3 ort;
varying float furche;     // 0.5 glatt, mehr = Rinne zwischen Muskeln

// jeweils > 0 = innerhalb (Meter bis zum Rand)
float hemd_rand(vec3 p) {
	float hals = max(length(vec2(p.x, (p.z + 0.030) * 0.85)) - 0.078, (1.512 - (p.z + 0.04) * 0.50) - p.y);
	return min(min(p.y - 1.040, 0.375 - abs(p.x)), min(hals, 1.565 - max(p.z + 0.02, 0.0) * 0.7 - p.y));
}

float hose_rand(vec3 p) {
	return min(1.055 - p.y, p.y - 0.088);   // reicht unter das Hemd, das liegt oben drauf
}

void vertex() {
	ort = CUSTOM0.xyz;
	furche = COLOR.r;
	// Kleidung traegt etwas auf und verdeckt die Muskeln
	VERTEX += NORMAL * (step(0.0, hemd_rand(ort)) * 0.011 + step(0.0, hose_rand(ort)) * step(ort.y, 1.040) * 0.013) * 0.55;
}

void fragment() {
	// Fuesse stecken in den Schuhen, Kopf und Hals kommen aus kopf.glb
	if (ort.y < 0.085 || ort.y > 1.590 || (ort.y > 1.555 && length(vec2(ort.x, ort.z + 0.035)) < 0.074)) {
		discard;
	}
	float h = hemd_rand(ort);
	float g = hose_rand(ort);
	float kante = max(fwidth(ort.y), 0.0008);
	float ist_hemd = smoothstep(-kante, kante, h);
	float ist_hose = smoothstep(-kante, kante, g);   // geht unter dem Hemd weiter
	float korn = 0.88 + 0.24 * texture(rauschen, ort.xy * 2.3 + ort.z).r;
	// Saum: ein dunklerer Streifen am Rand
	float saum_h = 1.0 - 0.28 * (1.0 - smoothstep(0.011, 0.014, h));
	float saum_g = 1.0 - 0.28 * (1.0 - smoothstep(0.014, 0.017, g));
	vec3 farbe = texture(haut, UV).rgb * hautton;
	farbe = mix(farbe, hose * korn * saum_g, ist_hose);
	farbe = mix(farbe, hemd * korn * saum_h, ist_hemd);
	float stoff = max(ist_hemd, ist_hose);
	ALBEDO = farbe * clamp(1.0 - (furche - 0.5) * 1.5, 0.62, 1.12);
	ROUGHNESS = mix(0.6, 0.92, stoff);
	SPECULAR = 0.25;
	RIM = 0.25 * (1.0 - stoff);
	if (blut > 0.01) {
		// zuerst Haende und Unterarme, dann Brust, zuletzt die Hose
		float f = texture(rauschen, ort.xy * 1.9 + ort.z * 0.7).r * 0.65 + texture(rauschen, ort.yx * 6.5 + ort.z).r * 0.35;
		float ab = 0.86 - 0.42 * blut - 0.22 * smoothstep(0.42, 0.75, abs(ort.x)) - 0.05 * smoothstep(-0.02, 0.1, ort.z) + 0.14 * ist_hose;
		float b = smoothstep(ab, ab + 0.04, f);
		ALBEDO = mix(ALBEDO, vec3(0.16, 0.005, 0.007), b * 0.9);
		ROUGHNESS = mix(ROUGHNESS, 0.42, b);
	}
}
