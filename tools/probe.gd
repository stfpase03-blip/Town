extends SceneTree
## Prueft die Belastungsprobe: Knopf antippen, alle Stufen, Ende, Stopp, Neustart.
## godot --headless --fixed-fps 60 -s tools/probe.gd   (mit OUT=ordner und Bildschirm: Bilder)

var spiel: Node
var b := 0
var schritt := 0
var ab := 0
var out := OS.get_environment("OUT")
var bilder := [[Vector3(-52.2, 0.2, 47.0), PI, 0.15], [Vector3(-62.0, 0.2, 30.0), PI, 0.3], [Vector3(-62.0, 14.0, 62.0), PI * 0.75, 0.6], [Vector3(310.0, 0.2, 30.0), PI, 0.15]]


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)


func _tippe() -> void:
	var ort := Vector2.ZERO
	for k in spiel.steuerung._liste():
		if k.name == "probe":
			ort = k.ort
	for an in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.position = ort
		e.pressed = an
		spiel.steuerung._input(e)


func _process(_d: float) -> bool:
	b += 1
	var p = spiel.probe
	if out != "":
		return _fotos(p)
	match schritt:
		0:
			if b == 10:
				_tippe()
				schritt = 1
		1:
			spiel.steuerung.stick = Vector2(0, -0.6)
			if b == 15 and not p.an:
				print("SCHLECHT Knopf startet nicht")
			if b > 20 and not p.laeuft:
				print("Stufen %d, bleibt: %d Menschen %d Autos, Gute Stufe %d" % [p.ergebnis.size(), p._menschen.size(), p._autos.size(), p.letzte_gute()])
				print(p._tafel.text)
				var weit := 0
				var eng := 0
				for m in p._menschen:
					weit += int(m.k.position.distance_to(spiel.spieler.position) > 100.0)
				for i in p._autos.size():
					for j in i:
						eng += int(p._autos[i].k.position.distance_to(p._autos[j].k.position) < 3.0)
				print("zu weit weg: %d, Autos ineinander: %d" % [weit, eng])
				_tippe()
				schritt = 2
				ab = b
		2:
			if b == ab + 5:
				print("gut  Stopp raeumt auf" if p.get_child_count() == 0 and not p.an else "SCHLECHT Reste: %d" % p.get_child_count())
				_tippe()
			if b == ab + 200:
				print("gut  Neustart" if p.laeuft and p._stufe >= 0 else "SCHLECHT Neustart")
				_tippe()
			return b > ab + 210
	return b > 9000


## 40 Menschen, 20 Autos an vier Orten
func _fotos(p: Node) -> bool:
	if b == 5:
		p.start()
	if b < 10:
		return false
	var i := (b - 10) / 90
	var t := (b - 10) % 90
	RenderingServer.render_loop_enabled = t > 84      # braucht --fixed-fps
	if i >= bilder.size():
		return true
	if t == 0:
		p._stufe = 4
		p._t = 0.0
		spiel.spieler.position = bilder[i][0]
		spiel.spieler.velocity = Vector3.ZERO
		spiel.spieler.blick = bilder[i][1]
		spiel.kamera.gier = bilder[i][1]
		spiel.kamera.neigung = bilder[i][2]
		spiel.kamera._neu = true
		spiel.stadt.sofort(bilder[i][0])
		for e in p._menschen: p._setze_mensch(e, 5.0)
		for e in p._autos: p._setze_auto(e, 8.0)
	if t == 89:
		root.get_texture().get_image().save_png(out + "/probe%d.png" % i)
		print("Bild %d: %d Menschen, Dreiecke %d Aufrufe %d" % [i, p._menschen.size(), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	return false
