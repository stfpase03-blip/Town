extends "res://tools/haeuser.gd"
## Pruefung der begehbaren Laeden in den Hochhaeusern (stadt/laden_innen.gd, stadt/hochhaus.gd _laden_front, kern/haeuser.gd).
## godot --headless --fixed-fps 60 -s tools/laeden.gd ; TEIL=a (jeden Laden zu Fuss: hinein, umher, hinaus; VON=0..2 = ein Drittel, ARME=1)
## d (wild, SAAT) tempo bild (OUT, NUR=cafe,pizza,…; WEIT=1 nur von aussen)

const LI := preload("res://stadt/laden_innen.gd")
const Plan := preload("res://stadt/plan.gd")
const WEG := [Vector3(1.35, 0, 3.2), Vector3(1.35, 0, 0.4), Vector3(1.35, 0, -1.6), Vector3(1.35, 0, -3.8), Vector3(0.7, 0, -4.4), Vector3(1.35, 0, -3.8), Vector3(1.35, 0, -1.6), Vector3(1.35, 0, 0.4), Vector3(1.35, 0, 3.2)]
const BLICK := [[Vector3(4.2, 1.9, 7.5), Vector3(0, 1.9, 0)], [Vector3(1.3, 1.9, -0.6), Vector3(-1.2, 1.1, -7)], [Vector3(4.0, 2.3, -7.8), Vector3(-2, 0.9, -1)], [Vector3(-4.0, 2.3, -0.9), Vector3(2, 0.9, -6.5)]]
var liste: Array = []


func _initialize() -> void:
	super()
	match OS.get_environment("TEIL"):
		"d": schritte = [[_wild, 3300]]
		"tempo": schritte = [[_tempo, 400]]
		"bild": schritte = [[_bilder, 40 + 24 * 4 * 6]]
		_: schritte = [[_rund, 12000]]


func _suche() -> void:
	liste = spiel.haeuser._villen.filter(func(v): return v.plan == LI)
	liste.sort_custom(func(a, b): return a.t.origin.x * 1000.0 + a.t.origin.z < b.t.origin.x * 1000.0 + b.t.origin.z)


## Stadt um die Innenstadt laden, ohne zu fallen
func _still_oben() -> void:
	spiel.spieler.velocity = Vector3.ZERO
	spiel.spieler.spitze = spiel.spieler.position.y


func _rund(b: int) -> void:
	if b == 0:
		_hin(Vector3(62, 0.2, 0), 0.0)
		_arme(OS.get_environment("ARME") == "1")
	if b < 40:
		return
	if b == 40:
		spiel.haeuser._sammle()
		_suche()
		var arten := {}
		for l in liste:
			arten[l.teil] = arten.get(l.teil, 0) + 1
		print("Laeden: ", liste.size(), " ", arten)
		var von := int(OS.get_environment("VON"))
		var teil := []
		for i in liste.size():
			if i % 3 == von:
				teil.append(liste[i])
		liste = teil
		merk = {"nr": -1, "i": 99}
	if merk.i >= WEG.size() or merk.steht > 260:
		if merk.nr >= 0:
			var ok: bool = merk.i >= WEG.size() and merk.drin > 60 and merk.leute > 0
			merk.gut = merk.get("gut", 0) + int(ok)
			if not ok:
				_pruef("%s bei %s" % [h.teil, h.t.origin], false, "Punkt %d, ich bei %s, drin %d, Leute %d" % [merk.i, h.inv * spiel.spieler.position, merk.drin, merk.leute])
		merk.nr += 1
		if merk.nr >= liste.size():
			_pruef("alle Laeden begehbar", merk.get("gut", 0) == liste.size(), [merk.get("gut", 0), liste.size()])
			merk.i = 0
			merk.steht = 0
			seit = 11999
			return
		h = liste[merk.nr]
		merk.i = 0
		merk.steht = 0
		merk.drin = 0
		merk.leute = 0
		_hin(_welt(WEG[0]), _gier(Vector3.FORWARD))
	merk.steht += 1
	merk.drin += int(spiel.haeuser.drin)
	merk.leute = maxi(merk.leute, h.leute.size())
	if _geh(WEG[merk.i], 0.6, 0.4):
		merk.i += 1
		merk.steht = 0


func _wild(b: int) -> void:
	if b == 0:
		_hin(Vector3(62, 0.2, 0), 0.0)
	if b == 28:
		spiel.haeuser._sammle()
		_suche()
	if b < 30:
		return
	if b % 540 == 30:
		h = liste[rng.randi() % liste.size()]
		_hin(_welt(Vector3(1.35, 0.05, -2.0)), rng.randf() * TAU)
	if b % 25 == 0:
		spiel.steuerung.stick = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.3, 1.0)
	if b % 9 == 0:
		spiel.kamera.gier += rng.randf_range(-0.6, 0.6)
	if rng.randf() < 0.05:
		_knopf(["arme", "schlagen", "greifen", "sprung", "schlagen"][rng.randi() % 5])
	var p: Vector3 = h.inv * spiel.spieler.position
	var frage := PhysicsPointQueryParameters3D.new()
	frage.position = spiel.spieler.position + Vector3.UP * 0.95
	frage.collision_mask = 1
	merk.fest = merk.get("fest", 0) + 1 if not spiel.get_world_3d().direct_space_state.intersect_point(frage, 1).is_empty() else 0
	if merk.fest == 60 or p.y < -0.6:
		_pruef("nicht im Festen, nicht unter dem Boden", false, [h.teil, p])
		merk.fest = 0
	if b == 3299:
		_pruef("wild ueberstanden", schlecht == 0)


func _tempo(b: int) -> void:
	var g = spiel.haeuser
	if b == 0:
		_hin(Vector3(62, 0.2, 0), 0.0)
		merk = {"max": 0, "summe": 0, "zahl": 0}
	if b == 28:
		g._sammle()
		_suche()
	if b < 30:
		return
	if b % 40 == 30:
		h = liste[(b / 40) % liste.size()]
		_hin(_welt(Vector3(1.35, 0, 4.0)), 0.0)
	var t := Time.get_ticks_usec()
	g.schritt(1.0 / 60.0)
	t = Time.get_ticks_usec() - t
	merk.max = maxi(merk.max, t)
	merk.summe += t
	merk.zahl += 1
	if b == 399:
		_pruef("Aufstellen", merk.max < 9000, "laengstes %d us, Schnitt %d us" % [merk.max, merk.summe / merk.zahl])


func _bilder(b: int) -> void:
	_still_oben()
	if b == 0:
		_hin(Vector3(62, 0.2, 0), 0.0)
	if b == 28:
		spiel.haeuser._sammle()
		_suche()
	if b < 40:
		return
	var nr := (b - 40) / 96
	var i := ((b - 40) % 96) / 24
	var q := (b - 40) % 24
	var arten: Array = LI.HAEUSER.keys()
	if OS.get_environment("NUR") != "":
		arten = Array(OS.get_environment("NUR").split(",")).map(func(a): return "stadt_" + a)
	if nr >= arten.size():
		RenderingServer.render_loop_enabled = true
		seit = 40 + 24 * 4 * 6 - 1
		return
	if q == 0 and i == 0:
		h = liste.filter(func(l): return l.teil == arten[nr])[0]
	if q == 0:
		_hin(_welt(Vector3(1.35, 0.02, 1.6 if i == 0 else -3.6)), _gier(Vector3.FORWARD))
		spiel.spieler.visible = i == 0
	_frei(BLICK[i][0], BLICK[i][1])
	# braucht --fixed-fps; nur die letzten Bilder wirklich zeichnen
	RenderingServer.render_loop_enabled = q >= 16
	if q == 21:
		_foto(arten[nr] + str(i))
