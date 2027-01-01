extends "res://tools/kampf.gd"
## Pruefung von Werkbank und Metallanzug (kern/geraet.gd, figuren/anzug.gd).
## TEIL=zuege (Werkbank, Anzug an/aus, Springen, Leben, Umfallen, Schlagfolgen; SAAT, NR)
## TEIL=schwer (WIE=lahm/wild/kontern, NR: wer gewinnt?) bild (OUT; WAS=bank/karte/kampf/start/blut)

const P := preload("res://stadt/plan.gd")
const UNTEN := P.BUNKER.y - P.BUNKER_TIEF + 0.05


func _initialize() -> void:
	super()
	match OS.get_environment("TEIL"):
		"schwer": schritte = [[_da, 200], [_zieh_an, 70], [_schwer_, 7000]]
		"bild":
			schritte = ([[_da, 200], [_zieh_an, 70]] if OS.get_environment("WAS") == "kampf" else []) + [[_fotos, 400 if OS.get_environment("WAS") == "kampf" else 130]]
		_: schritte = [[_bank, 480], [_springen, 760], [_leben, 560], [_da, 200], [_zieh_an, 70], [_folgen, 1500]]


func _tipp(p: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.position = p
	e.pressed = true
	spiel.werkbank._input(e)


func _zieh_an(b: int) -> void:
	if b == 0:
		if spiel.arme.an:
			spiel.arme.umschalten()
		spiel.geraet.teil = "anzug"
		spiel.geraet.an = true


func _bank(b: int) -> void:
	var g = spiel.geraet
	if b == 0:
		merk = {}
		_arme(true)
		_hin(Vector3(P.BUNKER.x, UNTEN, P.BUNKER.z + 5.9), 0.0)
	if b == 70:
		_pruef("im Bunker, Knopf Werkbank", spiel.bunker.innen and spiel.steuerung.extra == [["werkbank", "Werkbank"]], [spiel.bunker.innen, spiel.steuerung.extra, spiel.spieler.position - P.BUNKER])
		_pruef("der Anzug steht da, die Arme nicht", spiel.bunker._teile.anzug.visible and not spiel.bunker._teile.arme.visible)
		_knopf("werkbank")
	if b == 95:
		_pruef("Karten offen, Knoepfe weg", spiel.werkbank.visible and not spiel.steuerung.visible)
		_tipp(spiel.werkbank._karten()["anzug"].get_center())
	if b == 96:
		_pruef("Anzug genommen, Karten zu", g.teil == "anzug" and not spiel.werkbank.visible and spiel.steuerung.visible and not spiel.arme.an)
	if b == 230:
		_pruef("Anzug faltet sich von selbst aus", g.offen == 1.0 and g.traegt() and spiel.arme.aus == 0.0, [g.offen, spiel.arme.aus])
		_pruef("nur der Anzug ist zu sehen", g._mi.visible and not g._sk.get_node("SuperHero_Male").visible and g._sk.get_node("Kopf").visible)
		_pruef("Knopf heisst Anzug, kein Ziehen", spiel.steuerung._geraet == "Anzug" and spiel.steuerung._geraet_an and not spiel.steuerung._arme)
		_pruef("jetzt haengen die Arme da", not spiel.bunker._teile.anzug.visible and spiel.bunker._teile.arme.visible)
		_knopf("arme")
	if b == 320:
		_pruef("Knopf faltet ihn ein", g.offen == 0.0 and not g._mi.visible and g._sk.get_node("SuperHero_Male").visible and g._sk.get_node("Schuhe").visible)
		_knopf("werkbank")
	if b == 350:
		_tipp(spiel.werkbank._karten()["arme"].get_center())
	if b == 479:
		_pruef("zurueck zu den Armen", g.teil == "arme" and spiel.arme.draussen() and not g.an)


## Ein Sprung nach vorn: so, mit Armen, mit Anzug
func _springen(b: int) -> void:
	var i := b / 250
	var k := b % 250
	if i > 2:
		if k == 1:
			_pruef("Hoehe ohne / Arme / Anzug", merk.h[2] > merk.h[1] + 1.0 and merk.h[1] > merk.h[0] and merk.h[2] < 10.0, merk.h)
			_pruef("Weite ohne / mit Anzug", merk.w[2] > merk.w[0] * 3.0, merk.w)
		return
	if b == 0:
		merk = {"h": [0.0, 0.0, 0.0], "w": [0.0, 0.0, 0.0]}
	if k == 0:
		if i == 2:
			_zieh_an(0)
		else:
			_arme(i == 1)
		_hin(Vector3(-64.0, 0.2, 46.0), PI)
	if k == 70:
		merk.von = spiel.spieler.position
		spiel.steuerung.stick = Vector2(0, -0.35 if i == 1 else -1.0)
	if k == 90:
		merk.von = spiel.spieler.position
		spiel.steuerung.gehalten["sprung"] = true
	if k == 92:
		merk.luft = true
	if k > 92 and merk.get("luft", false):
		merk.h[i] = maxf(merk.h[i], spiel.spieler.position.y - merk.von.y)
		merk.w[i] = Vector2(spiel.spieler.position.x - merk.von.x, spiel.spieler.position.z - merk.von.z).length()
		if spiel.spieler.am_boden:
			merk.luft = false
			spiel.steuerung.gehalten.clear()
			spiel.steuerung.stick = Vector2.ZERO


func _leben(b: int) -> void:
	var l = spiel.leben
	if b == 0:
		_zieh_an(0)
		l.wert = 1.0
	if b == 70:
		l.treffer(0.2, Vector3.FORWARD)
		_pruef("weniger Schaden im Anzug", absf(l.wert - 1.0 + 0.2 * spiel.geraet.PANZER) < 0.001, l.wert)
		spiel.spieler.beschmiere(0.6)
	if b == 75:
		_pruef("Blut auf dem Anzug", spiel.geraet._blut > 0.5)
		l.treffer(3.0, Vector3.FORWARD)
	if b == 78:
		_pruef("umgehauen", l.liegt())
	if b == 400:
		var w: Vector3 = spiel.spieler.position - P.BUNKER - spiel.bunker.VOR_GARAGE
		_pruef("vor meiner Garage aufgewacht, Anzug eingefaltet", not l.liegt() and w.length() < 0.5 and spiel.geraet.offen == 0.0 and spiel.spieler._hat_platz(spiel.spieler.position), w)
		_pruef("Knopf fuers Tor ist da", spiel.steuerung.extra == [["tor", "Tor auf"]], spiel.steuerung.extra)
		_foto("aufgewacht")


## Viele Schlaege auf einen nach dem anderen: kommen alle Bewegungen vor, treffen sie, werfen sie um?
func _folgen(b: int) -> void:
	if b == 0:
		merk = {"arten": {}, "schlaege": 0, "getroffen": 0, "um": 0, "block": 0, "weit": 0.0}
	if b % 50 == 2:
		_allein(1.5)
		m_._pause = 9.0
		merk.lebte = true
		merk.ort = m_.position
	if b % 50 == 6:
		_knopf("schlagen")
		merk.schlaege += 1
	spiel._folge = 0          # hier zaehlt jeder Schlag einzeln
	if b % 50 == 12:
		merk.arten[spiel.spieler.figur.jetzt] = true
	if b % 50 == 48 and b > 0:
		merk.weit = maxf(merk.weit, merk.ort.distance_to(m_.position))
		if m_.leben < 1.0:
			merk.getroffen += 1
		elif b_.geblockt:
			merk.block += 1
		if m_.was in ["fliegt", "liegt", "tot", "weg", "kriecht", "schlaff"]:
			merk.um += 1
	if b == 1499:
		_pruef("viele verschiedene Schlaege und Tritte", merk.arten.size() >= 9 and merk.arten.keys().all(func(a): return a.begins_with("x/schlag_a_")), merk.arten.keys())
		_pruef("fast alle treffen", merk.getroffen + merk.block >= merk.schlaege - 2 and merk.getroffen > merk.schlaege * 0.5, merk)


func _fotos(b: int) -> void:
	var was := OS.get_environment("WAS")
	match was:
		"bank", "karte", "stand":
			if b == 0:
				spiel.geraet.an = was == "stand"
				spiel.geraet.teil = "anzug" if was == "stand" else "arme"
				_hin(Vector3(P.BUNKER.x + (1.6 if was == "stand" else -1.6), UNTEN, P.BUNKER.z + 5.4), 0.75 if was == "stand" else -0.75)
			if b == 60 and was == "karte":
				_knopf("werkbank")
			if b == 100: _foto(was)
		"start":
			if b == 0:
				spiel.geraet.an = false
				_hin(P.BUNKER + spiel.bunker.VOR_GARAGE, 0.0)
			if b == 60: _foto("start")
		"blut":
			if b == 0:
				spiel.geraet.teil = "anzug"
				spiel.geraet.an = true
				_hin(P.BUNKER + Vector3(-3, 0.1, -9.0), 2.2)
				var k := Camera3D.new()
				k.fov = 30.0
				spiel.add_child(k)
				merk = {"k": k}
			if b >= 65 and b < 125:
				var i := (b - 65) / 15
				spiel.spieler.beschmiere(-1.0)
				spiel.spieler.beschmiere([0.3, 0.6, 1.0, 1.0][i])
				var von: Vector3 = spiel.spieler.position + Vector3.UP * 1.0
				merk.k.current = true
				merk.k.look_at_from_position(von + Vector3(sin(spiel.spieler.blick + 0.5 + (PI if i == 3 else 0.0)), 0.15, cos(spiel.spieler.blick + 0.5 + (PI if i == 3 else 0.0))) * 4.2, von)
				if b % 15 == 12: _foto("blut%d" % i)
		"an":
			if b == 0:
				spiel.geraet.teil = "anzug"
				_hin(P.BUNKER + Vector3(-3, 0.1, -9.0), 2.2)
				spiel.kamera.gier = 2.2 + PI * 0.8
			if b == 60: _knopf("arme")
			if b in [75, 88, 100, 125]: _foto("an%d" % b)
		_:
			var los: int = 8 + [10, 16, 15, 17, 13, 18, 14, 11][mini(b / 50, 7)]
			if b % 50 == 2:
				_allein(1.6)
				m_._pause = 9.0
				spiel.kamera.gier = spiel.spieler.blick + 1.1
			if b % 50 == 6:
				spiel.geraet._zuletzt = Engine.get_physics_frames() / 60.0
				spiel.geraet._folge = [0, 0, 1, 1, 2, 3, 4, 0][b / 50]
				spiel.geraet._nr = [1, 3, 1, 2, 2, 2, 1, 2][b / 50]
				_knopf("schlagen")
				spiel.kamera.gier = spiel.spieler.blick
			if b % 50 == 7:
				spiel.kamera.gier = spiel.spieler.blick + 1.1
			if b % 50 == los: _foto("kampf%d" % (b / 50))
