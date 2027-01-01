extends "res://tools/menschen.gd"
## Pruefung Toene: klingt bei jeder Sache das Richtige? Kommt etwas Neues ins Spiel, hier eintragen.
## godot --headless --fixed-fps 60 -s tools/ton.gd

var gehoert := {}
var _vorher := {}


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)
	schritte = [[_sprung.bind(false), 110], [_sprung.bind(true), 160], [_faust, 90], [_pranke, 120], [_packen, 460], [_dinge, 430], [_unfall, 90], [_krach, 130], [_stimmen, 5], [_villen, 200], [_meer, 100], [_koloss, 200], [_insel, 350], [_horn, 60], [_verletzt, 90], [_knall, 420], [_haeuser, 620], [_stadtlaeden, 460], [_schlaeger, 200]]
	if not load("res://stadt/innen.gd").BEGEHBAR:      # Haeuser sind zu: keine Tueren zu hoeren
		schritte = schritte.filter(func(p): return not p[0].get_method() in [&"_haeuser", &"_stadtlaeden"])


func _process(d: float) -> bool:
	if spiel.klang and spiel.klang.is_node_ready():
		for a in spiel.klang._spieler + spiel.klang._rufer:
			if a.stream and a.playing and _vorher.get(a) != a.stream:
				var name: String = (a.stream.resource_path + a.stream.resource_name).get_file().get_basename().rstrip("0123456789").trim_suffix("_")
				gehoert[name] = gehoert.get(name, 0) + 1
			_vorher[a] = a.stream if a.playing else null
	return super(d)


## Vorherige Toene aus, damit nur Neues zaehlt.
func _still() -> void:
	for a in spiel.klang._spieler + spiel.klang._rufer:
		a.stop()
	for m in spiel.menschen.liste:
		m._ruf_t = 0.0             # ein angefangener Schrei sperrt sonst den naechsten
	_vorher.clear()
	gehoert.clear()


func _hat(anfang: String) -> bool:
	return gehoert.keys().any(func(n): return n.begins_with(anfang))


func _sprung(b: int, mit: bool) -> void:
	if b == 0:
		_hin(Vector3(-52.2, 0.2, 20), PI)
		_arme(mit)
		_einer(9.0)
	if b == 45:
		_still()
		spiel.steuerung.gehalten["sprung"] = 0
	if b == 50:
		spiel.steuerung.gehalten.erase("sprung")
	if b == (159 if mit else 109):
		_pruef("Sprung und Landung" + (" mit Armen" if mit else ""), _hat("sprung") and _hat("landung") and not _hat("hieb"), gehoert)


func _faust(b: int) -> void:
	if b == 0:
		_hin(Vector3(-52.2, 0.2, 20), PI)
		_arme(false)
		_einer(1.1)
	if b == 40:
		_still()
		_knopf("schlagen")
	if b == 89:
		_pruef("Faust: Ausholen, Treffer, Stimme", _hat("wusch") and _hat("hieb") and _hat("stimme") and not _hat("pranke"), gehoert)


func _pranke(b: int) -> void:
	if b == 0:
		_hin(Vector3(-54.2, 0.2, 20), PI)
		_arme(true)
		_einer(2.5)
	if b == 40:
		_still()
		_knopf("schlagen")
	if b == 119:
		var s: String = wer.stimme.wer
		_pruef("Greifarm: anderer Ton, Schrei mit eigener Stimme, Aufprall", _hat("pranke") and _hat("stimme_%s_schrei" % s) and _hat("koerper") and not _hat("hieb"), gehoert)


func _packen(b: int) -> void:
	if b == 0:
		_hin(Vector3(-54.2, 0.2, 20), PI)
		_arme(true)
		_einer(2.2)
	if b == 40:
		_still()
		_knopf("greifen")
	if b == 340:
		_pruef("Gepackt: schreit, ruft weiter", wer.gehalten and _hat("stimme"), gehoert)
		_still()
		_knopf("greifen")
	if b == 459:
		_pruef("Geworfen: schreit, faellt", _hat("stimme") and _hat("koerper"), gehoert)


## Jedes Ding an die Wand: jedes Material klingt eigen
func _dinge(b: int) -> void:
	var Dinge := load("res://stadt/dinge.gd")
	var arten: Array = Dinge.ARTEN.keys()
	var i := b / 50
	if i >= arten.size():
		return
	if b == 0:
		_hin(Vector3(-52.2, 0.2, 20), PI)
	if b % 50 == 0:
		_still()
		var w: Node3D = load("res://stadt/wurfding.gd").new()
		w.welt = spiel
		merk.w = w
		w.art = arten[i]
		spiel.add_child(w)
		w.global_position = Vector3(-52.2, 3, 16)
		w.geworfen(Vector3(0, -6, -4))
	if b % 50 == 49:
		_pruef("Geworfen: " + arten[i], _hat(Dinge.ARTEN[arten[i]].ton), gehoert)
		merk.w.queue_free()


func _unfall(b: int) -> void:
	if b == 0:
		_still()
		spiel.wracks.folgen([], spiel.spieler.global_position + Vector3(3, 0, 0), 0.15, Vector3.RIGHT)
	if b == 30:
		_pruef("Leichter Stoss am Auto", _hat("beule") and not _hat("crash"), gehoert)
		_still()
		spiel.wracks.folgen([], spiel.spieler.global_position + Vector3(3, 0, 0), 0.9, Vector3.RIGHT)
	if b == 60:
		_pruef("Schwerer Unfall", _hat("crash") and not _hat("beule"), gehoert)


func _stimmen(b: int) -> void:
	if b == 4:
		var K := load("res://kern/klang.gd")
		var je := {}
		for i in 400:
			var frau := i % 2 == 0
			var s: Dictionary = K.neue_stimme(frau)
			if s.wer.begins_with("f") != frau or absf(s.hoehe - 1.0) > 0.06:
				je.falsch = true
			je["%s %.2f" % [s.wer, s.hoehe]] = true
		_pruef("Stimmen passen zum Geschlecht, viele verschiedene", not je.has("falsch") and je.size() > 90, je.size())


## Aus der Hoehe auf den Boden, dann gegen eine Wand: zwei verschiedene Kracher.
func _krach(b: int) -> void:
	if b == 0:
		_hin(Vector3(-52.2, 12.0, 24), PI)
		_arme(false)
		_still()
	if b == 90:
		_pruef("Boden bricht auf", _hat("boden_krach") and not _hat("wand_krach"), gehoert)
		_still()
		spiel.schaden.wand(Vector3(-50, 9, 40), Vector3.LEFT, 0.6)
	if b == 110:
		_still()
		spiel.schaden.wurf(Vector3(-50, 1.7, 17), Vector3.LEFT, 0.15)
	if b == 114:
		_pruef("Scheibe springt", _hat("glas_sprung") and not _hat("glas_bruch"), gehoert)
		_still()
	if b == 122: spiel.schaden.wurf(Vector3(-50, 1.7, 17), Vector3.LEFT, 0.7)
	if b == 126: _pruef("Scheibe bricht", _hat("glas_bruch") and not _hat("wand_krach"), gehoert)
	if b == 95:
		_pruef("Hauswand", _hat("wand_krach") and not _hat("boden_krach"), gehoert)


## Reichenviertel: Brunnen, Musik der Poolparty, Platschen im Becken, Sportwagen klingt anders als ein normales Auto.
func _villen(b: int) -> void:
	var P: Node = spiel.pools
	var V: Node = spiel.verkehr
	var hin := func(o: Vector3) -> void:
		spiel.spieler.global_position = o
		spiel.spieler.velocity = Vector3.ZERO
		spiel.stadt.sofort(o)
	if b == 0: hin.call(P._brunnen[0] + Vector3(4, 0.5, 0))
	if b == 40:
		_pruef("Springbrunnen", P._toene[0][0].playing and not P._toene[1][0].playing, "")
		hin.call(P._musik[0] + Vector3(6, 1, 0))
	if b == 80:
		_pruef("Musik", P._toene[1][0].playing, "")
		hin.call(P._pools[0] + Vector3(0, 3, 0))
		_still()
	if b == 130: _pruef("Platschen im Schwimmbecken", _hat("platsch"), gehoert)
	if b == 131:
		_hin(Vector3(-52.2, 0.2, 20), PI)
		V.ruhe(false)
	if b == 135:
		V.feste_zahl = 2
		while V.autos.size() < 2: V._neues(true)
		for i in 2: V._form(V.autos[i], ["sport", "limousine"][i])
	if b > 135 and b < 199 and V.autos.size() > 1:
		# neben dem Sportwagen herlaufen, dann neben dem anderen
		spiel.spieler.global_position = V.autos[0 if b < 165 else 1].ort + Vector3(3, 0.3, 0)
		if b == 164:
			_still()
			spiel.set_meta("sport", V._motoren.map(func(m): return (m.stream.resource_path + m.stream.resource_name).get_file()))
		if b == 190:
			var da: Array = V._motoren.map(func(m): return (m.stream.resource_path + m.stream.resource_name).get_file())
			_pruef("Sportwagen brummt anders", spiel.get_meta("sport")[0] == "motor_sport_1.ogg" and da[0] == "motor.wav", [spiel.get_meta("sport"), da, V.autos.map(func(q): return [q.art, snappedf(q.ort.distance_to(spiel.spieler.position), 0.1), q.ort])])


## Am Strand: Brandung, Moewen, am Riesenrad die Drehorgel
func _meer(b: int) -> void:
	var P: Node = spiel.pools
	if b == 0:
		_hin(Vector3(620, 1.0, -350), PI)
		spiel.stadt.sofort(Vector3(620, 1.0, -350))
		_still()
		P._moewe = 0.1
	if b == 50:
		_pruef("Brandung und Moewen", P._toene[2][0].playing and not P._toene[3][0].playing and _hat("moewe"), gehoert)
		_hin(Vector3(715, 1.2, -372), PI)
		spiel.stadt.sofort(Vector3(715, 1.2, -372))
	if b == 95:
		_pruef("Riesenrad", P._toene[3][0].playing, "")


func _koloss(b: int) -> void:
	var P: Node = spiel.pools
	var orte := [["Beat", 4, Vector3(-350, 16, 500)], ["Heizwerk", 5, Vector3(-554, 16, 502)], ["Bruzzeln", 6, Vector3(-426, 16, 502)], ["Tropfen", 7, Vector3(-446, 16, 548)]]
	if b % 50 == 0 and b < 200:
		_hin(orte[b / 50][2], PI)
		spiel.stadt.sofort(orte[b / 50][2])
	if b % 50 == 45:
		_pruef(orte[b / 50][0], P._toene[orte[b / 50][1]][0].playing, "")


func _insel(b: int) -> void:
	var P: Node = spiel.pools
	var orte := [["Sandstrand", 8, Vector3(100, 0.3, -650)], ["Betonkueste", 9, Vector3(-400, 0.3, 650)], ["Steg", 10, Vector3(-690, 0.6, -62)], ["Wassertreppe", 11, Vector3(-434, 0.3, -334)],
			["Casino", 12, Vector3(-512, 15.4, -389)], ["Klavier", 13, Vector3(-377, 15.4, -404)], ["Fischerstrand", 2, Vector3(-650, 0.3, 80)]]
	if b % 50 == 0 and b < 350:
		_hin(orte[b / 50][2], PI)
		spiel.stadt.sofort(orte[b / 50][2])
	if b % 50 == 45:
		_pruef(orte[b / 50][0], P._toene[orte[b / 50][1]][0].playing, "")


func _horn(b: int) -> void:
	if b == 0:
		_hin(Vector3(-650, 0.3, 80), PI)
		_still()
		spiel.seefahrt._horn = 0.1
		spiel.seefahrt._glocke = 0.1
	if b == 50:
		_pruef("Schiffshorn und Glockenboje", _hat("schiffshorn") and _hat("boje"), gehoert)


func _verletzt(b: int) -> void:
	if b == 0:
		_hin(Vector3(-52.2, 0.2, 20), PI)
		_arme(false)
		_einer(3.0)
	if b == 10:
		_still()
		wer.brich("arm_l")
	if b == 25:
		_pruef("Knochen bricht: Knacks und Schrei", _hat("knochen") and _hat("stimme") and not _hat("platzen"), gehoert)
		_still()
		wer.reiss_ab("unterarm_l", Vector3(2, 2, 0))
	if b == 40:
		_pruef("Arm reisst ab", _hat("abriss"), gehoert)
		_still()
		wer.platzen(Vector3(-3, 1, 0), 0.8)
	if b == 89:
		_pruef("zerplatzt, Fetzen klatschen auf", _hat("platzen") and _hat("fetzen"), gehoert)


func _knall(b: int) -> void:
	if b == 0:
		_still()
		var w: Node3D = spiel.wracks.loese(spiel.verkehr.autos[0])
		w.global_position = Vector3(-61, 0.8, 10)
		w.wecke(Vector3.ZERO)
		w.bild.wert = 1.0
	if b == 30:
		_pruef("Auto faengt Feuer und brennt hoerbar", _hat("zuendet") and spiel.explosion._ton.playing and not _hat("explosion"), gehoert)
	if b == 419:
		_pruef("Explosion", _hat("explosion"), gehoert)


## Haustuer, Wohnungstuer, eintreten, Laden: jedes klingt anders; drinnen ist die Stadt leiser
func _haeuser(b: int) -> void:
	var g = spiel.haeuser
	if b == 0:
		var p := Vector3(-91.0, 9.0 - 1.85, 393.0)
		spiel.stadt.sofort(p)
	if b == 30:
		for h in g._haeuser:
			if h.l and h.r:
				merk = {"h": h}
				break
		_hin(merk.h.t * Vector3(0, -merk.h.tief + 0.1, 5.5), 0.0)
		_arme(false)
	if b == 60:
		_still()
		_hin(merk.h.t * Vector3(0, -merk.h.tief + 0.1, 1.2), 0.0)
	if b == 80:
		_pruef("Haustuer", _hat("haustuer_auf"), gehoert)
		var d: Vector3 = merk.h.t.basis.x
		_hin(merk.h.t * Vector3(1.0, 0.1, -5.7), atan2(d.x, d.z))
		_still()
	if b == 110:
		_knopf("tuer")
	if b == 150:
		_pruef("Wohnungstuer auf", _hat("tuer_auf") and not _hat("haustuer_auf"), gehoert)
		_knopf("tuer")
	if b == 200:
		_pruef("Wohnungstuer zu", _hat("tuer_zu"), gehoert)
		_still()
		_knopf("schlagen")
	if b == 240:
		_pruef("Tuer eingetreten", _hat("tuer_tritt"), gehoert)
		_pruef("Summen im Treppenhaus, Stadt leiser", g._flur.playing and g._flur.volume_db > -22.0 and spiel.klang.um.volume_db < -19.0, [g._flur.volume_db, spiel.klang.um.volume_db])
		_hin(Vector3(-20, 9.3, 395), 0.0)
	if b == 270:
		_still()
		_hin(g._laeden[2].t * Vector3(7.6, 0.1, 1.0), 0.0)
	if b == 300:
		_pruef("Ladenglocke", _hat("ladenglocke"), gehoert)
		_hin(g._laeden[2].t * Vector3(6.0, 0.1, -3.0), 0.0)
	if b == 400:
		_pruef("Automaten in der Spielhalle", g._quelle.playing and g._klang_art == "automaten" and g._quelle.volume_db > -30.0 and not g._flur.playing, [g._klang_art, g._quelle.volume_db])
		_still()
		_hin(Vector3(-1, 0, -3) * preload("res://stadt/plan.gd").RASTER + Vector3(0, 60, 0), 0.0)
	if b == 410:
		merk.v = g._villen.filter(func(q): return q.teil == "villa_party")[0]
		_hin(merk.v.t * Vector3(-1.6 * merk.v.seite, 0.1, -9.0), 0.0)
	if b == 440:
		_still()
		_hin(merk.v.t * Vector3(-1.6 * merk.v.seite, 0.2, -4.0), 0.0)
	if b == 470:
		_pruef("Villa: Haustuer auf", _hat("villentuer_auf"), gehoert)
		_hin(merk.v.t * Vector3(1.9 * merk.v.seite, 0.2, 3.6), 0.0)
	if b == 500:
		_pruef("Villa: Glastuer rollt auf", _hat("schiebetuer_auf"), gehoert)
		_pruef("Villa: Haustuer faellt zu", _hat("villentuer_zu"), gehoert)
		_hin(merk.v.t * Vector3(9.0 * merk.v.seite, 0.2, 0.0), 0.0)
	if b == 580:
		_pruef("Villa: Musik auf der Party, Glastuer zu", g._klang_art == "musik" and g._quelle.volume_db > -30.0 and _hat("schiebetuer_zu"), [g._klang_art, g._quelle.volume_db, gehoert])
		_hin(merk.v.t * Vector3(5.0 * merk.v.seite, 0.2, -3.2), 0.0)


## Laeden der Hochhaeuser: Tuer und je Laden ein eigenes Geraeusch
func _stadtlaeden(b: int) -> void:
	var g = spiel.haeuser
	var proben := [["stadt_cafe", "kaffee"], ["stadt_frisoer", "foehn"], ["stadt_buecher", "uhr"], ["stadt_baeckerei", "ofen"], ["stadt_pizza", "kamin"]]
	if b == 0:
		_hin(Vector3(62, 0.2, 0), 0.0)
	if b < 40:
		return
	var i := (b - 40) / 80
	var q := (b - 40) % 80
	if i >= proben.size():
		return
	if q == 0:
		merk.v = g._villen.filter(func(l): return l.teil == proben[i][0])[0]
		_still()
		_hin(merk.v.t * Vector3(1.35, 0.05, 1.0), 0.0)
	if q == 30:
		_pruef("Laden %s: Tuer auf" % proben[i][0], _hat("ladentuer_auf"), gehoert)
		_hin(merk.v.t * Vector3(0.6, 0.05, -4.4), 0.0)
	if q == 79:
		_pruef("Laden: %s, Tuer zu" % proben[i][1], g._klang_art == proben[i][1] and g._quelle.volume_db > -34.0 and _hat("ladentuer_zu"), [g._klang_art, g._quelle.volume_db, gehoert])


## Schlaeger: jede Waffe klingt anders, Flasche zerspringt, umfallen, Herz bei wenig Leben
func _schlaeger(b: int) -> void:
	var bande: Node = spiel.banden
	if b == 0:
		_hin(Vector3(-52.2, 0.2, 20), PI)
		_arme(false)
	if b in [40, 60, 80, 100]:
		var art: String = ["faust_ich", "keule", "rohr", "messer"][(b - 40) / 20]
		_still()
		bande.triff(0.01, Vector3.FORWARD, art, Vector3.ZERO)
	if b in [44, 64, 84, 104]:
		var art: String = ["faust_ich", "keule", "rohr", "messer"][(b - 44) / 20]
		_pruef("Schlaeger trifft: " + art, _hat(art), gehoert)
	if b == 104:
		for art in ["stachel", "metallarm", "metall_block", "metall_ab", "spinne", "stock", "saebel", "klinge", "metalltritt", "federbein", "wurfmesser", "beil", "hammer", "ring", "stein", "packen", "kette_los", "kette_zieh", "kettengriff", "metallfaust", "abprall"]:
			_still()
			spiel.klang.kurz(art, -6.0, 1.0)
			_pruef("Anfuehrer: " + art, spiel.klang._kurz.get(art, []).size() >= 2, art)
		for art in ["panzer", "griff", "schleuder", "ramme", "einschlag", "eisensprung", "eisenlandung", "eisenschritt", "anzug_an", "anzug_aus", "einrasten", "riese_an", "riese_aus", "riesenschritt", "riesenhieb", "riesenfaust", "auto_hoch", "platte_ab", "riese_kaputt"]:
			_still()
			spiel.klang.kurz(art, -6.0, 1.0)
			_pruef("Metallanzug: " + art, spiel.klang._kurz.get(art, []).size() >= 1, art)
	if b == 110:
		_still()
		var f: Dictionary = bande._flaschen[0]
		bande.set_process(true)
		f.k.position = spiel.spieler.position + Vector3(0, 1.1, 2.0)
		f.v = Vector3(0, 0, -14)
		f.t = 3.0
	if b == 130:
		_pruef("Flasche zerspringt", _hat("flasche"), gehoert)
		spiel.leben.wert = 0.2
	if b == 135:
		_pruef("Herz klopft bei wenig Leben", spiel.leben._herz.playing)
		_still()
		spiel.leben.treffer(1.0, Vector3.FORWARD)
	if b == 145:
		_pruef("umgehauen", _hat("umgehauen") and not spiel.leben._herz.playing, gehoert)
