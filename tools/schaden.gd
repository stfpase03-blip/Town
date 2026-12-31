extends "res://tools/menschen.gd"
## Pruefung Schaden: Sturz auf Strasse und Gehweg, kleiner Sprung macht nichts, Prall gegen Wand, Fenster, Schaufenster, viel auf einmal.
## godot --headless --fixed-fps 60 -s tools/schaden.gd   (OUT=ordner mit Bildschirm: Bilder; TEIL=a Boden, b Wand)

var nah: Camera3D


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)
	var teil := OS.get_environment("TEIL")
	if teil in ["", "a"]:
		schritte += [[_huepfer, 130], [_sturz.bind(Vector3(-62, 0, 20), 46.0, "strasse"), 420], [_sturz.bind(Vector3(-52.2, 0, 24), 14.0, "gehweg"), 200],
			[_sturz.bind(Vector3(-54.6, 0, 40), 30.0, "bordstein"), 240]]
	if teil in ["", "b"]:
		schritte += [[_prall.bind(1.0, 24.0, 20.0, "laden"), 60], [_prall.bind(9.0, 24.0, 26.0, "wand"), 60], [_prall.bind(14.0, 11.0, 34.0, "leicht"), 60], [_prall.bind(17.0, 24.0, 40.0, "wand2"), 60], [_viele, 60]]


func _zu(p: Vector3, von: Vector3) -> void:
	if nah == null:
		nah = Camera3D.new()
		nah.fov = 55
		root.add_child(nah)
	nah.position = p + von
	nah.look_at(p)
	nah.current = true


func _zahl() -> int:
	return spiel.schaden.stellen.size()


func _huepfer(b: int) -> void:
	if b == 0:
		_hin(Vector3(-52.2, 0.2, 20), PI)
		_arme(true)
		spiel.schaden.leere()
	if b == 50: spiel.steuerung.gehalten["sprung"] = 0
	if b == 80: spiel.steuerung.gehalten.erase("sprung")
	if b == 129: _pruef("kleiner Sprung: kein Schaden", _zahl() == 0, _zahl())


func _sturz(b: int, p: Vector3, hoch: float, name: String) -> void:
	if b == 0:
		_hin(p + Vector3.UP * hoch, PI)
		spiel.spieler.spitze = p.y + hoch
		_arme(true)
		spiel.schaden.leere()
		merk.t = -1
	if merk.t < 0 and _zahl() > 0:
		merk.t = b
		_zu(p, Vector3(-3.5, 2.4, 4.5))
	if OS.get_environment("LAUT") != "" and b % 20 == 0:
		print(b, " ", spiel.spieler.position, " ", spiel.spieler.velocity, " ", spiel.arme.modus, " boden ", spiel.spieler.am_boden)
	if merk.t > 0 and b == merk.t + 7: _foto(name + "_staub")
	if merk.t > 0 and b == merk.t + 70: _foto(name)
	if merk.t > 0 and b == merk.t + 75: _zu(p, Vector3(-0.3, 5.5, 0.6))
	if merk.t > 0 and b == merk.t + 80:
		_foto(name + "_oben")
	if merk.t > 0 and b == merk.t + 81:
		_pruef("Sturz %d m: Krater" % hoch, _zahl() == 1 and spiel.schaden._mm.visible_instance_count > 5, "r %.1f, %d Brocken" % [spiel.schaden.stellen[0].r, spiel.schaden._mm.visible_instance_count])
		nah.current = false
		spiel.kamera.current = true


## Mit Tempo im Sprung gegen die Hauswand (Osten).
func _prall(b: int, y: float, tempo: float, z: float, name: String) -> void:
	if b == 0:
		_hin(Vector3(-53.5, y + 0.2, z), PI * 0.5)
		_arme(true)
		spiel.schaden.leere()
		spiel.steuerung.stick = Vector2(0, -1)
	if b < 24 and spiel.arme.modus == "frei" and _zahl() == 0:
		spiel.spieler.velocity = Vector3(tempo, 1.0, 0)
		spiel.spieler.am_boden = false
	if b == 24: spiel.steuerung.stick = Vector2.ZERO
	if b == 26:
		_pruef("Prall %s: Schaden" % name, _zahl() == 1, spiel.schaden.stellen.map(func(s): return [s.ort, snappedf(s.s, 0.01), snappedf(s.r, 0.1), s.flaeche]))
	if b == 28 and _zahl() > 0:
		merk.o = spiel.schaden.stellen[0].ort
		_zu(merk.o, Vector3(-4.0, 0.6, 2.6))
		_foto(name + "_ich")
	if b == 30: _hin(Vector3(-62, 0.2, z), PI * 0.5)
	if b == 52 and _zahl() > 0: _foto(name)
	if b == 54: _zu(merk.o, Vector3(-4.5, 0.0, 0.1))
	if b == 57: _foto(name + "_gerade")
	if b == 59: spiel.kamera.current = true


func _viele(b: int) -> void:
	if b == 0:
		merk.max = 0.0
		merk.sum = 0.0
	if b < 45:
		var t := Time.get_ticks_usec()
		spiel.schaden._pause = 0.0
		if b % 2: spiel.schaden.boden(Vector3(-62 + (b % 7) * 0.9, 0.05, -20 + b * 1.7), 1.0)
		else: spiel.schaden.wand(Vector3(-50.0, 3.0 + b * 0.3, -20.0 + b * 1.5), Vector3.LEFT, 1.0)
		var ms := (Time.get_ticks_usec() - t) / 1000.0
		merk.max = maxf(merk.max, ms)
		merk.sum += ms / 45.0
	if b == 59:
		_pruef("nie zu viele Stellen", _zahl() <= 26, _zahl())
		_pruef("Rechenzeit je Treffer", merk.sum < 3.0, "im Schnitt %.1f, laengste %.1f ms" % [merk.sum, merk.max])
