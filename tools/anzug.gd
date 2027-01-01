extends "res://tools/kampf.gd"
## Pruefung von Werkbank und Metallanzug (kern/geraet.gd, figuren/anzug.gd).
## TEIL=zuege (Werkbank, Anzug an/aus, Springen, Leben, Umfallen, Katana; SAAT, NR)
## TEIL=schwer (WIE=lahm/wild/halten, NR: wer gewinnt?) bild (OUT; WAS=bank/karte/stand/start/blut/an/haltung/breit/oben/sturm, MIT=1)

const P := preload("res://stadt/plan.gd")
const UNTEN := P.BUNKER.y - P.BUNKER_TIEF + 0.05


func _initialize() -> void:
	super()
	match OS.get_environment("TEIL"):
		"schwer": schritte = [[_da, 200], [_zieh_an, 70], [_schwer_, 7000]]
		"bild":
			schritte = ([[_da, 200], [_zieh_an, 70]] if OS.get_environment("WAS") in ["breit", "oben", "sturm", "haltung"] else []) + [[_fotos, 200 if OS.get_environment("WAS") == "haltung" else 130]]
		_: schritte = [[_bank, 480], [_springen, 760], [_leben, 560], [_da, 200], [_zieh_an, 70], [_folgen, 1900], [_viele, 390]]


func _tipp(p: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.position = p
	e.pressed = true
	spiel.werkbank._input(e)


func _zieh_an(b: int) -> void:
	if OS.get_environment("TEIL") == "bild":      # erst fuer die Bilder wieder zeichnen (geht mit --fixed-fps)
		RenderingServer.render_loop_enabled = b < 3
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


## Viele Hiebe auf einen nach dem anderen: kommen alle drei vor, treffen sie?
func _folgen(b: int) -> void:
	if b == 0:
		merk = {"arten": {}, "hiebe": 0, "getroffen": 0, "um": 0, "block": 0, "zuviel": 0, "art": "", "klinge": 0.0}
	var k := b % 80
	if k == 2:
		_allein(1.5 + 0.5 * (b / 80 % 4))
		m_._pause = 9.0
	if k in [6, 9, 12]:          # wildes Druecken ist trotzdem nur ein Hieb
		_knopf("schlagen")
	if k == 6:
		merk.hiebe += 1
	if k == 14:
		merk.art = spiel.spieler.figur.jetzt
		merk.arten[merk.art] = merk.arten.get(merk.art, 0) + 1
	if k == 50 and spiel.spieler.figur.jetzt != merk.art:
		merk.zuviel += 1
	merk.klinge = maxf(merk.klinge, spiel.geraet._klinge)
	if k == 66 and b > 0:
		if m_.leben < 1.0:
			merk.getroffen += 1
		elif b_.geblockt:
			merk.block += 1
		if m_.was in ["fliegt", "liegt", "tot", "weg", "kriecht", "schlaff"]:
			merk.um += 1
	if b == 1899:
		_pruef("alle drei Hiebe kommen vor, nach Zufall", merk.arten.size() == 3 and merk.arten.keys().all(func(a): return a.begins_with("x/schlag_k_")), merk.arten)
		_pruef("fast alle treffen", merk.getroffen + merk.block >= merk.hiebe - 3 and merk.getroffen > merk.hiebe * 0.6, merk)
		_pruef("ein Druck = ein Hieb", merk.zuviel == 0, merk.zuviel)
		_pruef("Blut an der Klinge", merk.klinge > 0.08, merk.klinge)


## Fuenf stehen dicht um mich: breiter Hieb und Sturm treffen mehrere, der von oben einen
func _viele(b: int) -> void:
	var k := b % 130
	var art: String = ["breit", "oben", "sturm"][mini(b / 130, 2)]
	if k == 2:
		_allein(1.6)
		spiel.geraet.nur = art
		var p: Vector3 = spiel.spieler.position
		for i in 5:
			var m = b_.leute[i]
			var w: float = spiel.spieler.blick + (i - 2) * (0.55 if art != "sturm" else 0.12)
			m.stelle_hin(p + Vector3(sin(w), 0, cos(w)) * (1.9 if art != "sturm" else 1.2 + 0.75 * i), w + PI, "stehen")
			m.visible = true
			m.leben = 1.0
			m._los()
			m._pause = 9.0
			m._gewehrt = 9
	if k > 2 and k < 60:
		for i in 5:
			b_.leute[i]._pause = 9.0
	if k == 5:
		_knopf("schlagen")
	if k == 60:
		var n: int = b_.leute.slice(0, 5).filter(func(m): return m.leben < 1.0).size()
		_pruef("%s: trifft %d" % [art, n], n == 1 if art == "oben" else n >= 3)
	if b == 389:
		spiel.geraet.nur = ""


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
		"breit", "oben", "sturm":
			_hieb_foto(b, was)
		"haltung":
			if b == 0:
				merk = {"k": _kamera()}
				_allein(5.0)
				m_.visible = false
			b_.ich = Vector3(0, 500, 0) if b < 60 else spiel.spieler.position
			spiel.geraet.katana.kampf = b >= 60
			spiel.steuerung.stick = Vector2(0, -1.0) if b >= 100 and b < 190 else Vector2.ZERO
			RenderingServer.render_loop_enabled = b < 3 or [40, 95, 128, 180].any(func(x): return b >= x - 3 and b < x + 5)
			spiel.leben.schutz = 9.0
			_schau_zu(merk.k, 0.6 if b < 150 else 2.4)
			if b in [40, 95, 128, 180]: _foto("haltung%d" % b)


func _kamera() -> Camera3D:
	var k := Camera3D.new()
	k.fov = 30.0
	spiel.add_child(k)
	k.current = true
	return k


func _schau_zu(k: Camera3D, w: float, weit := 5.2) -> void:
	# freie Sicht suchen: nichts darf zwischen Kamera und Figur stehen
	var da: Vector3 = spiel.spieler.position + Vector3.UP * 1.1
	for dreh in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3, 3.1]:
		var r: float = spiel.spieler.blick + w + dreh
		if spiel.menschen.strahl(da, da + Vector3(sin(r), 0.15, cos(r)) * 5.5, 1 | 8 | 16).is_empty():
			w += dreh
			break
	var p: Vector3 = spiel.spieler.position + Vector3.UP * 1.05
	var a: float = spiel.spieler.blick + w
	k.look_at_from_position(p + Vector3(sin(a), 0.22, cos(a)) * weit, p)


## Ein Hieb Bild fuer Bild; MIT=1 mit Gegnern
func _hieb_foto(b: int, was: String) -> void:
	if b == 0:
		merk = {"k": _kamera()}
	if b == 20:
		_allein(3.2 if was == "sturm" else 1.9)
		m_._pause = 9.0
		m_._gewehrt = 9
		m_.visible = OS.get_environment("MIT") != ""
		if not m_.visible:
			m_.position.y += 50.0
			m_.was = "weg"
		spiel.geraet.nur = was
		spiel.spieler.beschmiere(0.35)
		spiel.geraet._klinge = 0.7
	if b == 40:
		spiel.geraet.katana.kampf = true
		_knopf("schlagen")
	_schau_zu(merk.k, -0.75 if was != "oben" else -1.2)
	var bilder: Array = {"breit": [10, 17, 20, 22, 24, 27, 36, 52], "oben": [12, 20, 25, 27, 29, 32, 42, 58], "sturm": [10, 16, 21, 24, 26, 28, 36, 54]}[was]
	RenderingServer.render_loop_enabled = b < 3 or b > 46 and bilder.any(func(x): return b - 40 >= x - 3 and b - 40 <= x + 1)
	if b - 40 in bilder:
		warte = 3                # gleich dieses Bild, nicht erst vier spaeter
		_foto("%s%s%02d" % [was, "m" if OS.get_environment("MIT") else "", b - 40])
