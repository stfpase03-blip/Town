extends "res://tools/haeuser.gd"
## Pruefung der begehbaren Villen (stadt/villa_innen.gd, kern/haeuser.gd).
## godot --headless --fixed-fps 60 -s tools/villen.gd ; HAUS = Baustein (villa_kubus, villa_block, villa_glas, villa_party, villa_club, villa_casa, villa_palma)
## TEIL=a (zu Fuss: Haustuer, Treppe hinauf, obere Tuer, zurueck, Terrasse hinaus; ARME=1) d (wild, SAAT) tempo bild (OUT, NUR=Nummer)

const VI := preload("res://stadt/villa_innen.gd")
const WEG := {
	"kubus": [Vector3(0, 0.1, -8), Vector3(0, 0.2, -4.4), Vector3(0.6, 0.2, -2.9), Vector3(7.95, 3.96, -2.95), Vector3(8.4, 3.96, -1.2), Vector3(2.6, 3.96, -1.2), Vector3(-1.5, 3.96, 1.4), Vector3(-6.0, 3.9, 1.4), Vector3(-1.5, 3.96, 1.4), Vector3(2.6, 3.96, -1.2), Vector3(7.0, 3.96, 6.0), Vector3(10.0, 3.96, 5.9), Vector3(7.0, 3.96, 6.0), Vector3(8.4, 3.96, -1.2), Vector3(7.95, 3.96, -2.95), Vector3(0.8, 0.2, -2.9), Vector3(-2.15, 0.2, 2.0), Vector3(-2.15, 0.1, 7.0)],
	"pavillon": [Vector3(-1.6, 0.1, -7.5), Vector3(-1.6, 0.2, -3.9), Vector3(-1.9, 0.2, -3.2), Vector3(-9.4, 4.0, -3.2), Vector3(-9.3, 4.0, -1.0), Vector3(-5.75, 4.0, -1.0), Vector3(-5.75, 4.0, 5.2), Vector3(-5.75, 4.0, -1.0), Vector3(-9.3, 4.0, -1.0), Vector3(-9.4, 4.0, -3.2), Vector3(-1.9, 0.2, -3.2), Vector3(0.0, 0.2, 1.6), Vector3(1.9, 0.2, 3.0), Vector3(1.9, 0.1, 7.6)],
	"spanisch": [Vector3(0, 0.1, -8), Vector3(0, 0.2, -4.5), Vector3(-0.8, 0.2, -4.5), Vector3(-7.1, 3.6, -4.5), Vector3(-7.0, 3.6, -3.2), Vector3(-2.6, 3.6, -3.3), Vector3(-2.6, 3.6, 0.0), Vector3(3.4, 3.6, 0.2), Vector3(3.4, 3.6, 2.0), Vector3(5.6, 3.6, 2.0), Vector3(3.4, 3.6, 2.0), Vector3(3.4, 3.6, 0.2), Vector3(-2.6, 3.6, 0.0), Vector3(-2.6, 3.6, -3.3), Vector3(-7.0, 3.6, -3.2), Vector3(-7.1, 3.6, -4.5), Vector3(-0.8, 0.2, -4.5), Vector3(0, 0.2, 2.0), Vector3(0, 0.1, 9.0)],
}
const BLICK := {
	"kubus": [[Vector3(3, 2.2, -10), Vector3(0, 1.4, -4)], [Vector3(0.6, 2.0, -4.6), Vector3(-5, 1.2, 2)], [Vector3(-3.6, 2.4, 3.0), Vector3(-9, 1.0, -3.6)], [Vector3(-12.2, 2.3, -4.6), Vector3(-6, 1.0, 3)], [Vector3(-1.6, 2.2, -1.4), Vector3(6, 1.0, 2.2)], [Vector3(2.2, 1.9, -4.5), Vector3(7, 1.2, -4.6)],
		[Vector3(8.6, 6.4, -3.2), Vector3(1, 4.6, 4)], [Vector3(-3.3, 6.4, 7.8), Vector3(5, 4.6, -1)], [Vector3(9.6, 6.4, 7.8), Vector3(12, 4.4, 0)], [Vector3(13.4, 6.3, 7.6), Vector3(8, 4.6, 3)], [Vector3(9.6, 6.3, -0.8), Vector3(12.6, 4.4, -3)], [Vector3(-9, 1.6, 12), Vector3(-1, 2.6, 4)]],
	"pavillon": [[Vector3(1.5, 2.2, -10), Vector3(-1.6, 1.4, -4)], [Vector3(-1.6, 2.2, -4.2), Vector3(6, 1.0, 1)], [Vector3(-1.0, 2.4, 3.8), Vector3(6, 1.0, -4)], [Vector3(13.0, 2.6, -4.0), Vector3(4, 0.9, 2)], [Vector3(-2.4, 2.4, -1.4), Vector3(-10, 0.9, 1.6)], [Vector3(-8.2, 2.2, 4.2), Vector3(-13, 1.1, -1.5)], [Vector3(0.4, 2.0, 0.4), Vector3(-6, 1.6, -3.6)],
		[Vector3(-1.8, 6.5, 2.7), Vector3(-9, 4.6, -1)], [Vector3(-10.3, 6.5, 2.7), Vector3(-2, 4.6, -1)], [Vector3(-10.2, 6.4, -3.5), Vector3(-6, 4.4, 1)], [Vector3(-5.6, 6.0, 0.4), Vector3(-5.6, 5.0, 9)], [Vector3(9, 1.8, 12), Vector3(0, 2.4, 4)]],
	"spanisch": [[Vector3(3, 2.2, -10), Vector3(0, 1.4, -4)], [Vector3(0.5, 2.0, -4.8), Vector3(-1, 1.6, 3)], [Vector3(-1.4, 2.3, 3.8), Vector3(-7, 1.0, -1)], [Vector3(-7.2, 2.4, -3.0), Vector3(-2, 1.0, 3)], [Vector3(1.0, 2.3, -4.6), Vector3(7, 1.0, 2)], [Vector3(6.8, 2.3, 3.8), Vector3(2, 1.0, -3)],
		[Vector3(-7.2, 5.9, -4.8), Vector3(0, 4.2, 0)], [Vector3(4.2, 6.2, 3.8), Vector3(-4, 4.2, -2)], [Vector3(-7.2, 6.2, 3.8), Vector3(0, 4.4, 1)], [Vector3(5.0, 6.2, 3.8), Vector3(7.4, 4.2, -2.6)], [Vector3(7.4, 6.2, 3.2), Vector3(4.8, 4.4, -3)], [Vector3(4, 1.8, 13), Vector3(0, 2.4, 4)]],
}

const Plan := preload("res://stadt/plan.gd")
const ZELLE := {"villa_kubus": Vector2i(-2, -3), "villa_casa": Vector2i(-2, -3), "villa_party": Vector2i(-1, -3), "villa_club": Vector2i(0, -3), "villa_block": Vector2i(2, -3), "villa_glas": Vector2i(-2, -4), "villa_palma": Vector2i(1, -4)}

var s := 1.0
var plan := ""


func _initialize() -> void:
	super()
	match OS.get_environment("TEIL"):
		"d": schritte = [[_wild_villa, 3300]]
		"tempo": schritte = [[_tempo_villa, 400]]
		"bild": schritte = [[_ansehen, 12 * 24 + 60]]
		_: schritte = [[_rundgang, 6000]]


## ZELLE=x,z: dieselben Bausteine stehen auch in 1,-3 (villa_kubus) und 2,-4 (villa_casa)
func _zelle() -> Vector2i:
	if OS.get_environment("ZELLE") != "":
		var f := OS.get_environment("ZELLE").split_floats(",")
		return Vector2i(int(f[0]), int(f[1]))
	return ZELLE.get(OS.get_environment("HAUS"), Vector2i(0, -3))


## dorthin, wo das Haus steht: die Stadt laedt die Zelle
func _nah() -> void:
	var z := _zelle()
	_hin(Vector3(z.x * Plan.RASTER, 60, z.y * Plan.RASTER), 0.0)


func _suche() -> void:
	var name := OS.get_environment("HAUS")
	for v in spiel.haeuser._villen:
		if v.zelle == _zelle() and (v.teil == name or name == ""):
			h = v
	s = h.seite
	plan = VI.HAEUSER[h.teil][0]


func _sp(p: Vector3) -> Vector3:
	return Vector3(p.x * s, p.y, p.z)


func _ansehen(b: int) -> void:
	# nicht fallen, sonst erschrecken alle
	spiel.spieler.velocity = Vector3.ZERO
	spiel.spieler.spitze = spiel.spieler.position.y
	if b == 0:
		_nah()
	if b == 30:
		_suche()
		print("Villen: ", spiel.haeuser._villen.map(func(v): return [v.teil, v.t.origin, v.seite]))
	if b < 40:
		return
	var i := (b - 40) / 24
	var q := (b - 40) % 24
	if i >= BLICK[plan].size():
		RenderingServer.render_loop_enabled = true
		seit = 12 * 24 + 59
		return
	if OS.get_environment("NUR") != "" and str(i) not in OS.get_environment("NUR").split(","):
		return
	var o: Array = BLICK[plan][i]
	if q == 0:
		var t := _sp(o[1])
		var innen: bool = absf(o[0].z) < 8.4
		_hin(_welt(_sp(Vector3(lerpf(o[0].x, o[1].x, 0.12), (0.2 if o[0].y < 3.5 else 4.1), lerpf(o[0].z, o[1].z, 0.12)))) if innen else _welt(_sp(Vector3(o[1].x if o[0].z < 0.0 else (-2.15 if plan == "kubus" else 0.0), 0.2, signf(o[0].z) * 6.2))), 0.0)
		spiel.spieler.visible = not innen
	_frei(_sp(o[0]), _sp(o[1]))
	# braucht --fixed-fps; nur die letzten Bilder wirklich zeichnen
	RenderingServer.render_loop_enabled = q >= 16
	if q == 21:
		_foto("v%02d" % i)


func _rundgang(b: int) -> void:
	if b == 0:
		_nah()
	if b == 30:
		_suche()
		merk = {"i": 1, "steht": 0, "takt": 0, "leute": 0, "drin": 0}
		_hin(_welt(_sp(WEG[plan][0])), _gier(Vector3.BACK))
		_arme(OS.get_environment("ARME") == "1")
	if b < 50 or merk.i < 0:
		return
	var w: Array = WEG[plan]
	merk.leute = maxi(merk.leute, h.leute.size())
	merk.drin += int(spiel.haeuser.drin)
	merk.steht += 1
	if _geh(_sp(w[merk.i]), 0.55, 0.35):
		merk.i += 1
		merk.steht = 0
	if merk.i >= w.size() or merk.steht > 420 or b == 5999:
		_pruef("%s: Rundgang" % h.teil, merk.i >= w.size(), "Punkt %d von %d, ich bei %s, Ziel %s" % [merk.i, w.size(), h.inv * spiel.spieler.position, _sp(w[mini(merk.i, w.size() - 1)])])
		_pruef("drin gemerkt, Leute im Haus, draussen wieder frei", merk.drin > 300 and merk.leute >= 3 and not spiel.haeuser.drin, [merk.drin, merk.leute])
		merk.i = -1
		seit = 5999


func _wild_villa(b: int) -> void:
	if b == 0:
		_hin(Vector3(0, 40, -300), 0.0)
	if b < 30:
		return
	if b % 800 == 30:
		h = spiel.haeuser._villen[rng.randi() % spiel.haeuser._villen.size()]
		s = h.seite
		plan = VI.HAEUSER[h.teil][0]
		_hin(_welt(_sp(WEG[plan][rng.randi_range(1, WEG[plan].size() - 2)] + Vector3.UP * 0.1)), rng.randf() * TAU)
	var st = spiel.steuerung
	if b % 25 == 0:
		st.stick = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.3, 1.0)
	if b % 9 == 0:
		spiel.kamera.gier += rng.randf_range(-0.6, 0.6)
	if rng.randf() < 0.05:
		_knopf(["arme", "schlagen", "greifen", "sprung", "schlagen"][rng.randi() % 5])
	var p: Vector3 = h.inv * spiel.spieler.position
	if p.y < -1.5 and absf(p.x) < 14.0 and absf(p.z) < 5.0:
		_pruef("nicht unter dem Haus", false, p)
		seit = 3299
	var frage := PhysicsPointQueryParameters3D.new()
	frage.position = spiel.spieler.position + Vector3.UP * 0.95
	frage.collision_mask = 1
	merk.fest = merk.get("fest", 0) + 1 if not spiel.get_world_3d().direct_space_state.intersect_point(frage, 1).is_empty() else 0
	if merk.fest == 60:
		_pruef("steckt nicht im Festen", false, [h.teil, p * Vector3(s, 1, 1)])
	if b == 3299:
		_pruef("wild ueberstanden", schlecht == 0)


func _tempo_villa(b: int) -> void:
	var g = spiel.haeuser
	if b == 0:
		_hin(Vector3(0, 40, -300), 0.0)
		merk = {"max": 0, "summe": 0, "zahl": 0}
	if b < 30:
		return
	if b % 40 == 30:
		h = g._villen[(b / 40) % g._villen.size()]
		_hin(_welt(Vector3(0, 0.2, -8.0)), 0.0)
	var t := Time.get_ticks_usec()
	g.schritt(1.0 / 60.0)
	t = Time.get_ticks_usec() - t
	if t > 1500:
		print("    Bild ", b, ": ", t, " us ", h.teil)
	merk.max = maxi(merk.max, t)
	merk.summe += t
	merk.zahl += 1
	if b == 399:
		_pruef("Aufstellen", merk.max < 9000, "laengstes %d us, Schnitt %d us" % [merk.max, merk.summe / merk.zahl])
