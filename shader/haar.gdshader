shader_type spatial;
render_mode specular_disabled;
// Der Kopf der eigenen Figur: matt, die Haare schwingen (UV2.x = wie locker, aus tools/figur/kopf.py).

uniform sampler2D bild : source_color, filter_linear_mipmap;
uniform vec3 schwung = vec3(0.0);   // Meter, von figuren/haar.gd

uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform float blut = 0.0;            // Spritzer im Gesicht, nur im Metallanzug (kern/geraet.gd)

void vertex() {
	float w = UV2.x;
	// Straehnen folgen leicht versetzt, sonst wirkt es wie eine Muetze
	float eigen = 0.75 + 0.25 * sin(VERTEX.x * 55.0 + VERTEX.y * 38.0 + VERTEX.z * 47.0);
	VERTEX += schwung * w * eigen;
}

void fragment() {
	ALBEDO = texture(bild, UV).rgb;
	ROUGHNESS = 0.85;
	if (blut > 0.01) {
		float f = texture(rauschen, UV * 1.1).r * 0.65 + texture(rauschen, UV * 3.3).r * 0.35;
		float b = smoothstep(0.76 - 0.20 * blut, 0.78 - 0.20 * blut, f);
		ALBEDO = mix(ALBEDO, vec3(0.15, 0.003, 0.004), b * 0.92);
		ROUGHNESS = mix(ROUGHNESS, 0.3, b);
	}
}
