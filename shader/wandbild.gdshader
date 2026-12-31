shader_type spatial;
render_mode cull_back;
// Das Riesenbild am Koloss: gemalte Farbe mal Struktur des Betons (wie in welt.gdshader)

uniform sampler2D bild : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2DArray tex : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 mp;

void vertex() {
	mp = VERTEX;
}

void fragment() {
	vec3 d = texture(tex, vec3(vec2(mp.x, -mp.y) * 0.3, 6.0)).rgb * 2.0;
	// das Bild haengt im Norden, immer im Schatten: Farben etwas heller
	ALBEDO = min(pow(texture(bild, UV).rgb, vec3(2.05)) * 1.15 * pow(d, vec3(0.9)), vec3(1.0));
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
}
