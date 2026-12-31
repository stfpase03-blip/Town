extends "res://tools/blut.gd"
## Pruefung Verletzungen: Brueche, Humpeln, Kriechen, Sterben, Zerplatzen, Abreissen, schlaffer Koerper, Neubeginn.
## godot --headless --fixed-fps 60 -s tools/verletzt.gd   (TEIL=a/b/c/d; OUT=ordner mit Bildschirm: Nahaufnahmen)

const HIER := Vector3(-52.2, 0.2, 20)


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)
	var teil := OS.get_environment("TEIL")
	if teil in ["", "a"]:
		schritte += [[_leicht, 20], [_arm_bruch, 200], [_bein_bruch, 200], [_kriechen, 420]]
	if teil in ["", "b"]:
		schritte += [[_faust_tot, 900], [_leiche_tragen, 420], [_hochhaus, 330]]
	if teil in ["", "c"]:
		schritte += [[_platzt, 260], [_auto_drauf, 200], [_abgerissen, 200], [_neu, 60]]
	if teil in ["", "d"]:
		schritte += [[_haufen, 700]]


func _platz(d := 2.5) -> void:
	_hin(HIER, PI)
	_arme(false)
	_einer(d)
	spiel.blut.leere()
	spiel.fetzen.leere()


func _leicht(b: int) -> void:
	if b == 0:
		_platz()
		wer.schlag(Vector3(2, 0, 0), false, 0.3)
	if b == 19:
		_pruef("eine Faust: lebt, nichts gebrochen", wer.leben > 0.9 and wer.brueche.is_empty() and wer.was == "taumelt", "%.2f" % wer.leben)


func _arm_bruch(b: int) -> void:
	if b == 0:
		_platz()
		wer.brich("arm_l")
		wer.leben = 0.7
		wer._weiter()
	if b in [40, 90]:
		_zu(wer.position + Vector3.UP * 1.1, Basis(Vector3.UP, wer.rotation.y) * Vector3(0.7, 0.3, 2.0))
		_foto("arm%d" % b)
	if b == 120:
		var sk: Skeleton3D = wer.skelett()
		_pruef("Arm gebrochen: geht weiter, haelt sich den Arm", wer.was in ["geht", "flieht"] and wer._bruch.active, wer.was)


func _bein_bruch(b: int) -> void:
	if b == 0:
		_platz()
		wer.brich("bein_l")
		wer.angst = 5.0
		wer._weiter()
	if b in [40, 80]:
		_zu(wer.position + Vector3.UP * 0.8, Basis(Vector3.UP, wer.rotation.y) * Vector3(1.6, 0.2, 1.8))
		_foto("bein%d" % b)
	if b == 90:
		_pruef("Bein gebrochen: humpelt langsam", wer._tempo < 1.4 and wer.figur.jetzt == "x/hinken_l", "%.2f %s" % [wer._tempo, wer.figur.jetzt])


func _kriechen(b: int) -> void:
	if b == 0:
		_platz()
		wer.leben = 0.15
		wer._lege(wer.position)
		wer._warte = 0.6
	if b == 250: merk.ort = wer.position
	if b in [70, 300, 330, 355, 380]:
		_zu(wer.position + Vector3.UP * 0.2, Basis(Vector3.UP, wer.rotation.y) * Vector3(1.9, 1.0, 1.3))
		_foto("kriecht%d" % b)
	if b == 419:
		var w: float = wer.position.distance_to(merk.ort)
		_pruef("schwer verletzt: kriecht", wer.was == "kriecht" and w > 0.1 and w < 1.5, "%s %.2f m" % [wer.was, w])
		wer._verblutet = 0.01


func _faust_tot(b: int) -> void:
	if b == 0:
		_platz(1.1)
		merk = {"n": 0}
	if wer.was != "tot" and b % 26 == 5:
		wer.schlag(Vector3(4, 0, 1), merk.n % 3 == 2, 0.5 if merk.n % 3 == 2 else 0.3)
		merk.n += 1
	if wer.was == "tot" and not merk.has("tot"):
		merk.tot = b
		merk.bild = b + 100
	if merk.get("bild", -1) == b:
		_zu(spiel.menschen.liste[0].mitte(), Vector3(-1.7, 1.6, 1.3))
		_foto("tot")
	if b == 899:
		_pruef("viele Fausthiebe toeten", merk.has("tot") and merk.n >= 6 and merk.n <= 25, merk)
		_pruef("Toter liegt still am Boden", wer.was == "tot" and not wer.schlaff.wach and _tiefe(wer) < 0.35, "%.2f" % _tiefe(wer))


## hoechster Punkt des Rumpfs ueber dem Boden
func _tiefe(m: Node3D) -> float:
	var h: Dictionary = spiel.menschen.strahl(m.schlaff.p[1] + Vector3.UP * 0.5, m.schlaff.p[1] - Vector3.UP * 5.0, 1 | 8 | 16)
	return m.schlaff.p[1].y - h.position.y if not h.is_empty() else 99.0


func _leiche_tragen(b: int) -> void:
	if b == 0:
		wer.position = spiel.spieler.position
		_arme(true)
	if b == 30:
		wer.schlaff.setze(spiel.spieler.position + Vector3(0, 0.6, -2.4) - wer.schlaff.p[0])
		wer.schlaff.wach = true
	if b == 90: _knopf("greifen")
	if b == 200:
		_pruef("Toter haengt am Arm", spiel.arme.traegt == wer and wer.schlaff.p[12].y < wer.schlaff.p[1].y, wer.schlaff.p[1].y - wer.schlaff.p[12].y)
		_zu(wer.schlaff.p[1], Vector3(-1.4, 0.4, -3.0))
		_foto("haengt")
	if b == 210: _knopf("greifen")
	if b == 224:
		_zu(wer.schlaff.p[1], Vector3(-2.4, 0.6, 2.0))
		_foto("fliegt")
	if b == 419:
		_pruef("Toter geworfen und liegt wieder", wer.was in ["tot", "weg"] and not wer.gehalten, wer.was)


func _hochhaus(b: int) -> void:
	if b == 0:
		_platz()
		wer.position += Vector3(0, 7, 0)
		wer.werfen(Vector3(1, 0, 0))
	if b == 150:
		_pruef("7 m tief gefallen: verletzt, meist am Leben", wer.leben < 0.95, "%.2f %s %s" % [wer.leben, wer.was, wer.brueche.keys()])
	if b == 160:
		_einer(2.5)
		wer.position += Vector3(0, 45, 0)
		wer.werfen(Vector3(1, 0, 0))
	if b == 329:
		_pruef("45 m tief: zerplatzt", wer.was == "weg", wer.was)


func _platzt(b: int) -> void:
	if b == 0:
		_platz(3.0)
		_zu(wer.position + Vector3.UP * 0.7, Vector3(2.6, 1.5, 3.0))
	if b == 20:
		var t := Time.get_ticks_usec()
		merk.wo = wer.position
		wer.platzen(Vector3(-3, 1, -3), 0.8)
		print("    platzen: %.1f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	if b in [24, 34, 250]: _foto("platzt%d" % b)
	if b == 240: _zu(merk.wo + Vector3.UP * 0.1, Vector3(1.8, 2.2, 2.2))
	if b == 259:
		var f = spiel.fetzen
		var tief: int = f._teile.filter(func(t): return t.k.global_position.y < -0.3).size()
		_pruef("Teile liegen herum, keins im Boden", f._teile.size() == 11 and tief == 0, "%d Teile, %d im Boden, %d Brocken" % [f._teile.size(), tief, f._brocken.size()])


func _auto_drauf(b: int) -> void:
	if b == 0:
		_platz(6.0)
		merk.n = 0
		for i in 10:
			wer._frisch()
			wer.was = "gestrandet"
			var k := Node3D.new()
			k.add_to_group("auto")
			spiel.menschen.treffe(k, wer.mitte(), 1.2, Vector3(16, 0, 0))
			k.free()
			merk.n += int(wer.was in ["weg", "tot"])
		_pruef("Auto auf Mensch: platzt oft", merk.n >= 2 and merk.n <= 10, "%d von 10" % merk.n)


func _abgerissen(b: int) -> void:
	if b == 0:
		_platz(2.5)
	if b == 10:
		wer.reiss_ab("kopf", Vector3(3, 3, 0))
		wer.sterben(Vector3(2, 2, 0))
		wer.reiss_ab("unterarm_l", Vector3(-2, 3, 1))
	if b in [18, 120]:
		_zu(wer.mitte(), Vector3(1.3, 1.2, 1.5))
		_foto("ab%d" % b)
	if b == 199:
		_pruef("Kopf und Arm ab", wer.ab.size() == 2 and wer.was == "tot", wer.ab.keys())


func _neu(b: int) -> void:
	if b == 0:
		spiel.menschen._stelle(wer, true)
	if b == 30:
		var sk: Skeleton3D = wer.skelett()
		var gut_ := true
		for k in sk.get_bone_count():
			gut_ = gut_ and sk.get_bone_pose_scale(k).is_equal_approx(Vector3.ONE)
		_pruef("wieder heil", gut_ and wer.leben == 1.0 and wer.visible and wer.ab.is_empty() and wer.blut == 0.0 and wer.figur.find_children("Zub_Stumpf*", "", true, false).is_empty(), wer.was)


## Viele sterben auf einmal: Rechenzeit, Zahl der Toten.
func _haufen(b: int) -> void:
	if b == 0:
		_hin(HIER, PI)
		spiel.menschen.soll = 40
		merk = {"max": 0.0, "summe": 0.0, "n": 0}
	if b == 250:
		var i := 0
		for m in spiel.menschen.liste:
			if i < 14 and m.was != "weg":
				i += 1
				m.position = spiel.spieler.position + Vector3(randf_range(-6, 6), 1.0, randf_range(-10, -3))
				m.sterben(Vector3(randf_range(-6, 6), 5, randf_range(-6, 6)))
	if b > 251 and b < 400:
		var t := Time.get_ticks_usec()
		for m in spiel.menschen.liste:
			if m.was == "tot" and m.schlaff.wach:
				m._tot(0.0001)
				merk.n += 1
		merk.max = maxf(merk.max, (Time.get_ticks_usec() - t) / 1000.0)
		merk.summe += (Time.get_ticks_usec() - t) / 1000.0
	if b == 330: _zu(spiel.spieler.position + Vector3(0, 0.3, -6), Vector3(-7, 4, 5)); _foto("haufen")
	if b == 699:
		var tote: Array = spiel.menschen.liste.filter(func(m): return m.was == "tot")
		print("    je Koerper %.2f ms, zusammen hoechstens %.1f ms" % [merk.summe / maxi(1, merk.n), merk.max])
		_pruef("alle kommen zur Ruhe", tote.all(func(m): return not m.schlaff.wach), tote.size())
		_pruef("niemand im Boden", tote.all(func(m): return _tiefe(m) < 0.6), tote.map(func(m): return snappedf(_tiefe(m), 0.01)))
