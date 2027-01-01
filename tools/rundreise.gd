extends "res://tools/vorwaermen.gd"
## Rundreise nach dem Laden: wo wird noch etwas uebersetzt?
const P := preload("res://stadt/plan.gd")
var orte := []
func _art() -> Array:
	return [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION)]
var vor := []
func _process(_d: float) -> bool:
	if spiel.get_children().any(func(k): return k is CanvasLayer and k.layer == 50): return false
	if los < 0:
		los = 0; vor = _art(); print("  nach dem Laden ", vor)
		orte.append(["Start", spiel.spieler.position])
		for z in P.alle():
			if (z.x * 3 + z.y * 5) % 4 == 0:
				var m := P.mitte(z); orte.append(["Zelle %s %s" % [z, P.viertel(z)], Vector3(m.x - 50, 0, m.z - 50)])
		for h in [0, 20, 40]: if h < spiel.haeuser._haeuser.size(): orte.append(["Haus %d" % h, spiel.haeuser._haeuser[h].t * Vector3(0, 0.3, 1.5)])
	var i := los / 16; var k := los % 16
	if i >= orte.size():
		print("  fertig ", orte.size()); return true
	var s = spiel.spieler
	if k == 0:
		var p: Vector3 = orte[i][1]
		if orte[i][0].begins_with("Zelle"): p.y = P.boden(p.x, p.z) + 0.3
		s.position = p; s.velocity = Vector3.ZERO; s.spitze = p.y; s.reset_physics_interpolation()
		spiel.kamera._neu = true
		spiel.stadt.verstecke(false, p)
	s.velocity = Vector3.ZERO
	spiel.leben.wert = 1.0
	spiel.kamera.gier = (k / 4) * PI / 2; spiel.kamera.neigung = [0.1, 0.5, -0.3, 0.1][k % 4]
	var n := _art()
	if n != vor: print("  neu [Netz, Flaeche, Zeichnen, Sonder] ", range(4).map(func(j): return n[j] - vor[j]), " bei ", orte[i][0], " Blick ", k / 4)
	vor = n
	los += 1
	return false
