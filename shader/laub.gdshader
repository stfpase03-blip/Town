shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// Laub: Karten mit Blattbild. "discard" statt ALPHA (sonst faerbt der Dunst sie schwarz).

uniform sampler2D bild : source_color, filter_linear_mipmap;

varying vec3 ton;

void vertex() {
	ton = COLOR.rgb;
}

void fragment() {
	vec4 t = texture(bild, UV);
	if (t.a < 0.45) discard;
	// zwischen Kamera und Figur loest sich das Laub in feine Punkte auf, sonst sieht man nichts
	float nah = smoothstep(4.0, 9.0, -VERTEX.z);
	if (nah < 1.0 && !IN_SHADOW_PASS) {
		float p = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (p >= nah * nah) discard;
	}
	ALBEDO = t.rgb * ton;
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.4)) * (FRONT_FACING ? 1.0 : -1.0);
	BACKLIGHT = ALBEDO * 0.45;
}
