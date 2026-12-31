shader_type spatial;
render_mode cull_back;
// Koerper: Haut aus der Textur, Kleidung nach Farbkanaelen (R Oberteil, G Hose, B Schuhe).

uniform sampler2D haut : source_color, filter_linear_mipmap;
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform vec3 hautton : source_color = vec3(1.0);
uniform vec3 hemd : source_color = vec3(0.3, 0.5, 0.7);
uniform vec3 hose : source_color = vec3(0.2, 0.25, 0.4);
uniform vec3 schuhe : source_color = vec3(0.2, 0.15, 0.1);
uniform float kurz = 1.0;
uniform float russ = 0.0;       // verbrannt (Explosion)
uniform float blut = 0.0;       // 0 sauber .. 1 schwer verletzt

varying vec4 teil;
varying vec3 ort;

void vertex() {
	teil = COLOR;
	// kurze Aermel: Unterarm bleibt Haut
	if (teil.a < 0.75 && kurz > 0.5) teil.r = 0.0;
	ort = VERTEX;
	// Kleidung traegt etwas auf und verdeckt die Muskeln
	VERTEX += NORMAL * (teil.r * 0.012 + teil.g * 0.014 + teil.b * 0.012);
}

void fragment() {
	vec3 h = texture(haut, UV).rgb * hautton;
	float korn = texture(rauschen, ort.xy * 2.3 + ort.z).r;
	vec3 k = hemd * teil.r + hose * teil.g + schuhe * teil.b;
	float anteil = clamp(teil.r + teil.g + teil.b, 0.0, 1.0);
	float stoff = smoothstep(0.35, 0.65, anteil);
	ALBEDO = mix(h, k / max(anteil, 0.001) * (0.88 + 0.24 * korn), stoff);
	ROUGHNESS = mix(0.6, mix(0.92, 0.45, teil.b), stoff);
	SPECULAR = 0.25;
	RIM = 0.25 * (1.0 - stoff);
	if (blut > 0.01) {
		// Flecken nach der Hauttextur, damit sie beim Bewegen am Koerper bleiben
		float f = texture(rauschen, UV * 0.45).r * 0.7 + texture(rauschen, UV * 1.6 + 0.3).r * 0.3;
		float ab = mix(0.78, 0.5, blut) + teil.g * 0.12 + teil.b * 0.3;
		float b = smoothstep(ab, ab + 0.035, f);
		ALBEDO = mix(ALBEDO, vec3(0.2, 0.006, 0.008), b * 0.92);
		ROUGHNESS = mix(ROUGHNESS, 0.4, b);
	}
	if (russ > 0.01) {
		float f = texture(rauschen, UV * 0.8 + 0.2).r * 0.6 + texture(rauschen, UV * 2.7).r * 0.4;
		float b = smoothstep(1.0 - russ, 1.25 - russ, f);
		ALBEDO = mix(ALBEDO, vec3(0.012, 0.01, 0.009), b * 0.93);
		ROUGHNESS = mix(ROUGHNESS, 0.95, b);
	}
}
