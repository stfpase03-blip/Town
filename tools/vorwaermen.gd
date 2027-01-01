extends SceneTree
## Muss der Grafikchip beim Kaempfen noch etwas uebersetzen? (dann haengt es auf dem iPhone sekundenlang)
## Laedt mit Ladebild, macht danach alles Blutige und Kaputte einmal und zaehlt neue Uebersetzungen; soll: 0.
## LADEBILD=1 xvfb-run godot --audio-driver Dummy --fixed-fps 60 --resolution 64x36 --rendering-method mobile -s tools/vorwaermen.gd

var spiel: Node
var b := 0
var los := -1
var vorher := 0
var war := ""
var summe := 0
var wer: Node3D
var ort: Vector3
var auto: Node3D
var t0 := 0


func _initialize() -> void:
	OS.set_environment("LADEBILD", "1")
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)
	if spiel.get_script() == null or not spiel.has_method("_los"):
		quit(1)


static func zahl() -> int:
	var n := 0
	for i in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]:
		n += RenderingServer.get_rendering_info(i)
	return n


func _process(_d: float) -> bool:
	if spiel.get_children().any(func(k): return k is CanvasLayer and k.layer == 50):
		return false
	if los < 0:
		los = 0
		vorher = zahl()
		print("Nach dem Laden: ", vorher, " uebersetzt, ", Engine.get_process_frames(), " Bilder")
	var jetzt := zahl()
	var dauer := (Time.get_ticks_usec() - t0) / 1000.0
	t0 = Time.get_ticks_usec()
	if jetzt != vorher or dauer > 250.0 and los > 5:
		print("  neu uebersetzt: %d  Bild %.0f ms  nach \"%s\"" % [jetzt - vorher, dauer, war])
	summe += jetzt - vorher
	vorher = jetzt
	var s: Node3D = spiel.spieler
	var k := los % 12
	spiel.leben.wert = 1.0
	if k == 0:
		ort = s.global_position + Vector3(sin(spiel.kamera.gier), 0, cos(spiel.kamera.gier)) * 3.0
		match los / 12:
			1: _tu("Faust", func(): _neuer(0); wer.schlag(Vector3(0, 0, 3), false, 0.3))
			2: _tu("Pranke", func(): _neuer(1); wer.schlag(Vector3(0, 4, 5), true, 0.8))
			3: _tu("sterben", func(): _neuer(2); wer.sterben(Vector3(0, 1, 1)))
			4: _tu("Arm ab", func(): wer.reiss_ab("unterarm_l", Vector3.UP * 3.0))
			5: _tu("Kopf ab", func(): wer.reiss_ab("kopf", Vector3.UP * 3.0))
			6: _tu("platzt", func(): wer.platzen(Vector3(0, 3, 2), 0.7))
			7: _tu("anderer platzt", func(): _neuer(3); wer.platzen(Vector3(0, 3, 2), 0.7))
			8: _tu("dritter platzt", func(): _neuer(4); wer.platzen(Vector3(0, 3, 2), 0.7))
			9: _tu("Krater", func(): spiel.schaden.boden(ort, 0.7))
			10: _tu("Glas", func(): spiel.wracks.truemmer.glas(ort + Vector3.UP))
			11: _tu("Staub", func(): spiel.schaden._wolke(ort, Vector3.UP, 0.6, Color.GRAY))
			12: _tu("loses Auto", func():
				auto = spiel.wracks.loese(spiel.verkehr.autos[0])
				auto.global_position = ort + Vector3.UP
				auto.wecke(Vector3.ZERO))
			13: _tu("Beule", func(): auto.verbeule(auto.global_position + Vector3(0.5, 0.2, 1.0), Vector3(-1, 0, -0.3), 0.9))
			14: _tu("brennt", func(): auto.bild.wert = 0.99)
			15: _tu("Knall", func(): spiel.explosion.knall(spiel.explosion._brand[0]))
			16: _tu("Bild groeber", func():
				spiel.regler.scharf = 2 if spiel.regler.scharf == 0 else 0
				spiel._fenster())
			17: _tu("Schlaeger", func():
				for m in spiel.banden.leute.slice(0, 2) + spiel.banden._chefs.values():
					if m.metall:
						m.stelle_hin(ort, 0.0, "stehen")
					m.position = ort
					m.visible = true)
			18: _tu("Ding", func():
				var d: Array = spiel.stadt.dinge_nah(s.global_position, 30.0)
				if not d.is_empty(): spiel.stadt.nimm(d[0], spiel).geworfen(Vector3.UP * 3.0))
			19: _tu("Anzug", func(): spiel.geraet.waehle("anzug"); spiel.geraet._gleich = 0.01)
			20: _tu("Kette fliegt", func():
				var m: Node3D = spiel.banden._chefs["kette"]
				m.position = ort
				m.visible = true
				m.was = "kampf"
				m._kette_t = m.ZIELT
				m._kette_ort = ort + Vector3(0.8, 1.3, 0.8)
				m.metall._kettenbild(0.016)
				print("  Kette: ", m.metall._glieder.visible_instance_count, " Glieder, Hand ", m.metall._flug.is_visible_in_tree())
				m._kette_t = 0.0)
			24: _tu("Riese", func():
				spiel.geraet.waehle("riese")
				spiel.geraet.an = false
				spiel.geraet.offen = 0.0
				spiel.geraet.form = "riese"
				spiel.geraet.umschalten())
			34: _tu("Riese hebt Auto", func():
				print("  Riese: ", spiel.geraet.riesig(), " sichtbar ", spiel.geraet._mi_riese.is_visible_in_tree())
				var w: Node3D = spiel.wracks.loese(spiel.verkehr.autos[0])
				spiel.geraet.wucht._hebe({"w": w, "ort": ort}))
			36: _tu("Riese schwingt", func(): spiel.geraet.wucht._schwinge())
			38: _tu("Riese wirft", func(): spiel.geraet.wucht._wirf_auto())
			40: _tu("Riese rollt", func(): spiel.geraet.wucht._rollt = 1.0)
			42: _tu("Riese schlaegt", func(): spiel.geraet.wucht._hieb = 2; spiel.geraet.wucht._triff())
			44: _tu("Platten ab", func(): spiel.geraet.getroffen(0.9))
			46: _tu("Riese kaputt", func(): spiel.geraet.getroffen(3.0))
			50: _tu("wieder Anzug", func(): spiel.geraet.waehle("anzug"); spiel.geraet._gleich = 0.01)
			# erst wenn Rauch und Feuer weg sind
			68: _tu("Garage zu", func(): spiel.spieler.position = spiel.bunker.position + Vector3(0, 0.1, 0))
			70: _tu("Bunker", func():
				spiel.spieler.position = spiel.bunker.position + Vector3(0, -17.55, 4.5)
				spiel.spieler.blick = 0.0
				spiel.kamera.gier = 0.0
				spiel.kamera._neu = true
				spiel.spieler.force_update_transform()
				spiel.bunker.schritt(0.016))       # gleich dunkel, wie nach der Fahrt
			73: _tu("Arme im Bunker", func(): spiel.geraet.waehle("arme"); spiel.geraet._gleich = 0.01)
			76: _tu("Werkbank", func(): spiel.werkbank.auf())
			78:
				print("Neue Uebersetzungen beim Spielen: ", summe, "  ", "gut" if summe == 0 else "SCHLECHT")
				return true
	los += 1
	return false


func _tu(name: String, was: Callable) -> void:
	war = name
	was.call()


func _neuer(nr: int) -> void:
	var l: Array = spiel.menschen.liste.filter(func(m): return not m.was in ["weg", "tot"])
	wer = l[nr % l.size()]
	wer.position = ort
	wer.visible = true
