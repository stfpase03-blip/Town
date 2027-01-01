extends SceneTree
## Pruefung der Menschen: laufen sie, stecken sie in Waenden, packen, klettern mit Person, werfen, schlagen, drueber laufen, Wasser.
## godot --headless --fixed-fps 60 -s tools/menschen.gd ; mit Bildern: OUT=ordner (und Bildschirm)
## TEIL=a (Alltag an vielen Orten) b (packen, klettern, werfen) c (schlagen, drueber laufen) ; leer = alles

const ORTE := [Vector3(-52.2, 0.2, 47), Vector3(-186, 0.2, 52), Vector3(-420, 0.2, 90), Vector3(326, 0.2, 40), Vector3(496, 0.2, 130), Vector3(596, 0.3, 144)]
var spiel: Node
var cam: Camera3D
var bild := -20
var schritte: Array = []
var nr := 0
var seit := 0
var gut := 0
var schlecht := 0
var foto := ""
var fotos := 0
var warte := 0
var wer: Node3D
var merk := {}


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)
	var teil := OS.get_environment("TEIL")
	if teil in ["", "a"]:
		for i in ORTE.size():
			schritte.append([_alltag.bind(i), 420])
	if teil in ["", "b"]:
		schritte += [[_packen, 110], [_klettern, 190], [_werfen, 560], [_wasser, 700]]
	if teil in ["", "c"]:
		schritte += [[_faust, 620], [_armschlag, 420], [_drueber, 200], [_zu_fuss, 160], [_drauf, 160]]


func _pruef(was: String, ok: bool, wert: Variant = "") -> void:
	print("  ", "gut     " if ok else "SCHLECHT", "  ", was, "  ", wert)
	if ok: gut += 1
	else: schlecht += 1


func _hin(p: Vector3, gier: float) -> void:
	var s = spiel.spieler
	s.position = p
	s.velocity = Vector3.ZERO
	s.blick = gier
	s.reset_physics_interpolation()
	spiel.kamera.gier = gier
	spiel.kamera.neigung = 0.12
	spiel.kamera._neu = true
	spiel.stadt.sofort(p)


func _knopf(name: String) -> void:
	spiel.steuerung.gedrueckt[name] = true


func _arme(an: bool) -> void:
	if spiel.arme.an != an:
		_knopf("arme")


## Alle anderen weg, einer steht vor mir.
func _einer(abstand: float, seite := 0.0) -> void:
	spiel.banden._raeume()          # die Schlaeger stoeren hier
	spiel.banden.set_process(false)
	for m in spiel.menschen.liste:
		m._frisch()
	while spiel.menschen.liste.size() > 1:
		spiel.menschen.liste.pop_back().queue_free()
	spiel.menschen.soll = 1
	wer = spiel.menschen.liste[0]
	var vor := Vector3(sin(spiel.spieler.blick), 0, cos(spiel.spieler.blick))
	wer._frisch()
	wer.position = spiel.spieler.position + vor * abstand + Vector3(-vor.z, 0, vor.x) * seite
	wer.rotation.y = spiel.spieler.blick + PI
	wer.was = "gestrandet"
	wer.figur.spiele("stehen")


func _alltag(b: int, i: int) -> void:
	if b > 60 and b % 20 == 0:
		# gehen sie durch Baenke, Tonnen, Baeume?
		var f := PhysicsShapeQueryParameters3D.new()
		f.shape = CapsuleShape3D.new()
		f.shape.radius = 0.12
		f.shape.height = 1.2
		f.collision_mask = 1 | 8 | 16
		for m in spiel.menschen.liste:
			if m.was == "geht" and m.weit < 60.0:
				f.transform.origin = m.position + Vector3.UP * 0.95
				merk.gemessen = merk.get("gemessen", 0) + 1
				merk.durch = merk.get("durch", 0) + int(not spiel.get_world_3d().direct_space_state.intersect_shape(f, 1).is_empty())
	if b == 0:
		_arme(false)
		_hin(ORTE[i], [PI, PI, 0.6, PI, PI, 0.3][i])
		for m in spiel.menschen.liste:
			m._frisch()
			spiel.menschen._stelle(m, true)
		merk = {}
	if b == 60:
		for m in spiel.menschen.liste:
			merk[m] = m.position
	if b % 60 == 0 and b > 0 and i == 0:
		_foto("alltag%d" % i)
	elif b == 200:
		_foto("alltag%d" % i)
	if b == 419:
		var wegstrecke := 0
		var geher := 0
		var drin := 0
		var arten := {}
		var frage := PhysicsPointQueryParameters3D.new()
		frage.collision_mask = 1 | 8
		for m in spiel.menschen.liste:
			arten[m.was] = arten.get(m.was, 0) + 1
			if merk.has(m) and m.was == "geht" and merk[m].distance_to(m.position) < 40.0:
				geher += 1
				wegstrecke += int(merk[m].distance_to(m.position) > 1.0)
			frage.position = m.position + Vector3.UP * 0.9
			if m.platz < 0 and not spiel.get_world_3d().direct_space_state.intersect_point(frage, 1).is_empty():
				drin += 1
				print("    steckt: ", m.position, " ", m.was)
		_pruef("Ort %d: Menschen da" % i, spiel.menschen.liste.size() >= 35 - spiel.banden.statt(40), "%d %s" % [spiel.menschen.liste.size(), arten])
		_pruef("Ort %d: Geher kommen voran" % i, geher > 3 and wegstrecke > geher * 0.7, "%d von %d" % [wegstrecke, geher])
		_pruef("Ort %d: gehen nicht durch Baenke" % i, merk.durch < merk.gemessen * 0.02, "%d von %d" % [merk.durch, merk.gemessen])
		_pruef("Ort %d: keiner in der Wand" % i, drin <= 1, drin)


func _packen(b: int) -> void:
	if b == 0:
		_hin(Vector3(-52.2, 0.2, 20), PI)
		_arme(true)
	if b == 40: _einer(3.0)
	if b == 58:
		_pruef("Knopf Greifen", spiel.arme.knopf_text() == "Greifen", spiel.arme.knopf_text())
		_knopf("greifen")
	if b == 62: _foto("zupacken")
	if b == 105:
		_pruef("Person in der Hand", spiel.arme.traegt == wer and wer.was == "gehalten")
		_pruef("Hand an der Person", spiel.arme.spitze(0).distance_to(wer.mitte()) < 0.6, "%.2f" % spiel.arme.spitze(0).distance_to(wer.mitte()))
		_foto("gehalten")


func _klettern(b: int) -> void:
	if b == 0: _hin(Vector3(-52.2, 0.2, 20), PI * 0.5)
	spiel.steuerung.stick = Vector2(0, -1)
	if b in [70, 110, 150]: _foto("klettern")
	if b == 185:
		_pruef("klettert mit Person", spiel.spieler.position.y > 15.0 and spiel.arme.traegt == wer, "Hoehe %.1f, Modus %s" % [spiel.spieler.position.y, spiel.arme.modus])
		_pruef("Person ausserhalb der Wand", (wer.mitte() - spiel.spieler.position).dot(spiel.arme.normale) > 0.2, (wer.mitte() - spiel.spieler.position))
		spiel.steuerung.stick = Vector2.ZERO


func _werfen(b: int) -> void:
	if b == 4:
		merk.h = wer.position.y
		_knopf("greifen")
	if b in [12, 40]: _foto("wurf")
	if b > 8 and wer.was in ["liegt", "tot", "weg"] and not merk.has("lag"):
		merk.lag = true
		merk.lieg_h = wer.position.y
		_foto("liegt")
	if b == 559:
		_pruef("von der Wand geworfen, liegt unten", merk.has("lag") and merk.lieg_h < merk.h - 5.0, "%.1f -> %.1f" % [merk.h, merk.get("lieg_h", -1)])
		_pruef("steht wieder auf (oder ist tot)", wer.was in ["tot", "weg", "kriecht", "flieht", "geht", "platz", "gestrandet", "staunt"], wer.was)


func _wasser(b: int) -> void:
	if b == 0:
		_hin(Vector3(327, 0.2, 60), PI * 0.5)
		_einer(3.0)
	if b == 3:
		wer.position = Vector3(345, 3, 60)
		wer.werfen(Vector3(8, 4, 0))
	if b == 160:
		_pruef("schwimmt", wer.was == "schwimmt", wer.was)
	if b == 699:
		_pruef("kommt wieder heraus", wer.was != "schwimmt" and wer.position.y > -4.0, "%s %s" % [wer.was, wer.position])


func _faust(b: int) -> void:
	if b == 0:
		_hin(Vector3(-52.2, 0.2, 20), PI)
		_arme(false)
	if b == 50: _einer(1.3)
	if b in [60, 88, 118]: _knopf("schlagen")
	if b in [69, 97, 128, 150]: _foto("faust")
	if b == 72: _pruef("Faust trifft", wer.was == "taumelt", wer.was)
	if b == 170: _pruef("nach drei Schlaegen am Boden", wer.was in ["liegt", "fliegt"], wer.was)
	if b == 240: _foto("aufstehen")
	if b == 619: _pruef("rennt danach weg", wer.was in ["flieht", "geht"] and wer.position.distance_to(spiel.spieler.position) > 4.0, "%s %.1f" % [wer.was, wer.position.distance_to(spiel.spieler.position)])


func _armschlag(b: int) -> void:
	if b == 0:
		_hin(Vector3(-52.2, 0.2, 20), PI)
		_arme(true)
	if b == 40: _einer(4.5)
	if b == 50:
		merk.p = wer.position
		_knopf("schlagen")
	if b in [54, 58, 66, 80]: _foto("armschlag")
	if b == 170: _pruef("Armschlag schleudert", wer.position.distance_to(merk.p) > 3.0, "%.1f m, %s" % [wer.position.distance_to(merk.p), wer.was])


func _drueber(b: int) -> void:
	if b == 0:
		_hin(Vector3(-52.2, 0.2, 40), PI)
		_arme(true)
	if b == 20:
		_einer(16.0)
		merk.hoch = 0.0
		merk.duck = false
	if b >= 20: spiel.steuerung.stick = Vector2(0, -1)
	if b > 20:
		var d := Vector2(wer.position.x - spiel.spieler.position.x, wer.position.z - spiel.spieler.position.z).length()
		merk.duck = merk.duck or wer.was == "duckt"
		if d < 1.0: merk.hoch = maxf(merk.hoch, spiel.spieler.hoch)
		if d < 2.5 and not merk.has("bild"):
			merk.bild = true
			_foto("drueber")
	if b == 199:
		spiel.steuerung.stick = Vector2.ZERO
		_pruef("laeuft ueber die Person", merk.hoch > 1.4 and spiel.spieler.position.z < 10.0, "Hoehe %.2f" % merk.hoch)
		_pruef("Person duckt sich", merk.duck)


func _zu_fuss(b: int) -> void:
	if b == 0:
		_hin(Vector3(-52.2, 0.2, 40), PI)
		_arme(false)
	if b == 30:
		_einer(4.0)
		merk.nah = 9.0
	if b >= 30: spiel.steuerung.stick = Vector2(0, -0.5)
	if b > 32: merk.nah = minf(merk.nah, Vector2(wer.position.x - spiel.spieler.position.x, wer.position.z - spiel.spieler.position.z).length())
	if b == 159:
		spiel.steuerung.stick = Vector2.ZERO
		_pruef("zu Fuss: nicht hindurch", merk.nah > 0.42, "%.2f" % merk.nah)


func _drauf(b: int) -> void:
	if b == 0:
		_hin(Vector3(-52.2, 0.2, 40), PI)
		_einer(0.1)
		spiel.spieler.position.y = 6.0
		spiel.spieler.am_boden = false
	if b == 100: _pruef("drauf gesprungen: liegt", wer.was in ["liegt", "fliegt", "steht_auf"], wer.was)


func _foto(name: String) -> void:
	foto = "%02d_%s" % [fotos, name]
	fotos += 1


func _process(_d: float) -> bool:
	bild += 1
	spiel.menschen.regeln = false
	# nur kurz vor einem Bild wirklich zeichnen (geht mit --fixed-fps): sonst dauert es ewig
	if foto != "" and OS.get_environment("OUT") != "" and DisplayServer.get_name() != "headless":
		RenderingServer.render_loop_enabled = true
		warte += 1
		if warte >= 4:
			root.get_texture().get_image().save_png(OS.get_environment("OUT") + "/" + foto + ".png")
			foto = ""
			warte = 0
	else:
		foto = ""
		RenderingServer.render_loop_enabled = false
	if bild < 0:
		return false
	if nr >= schritte.size():
		print("Menschen: ", gut, " gut, ", schlecht, " schlecht")
		return true
	(schritte[nr][0] as Callable).call(seit)
	seit += 1
	if seit >= schritte[nr][1]:
		seit = 0
		nr += 1
	return false
