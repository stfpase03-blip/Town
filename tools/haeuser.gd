extends "res://tools/menschen.gd"
## Pruefung der begehbaren Haeuser (kern/haeuser.gd, stadt/innen.gd).
## godot --headless --fixed-fps 60 -s tools/haeuser.gd ; mit Bildern: OUT=ordner (und Bildschirm)
## TEIL=a (zu Fuss hinein, hinauf bis aufs Dach) b (Wohnungstuer: Knopf, Schlag, Bewohner) c (alle Haustueren: kommt man hinein?)
## f (Schlaege und Greifen in der Wohnung)
## laden (die vier Laeden: hinein, umsehen, hinaus)
## d (wild alles druecken, SAAT) e (Lauf ueber alle Stufen mit Armen) bild (nur ansehen: HAUS, WOHNUNG)

const Innen := preload("res://stadt/innen.gd")
var h: Dictionary
var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)
	rng.seed = int(OS.get_environment("SAAT"))
	match OS.get_environment("TEIL"):
		"b": schritte = [[_wohnung, 1500]]
		"c": schritte = [[_alle, 100000]]
		"d": schritte = [[_wild, 3300]]
		"e": schritte = [[_hinauf.bind(true), 9000]]
		"f": schritte = [[_schlaegerei, 900]]
		"tempo": schritte = [[_tempo, 400]]
		"laden": schritte = [[_laeden, 4 * 420 + 40]]
		"bild": schritte = [[_bilder, 40 * 14 + 10]]
		_: schritte = [[_hinauf.bind(false), 9000]]


func _haus(nr: int) -> void:
	h = spiel.haeuser._haeuser[nr]


func _welt(p: Vector3) -> Vector3:
	return h.t * p


func _gier(lokal: Vector3) -> float:
	var d: Vector3 = h.t.basis * lokal
	return atan2(d.x, d.z)


func _frei(p: Vector3, nach: Vector3) -> void:
	if cam == null:
		cam = Camera3D.new()
		cam.fov = 75.0
		root.add_child(cam)
	cam.position = _welt(p)
	cam.look_at(_welt(nach))
	cam.current = true


func _bilder(b: int) -> void:
	if b == 0:
		_hin(Vector3(0, 40, 300), 0.0)
	if b == 30:
		var n := int(OS.get_environment("HAUS"))
		var w := int(OS.get_environment("WOHNUNG"))
		var i := 0
		for x in spiel.haeuser._haeuser:
			if x.l and x.r:
				if i == n:
					h = x
				i += 1
		print("Haeuser: ", spiel.haeuser._haeuser.size(), "  dies: ", h.t.origin, " tief ", h.tief, " stock ", h.stock)
		# gewuenschte Wohnung auf Stock 1 rechts und links erzwingen
		var zahl := Innen.RAEUME.size()
		for s in 100000:
			h.saat = s
			if spiel.haeuser._wuerfel(h, 1, 1, 4) % zahl == w and spiel.haeuser._wuerfel(h, 1, -1, 4) % zahl == (w + 1) % zahl:
				break
	if b < 40:
		return
	var i := b / 40 - 1
	var q := b % 40
	var orte := [
		[Vector3(0, -h.tief, 5), Vector3(0, -h.tief + 1.6, 6.5), Vector3(0, -h.tief + 1.2, 0)],
		[Vector3(0, -h.tief + 0.1, 1.0), Vector3(0.0, -h.tief + 1.7, -0.5), Vector3(0.3, -h.tief + 1.4, -5)],
		[Vector3(-1.0, 0.1, -5.7), Vector3(0.3, -h.tief + 1.7, -4.2), Vector3(-0.6, -h.tief + 1.0, 0)],
		[Vector3(-1.0, 0.1, -5.7), Vector3(1.7, 1.7, -6.5), Vector3(-1.2, 1.0, -2)],
		[Vector3(-1.0, 3.1, -5.7), Vector3(-1.2, 3.2, -0.7), Vector3(0.6, 3.6, -6)],
		[Vector3(1.0, 3.1, -5.7), Vector3(2.6, 4.7, -6.6), Vector3(6, 4.0, -1.5)],
		[Vector3(3.0, 3.1, -5.0), Vector3(2.4, 5.2, -4.4), Vector3(6, 3.7, -0.8)],
		[Vector3(5.0, 3.1, -3.0), Vector3(7.2, 5.2, -0.6), Vector3(3.5, 3.6, -4.6)],
		[Vector3(5.0, 3.1, -6.0), Vector3(5.1, 5.2, -5.0), Vector3(6.6, 3.6, -8.6)],
		[Vector3(-3.0, 3.1, -5.0), Vector3(-2.4, 5.2, -4.4), Vector3(-6, 3.7, -0.8)],
		[Vector3(-5.0, 3.1, -3.0), Vector3(-7.2, 5.2, -0.6), Vector3(-3.5, 3.6, -4.6)],
		[Vector3(0, (h.stock - 1) * 3.0 + 0.1, -5.7), Vector3(1.5, h.stock * 3.0 - 1.4, -6.4), Vector3(0.6, h.stock * 3.0 + 0.6, -3)],
		[Vector3(0, h.stock * 3.0 + 0.6, -9.0), Vector3(3, h.stock * 3.0 + 3.0, -11.0), Vector3(0, h.stock * 3.0 + 1.2, -6)],
	]
	if i >= orte.size():
		return
	if q == 0:
		var s = spiel.spieler
		s.position = _welt(orte[i][0])
		s.velocity = Vector3.ZERO
		s.reset_physics_interpolation()
	if q == 12 and i in [5, 9]:
		for d in h.tueren.values():
			if d.art == "wohnung" and d.stock == 1:
				spiel.haeuser._bewege(d, true)
	_frei(orte[i][1], orte[i][2])
	if q == 34:
		_foto("b%02d" % i)


# ---------------------------------------------------------------- Laufen

## einen Schritt auf das Ziel zu (Haus-Koordinaten); wahr, wenn ich dort bin
func _geh(ziel: Vector3, tempo := 0.5, nah := 0.3) -> bool:
	var s = spiel.spieler
	var w: Vector3 = _welt(ziel) - s.position
	var hoch := absf(w.y)
	w.y = 0.0
	if w.length() < nah and hoch < 0.6:
		spiel.steuerung.stick = Vector2.ZERO
		return true
	spiel.kamera.gier = atan2(w.x, w.z)
	spiel.steuerung.stick = Vector2(0, -tempo)
	return false


## Alle Wegpunkte von der Strasse bis aufs Dach
func _wege() -> Array:
	var aus := [Vector3(0, -h.tief, 2.7), Vector3(0, -h.tief + 0.06, -0.9), Vector3(0.4, -h.tief + 0.06, minf(-0.75, Innen.A + clampf(h.tief * 1.42, 1.3, 3.15) + 0.5)), Vector3(1.1, -h.tief + 0.06, minf(-0.75, Innen.A + clampf(h.tief * 1.42, 1.3, 3.15) + 0.4)), Vector3(1.1, 0, -5.1)]
	for k in int(h.stock):
		var y: float = k * 3.0
		aus += [Vector3(-1.1, y, -5.3), Vector3(-1.1, y + 1.5, -1.3), Vector3(1.1, y + 1.5, -1.3), Vector3(1.1, y + (3.5 if k == h.stock - 1 else 3.0), -5.2)]
	aus += [Vector3(0, h.stock * 3.0 + 0.5, -5.8), Vector3(0, h.stock * 3.0 + 0.5, -8.5)]
	return aus


func _hinauf(b: int, mit: bool) -> void:
	if b == 0:
		_hin(Vector3(0, 40, 300), 0.0)
	if b < 30:
		return
	if b == 30:
		_haus(int(OS.get_environment("HAUS")))
		var alle := _wege()
		merk = {"w": alle + range(alle.size() - 2, -1, -1).map(func(i): return alle[i]), "oben": alle.size() - 1, "i": 0, "steht": 0, "takt": 0}
		_hin(_welt(alle[0]) + Vector3.UP * 0.1, _gier(Vector3.FORWARD))
		_arme(mit)
		print("  Haus ", h.nr, " bei ", h.t.origin, " tief ", h.tief, " Stockwerke ", h.stock)
		return
	if b < 50 or merk.i < 0:
		return
	merk.steht += 1
	merk.takt = maxi(merk.takt, h.etagen.size())
	if _geh(merk.w[merk.i], 0.95 if mit else 0.6, 0.45 if mit else 0.3):
		if merk.i == merk.oben:
			_pruef("oben auf dem Dach", spiel.spieler.position.y > h.t.origin.y + h.stock * 3.0, b)
			_foto("dach")
		if merk.i in [1, 4, 5, 6, 7, 8]:
			_foto("weg%d" % merk.i)
		merk.i += 1
		merk.steht = 0
	if merk.steht > 260 or merk.i >= merk.w.size() or b == 8990:
		var p: Vector3 = h.inv * spiel.spieler.position
		_pruef("Haus %d hinauf und wieder hinaus" % h.nr, merk.i >= merk.w.size(), "Punkt %d von %d, ich bei %s, Ziel %s, Stockwerke zugleich %d" % [merk.i, merk.w.size(), p, merk.w[mini(merk.i, merk.w.size() - 1)], merk.takt])
		if merk.i < merk.w.size():
			for i in spiel.spieler.get_slide_collision_count():
				var c = spiel.spieler.get_slide_collision(i)
				print("    beruehrt ", h.inv * c.get_position(), " Normale ", h.inv.basis * c.get_normal(), " ", c.get_collider(), " Ebene ", c.get_collider().collision_layer)
		spiel.steuerung.stick = Vector2.ZERO
		merk.i = -1
		seit = schritte[nr][1] - 40


## Kommt man bei jeder Haustuer von draussen bis in den ersten Stock und wieder hinaus?
func _alle(b: int) -> void:
	if b == 0:
		_hin(Vector3(0, 40, 300), 0.0)
		merk = {"nr": int(OS.get_environment("VON")) - 1, "i": -1, "steht": 0, "fehler": 0}
	if b < 30 or b == 30 and spiel.haeuser._zellen.size() < 121:
		seit = mini(seit, 29)          # erst wenn alles geladen ist (mit LADEBILD=1 starten)
		return
	if merk.i < 0:
		merk.nr += maxi(1, int(OS.get_environment("SCHRITT"))) if merk.nr >= int(OS.get_environment("VON")) else 1
		if merk.nr >= (int(OS.get_environment("BIS")) if OS.has_environment("BIS") else spiel.haeuser._haeuser.size()):
			_pruef("alle Haustueren", merk.fehler == 0, "%d Fehler, %d Haeuser" % [merk.fehler, spiel.haeuser._haeuser.size()])
			seit = 99999
			return
		_haus(merk.nr)
		merk.w = _wege().slice(0, 7)
		merk.w += [merk.w[5], merk.w[4], merk.w[3], merk.w[2], merk.w[1], merk.w[0]]
		_hin(_welt(merk.w[0]) + Vector3.UP * 0.1, _gier(Vector3.FORWARD))
		_arme(false)
		merk.i = 0
		merk.steht = -10
		return
	merk.steht += 1
	if merk.steht > 0 and _geh(merk.w[merk.i], 0.6, 0.35):
		merk.i += 1
		merk.steht = 0
	if merk.i >= merk.w.size():
		merk.i = -1
	elif merk.steht > 300:
		merk.fehler += 1
		print("    Haus ", merk.nr, " bei ", h.t.origin, " tief ", h.tief, ": haengt vor Punkt ", merk.i, " ", merk.w[merk.i], " ich ", h.inv * spiel.spieler.position)
		for i in spiel.spieler.get_slide_collision_count():
			var c = spiel.spieler.get_slide_collision(i)
			print("       beruehrt ", h.inv * c.get_position(), " Ebene ", c.get_collider().collision_layer)
		merk.i = -1


# ---------------------------------------------------------------- Wohnungen

func _wohnung(b: int) -> void:
	var g = spiel.haeuser
	if b == 0:
		_hin(Vector3(0, 40, 300), 0.0)
	if b == 30:
		for x in g._haeuser:
			if x.l and x.r and x.stock > 4:
				h = x
				break
		# rechts eine Wohnung mit Leuten
		for s in 100000:
			h.saat = s
			if g._wuerfel(h, 1, 1, 4) % 7 == 1 and g._wuerfel(h, 1, -1, 4) % 7 == 5:
				break
		spiel.menschen.soll = 40
		_hin(_welt(Vector3(0.9, 3.1, -5.7)), _gier(Vector3.RIGHT))
		_arme(false)
	if b == 90:
		_foto("tuer_zu")
		_pruef("Knopf da", spiel.steuerung.extra.map(func(e): return e[1]) == ["Tür auf"], spiel.steuerung.extra)
		_knopf("tuer")
	if b == 130:
		_foto("tuer_auf")
		_pruef("Wohnung offen", h.wohnungen.size() == 1 and h.tueren[["wohnung", 1, 1]].ist == 1.0)
		_pruef("Bewohner da", h.leute.any(func(e): return e[2] == 1), h.leute.map(func(e): return [e[1], e[2]]))
	if b > 130 and b < 400:
		var w := [Vector3(1.6, 3, -5.7), Vector3(3.3, 3, -5.7), Vector3(3.4, 3, -3.6)]
		if not merk.has("i"):
			merk.i = 0
		if merk.i < 3 and _geh(w[merk.i]):
			merk.i += 1
	if b == 400:
		var p: Vector3 = h.inv * spiel.spieler.position
		_pruef("ich bin im Wohnzimmer", p.distance_to(Vector3(3.4, 3, -3.6)) < 0.8, p)
		_pruef("Tuer zu laesst mich drin", g.drin)
		for e in h.leute:
			var q: Vector3 = h.inv * e[0].position
			print("    Mensch Stock ", e[1], " Seite ", e[2], " ", q, " ", e[0].was, " ", e[0]._lage)
		_foto("wohnzimmer")
		spiel.menschen.schreck(spiel.spieler.position, 6.0)
	if b == 460:
		_foto("erschrocken")
		_pruef("Leute bleiben im Haus", h.leute.all(func(e): return absf((h.inv * e[0].position).x) < 7.5 and (h.inv * e[0].position).z < 0.0), h.leute.map(func(e): return e[0].was))
	if b > 470 and b < 700:
		var w := [Vector3(3.3, 3, -5.7), Vector3(-0.9, 3, -5.7)]
		if not merk.has("j"):
			merk.j = 0
		if merk.j < 2 and _geh(w[merk.j]):
			merk.j += 1
	if b == 700:
		_pruef("wieder im Flur", merk.j == 2, h.inv * spiel.spieler.position)
		spiel.kamera.gier = _gier(Vector3.LEFT)
		spiel.spieler.blick = _gier(Vector3.LEFT)
		_foto("vor_tritt")
		_knopf("schlagen")
	if b == 722:
		_foto("tritt")
	if b == 760:
		_foto("eingetreten")
		_pruef("Tuer eingetreten", h.kaputt.has([1, -1]) and h.tueren[["wohnung", 1, -1]].kaputt)
	if b > 770 and b < 900:
		_geh(Vector3(-3.3, 3, -5.7))
	if b == 900:
		_pruef("durch die kaputte Tuer hinein", (h.inv * spiel.spieler.position).x < -2.8, h.inv * spiel.spieler.position)
		_foto("drueben")
		merk.leute = h.leute.map(func(e): return e[0])
		_hin(Vector3(-52.2, 0.2, 47), 0.0)
	if b == 990:
		_pruef("Haus weggeraeumt", h.k == null and h.leute.is_empty())
		_pruef("Leute wieder draussen", merk.leute.all(func(m): return not m.drinnen), merk.leute.map(func(m): return m.was))
		_pruef("Klang normal", g.dumpf == 0.0 and spiel.klang.um.volume_db > -11.0, spiel.klang.um.volume_db)
		seit = 1480


# ---------------------------------------------------------------- Wild

func _wild(b: int) -> void:
	if b == 0:
		_hin(Vector3(0, 40, 300), 0.0)
	if b < 30:
		return
	if b % 800 == 30:
		_haus(rng.randi() % spiel.haeuser._haeuser.size())
		var k := rng.randi_range(0, h.stock - 1)
		_hin(_welt(Vector3(0, k * 3.0 + 0.1, -5.7)), rng.randf() * TAU)
	var s = spiel.steuerung
	if b % 25 == 0:
		s.stick = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.3, 1.0)
	if b % 9 == 0:
		spiel.kamera.gier += rng.randf_range(-0.6, 0.6)
	if rng.randf() < 0.05:
		_knopf(["arme", "schlagen", "greifen", "tuer", "sprung", "tuer", "schlagen"][rng.randi() % 7])
	var p: Vector3 = h.inv * spiel.spieler.position
	if p.y < -h.tief - 3.0 and p.z < -0.5 and p.z > -9.0 and absf(p.x) < 8.0:
		_pruef("nicht unter dem Haus", false, p)
		seit = 3299
	# im festen Beton?
	var frage := PhysicsPointQueryParameters3D.new()
	frage.position = spiel.spieler.position + Vector3.UP * 0.95
	frage.collision_mask = 1
	merk.fest = merk.get("fest", 0) + 1 if not spiel.get_world_3d().direct_space_state.intersect_point(frage, 1).is_empty() else 0
	if merk.fest == 60:
		_pruef("steckt nicht im Festen", false, p)
	if b == 3299:
		_pruef("wild ueberstanden", schlecht == 0)


# ---------------------------------------------------------------- Laeden

func _laeden(b: int) -> void:
	var g = spiel.haeuser
	if b == 0:
		_hin(Vector3(-20, 9.3, 395), 0.0)
	if b < 40:
		return
	var i := (b - 40) / 420
	var q := (b - 40) % 420
	if i >= g._laeden.size():
		return
	var l: Dictionary = g._laeden[i]
	h = l
	var y := 0.05
	var w := [Vector3(7.6, y, 2.0), Vector3(7.6, y, -1.4), Vector3(5.6, y, -2.0), Vector3(7.6, y, -1.4), Vector3(7.6, y, 2.0)]
	if q == 0:
		if cam != null:
			cam.current = false
		_hin(_welt(w[0]), _gier(Vector3.FORWARD))
		_arme(false)
		merk = {"i": 1, "drin": false, "warte": 0, "leute": 0}
	if q < 12:
		return
	if merk.i < w.size() and merk.warte <= 0 and _geh(w[merk.i], 0.6, 0.35):
		merk.i += 1
		if merk.i == 3:
			merk.drin = g.drin
			merk.warte = 30
			merk.leute = l.leute.size()
			_foto(l.art + "_ich")
	if merk.warte > 0:
		merk.warte -= 1
		if merk.warte < 22:
			_frei(Vector3(7.9, 2.9, -0.7), Vector3(3.4, 0.9, -5.6))
		if merk.warte == 14:
			_foto(l.art)
	if q == 419:
		_pruef("Laden %s: hinein und hinaus" % l.art, merk.i == w.size() and merk.drin and not g.drin, [merk.i, h.inv * spiel.spieler.position])
		_pruef("Leute im Laden", merk.leute > 0, merk.leute)


# ---------------------------------------------------------------- Rechenzeit

## Wie lange braucht das Aufstellen? (am Stueck in einem Bild)
func _tempo(b: int) -> void:
	var g = spiel.haeuser
	if b == 0:
		_hin(Vector3(0, 40, 300), 0.0)
		merk = {"max": 0, "summe": 0, "zahl": 0, "wann": 0}
	if b == 30:
		_haus(4)
	if b < 30:
		return
	if b % 60 == 31:
		_hin(_welt([Vector3(0, -h.tief, 30), Vector3(0, -h.tief, 9), Vector3(0, 0.1, -5.7), Vector3(0, 12.1, -5.7), Vector3(0, 24.1, -5.7), Vector3(0, -h.tief, 9)][(b / 60) % 6]), 0.0)
	var t := Time.get_ticks_usec()
	g.schritt(1.0 / 60.0)
	t = Time.get_ticks_usec() - t
	if t > 1500:
		print("    Bild ", b, ": ", t, " us, Stockwerke ", h.etagen.keys())
	merk.max = maxi(merk.max, t)
	merk.summe += t
	merk.zahl += 1
	if b == 399:
		_pruef("Aufstellen", merk.max < 9000, "laengstes %d us, Schnitt %d us" % [merk.max, merk.summe / merk.zahl])


# ---------------------------------------------------------------- Schlaegerei im dritten Stock

func _schlaegerei(b: int) -> void:
	var g = spiel.haeuser
	if b == 0:
		_hin(Vector3(0, 40, 300), 0.0)
	if b == 30:
		for x in g._haeuser:
			if x.l and x.r and x.stock > 4:
				h = x
				break
		for s in 100000:
			h.saat = s
			if g._wuerfel(h, 3, 1, 4) % 7 == 5 and g._wuerfel(h, 3, -1, 4) % 7 == 1:
				break
		spiel.menschen.soll = 40
		_hin(_welt(Vector3(0.9, 9.1, -5.7)), _gier(Vector3.RIGHT))
		_arme(false)
	if b == 60:
		for s: int in [-1, 1]:
			g._bewege(h.tueren[["wohnung", 3, s]], true)
	if b == 100:
		merk = {"l": h.leute.filter(func(e): return e[1] == 3 and e[2] != 0).map(func(e): return e[0]), "tief": 99.0, "aus": -9.0}
		_pruef("vier Leute in zwei Wohnungen", merk.l.size() == 4, merk.l.size())
	if b == 110:
		merk.l[0].schlag(h.t.basis * Vector3(3, 2.5, 3), 1.0, 0.8)
		merk.l[1].schlag(h.t.basis * Vector3(-3, 2.5, -3), 0.6, 0.3)
		merk.l[2].sterben(h.t.basis * Vector3(2, 1, 2))
	if b > 175 and b < 500:
		for m in merk.l:
			var q: Vector3 = h.inv * m.mitte()
			if q.y < merk.tief - 0.05 and q.y < 9.1:
				print("      Bild ", b, " ", m.was, " mitte ", q, " Fuss ", h.inv * m.position)
			merk.tief = minf(merk.tief, q.y)
			merk.aus = maxf(merk.aus, maxf(absf(q.x) - 7.55, q.z))
	if b == 300:
		_frei(Vector3(7.2, 11.4, -0.6), Vector3(3.0, 9.6, -3.8))
		_foto("schlaegerei")
	if b == 500:
		_pruef("niemand faellt durch den Boden", merk.tief > 8.8, merk.tief)
		_pruef("niemand faellt durch die Wand", merk.aus < 0.0, merk.aus)
		print("    ", merk.l.map(func(m): return m.was))
		if cam:
			cam.current = false
		# den letzten packen und damit hinaus
		_arme(true)
		_hin(h.t * ((h.inv * merk.l[3].position as Vector3) + Vector3(0.0, 0.1, 1.3)), _gier(Vector3.FORWARD))
	if b == 590:
		_knopf("greifen")
	if b == 660:
		_pruef("gepackt", merk.l[3].gehalten, merk.l[3].was)
		_foto("gepackt")
		_hin(Vector3(-52.2, 0.2, 47), 0.0)
	if b == 760:
		_pruef("Haus weg, Mensch noch in der Hand", h.k == null and merk.l[3].gehalten)
		_knopf("greifen")
	if b == 890:
		_pruef("losgelassen steht er in der Stadt", not merk.l[3].drinnen or merk.l[3].position.y < 3.0, [merk.l[3].was, merk.l[3].position])
