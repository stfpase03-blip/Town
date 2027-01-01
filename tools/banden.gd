extends "res://tools/menschen.gd"
## Pruefung der Schlaegerbanden (kern/banden.gd, figuren/schlaeger.gd, kern/leben.gd).
## godot --headless --fixed-fps 60 -s tools/banden.gd ; TEIL=orte (alle Treffpunkte, VON=0..3 = ein Viertel) kampf (wehren sich, ich falle um, wache auf; NR=Ort)
## flucht (geben auf, gehen heim) hoch (Flaschen) arme (ich besiege alle, neue erst spaeter) auto (Auto zaehlt nicht) bild (OUT, NR)

var b_: Node
var nr_ := 0
var leute_gut := 0


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)
	nr_ = int(OS.get_environment("NR"))
	match OS.get_environment("TEIL"):
		"orte": schritte = [[_orte, 9000]]
		"flucht": schritte = [[_da, 200], [_flucht, 2400]]
		"hoch": schritte = [[_da, 200], [_hoch, 1200]]
		"arme": schritte = [[_da, 200], [_besiege, 2400]]
		"auto": schritte = [[_da, 200], [_auto, 200]]
		"tempo": schritte = [[_da, 200], [_tempo, 700]]
		"ko": schritte = [[_da, 200], [_ko, 260]]
		"toben": schritte = [[_da, 200], [_toben, 2400]]
		"bild": schritte = [[_da, 200], [_bilder, 620]]
		_: schritte = [[_da, 200], [_kampf, 4200]]


func _still() -> void:
	spiel.spieler.velocity = Vector3.ZERO
	spiel.spieler.spitze = spiel.spieler.position.y


func _vor_ort(i: int, weit: float) -> Vector3:
	var o: Dictionary = b_.orte[i]
	var p: Vector3 = o.ort + Vector3(sin(o.blick), 0, cos(o.blick)) * weit
	var h: Dictionary = spiel.menschen.strahl(p + Vector3.UP * 1.5, p - Vector3.UP * 4.0, 1)
	return h.position + Vector3.UP * 0.05 if not h.is_empty() else p


func _da(b: int) -> void:
	b_ = spiel.banden
	if b == 0:
		var t0 := Time.get_ticks_usec()
		while b_.baue_naechsten():
			pass
		print("    alle gebaut in %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
		b_._friede = 1e9          # erst greift keiner von selbst an
		spiel.stadt.sofort(b_.orte[nr_].ort)
		spiel.spieler.position = b_.orte[nr_].ort + Vector3(0, 60, 0)
	if b < 170:
		_still()
		spiel.spieler.position = b_.orte[nr_].ort + Vector3(0, 60, 0)
	if b == 170:
		_hin(_vor_ort(nr_, 3.6), b_.orte[nr_].blick + PI)
	if b == 199:
		_pruef("Bande steht da", b_.aktiv == nr_ and b_.leute.size() >= 3, [b_.orte[nr_], b_.leute.size()])
		_pruef("ist ruhig", not b_.wuetend)
		_pruef("quaelen einen Bewohner", b_._opfer != null and b_._opfer.was == "platz", b_._opfer)
		if OS.get_environment("TEIL") != "auto":      # dort soll nur das Auto pruefen, ob sie ruhig bleiben
			b_._friede = 0.0


func _orte(b: int) -> void:
	b_ = spiel.banden
	if b == 0:
		while b_.baue_naechsten():
			pass
		var je := {}
		for o in b_.orte:
			var v: String = preload("res://stadt/plan.gd").viertel(Vector2i(roundi(o.ort.x / 124.0), roundi(o.ort.z / 124.0)))
			je[v] = je.get(v, 0) + 1
		print("Treffpunkte: ", b_.orte.size(), "  ", je)
		merk = {"nr": int(OS.get_environment("VON")), "t": 0}
	if b < 160:
		_still()
		return
	if merk.nr >= b_.orte.size():
		_pruef("alle Treffpunkte gut", schlecht == 0, leute_gut)
		seit = 8999
		return
	merk.t += 1
	b_._friede = 1e9             # sie sollen stehen bleiben, auch Gangs
	if merk.t == 1:
		b_._raeume()
		spiel.stadt.sofort(b_.orte[merk.nr].ort)
	if merk.t < 30:
		spiel.spieler.position = b_.orte[merk.nr].ort + Vector3(0, 60, 0)
		_still()
	if merk.t == 30:
		_hin(_vor_ort(merk.nr, 4.5), 0.0)
	if merk.t == 110:
		var o: Dictionary = b_.orte[merk.nr]
		var frage := PhysicsPointQueryParameters3D.new()
		frage.collision_mask = 1 | 8 | 16
		for m in b_.leute:
			frage.position = m.position + Vector3.UP * 0.9
			var drin: Array = spiel.get_world_3d().direct_space_state.intersect_point(frage, 1)
			var fest: bool = not drin.is_empty()
			var h: Dictionary = spiel.menschen.strahl(m.position + Vector3.UP * 0.6, m.position - Vector3.UP * 0.5, 1 | 16)
			if fest or h.is_empty() or absf(h.position.y - m.position.y) > 0.12:
				_pruef("steht richtig", false, [merk.nr, m.position, "steckt fest in %s" % drin[0].collider if fest else "Hoehe", h.get("position")])
		leute_gut += b_.leute.size()
		if o.neu < 1e8 and (b_.aktiv != merk.nr or b_.leute.size() < 3 or b_.wuetend):
			_pruef("Bande da", false, [merk.nr, b_.aktiv, b_.leute.size(), o.ort, b_.wuetend])
		merk.nr += 4
		merk.t = 0


func _kampf(b: int) -> void:
	if b == 0:
		merk = {"ko": -1, "los": -1, "min": 1.0, "nah": 0}
		_arme(false)
	if b < 60:
		return
	if b_.leute.is_empty() and merk.ko < 0:
		return
	if merk.los < 0:
		# hingehen und einmal zuschlagen
		var w: Node3D = b_.leute[0]
		for m in b_.leute:
			if m.position.distance_to(spiel.spieler.position) < w.position.distance_to(spiel.spieler.position):
				w = m
		var d: Vector3 = w.position - spiel.spieler.position
		spiel.kamera.gier = atan2(d.x, d.z)
		spiel.steuerung.stick = Vector2(0, -0.45) if d.length() > 1.6 else Vector2.ZERO
		if d.length() < 1.9 and b % 30 == 0:
			_knopf("schlagen")
		if b_.wuetend:
			merk.los = b
			spiel.steuerung.stick = Vector2.ZERO
			_pruef("nach dem ersten Schlag wuetend", true, b)
		return
	if merk.ko < 0:
		merk.min = minf(merk.min, spiel.leben.wert)
		merk.nah = maxi(merk.nah, b_.leute.filter(func(m): return m.was == "kampf" and m.position.distance_to(spiel.spieler.position) < 4.5).size())
		if b == merk.los + 150:
			_pruef("alle kommen", merk.nah >= 7, merk.nah)          # der Rest wartet dahinter
		if spiel.leben.ko > 0.0:
			merk.ko = b
			merk.ort = spiel.spieler.position
			_pruef("ohne Gegenwehr falle ich um", b - merk.los > 300, "nach %.1f s" % ((b - merk.los) / 60.0))
		elif b == 4100:
			_pruef("ohne Gegenwehr falle ich um", false, merk)
		return
	if b == merk.ko + 260:
		_pruef("aufgewacht, woanders, heil, Ruhe", spiel.leben.ko <= 0.0 and spiel.leben.wert == 1.0 and not b_.wuetend and spiel.spieler.position.distance_to(merk.ort) > 35.0 and not spiel.spieler.liegt, [spiel.spieler.position.distance_to(merk.ort), spiel.leben.wert, b_.wuetend])
		merk.da = spiel.spieler.position
		spiel.steuerung.stick = Vector2(0, -0.6)
	if b == merk.ko + 330:
		_pruef("kann wieder laufen", spiel.spieler.position.distance_to(merk.da) > 1.0, spiel.spieler.position.distance_to(merk.da))
		spiel.steuerung.stick = Vector2.ZERO
		seit = 4199


func _wecke() -> void:
	if b_.leute.size() > 1:
		b_.leute[1].schlag(Vector3(0, 0, 2), false, 0.1)


func _flucht(b: int) -> void:
	if b == 20:
		_wecke()
	if b == 120:
		_pruef("wuetend", b_.wuetend)
	if b == 130:
		var o: Dictionary = b_.orte[nr_]
		spiel.spieler.position = _vor_ort(nr_, 3.6) + Vector3(0, 45, 0)
	if b > 130:          # bleibt oben: sonst falle ich auf einen drauf
		# 45 m hoch: kommen nicht heran
		_still()
		spiel.spieler.position = b_.orte[nr_].ort + Vector3(0, 52, 0)
	if b == 890:
		_pruef("geben auf", not b_.wuetend)
	if b == 2390:
		_pruef("stehen wieder an ihrem Platz", b_.leute.all(func(m): return m.was == "platz" and m.position.distance_to(m.heim) < 0.5), b_.leute.map(func(m): return [m.was, m.position.distance_to(m.heim)]))


func _hoch(b: int) -> void:
	if b == 0:
		merk = {"wuerfe": 0, "wert": 1.0}
	if b == 20:
		_wecke()
	if b > 30:
		_still()
		spiel.spieler.position = _vor_ort(nr_, 4.5) + Vector3(0, 5, 0)
		merk.wuerfe += b_._flaschen.filter(func(f): return f.t > 3.98).size()
		merk.wert = minf(merk.wert, spiel.leben.wert)
	if b == 1190:
		_pruef("werfen Flaschen", merk.wuerfe >= 4, merk)
		_pruef("Flaschen treffen", merk.wert < 1.0, merk.wert)


func _besiege(b: int) -> void:
	if b == 0:
		_arme(true)
		merk = {"zahl": b_.leute.size(), "fertig": -1, "min": 1.0}
	merk.min = minf(merk.min, spiel.leben.wert)
	if merk.fertig < 0:
		var da: Array = b_.leute.filter(func(m): return not m.was in ["tot", "weg"])
		if da.is_empty():
			merk.fertig = b
			_pruef("alle besiegt", b > 100, "%.1f s, mein Leben mindestens %.2f" % [b / 60.0, merk.min])
			return
		da.sort_custom(func(x, y): return x.position.distance_to(spiel.spieler.position) < y.position.distance_to(spiel.spieler.position))
		var d: Vector3 = da[0].position - spiel.spieler.position
		spiel.kamera.gier = atan2(d.x, d.z)
		spiel.steuerung.stick = Vector2(0, -0.5) if Vector2(d.x, d.z).length() > 3.0 else Vector2.ZERO
		if b % 24 == 0:
			_knopf("schlagen")
		return
	if b == merk.fertig + 20:
		_arme(false)
		_hin(_vor_ort(nr_, 3.0) + Vector3(0, 200, 0), 0.0)
	if b > merk.fertig + 20 and b < merk.fertig + 60:
		_still()
		spiel.spieler.position = b_.orte[nr_].ort + Vector3(0, 200, 0)
	if b == merk.fertig + 60:
		_pruef("weg, wenn ich weg bin", b_.aktiv != nr_, b_.aktiv)
		_hin(_vor_ort(nr_, 60.0), 0.0)
	if b == merk.fertig + 120:
		_pruef("Besiegte kommen nicht gleich wieder", b_.aktiv != nr_ and b_.orte[nr_].zahl < b_.orte[nr_].voll, [b_.aktiv, b_.orte[nr_].zahl])
		b_.orte[nr_].neu = 0.0
		_hin(_vor_ort(nr_, 3.0) + Vector3(0, 60, 0), 0.0)
	if b > merk.fertig + 120 and b < merk.fertig + 200:
		spiel.spieler.position = b_.orte[nr_].ort + Vector3(0, 60, 0)
		_still()
	if b == merk.fertig + 199:
		_pruef("spaeter sind sie wieder da", b_.aktiv == nr_ and b_.leute.size() == merk.zahl and b_.leute.all(func(m): return m.leben == 1.0 and m.visible), [b_.aktiv, b_.leute.size()])
		seit = 2399


func _auto(b: int) -> void:
	if b == 10:
		b_.fremd = 0.3
		b_.leute[0].schlag(Vector3(3, 2, 0), true, 0.3)
	if b == 30:
		_pruef("ein Auto macht sie nicht wuetend auf mich", not b_.wuetend)
	if b == 199:
		_pruef("immer noch ruhig", not b_.wuetend)


func _bilder(b: int) -> void:
	# braucht --fixed-fps: nur kurz vor einem Bild wird gezeichnet
	var fotos_ := [60, 150, 215, 260, 300, 345, 400, 470, 560, 610]
	RenderingServer.render_loop_enabled = fotos_.any(func(f): return b >= f - 5 and b <= f)
	var o: Dictionary = b_.orte[nr_]
	var vor := Vector3(sin(o.blick), 0, cos(o.blick))
	if OS.get_environment("SEITE") != "" and b >= 90 and not b_.leute.is_empty():
		var q: Vector3 = spiel.spieler.position
		_frei_(q + Vector3(2.9, 1.9, 1.4).rotated(Vector3.UP, o.blick), q + Vector3.UP * 1.1)
	elif b < 90:
		_frei_(o.ort + vor * 5.5 + vor.cross(Vector3.UP) * 1.5 + Vector3.UP * 1.9, o.ort + vor + Vector3.UP * 0.9)
	else:
		if cam:
			cam.queue_free()
			cam = null
			spiel.kamera.make_current()
		var wer_: Array = b_.leute.filter(func(m): return m.was == "kampf")
		if b > 110 and not wer_.is_empty() and b % 3 == 0 and spiel.leben.ko <= 0.0:
			var d: Vector3 = wer_[0].position - spiel.spieler.position
			spiel.kamera.gier = lerp_angle(spiel.kamera.gier, atan2(d.x, d.z) + 0.5, 0.08)
			spiel.spieler.blick = atan2(d.x, d.z)
	if b == 100:
		_wecke()
	if b == 480:
		spiel.leben.treffer(1.0, vor)
	if b in fotos_:
		foto = "b%d_%03d" % [nr_, b]


## Rechenzeit: alle Schlaeger zusammen gegen ebenso viele Leute aus der Stadt, ruhig und im Kampf
func _tempo(b: int) -> void:
	if b == 0:
		merk = {"ruhig": [], "kampf": [], "andere": [], "verwalten": []}
	if b == 200:
		_wecke()
	spiel.leben.wert = 1.0
	var t0 := Time.get_ticks_usec()
	for m in b_.leute:
		m.schritt(0.016, b)
	var t1 := Time.get_ticks_usec()
	var andere: Array = spiel.menschen.liste.filter(func(m): return not m.bande)
	andere.sort_custom(func(x, y): return x.weit < y.weit)
	var t2 := Time.get_ticks_usec()
	for i in b_.leute.size():
		if i < andere.size():
			andere[i].schritt(0.016, b)
	var t3 := Time.get_ticks_usec()
	b_._process(0.016)
	merk["ruhig" if b < 200 else "kampf"].append(t1 - t0)
	merk.andere.append(t3 - t2)
	merk.verwalten.append(Time.get_ticks_usec() - t3)
	if b == 699:
		for k in ["ruhig", "kampf", "andere", "verwalten"]:
			merk[k].sort()
			print("  Zeit ", k, ": Mitte %.2f ms, 95 %%: %.2f ms, laengste %.2f ms" % [merk[k][merk[k].size() / 2] / 1000.0, merk[k][int(merk[k].size() * 0.95)] / 1000.0, merk[k][-1] / 1000.0])


func _ko(b: int) -> void:
	var fotos_ := [50, 110, 150, 255]
	RenderingServer.render_loop_enabled = fotos_.any(func(f): return b >= f - 5 and b <= f)
	if b == 5:
		_wecke()
	if b == 20:
		spiel.leben.treffer(1.0, Vector3(0, 0, 1))
	if b in fotos_:
		foto = "ko_%03d" % b


## Alles wild druecken, mitten in der Bande (SAAT); misst auch die Zeit
func _toben(b: int) -> void:
	if b == 0:
		seed(int(OS.get_environment("SAAT")) + 1)
		merk = {"ko": 0, "min": 1.0, "zeit": 0.0, "fehler": 0}
		_wecke()
	if b % 400 == 399:
		# naechster Treffpunkt
		nr_ = randi() % b_.orte.size()
		spiel.stadt.sofort(b_.orte[nr_].ort)
		_hin(_vor_ort(nr_, 50.0) + Vector3(0, 30, 0), 0.0)
	if b % 400 == 20 and b > 20:
		_hin(_vor_ort(nr_, 4.0), b_.orte[nr_].blick + PI)
	if b % 400 == 30 and b_.aktiv >= 0:
		_wecke()
	if b % 12 == 0:
		spiel.steuerung.stick = Vector2(randf_range(-1, 1), randf_range(-1, 1))
		spiel.kamera.gier += randf_range(-0.8, 0.8)
		_knopf(["schlagen", "schlagen", "greifen", "sprung", "arme", "schlagen"].pick_random())
	var ko: bool = spiel.leben.ko > 0.0
	merk.min = minf(merk.min, spiel.leben.wert)
	merk.boese = merk.get("boese", 0) + int(b_.wuetend)
	merk.ko += int(ko and not merk.get("war", false))
	merk.war = ko
	var p: Vector3 = spiel.spieler.position
	if p.y < -6.0 or not p.is_finite():
		merk.fehler += 1
	for m in b_.leute:
		if m.was == "kampf" and (not m.position.is_finite() or absf(m._achse.rotation.x) > 0.2):
			merk.fehler += 1
	if b == 2390:
		_pruef("wild", merk.fehler == 0, merk)


func _frei_(von: Vector3, nach: Vector3) -> void:
	if cam == null:
		cam = Camera3D.new()
		cam.fov = 70
		root.add_child(cam)
		cam.make_current()
	cam.look_at_from_position(von, nach)
