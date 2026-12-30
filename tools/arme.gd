extends SceneTree
## Pruefung der Greifarme: ausfahren, rennen, springen, klettern bis aufs Dach, fallen, ziehen, packen, werfen, einfahren.
## godot --headless --fixed-fps 60 -s tools/arme.gd ; mit Bildern: OUT=ordner xvfb-run godot --fixed-fps 60 --rendering-method mobile -s tools/arme.gd
## SEITE=1: nahe Kamera von schraeg vorn, zum Beurteilen der Arme
## TEIL=a (rennen, springen) b (klettern, fallen) c (ziehen) d (packen, werfen); leer = alles

var spiel: Node
var cam: Camera3D
var bild := -30
var schritte: Array = []
var nr := 0
var seit := 0
var foto := ""
var fotos := 0
var hoechst := 0.0
var merk := {}
var gut := 0
var schlecht := 0
const VORLAUF := 5


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)
	var teil := OS.get_environment("TEIL")
	if teil in ["", "a"]:
		schritte += [["arme an", _an, 40], ["rennen", _rennen, 110], ["halten", _halt, 40], ["sprung", _sprung, 170]]
	if teil in ["", "b"]:
		schritte += [["arme an", _an, 40], ["klettern", _klettern, 640], ["dach", _dach, 60], ["sturz", _sturz, 420]]
	if teil in ["", "c"]:
		schritte += [["arme an", _an, 40], ["ziehen", _ziehen, 240], ["wandsprung", _wandsprung, 160]]
	if teil in ["", "d"]:
		schritte += [["arme an", _an, 40], ["packen", _packen, 70], ["laufen mit", _mit, 70], ["werfen", _werfen, 200], ["arme aus", _aus, 60]]


func _stick(x: float, y: float) -> void:
	spiel.steuerung.stick = Vector2(x, -y)


func _hin(p: Vector3, gier: float) -> void:
	spiel.spieler.position = p
	spiel.spieler.velocity = Vector3.ZERO
	spiel.spieler.blick = gier
	spiel.spieler.reset_physics_interpolation()
	spiel.kamera.gier = gier
	spiel.kamera.neigung = 0.12
	spiel.kamera._neu = true
	spiel.stadt.sofort(p)


func _pruef(was: String, ok: bool, wert: Variant = "") -> void:
	print("  ", "gut     " if ok else "SCHLECHT", "  ", was, "  ", wert)
	if ok: gut += 1
	else: schlecht += 1


func _knips(name: String) -> void:
	foto = "%02d_%s" % [fotos, name]
	fotos += 1


func _an(b: int) -> void:
	if b == 0 and not spiel.arme.an:
		spiel.steuerung.gedrueckt["arme"] = true
	if b == 8: _knips("ausfahren")
	if b == 38:
		_pruef("Arme draussen", spiel.arme.draussen())
		_knips("draussen")


func _rennen(b: int) -> void:
	if b == 0: _hin(Vector3(-52.2, 0.2, 45), PI)
	_stick(0, 1)
	if b == 60: merk.p = spiel.spieler.position
	if b == 107:
		_pruef("Rennen > 14 m/s", spiel.spieler.tempo_jetzt > 14.0, "%.1f" % spiel.spieler.tempo_jetzt)
	if b in [70, 76, 107]: _knips("rennen")


func _halt(b: int) -> void:
	if b == 0: merk.p = spiel.spieler.position
	_stick(0, 0)
	if b == 38:
		_pruef("Bremsweg < 5 m", spiel.spieler.position.distance_to(merk.p) < 5.0, "%.1f" % spiel.spieler.position.distance_to(merk.p))
		_pruef("steht", spiel.spieler.tempo_jetzt < 0.1)


func _sprung(b: int) -> void:
	if b == 0:
		_hin(Vector3(-62, 0.1, 60), PI)
		hoechst = 0.0
	_stick(0, 1)
	if b == 50: spiel.steuerung.gehalten["sprung"] = true
	if b == 51: merk.p = spiel.spieler.position
	if b == 95: spiel.steuerung.gehalten.erase("sprung")
	hoechst = maxf(hoechst, spiel.spieler.position.y)
	if b in [54, 75, 118]: _knips("sprung")
	if b > 60 and spiel.spieler.am_boden and not merk.has("weit"):
		merk.weit = Vector2(spiel.spieler.position.x - merk.p.x, spiel.spieler.position.z - merk.p.z).length()
		_pruef("Sprung weiter als 20 m", merk.weit > 20.0, "%.1f m weit, %.1f hoch" % [merk.weit, hoechst])


func _klettern(b: int) -> void:
	if b == 0:
		_hin(Vector3(-52.2, 0.2, 30), PI * 0.5)
		merk.erase("oben")
		hoechst = 0.0
	if merk.has("oben"):
		_stick(0, 0)
		return
	_stick(0, 1)
	hoechst = maxf(hoechst, spiel.spieler.position.y)
	if b in [40, 90, 150]: _knips("klettern")
	if hoechst > 12.0 and spiel.arme.modus == "schwung" and not merk.has("knips"):
		merk.knips = true
		_knips("kante")
	if hoechst > 12.0 and spiel.spieler.am_boden and spiel.arme.modus == "frei":
		merk.oben = spiel.spieler.position
		_pruef("oben auf dem Dach", true, "nach %.1f s, Höhe %.1f" % [b / 60.0, merk.oben.y])
	if b == 638:
		_pruef("oben auf dem Dach", false, spiel.spieler.position)


func _dach(b: int) -> void:
	_stick(0, 0)
	if b == 50: _knips("dach")
	if b == 58: _pruef("steht auf dem Dach", spiel.spieler.position.y > 12.0 and spiel.spieler.tempo_jetzt < 0.1, spiel.spieler.position)


func _sturz(b: int) -> void:
	if b == 0:
		spiel.kamera.gier = -PI * 0.5
		merk.erase("unten")
		merk.v = 0.0
	_stick(0, 1 if spiel.spieler.position.y > 5.0 else 0)
	merk.v = minf(merk.v, spiel.spieler.velocity.y)
	if spiel.spieler.position.y < 6.0 and not merk.has("k"):
		merk.k = true
		_knips("landung")
	if spiel.spieler.position.y < 0.5 and spiel.spieler.am_boden and not merk.has("unten"):
		merk.unten = true
		_pruef("vom Dach unten angekommen", true, "schnellster Fall %.1f m/s" % merk.v)
	if b == 418 and not merk.has("unten"):
		_pruef("vom Dach unten angekommen", false, [spiel.spieler.position, spiel.arme.modus])


func _ziehen(b: int) -> void:
	if b == 0:
		_hin(Vector3(-62, 0.1, 20), PI * 0.5)
		spiel.kamera.neigung = -0.35
	_stick(0, 0)
	if b == 20:
		_pruef("Ziel zum Ziehen gefunden", spiel.arme.kann_ziehen(), spiel.arme._punkt)
		spiel.steuerung.gedrueckt["ziehen"] = true
	if b in [26, 36]: _knips("ziehen")
	if b == 230:
		_pruef("haengt an der Wand oder steht oben", spiel.spieler.position.y > 4.0, [spiel.arme.modus, spiel.spieler.position])
		_knips("haengt")


func _wandsprung(b: int) -> void:
	_stick(0, 0)
	if b == 0: merk.p = spiel.spieler.position
	if b == 2: spiel.steuerung.gehalten["sprung"] = true
	if b == 10: spiel.steuerung.gehalten.erase("sprung")
	if b == 20: _knips("wandsprung")
	if b == 158:
		var w: Vector3 = spiel.spieler.position - merk.p
		_pruef("von der Wand weggesprungen", Vector2(w.x, w.z).length() > 6.0, w)


func _packen(b: int) -> void:
	_stick(0, 0)
	if b == 0:
		var d: Array = spiel.stadt.dinge_nah(Vector3(-52, 0, 20), 60.0).filter(func(x): return x.art == "muelleimer")
		var o: Vector3 = d[0].ort
		merk.ort = o
		_hin(Vector3(o.x, 0.2, o.z + 3.0), PI)
	if b == 15:
		_pruef("etwas zum Greifen in Reichweite", spiel.arme.knopf_text() == "Greifen", spiel.arme._ziel.get("art", ""))
		spiel.steuerung.gedrueckt["greifen"] = true
	if b in [14, 22, 60]: _knips("packen")
	if b == 65:
		_pruef("haelt es hoch", spiel.arme.traegt != null and spiel.arme.traegt.global_position.y > 2.0)


func _mit(b: int) -> void:
	_stick(0, 1)
	if b == 40: _knips("tragen")
	if b == 68: _pruef("rennt damit", spiel.arme.traegt != null and spiel.spieler.tempo_jetzt > 9.0, spiel.spieler.tempo_jetzt)


func _werfen(b: int) -> void:
	_stick(0, 0)
	if b == 20:
		merk.d = spiel.arme.traegt
		merk.p = spiel.spieler.position
		spiel.steuerung.gedrueckt["greifen"] = true
	if b in [24, 38]: _knips("werfen")
	if b == 195 and merk.d:
		var w: float = merk.d.global_position.distance_to(merk.p)
		_pruef("weit geworfen und liegt", w > 8.0 and not merk.d.fliegt, "%.1f m, Höhe %.2f" % [w, merk.d.global_position.y])


func _aus(b: int) -> void:
	if b == 0: spiel.steuerung.gedrueckt["arme"] = true
	if b == 12: _knips("einfahren")
	if b == 50: _pruef("Arme eingefahren", spiel.arme.aus == 0.0)


func _nah() -> void:
	if OS.get_environment("SEITE") == "" or spiel.arme == null:
		return
	if cam == null:
		cam = Camera3D.new()
		root.add_child(cam)
		cam.fov = 50.0
	cam.current = true
	var f: Node3D = spiel.spieler.figur
	var z: Vector3 = spiel.spieler.get_global_transform_interpolated().origin + Vector3(0, 1.3 + spiel.spieler.hoch, 0)
	var wand: bool = spiel.arme.modus == "klettern"
	cam.global_position = z + f.global_basis.x * 5.2 + f.global_basis.z * (-2.5 if wand else 2.6) + Vector3.UP * 0.6
	cam.look_at(z)


func _process(_d: float) -> bool:
	bild += 1
	var bilder := DisplayServer.get_name() != "headless"
	if foto != "":
		if bilder:
			# das Bild vom letzten Durchlauf (siehe unten)
			root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("OUT"), foto])
		foto = ""
	RenderingServer.render_loop_enabled = bild < -27
	_nah()
	if bild < 0:
		return false
	if nr >= schritte.size():
		print("Arme: %d gut, %d schlecht" % [gut, schlecht])
		return true
	var s: Array = schritte[nr]
	if seit == 0: print(s[0])
	s[1].call(seit)
	if foto != "":
		RenderingServer.render_loop_enabled = true    # nur dieses Bild zeichnen (kein GPU hier); braucht --fixed-fps 60
	seit += 1
	if OS.get_environment("HAENDE") != "" and s[0] in ["rennen", "klettern"] and seit % 6 == 0:
		var z: String = ""
		for i in 4:
			var w: Vector3 = spiel.arme.spitze(i) - spiel.spieler.position
			z += " %5.1f" % (w.y if s[0] == "klettern" else w.dot(spiel.kamera.vorwaerts()))
		print(z, "   Geraet ", spiel.arme.wurzel().distance_to(spiel.spieler.position))
	if seit >= s[2]:
		seit = 0
		nr += 1
	return false
