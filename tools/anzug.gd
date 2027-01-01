extends "res://tools/kampf.gd"
## Pruefung von Werkbank und Metallanzug (kern/geraet.gd, figuren/anzug.gd).
## TEIL=zuege (Werkbank, Anzug an/aus, Springen, Leben, Umfallen, Packen, Rammen, Einschlag; SAAT, NR)
## TEIL=schwer (WIE=lahm/wild/rammen/springen/halten, NR: wer gewinnt?) bild (OUT; WAS=bank/karte/stand/start/blut/an/packen/ramme/einschlag, MIT=1)

const P := preload("res://stadt/plan.gd")
const UNTEN := P.BUNKER.y - P.BUNKER_TIEF + 0.05


func _initialize() -> void:
	super()
	match OS.get_environment("TEIL"):
		"schwer": schritte = [[_da, 200], [_zieh_an, 70], [_schwer_, 7000]]
		"bild":
			schritte = ([[_da, 200], [_zieh_an, 70]] if OS.get_environment("WAS") in ["packen", "ramme", "einschlag", "auto"] else []) + [[_fotos, 130]]
		_: schritte = [[_bank, 480], [_springen, 760], [_leben, 560], [_da, 200], [_zieh_an, 70], [_packen_, 900], [_rammen_, 240], [_springen_, 260], [_autos_, 200]]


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
		_pruef("nur der Anzug ist zu sehen, mit Maske", g._mi.visible and not g._sk.get_node("SuperHero_Male").visible and not g._sk.get_node("Kopf").visible)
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


## Fuenf stehen um mich herum (nur so weit, wie weit sagt), die anderen sind weg
func _fuenf(weit: float, breit := 0.5, tief := 0.0) -> void:
	_allein(weit)
	var p: Vector3 = spiel.spieler.position
	# dorthin, wo am meisten frei ist
	var best := 0.0
	for i in 16:
		var r := Vector3(sin(i * TAU / 16), 0, cos(i * TAU / 16))
		var frei := 16.0
		for quer in [-1.2, 0.0, 1.2]:
			var o: Vector3 = p + Vector3.UP * 0.6 + r.cross(Vector3.UP) * quer
			var h: Dictionary = spiel.menschen.strahl(o, o + r * 16.0, 1 | 8 | 16)
			if not h.is_empty():
				frei = minf(frei, o.distance_to(h.position))
			for l in [4.0, 8.0, 12.0]:
				if l < frei and absf(P.boden(o.x + r.x * l, o.z + r.z * l, p.y) - p.y) > 0.8:
					frei = l
		if frei > best:
			best = frei
			spiel.spieler.blick = atan2(r.x, r.z)
	spiel.kamera.gier = spiel.spieler.blick
	for i in 5:
		var m = b_.leute[i]
		var w: float = spiel.spieler.blick + (i - 2) * breit
		m.stelle_hin(p + Vector3(sin(w), 0, cos(w)) * (weit + tief * i), w + PI, "stehen")
		m.visible = true
		m.leben = 1.0
		m._los()
		m._pause = 9.0


func _ruhig() -> void:
	for i in 5:
		b_.leute[i]._pause = 9.0
	spiel.leben.wert = 1.0


## Jeder Druck packt oder wirft sofort, auch beim Rennen
func _packen_(b: int) -> void:
	if b == 0:
		merk = {"n": 0, "pack": 0, "wurf": 0, "um": 0, "steht": 0, "hoch": 0.0, "nah": 9.0, "hals": 0.0, "weg": 9.0, "text": {}}
	var k := b % 90
	if k == 2:
		_fuenf(2.4)
	if k > 2:
		_ruhig()
	var rennt := b >= 450
	spiel.steuerung.stick = Vector2(0, -0.6) if rennt and k > 20 and k < 60 else Vector2.ZERO
	if k == 30:
		merk.n += 1
		_knopf("schlagen")
	if k == 32:
		merk.pack += 1 if spiel.arme.traegt != null else 0
		merk.wen = spiel.arme.traegt
	if k == 44 and spiel.arme.traegt:
		merk.text[spiel.steuerung._schlag] = true
		var m: Node3D = spiel.arme.traegt
		merk.hoch = maxf(merk.hoch, m.position.y - spiel.spieler.position.y)
		merk.nah = minf(merk.nah, Vector2(m.position.x - spiel.spieler.position.x, m.position.z - spiel.spieler.position.z).length())
		# sein Hals muss in meiner Hand liegen, nicht an meinem Gesicht
		var sk: Skeleton3D = m.skelett()
		var ich: Skeleton3D = spiel.geraet._sk
		var hals: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("neck_01")).origin
		if m.was != "tot":
			merk.hals = maxf(merk.hals, hals.distance_to(ich.global_transform * spiel.geraet.wucht._hals))
			merk.weg = minf(merk.weg, Vector2(hals.x - spiel.spieler.position.x, hals.z - spiel.spieler.position.z).length())
		merk.steht += 1 if rennt and spiel.spieler.tempo_jetzt < 1.0 else 0
	if k == 46:
		_knopf("schlagen")
	if k == 48:
		merk.wurf += 1 if spiel.arme.traegt == null and merk.wen and merk.wen.was in ["fliegt", "tot", "weg", "liegt"] else 0
	if k == 85:
		merk.um += b_.leute.slice(0, 5).filter(func(m): return m.leben < 1.0 and m != merk.wen).size()
	if b == 899:
		_pruef("jeder Druck packt", merk.pack == merk.n, merk)
		_pruef("der naechste wirft", merk.wurf == merk.n, merk)
		_pruef("Knopf heisst Werfen, dann Greifen", merk.text.keys() == ["Werfen"] and spiel.steuerung._schlag == "Greifen", [merk.text, spiel.steuerung._schlag])
		_pruef("er haengt an der Hand in der Luft", merk.hoch > 0.1 and merk.nah > 0.45 and merk.nah < 1.3, [merk.hoch, merk.nah])
		_pruef("mein Griff sitzt am Hals", merk.hals < 0.2 and merk.weg > 0.5, [merk.hals, merk.weg])
		_pruef("er reisst andere um", merk.um >= merk.n, merk.um)
		_pruef("ich bleibe dabei nicht stehen", merk.steht == 0, merk.steht)


## Mit vollem Stick durch fuenf hindurch, ohne Knopf
func _rammen_(b: int) -> void:
	if b == 2:
		_fuenf(7.0, 0.06, 1.0)
		merk = {"tempo": 99.0, "flog": {}}
	if b < 20:
		return
	_ruhig()
	spiel.steuerung.stick = Vector2(0, -1.0) if b < 130 else Vector2.ZERO
	for i in 5:
		if b_.leute[i].was in ["fliegt", "tot", "weg"]:
			merk.flog[i] = true
	if not merk.flog.is_empty() and b < 90:
		merk.tempo = minf(merk.tempo, spiel.spieler.tempo_jetzt)
	if b == 239:
		_pruef("gerammt: mindestens 3 von 5 fliegen", merk.flog.size() >= 3, merk.flog.keys())
		_pruef("und ich werde nicht langsamer", merk.tempo > 7.0, merk.tempo)


## Ein Auto quer vor mir: rennend werfe ich es aus dem Weg
func _autos_(b: int) -> void:
	if b == 0:
		_hin(Vector3(-64.0, 0.2, 46.0), 0.0)
		for m in b_.leute:
			m.visible = false
	if b == 5:
		merk = {"tempo": 99.0, "w": _auto_hin(16.0)}
	if b < 40:
		return
	_ruhig()
	spiel.steuerung.stick = Vector2(0, -1.0) if b < 150 else Vector2.ZERO
	var weit: float = spiel.spieler.position.z - 46.0
	if b == 41:
		merk.p = merk.w.global_position
	if weit > 12.0 and weit < 24.0:
		merk.tempo = minf(merk.tempo, spiel.spieler.tempo_jetzt)
	if b == 199:
		var w: Node3D = merk.w
		_pruef("Auto fliegt aus dem Weg", w.global_position.distance_to(merk.p) > 3.0 and w.bild.wert > 0.1, [w.global_position.distance_to(merk.p), w.bild.wert])
		_pruef("und ich renne mitten hindurch weiter", weit > 24.0 and merk.tempo > 9.0 and merk.tempo < 90.0, [weit, merk.tempo])


func _auto_hin(weit: float) -> Node3D:
	var bild: Node3D = load("res://stadt/wagen_bild.gd").new()
	bild.baue("limousine", Color(0.2, 0.3, 0.5))
	var w = load("res://stadt/wagen.gd").new()
	w.welt = spiel
	w.baue(bild, "limousine")
	var vor := Vector3(sin(spiel.spieler.blick), 0, cos(spiel.spieler.blick))
	w.transform = Transform3D(Basis(Vector3.UP, spiel.spieler.blick + PI * 0.5), spiel.spieler.position + vor * weit + Vector3.UP * 0.6)
	spiel.wracks.add_child(w)
	spiel.wracks.lose.append(w)
	return w


## Hoch und mitten in sie hinein
func _springen_(b: int) -> void:
	if b == 2:
		_fuenf(6.0, 0.14)
		merk = {"flog": {}, "stand": 0}
	if b < 20:
		return
	_ruhig()
	spiel.steuerung.stick = Vector2(0, -1.0) if b < 60 else Vector2.ZERO
	if b == 24:
		spiel.steuerung.gehalten["sprung"] = true
	if b == 40:
		spiel.steuerung.gehalten.clear()
	for i in 5:
		if b_.leute[i].was in ["fliegt", "tot", "weg"]:
			merk.flog[i] = true
	if b == 259:
		_pruef("Einschlag: mindestens 3 von 5 fliegen", merk.flog.size() >= 3, [merk.flog.keys(), spiel.spieler.position.distance_to(b_.leute[2].position)])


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
		"auto":
			if b == 0:
				_hin(Vector3(-64.0, 0.2, 46.0), 0.0)
				merk = {"k": _kamera()}
				merk.k.fov = 55.0
			if b == 5:
				_auto_hin(16.0)
			_ruhig()
			spiel.steuerung.stick = Vector2(0, -1.0) if b > 40 else Vector2.ZERO
			merk.k.look_at_from_position(Vector3(-57.5, 2.6, 54.0), Vector3(-64.0, 1.2, 61.0))
			RenderingServer.render_loop_enabled = b < 3 or b > 85
			if b >= 92 and b < 124 and b % 4 == 0:
				warte = 3
				_foto("auto%03d" % b)
		"packen", "ramme", "einschlag":
			_kampf_foto(b, was)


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


## Ein Angriff Bild fuer Bild
func _kampf_foto(b: int, was: String) -> void:
	if b == 0:
		merk = {"k": _kamera()}
		merk.k.fov = 42.0
	if b == 20:
		_fuenf({"packen": 2.3, "ramme": 7.0, "einschlag": 6.0}[was], 0.06 if was == "ramme" else 0.3, 1.0 if was == "ramme" else 0.0)
		spiel.spieler.beschmiere(0.3)
	if b > 20:
		_ruhig()
	var t := b - 40
	if was == "packen" and t in [0, 30]:
		_knopf("schlagen")
	if was != "packen":
		spiel.steuerung.stick = Vector2(0, -1.0) if t > 0 and t < (60 if was == "ramme" else 30) else Vector2.ZERO
	if was == "einschlag" and t == 2:
		spiel.steuerung.gehalten["sprung"] = true
	if t == 20:
		spiel.steuerung.gehalten.clear()
	_schau_zu(merk.k, -1.1 if was != "packen" else -0.8 if OS.get_environment("HINTEN").is_empty() else 2.9, 6.4)
	var bilder: Array = {"packen": [2, 5, 10, 24, 32, 35, 40, 48], "ramme": [20, 30, 36, 42, 46, 50, 56, 62], "einschlag": [30, 62, 74, 80, 83, 86, 92, 100]}[was]
	RenderingServer.render_loop_enabled = b < 3 or b > 30 and bilder.any(func(x): return t >= x - 3 and t <= x + 1)
	if t in bilder:
		warte = 3                # gleich dieses Bild, nicht erst vier spaeter
		_foto("%s%02d" % [was, t])
