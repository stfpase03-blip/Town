shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Die Spur der Klinge in der Luft (figuren/katana.gd). UV.x = wann die Klinge hier war, UV.y = Griff .. Spitze

uniform float zeit = 0.0;
uniform float rot = 0.0;

void fragment() {
	float alt = zeit - UV.x;                 // > 0: so lange her
	float schweif = smoothstep(0.62, 0.0, alt) * smoothstep(-0.015, 0.0, alt);
	float rand = smoothstep(1.0, 0.985, UV.y);
	float scharf = smoothstep(0.80, 0.97, UV.y);       // an der Spitze eine klare helle Kante
	float flaeche = smoothstep(0.0, 1.0, UV.y) * 0.42;
	// der Schweif wird nach hinten schmaler
	float schmal = smoothstep(0.0, 0.12, UV.y - 0.9 * clamp(alt * 1.5, 0.0, 1.0));
	ALBEDO = mix(vec3(0.93, 0.96, 1.0), vec3(0.72, 0.03, 0.04), rot * (1.0 - scharf * 0.55));
	ALPHA = clamp((flaeche + scharf * 0.6) * schweif * schmal * rand, 0.0, 1.0);
}
