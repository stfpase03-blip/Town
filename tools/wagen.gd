extends "res://tools/verkehr.gd"
## Pruefung der Autos zum Packen und Kaputtmachen.
## TEIL=a (packen, rennen, klettern, werfen) b (schlagen, Faust, draufspringen, Muellcontainer) c (Verkehr und Wracks) d (viele Wuerfe, Tempo)
## godot --headless --fixed-fps 60 -s tools/wagen.gd   (OUT=ordner mit Bildschirm: Bilder)


func _initialize() -> void:
	seed(int(OS.get_environment("SAAT")) + 1)
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)
	var teil := OS.get_environment("TEIL")
	if teil in ["", "a"]: schritte += [[_packen, 110], [_rennen, 80], [_werfen, 300], [_klettern, 420]]
	if teil in ["", "b"]: schritte += [[_faust, 90], [_armschlag, 260], [_drauf, 200], [_container, 240]]
	if teil in ["", "c"]: schritte += [[_wrack, 2400], [_fern, 90]]
	if teil in ["", "d"]: schritte += [[_viele, 1500]]


func _arme(an: bool) -> void:
	if spiel.arme.an != an:
		spiel.steuerung.gedrueckt["arme"] = true


func _allein(o: Vector3, gier: float, z: float) -> void:
	_hin(o, gier)
	while spiel.verkehr.autos.is_empty(): spiel.verkehr._neues(true)
	merk.e = _ein_auto(z)
	merk.e.v = 0.0
	merk.e.will = 0.0


func _heil(w: Node3D) -> bool:
	return is_instance_valid(w) and w.global_position.is_finite() and w.global_position.y > -0.5 and w.global_position.y < 60.0


func _packen(b: int) -> void:
	if b == 0:
		for m in spiel.menschen.liste: m._frisch(); m.position.x += 400
		spiel.menschen.set_process(false)
		_allein(Vector3(-62.0 + 1.9, 0.05, 26.0), PI, 20.5)
		_arme(true)
	if b == 50: _pruef("Knopf Greifen", spiel.arme.knopf_text() == "Greifen", spiel.arme.knopf_text())
	if b == 52:
		_foto("vorher")
		spiel.steuerung.gedrueckt["greifen"] = true
	if b == 62: _foto("heben")
	if b == 108:
		var t = spiel.arme.traegt
		merk.w = t
		_pruef("haelt das Auto hoch", t != null and t is RigidBody3D and t.global_position.y > 2.4, t.global_position if t else null)
		_pruef("nicht mehr im Verkehr", spiel.verkehr.autos.is_empty(), spiel.verkehr.autos.size())
		_foto("haelt")


func _rennen(b: int) -> void:
	_stick_(0, 1)
	if b == 60: _foto("rennt")
	if b == 78:
		_pruef("rennt mit Auto", spiel.spieler.tempo_jetzt > 8.0 and spiel.arme.traegt == merk.w, "%.1f" % spiel.spieler.tempo_jetzt)


func _stick_(x: float, y: float) -> void:
	spiel.steuerung.stick = Vector2(x, -y)


func _werfen(b: int) -> void:
	_stick_(0, 0)
	if b == 0:
		# auf die Hauswand links der Strasse
		_hin(Vector3(-62.0, 0.05, 20.0), PI * 0.5)
		merk.v = 0.0
	if b == 40:
		merk.von = spiel.spieler.position
		spiel.steuerung.gedrueckt["greifen"] = true
	if b > 40 and is_instance_valid(merk.w): merk.v = maxf(merk.v, merk.w.linear_velocity.length())
	if b in [48, 62, 90]: _foto("wurf")
	if b == 298:
		var w = merk.w
		_foto("liegt")
		_pruef("fliegt schnell", merk.v > 12.0, "%.1f m/s" % merk.v)
		_pruef("verbeult", _heil(w) and w.bild.wert > 0.25, "%.2f, %d Dellen" % [w.bild.wert, w.bild._delle.size()])
		_pruef("liegt still", _heil(w) and w.freeze, w.global_position if is_instance_valid(w) else null)


func _klettern(b: int) -> void:
	if b == 0:
		spiel.wracks.leere()
		_allein(Vector3(-62.0 + 1.9, 0.05, 26.0), PI, 20.5)
	if b == 30: spiel.steuerung.gedrueckt["greifen"] = true
	if b == 90:
		_hin(Vector3(-54.0, 0.2, 30), PI * 0.5)
		merk.hoch = 0.0
	if b > 90 and b < 300: _stick_(0, 1)
	merk.hoch = maxf(merk.get("hoch", 0.0), spiel.spieler.position.y)
	if b == 220: _foto("klettert")
	if b == 299: _pruef("klettert mit Auto", merk.hoch > 10.0 and spiel.arme.traegt != null, "%.1f m" % merk.hoch)
	if b == 300:
		_stick_(0, 0)
		merk.w = spiel.arme.traegt
		spiel.steuerung.gedrueckt["greifen"] = true
	if b == 419: _pruef("von oben geworfen", _heil(merk.w) and spiel.arme.traegt == null, merk.w.global_position if is_instance_valid(merk.w) else null)


func _faust(b: int) -> void:
	if b == 0:
		for m in spiel.menschen.liste: m._frisch(); m.position.x += 400
		spiel.menschen.set_process(false)
		spiel.wracks.leere()
		_arme(false)
		_allein(Vector3(-62.0 + 3.6, 0.05, 20.0), -PI * 0.5, 20.0)
	if b in [40, 62]: spiel.steuerung.gedrueckt["schlagen"] = true
	if b == 88:
		_foto("faust")
		_pruef("Faust macht eine Beule", merk.e.bild != null and merk.e.bild.wert > 0.0 and merk.e.bild.wert < 0.2 and spiel.wracks.lose.is_empty(), merk.e.bild.wert if merk.e.bild else null)


func _armschlag(b: int) -> void:
	if b == 0: _arme(true)
	if b == 40:
		merk.p = merk.e.ort
		spiel.steuerung.gedrueckt["schlagen"] = true
	if b in [50, 70]: _foto("armschlag")
	if b == 250:
		var w = spiel.wracks.lose[0] if not spiel.wracks.lose.is_empty() else null
		_pruef("Greifarm schiebt das Auto weg", w != null and w.global_position.distance_to(merk.p) > 2.0 and w.bild.wert > 0.1, "%.1f m, Schaden %.2f" % [w.global_position.distance_to(merk.p), w.bild.wert] if w else "keins")


func _drauf(b: int) -> void:
	if b == 0:
		spiel.wracks.leere()
		_arme(false)
		_allein(Vector3(-62.0 + 1.9, 7.0, 20.0), PI, 19.6)
	if b == 60:
		_foto("dach_beule")
		_pruef("Sprung aufs Dach verbeult es", merk.e.bild != null and merk.e.bild.wert > 0.03, merk.e.bild.wert if merk.e.bild else null)


func _container(b: int) -> void:
	if b == 0:
		spiel.wracks.leere()
		_allein(Vector3(-62.0 + 12.0, 0.2, 20.0), -PI * 0.5, 20.0)
		var w: Node3D = load("res://stadt/wurfding.gd").new()
		w.art = "container"
		w.welt = spiel
		spiel.stadt.add_child(w)
		w.global_position = merk.e.ort + Vector3(9, 1.5, 0)
		w.geworfen(Vector3(-20, 2, 0))
	if b == 230:
		var w = spiel.wracks.lose[0] if not spiel.wracks.lose.is_empty() else null
		_foto("container")
		_pruef("Muellcontainer trifft das Auto", w != null and w.bild.wert > 0.1, w.bild.wert if w else merk.e.get("bild"))


## Ein Wrack auf einer Spur: die anderen fahren vorbei.
func _wrack(b: int) -> void:
	var V = spiel.verkehr
	if b == 0:
		spiel.wracks.leere()
		V.feste_zahl = 24
		_hin(Vector3(-52.2, 0.2, 20), PI)
		while V.autos.size() < 24: V._neues(true)
	if b == 200:
		merk.e = null
		for e in V.autos:
			if merk.e == null or absf(e.ort.x + 62.0) + absf(e.ort.z - 20.0) < absf(merk.e.ort.x + 62.0) + absf(merk.e.ort.z - 20.0): merk.e = e
		var w: Node3D = spiel.wracks.loese(merk.e)
		w.global_position = Vector3(-62.0 + 1.9, 0.6, 20.0)
		w.wecke(Vector3(0, 0, -3), Vector3(0, 1, 0))
		merk.w = w
		merk.vorbei = 0
		merk.alt = {}
		merk.stand = 0.0
		merk.stoss = 0
	if b <= 200: return
	var wz: float = merk.w.global_position.z
	if b in [230, 700, 1200, 1700]:       # eins genau auf das Wrack zu
		var x: Dictionary = V.autos[0]
		x.merge({"kn": Vector2i(0, 1), "r": 2, "l": 0, "s": 14.0, "kurve": false, "frei": false, "v": 9.0, "will": 10.0, "nach": 2, "steht": 0.0, "seit": 0.0}, true)
		V._setze(x, V._ort(x.kn, 2, 0, x.s), Vector3(0, 0, -1))
		merk.gezielt = merk.get("gezielt", []) + [x.k]
	for e in V.autos:
		if e.r == 2 and absf(e.ort.x + 62.0) < 8.0 and absf(e.ort.z - wz) < 60.0:
			if merk.alt.get(e.k, -99.0) > wz and e.ort.z <= wz: merk.vorbei += 1
			merk.alt[e.k] = e.ort.z
			merk.stand = maxf(merk.stand, e.steht)
			var d: Vector3 = e.k.transform.affine_inverse() * merk.w.global_position
			if absf(d.x) < 1.3 and absf(d.z) < e.lang + 0.5:
				merk.stoss += 1
	if b in [330, 390]: _foto("wrack")
	if b == 2399:
		_pruef("Verkehr faehrt am Wrack vorbei", merk.vorbei >= 4, merk.vorbei)
		_pruef("niemand faehrt durch das Wrack", merk.stoss < 8, merk.stoss)
		_pruef("kein Stau davor", merk.stand < 40.0, "%.0f s" % merk.stand)


func _fern(b: int) -> void:
	if b == 0: _hin(Vector3(-52.2, 0.2, 230), PI)
	if b == 85: _pruef("weit weg verschwinden sie", spiel.wracks.lose.is_empty(), spiel.wracks.lose.size())


## Viele Wuerfe hintereinander: nichts faellt durch den Boden, nie zu viele, Rechenzeit.
func _viele(b: int) -> void:
	var V = spiel.verkehr
	if b == 0:
		V.feste_zahl = 24
		_hin(Vector3(-62.0, 0.05, 20.0), PI)
		merk.n = 0
		merk.max = 0
		merk.zeit = 0.0
		merk.los = Time.get_ticks_msec()
		merk.unten = 0
	if b % 60 == 10:
		var e: Dictionary = {}
		for x in V.autos:
			if e.is_empty() or x.ort.distance_to(spiel.spieler.position) < e.ort.distance_to(spiel.spieler.position): e = x
		if not e.is_empty():
			var w: Node3D = spiel.wracks.loese(e)
			w.global_position = spiel.spieler.position + Vector3(0, 3.2, 0)
			w.gepackt()
			w.geworfen(Vector3(randf_range(-1, 1), randf_range(0.0, 0.5), randf_range(-1, 1)).normalized() * randf_range(14.0, 26.0))
			merk.n += 1
	if b in [420, 1000]: _foto("viele")
	merk.max = maxi(merk.max, spiel.wracks.lose.size())
	# die Anzeige von Godot ist das Hoechste der letzten Sekunde: das Laden am Anfang nicht mitzaehlen
	if Time.get_ticks_msec() - merk.los > 2200: merk.zeit = maxf(merk.zeit, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS))
	for w in spiel.wracks.lose:
		merk.unten += int(not _heil(w))
	if b == 1499:
		_pruef("viele Autos geworfen", merk.n >= 15, merk.n)
		_pruef("nie mehr als 8 lose", merk.max <= 8, merk.max)
		_pruef("keins unter der Strasse", merk.unten == 0, merk.unten)
		_pruef("Rechnen", merk.zeit < 0.016, "laengster Schritt %.1f ms" % (merk.zeit * 1000.0))
		print("    Schaden: ", spiel.wracks.lose.map(func(w): return snappedf(w.bild.wert, 0.01)), " liegen: ", spiel.wracks.lose.map(func(w): return w.freeze), " Truemmer ", spiel.wracks.truemmer._teile.size())
