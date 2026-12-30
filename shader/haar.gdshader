shader_type spatial;
render_mode specular_disabled;
// Der Kopf der eigenen Figur: matt, die Haare schwingen (UV2.x = wie locker, aus tools/figur/kopf.py).

uniform sampler2D bild : source_color, filter_linear_mipmap;
uniform vec3 schwung = vec3(0.0);   // Meter, von figuren/haar.gd

void vertex() {
	float w = UV2.x;
	// Straehnen folgen leicht versetzt, sonst wirkt es wie eine Muetze
	float eigen = 0.75 + 0.25 * sin(VERTEX.x * 55.0 + VERTEX.y * 38.0 + VERTEX.z * 47.0);
	VERTEX += schwung * w * eigen;
}

void fragment() {
	ALBEDO = texture(bild, UV).rgb;
	ROUGHNESS = 0.85;
}
