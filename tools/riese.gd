extends "res://tools/anzug.gd"
## Pruefung des Riesenanzugs (kern/geraet.gd, figuren/riese.gd, riesenkampf.gd).
## TEIL=zuege (Faeuste, Auto als Keule, Rollen, Kaputtgehen, Bunker; NR, SAAT)
## TEIL=schwer (WIE=lahm/wild/rammen/halten, NR: wer gewinnt?)   Bilder: tools/riese_bilder.gd


func _initialize() -> void:
	super()
	if OS.get_environment("TEIL") == "schwer":
		schritte = [[_da, 200], [_zieh_an, 130], [_schwer_, 7000]]
	else:
		schritte = [[_da, 200], [_zieh_an, 130], [_faeuste, 480], [_keule, 420], [_rollen, 400], [_kaputt, 200], [_wieder, 260]]


func _zieh_an(b: int) -> void:
	if b == 0:
		if spiel.arme.an:
			spiel.arme.umschalten()
		spiel.geraet.teil = "riese"
		spiel.geraet.repariere()
		spiel.geraet.an = false
		spiel.geraet.form = "riese"
		spiel.geraet.umschalten()


func _umgehauen() -> int:
	return b_.leute.slice(0, 5).filter(func(m): return m.was in ["fliegt", "tot", "weg", "liegt", "kriecht"] or m.leben < 0.9).size()


func _faeuste(b: int) -> void:
	if b == 0:
		_pruef("ausgefaltet, riesig, mit Maske", spiel.geraet.riesig() and spiel.geraet._mi_riese.visible and not spiel.geraet._sk.get_node("Kopf").visible and is_equal_approx(spiel.geraet.gross(), 1.7), spiel.geraet.offen)
		merk = {"um": [], "text": {}}
	var k := b % 160
	if k == 2:
		_fuenf(2.6, 0.35)
	if k > 2:
		_ruhig()
	if k == 40:
		merk.text[spiel.steuerung._schlag] = true
		_knopf("schlagen")
	if k == 75:
		merk.um.append(_umgehauen())
	if b == 479:
		_pruef("jede Faust fegt mehrere um (rechts, links, beide)", merk.um.min() >= 3, merk.um)
		_pruef("Knopf heisst Schlagen", merk.text.keys() == ["Schlagen"], merk.text)


## Ein Auto neben mir: hochheben, schwingen, werfen
func _keule(b: int) -> void:
	if b == 2:
		_fuenf(5.0, 0.35)
		for m in b_.leute.slice(0, 5):
			m.position += Vector3(0, 60, 0)        # erst einmal weg
			m.was = "weg"
			m.visible = false
		var bild: Node3D = load("res://stadt/wagen_bild.gd").new()
		bild.baue("limousine", Color(0.2, 0.3, 0.5))
		var w = load("res://stadt/wagen.gd").new()
		w.welt = spiel
		w.baue(bild, "limousine")
		var vor := Vector3(sin(spiel.spieler.blick), 0, cos(spiel.spieler.blick))
		w.transform = Transform3D(Basis(Vector3.UP, spiel.spieler.blick + PI * 0.5), spiel.spieler.position + vor * 2.6 + Vector3.UP * 0.6)
		spiel.wracks.add_child(w)
		spiel.wracks.lose.append(w)
		merk = {"w": w}
	if b > 2:
		_ruhig()
	if b == 50:
		merk.t1 = spiel.steuerung._schlag
		_knopf("schlagen")
	if b == 110:
		_pruef("hebt das Auto ueber den Kopf", merk.t1 == "Auto packen" and spiel.arme.traegt == merk.w and merk.w.global_position.y - spiel.spieler.position.y > 3.2, [merk.t1, spiel.arme.traegt, merk.w.global_position - spiel.spieler.position])
		merk.t2 = spiel.steuerung._schlag
		for i in 5:
			var a: float = spiel.spieler.blick + (i - 2) * 0.5
			b_.leute[i].stelle_hin(spiel.spieler.position + Vector3(sin(a), 0, cos(a)) * 4.0, a + PI, "stehen")
			b_.leute[i].visible = true
			b_.leute[i].leben = 1.0
			b_.leute[i]._los()
			b_.leute[i]._pause = 9.0
	if b == 130:
		merk.t3 = spiel.steuerung._schlag
		_knopf("schlagen")
	if b == 175:
		_pruef("Auto als Keule: mindestens 4 von 5", _umgehauen() >= 4 and merk.t3 == "Schwingen", [_umgehauen(), merk.t3])
		_pruef("und behaelt es dabei", spiel.arme.traegt == merk.w)
	if b == 200:
		for m in b_.leute.slice(0, 5):
			m.position += Vector3(0, 60, 0)
			m.was = "weg"
			m.visible = false
	if b == 240:
		merk.t4 = spiel.steuerung._schlag
		merk.p = spiel.spieler.position
		_knopf("schlagen")
	if b == 330:
		_pruef("keiner mehr da: wirft es weit weg", merk.t4 == "Werfen" and spiel.arme.traegt == null and (not is_instance_valid(merk.w) or merk.w.global_position.distance_to(merk.p) > 6.0), [merk.t4, merk.w.global_position - merk.p if is_instance_valid(merk.w) else null])


## Voller Stick: rollt schneller als der kleine Anzug
func _rollen(b: int) -> void:
	if b == 0:
		_hin(Vector3(-64.0, 0.2, 46.0), 0.0)
		merk = {"max": 0.0, "rollt": 0, "zeit": 0}
	spiel.leben.wert = 1.0
	spiel.steuerung.stick = Vector2(0, -1.0) if b > 40 and b < 260 else Vector2.ZERO
	var v: float = spiel.spieler.tempo_jetzt
	merk.max = maxf(merk.max, v)
	if v > 20.0 and merk.zeit == 0:
		merk.zeit = b - 40
	merk.rollt += 1 if spiel.geraet.rollt() else 0
	if b == 259:
		merk.p = spiel.spieler.position
	if b == 399:
		_pruef("rollt mit ueber 22 m/s", merk.max > 22.0 and merk.rollt > 60 and merk.zeit > 0, merk)
		_pruef("haelt danach an", v < 0.5 and not spiel.geraet.rollt(), [v, spiel.spieler.position.distance_to(merk.p)])


func _kaputt(b: int) -> void:
	var g = spiel.geraet
	if b == 0:
		merk = {"n": [], "teile": spiel.wracks.truemmer._teile.size()}
		spiel.leben.wert = 0.8
		spiel.leben.schutz = 0.0
	if b < 100 and b % 2 == 0 and g.riesig():
		spiel.leben.treffer(0.1, Vector3.FORWARD)
		var zahl := 0
		for i in range(1, 11):
			zahl += 1 if g._ab & (1 << i) else 0
		if merk.n.is_empty() or merk.n[-1] != zahl:
			merk.n.append(zahl)
	if b == 120:
		_pruef("Platten fallen eine nach der anderen", merk.n.size() >= 8, merk.n)
		_pruef("dann faellt er auseinander, ich bin frei und unverletzt", g.offen == 0.0 and not g.an and spiel.leben.wert > 0.79 and not spiel.leben.liegt(), [g.offen, spiel.leben.wert])
		_pruef("ich habe wieder meine Groesse", absf(spiel.spieler.figur._modell.scale.y - 1.06) < 0.001 and g._sk.get_node("Kopf").visible and g._sk.get_node("SuperHero_Male").visible and is_equal_approx(spiel.spieler._form.shape.height, 1.88))
		_pruef("Knopf zaehlt herunter", spiel.steuerung._geraet.begins_with("Baut"), spiel.steuerung._geraet)
		_knopf("arme")
	if b == 130:
		_pruef("und geht so lange nicht an", not g.an)


func _wieder(b: int) -> void:
	var g = spiel.geraet
	if b == 0:
		g.kaputt = 0.05
	if b == 20:
		_pruef("wieder ganz", g.heil == 1.0 and g._ab == 0 and spiel.steuerung._geraet == "Riese", [g.heil, g._ab, spiel.steuerung._geraet])
		_hin(Vector3(P.BUNKER.x, UNTEN, P.BUNKER.z + 3.0), 0.0)
	if b == 60:
		_knopf("arme")
	if b == 66:
		_pruef("im Bunker bleibt er eingefaltet", not g.an and spiel.steuerung._geraet == "Nur oben", [g.an, spiel.steuerung._geraet])
		_hin(Vector3(-64.0, 0.2, 46.0), 0.0)
	if b == 120:
		_knopf("arme")
	if b == 255:
		_pruef("oben geht er wieder", g.riesig())
