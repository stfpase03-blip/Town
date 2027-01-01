extends RefCounted
## Ein Hochhaus im Stil der Innenstadt von Chicago.
## Obere Fenster (Nische und Raum dahinter) rechnet der Shader auf die Wand.
## Alles, was vorsteht oder nah ist, ist echte Form.
## Jede Wand wird in eigenen Koordinaten gebaut: x = entlang der Wand, y = hoch, z = nach aussen.

const Netz := preload("res://bau/netz.gd")
const Schrift := preload("res://bau/schrift.gd")
const LI := preload("res://stadt/laden_innen.gd")
const Innen := preload("res://stadt/innen.gd")

const LAEDEN := ["BÄCKEREI", "CAFE", "BÜCHER", "APOTHEKE", "BLUMEN", "PIZZA", "KIOSK", "FRISÖR", "SCHUHE", "MUSIK", "OBST", "FAHRRAD", "KINO", "EIS", "UHREN", "METZGEREI"]

# Fenstermuster: Achsabstand und Fensterbreite wie im Shader
const ACHSE: Array[float] = [4.2, 2.4, 1.6, 3.2, 3.0, 2.8, 3.6, 2.2]
const BREIT: Array[float] = [0.72, 0.5, 0.88, 0.94, 0.62, 0.46, 0.6, 0.66]
const UNTEN: Array[float] = [0.22, 0.14, 0.08, 0.05, 0.26, 0.2, 0.04, 0.16]
const OBEN: Array[float] = [0.82, 0.9, 0.94, 0.95, 0.80, 0.84, 0.82, 0.86]

# Je Stil vier deutlich verschiedene Farben: Nachbarzellen nehmen nie dieselbe.
const STILE := [
	# 0 Chicagoer Schule: Ziegel, breite Fenster, Feuerleiter
	{"muster": 0, "schicht": Netz.ZIEGEL, "farben": ["#9a5540", "#b08262", "#6e3f34", "#c9a77e"], "von": 8, "bis": 18, "leiter": true},
	# 1 Art deco: Kalkstein, Pfeiler, Stufen nach oben
	{"muster": 1, "schicht": Netz.PUTZ, "farben": ["#cdc3ad", "#a89c88", "#d9b98c", "#b8c0bc"], "von": 18, "bis": 42, "pfeiler": 0.5},
	# 2 schwarzer Stahl und Glas
	{"muster": 2, "schicht": Netz.GLATT, "farben": ["#25282c", "#4a3f33", "#1f2b3a", "#5b6066"], "von": 22, "bis": 52, "stege": 0.12},
	# 3 blaugruenes Glas
	{"muster": 3, "schicht": Netz.GLATT, "farben": ["#8fa6b4", "#6f9c94", "#b4bcc4", "#7f8fb0"], "von": 20, "bis": 55},
	# 4 heller Beton mit Balkonen
	{"muster": 4, "schicht": Netz.PUTZ, "farben": ["#c2beb4", "#8f8c86", "#d9cfb8", "#a9b4b0"], "von": 10, "bis": 28, "balkone": true},
	# 5 helle Terrakotta mit vielen Simsen
	{"muster": 5, "schicht": Netz.PUTZ, "farben": ["#e2dccb", "#d6c29a", "#c4d0c2", "#e0c4b0"], "von": 9, "bis": 22, "pfeiler": 0.35, "simse": 3},
	# 6 Wohnturm aus Ziegeln mit Balkonen und Feuerleiter
	{"muster": 6, "schicht": Netz.ZIEGEL, "farben": ["#7d4636", "#a96b4c", "#837a72", "#54423c"], "von": 8, "bis": 16, "balkone": true, "leiter": true},
	# 7 dunkler Granit mit Metallrippen
	{"muster": 7, "schicht": Netz.BETON, "farben": ["#6a4d45", "#4d5258", "#7a6e5c", "#3f4b46"], "von": 16, "bis": 36, "stege": 0.3},
]
const STOCK := 3.8
const SOCKEL := 6.0     # hohes Erdgeschoss
const TIEF := 0.4       # so weit liegen die Schaufenster zurueck

const METALL := Color(0.16, 0.17, 0.19)
const MARKISEN := ["#8e2f2a", "#2f5c48", "#27466e", "#c9952f", "#3a3a3e"]


## gasse: welche Wand zur Hintergasse zeigt (1 = +x, 3 = -x). stil: Index in STILE, ton: Farbe 0..3.
## brand: Waende, an denen direkt das naechste Haus steht (0 = +z, 2 = -z): dort nichts anbauen,
## sonst steckt es unsichtbar im Nachbarn und flimmert an der Kante. laden: Zahl, sagt welcher Laden begehbar ist.
static func baue(n: RefCounted, x0: float, z0: float, x1: float, z1: float, rng: RandomNumberGenerator, gasse: int, stil: int, ton: int, brand: Array, laden: int) -> void:
	var s: Dictionary = STILE[stil]
	var farbe := Color.html(s.farben[ton])
	var stockwerke := rng.randi_range(s.von, s.bis)
	var hoehe := SOCKEL + stockwerke * STOCK

	# Turm: ab einer gewissen Hoehe nach oben in Stufen schmaler
	var stufen: Array = [[0.0, hoehe]]
	if stockwerke > 22 and (s.muster == 1 or rng.randf() < 0.45):
		var a := SOCKEL + roundf(stockwerke * rng.randf_range(0.4, 0.55)) * STOCK
		stufen = [[0.0, a], [rng.randf_range(3.0, 6.0), hoehe]]
		if stockwerke > 30 and rng.randf() < 0.6:
			var b := a + roundf((hoehe - a) / STOCK * 0.6) * STOCK
			stufen = [[0.0, a], [rng.randf_range(3.0, 5.0), b], [rng.randf_range(6.5, 9.0), hoehe]]

	# Erdgeschoss: Laeden und Eingaenge zur Strasse, Mauer zur Gasse
	# Ein Laden je Haus ist begehbar: an der Hauptstrasse, sonst an einer Seitenstrasse, wo der Raum hineinpasst
	var haupt := (gasse + 2) % 4
	var offen := [-1, -1]
	for i: int in [haupt, 0, 2]:
		if offen[0] < 0 and i != gasse and not i in brand:
			var feld_ := _laden_feld(z1 - z0 if i % 2 else x1 - x0, i == haupt, laden)
			if feld_ >= 0:
				offen = [i, feld_]
	var art: String = LI.HAEUSER.keys()[posmod(laden, LI.HAEUSER.size())]
	for i in 4:
		var breit := _wand_setzen(n, x0, z0, x1, z1, i)
		if i in brand:
			pass
		elif i == gasse:
			_rueckwand(n, breit, rng)
		else:
			# Haupteingang: an der Wand gegenueber der Gasse
			_erdgeschoss(n, breit, farbe, s, i == (gasse + 2) % 4, rng, (i + 3) % 4 in brand, (i + 1) % 4 in brand, offen[1] if i == offen[0] else -1, art)

	var unten := SOCKEL
	var ein := 0.0
	for k in stufen.size():
		ein = minf(stufen[k][0], (minf(x1 - x0, z1 - z0) - 10.0) * 0.5)
		var oben: float = stufen[k][1]
		var a0 := x0 + ein
		var c0 := z0 + ein
		var a1 := x1 - ein
		var c1 := z1 - ein
		var leiter_wand := -1
		if s.get("leiter", false) and k == 0:
			leiter_wand = (gasse + 2) % 4 if rng.randf() < 0.35 else -1
		for i in 4:
			var breit := _wand_setzen(n, a0, c0, a1, c1, i)
			n.fassade(Vector3.ZERO, Vector3(breit, 0, 0), unten, oben, farbe, s.schicht, s.muster, SOCKEL, STOCK)
			if not i in brand:
				_zierde(n, breit, unten, oben, farbe, s, k == 0 and i != gasse, (i + 3) % 4 in brand, (i + 1) % 4 in brand)
			if k == 0 and (i == leiter_wand or (i == gasse and s.muster != 2 and s.muster != 3)):
				_feuerleiter(n, breit, oben, s.muster, rng)
		_setze_basis(n, Transform3D())
		_dachflaeche(n, a0, c0, a1, c1, oben, farbe)
		n.fest_kiste(Vector3((a0 + a1) * 0.5, (unten + oben) * 0.5, (c0 + c1) * 0.5), Vector3(a1 - a0, oben - unten, c1 - c0))
		unten = oben
	if offen[0] < 0 or not Innen.BEGEHBAR:
		n.fest_kiste(Vector3((x0 + x1) * 0.5, SOCKEL * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, SOCKEL, z1 - z0))
	else:
		var breit := _wand_setzen(n, x0, z0, x1, z1, offen[0])
		_sockel_fest(n, breit, x1 - x0 if offen[0] % 2 else z1 - z0, _feld_mitte(breit, offen[1]))
		_setze_basis(n, Transform3D())
	_aufbauten(n, x0 + ein, z0 + ein, x1 - ein, z1 - ein, hoehe, rng)


## Mitte des Schaufensters i (am Rand steht ein breiterer Pfeiler)
static func _feld_mitte(breit: float, i: int) -> float:
	var zahl := maxi(1, int(round(breit / 6.0)))
	var feld := breit / zahl
	return (i + 0.5) * feld + (0.2 if i == 0 else 0.0) - (0.2 if i == zahl - 1 else 0.0)


## Welches Feld dieser Wand wird der begehbare Laden? -1 = keines passt
static func _laden_feld(breit: float, eingang: bool, laden: int) -> int:
	var zahl := maxi(1, int(round(breit / 6.0)))
	var gut := []
	for i in zahl:
		var m := _feld_mitte(breit, i)
		if m > LI.HALB + 0.3 and m < breit - LI.HALB - 0.3 and not (eingang and i == zahl / 2):
			gut.append(i)
	return gut[posmod(laden * 7, gut.size())] if not gut.is_empty() else -1


## Fester Sockel mit Hohlraum fuer den Laden (Wand-Koordinaten), D = Tiefe des Hauses, m = Mitte des Ladens
static func _sockel_fest(n: RefCounted, breit: float, D: float, m: float) -> void:
	var a := m - LI.HALB + 0.1
	var b := m + LI.HALB - 0.1
	var t := -TIEF - LI.TIEFE
	var h := LI.BODEN + LI.HOCH
	var f := -TIEF + LI.F
	var tuer: Array = LI.TUER
	for q: Array in [[0.0, a, 0.0, SOCKEL, -D, 0.0], [b, breit, 0.0, SOCKEL, -D, 0.0], [a, b, 0.0, SOCKEL, -D, t], [a, b, h, SOCKEL, t, 0.0],
			[a, b, -0.4, LI.BODEN, t, 0.0], [a, m + tuer[0], 0.0, h, f, 0.0], [m + tuer[1], b, 0.0, h, f, 0.0],
			[m + tuer[0], m + tuer[1], LI.BODEN + tuer[2], h, f, 0.0]]:
		n.fest_kiste(Vector3((q[0] + q[1]) * 0.5, (q[2] + q[3]) * 0.5, (q[4] + q[5]) * 0.5), Vector3(q[1] - q[0], q[3] - q[2], q[5] - q[4]))


## Front des begehbaren Ladens zwischen den Pfeilern a..b: Schaufenster, Tuerloch, Schild. Die Tuer haengt kern/haeuser.gd ein.
static func _laden_front(n: RefCounted, a: float, b: float, m: float, stein: Color, art: String, zufall: float) -> void:
	var klein: RefCounted = n.fuer_klein()
	var ton: Color = {"stadt_baeckerei": Color(0.55, 0.32, 0.15), "stadt_cafe": Color(0.14, 0.32, 0.27), "stadt_pizza": Color(0.62, 0.12, 0.1),
		"stadt_buecher": Color(0.36, 0.2, 0.12), "stadt_schuhe": Color(0.13, 0.23, 0.48), "stadt_frisoer": Color(0.14, 0.38, 0.4)}[art]
	var t0: float = m + LI.TUER[0]
	var t1: float = m + LI.TUER[1]
	var oben: float = LI.BODEN + LI.TUER[2]
	var z := -TIEF
	_k(n, a, t0 - 0.1, 0.0, 0.55, z, -0.05, stein.lightened(0.1))
	n.scheibe(a, t0 - 0.1, 0.55, 3.75, z + 0.02, zufall)
	# Rahmen in Ladenfarbe: um die Tuer und ueber alles
	_k(n, t0 - 0.12, t0, 0.0, 3.75, z - 0.02, z + 0.12, ton, Netz.GLATT, Netz.LACK)
	_k(n, t1, b, 0.0, 3.75, z - 0.02, z + 0.12, ton, Netz.GLATT, Netz.LACK)
	_k(n, t0, t1, oben, 3.75, z - 0.02, z + 0.1, ton.darkened(0.2), Netz.GLATT, Netz.LACK)
	_k(n, a, b, 3.75, 4.7, z - 0.02, z + 0.22, ton, Netz.GLATT, Netz.LACK)
	_k(n, t0, t1, 0.0, LI.BODEN - 0.005, z - 0.01, 0.03, stein.lightened(0.25))
	for q: Array in [[t0, t0 + 0.04, LI.BODEN, oben], [t1 - 0.04, t1, LI.BODEN, oben], [t0 + 0.04, t1 - 0.04, oben - 0.04, oben]]:
		_k(n, q[0], q[1], q[2], q[3], z - 0.034, z - 0.024, METALL)
	if not Innen.BEGEHBAR:
		_f(n, t0, t1, 0.0, oben, z - 0.13, Color(0.16, 0.14, 0.12))
		Innen.zu(n, Transform3D(Basis(), Vector3(t0, LI.BODEN + 0.01, z)), func(): LI.blatt(art, LI.TUER[1] - LI.TUER[0], LI.TUER[2] - 0.01, n))
	else:
		# dunkle Rueckwand ganz hinten: von weitem, wenn der Laden noch nicht steht
		_f(n, m - LI.HALB, m + LI.HALB, 0.0, 4.2, z - LI.TIEFE - 0.06, Color(0.16, 0.14, 0.12))
	for x: float in [a, (a + t0) * 0.5 - 0.09, t0 - 0.2]:
		_f(klein, x, x + 0.08, 0.55, 3.75, z + 0.06, METALL, Netz.GLATT, Netz.METALL)
	Schrift.schreibe(n, Vector3(m, 4.23, z + 0.25), LI.HAEUSER[art][0], 0.52, Color(1.0, 0.9, 0.66), Netz.NEON)
	# Lichtleiste unter dem Schild
	_k(n, a + 0.1, b - 0.1, 3.7, 3.75, z + 0.13, z + 0.2, Color(1.0, 0.86, 0.6), Netz.GLATT, Netz.LEUCHT)
	if Innen.BEGEHBAR:
		n.tueren.append([n.basis * Transform3D(Basis(), Vector3(m, LI.BODEN, z)), art, 1.0])


static func _setze_basis(n: RefCounted, t: Transform3D) -> void:
	n.basis = t
	if n.klein != null:
		n.klein.basis = t


## Stellt das Netz auf Wand i (0 = +z, 1 = +x, 2 = -z, 3 = -x) und gibt ihre Breite zurueck.
static func _wand_setzen(n: RefCounted, x0: float, z0: float, x1: float, z1: float, i: int) -> float:
	var ecken := [Vector3(x0, 0, z1), Vector3(x1, 0, z1), Vector3(x1, 0, z0), Vector3(x0, 0, z0)]
	var a: Vector3 = ecken[i]
	var d: Vector3 = ecken[(i + 1) % 4] - a
	var x := d.normalized()
	_setze_basis(n, Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), a))
	return d.length()


## Linkes Ende eines Bandes: steht es um die Ecke ueber (frei) oder endet es kurz vor dem Nachbarhaus?
static func _ende(vor: float, haus: bool) -> float:
	return 0.03 if haus else -vor


## Kiste in Wand-Koordinaten: von..bis in x und y, z von z0 bis z1.
static func _k(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.BETON, art := Netz.MATT) -> void:
	n.kiste(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0), farbe, schicht, art, 0.0)


## Senkrechte Flaeche parallel zur Wand bei Tiefe z.
static func _f(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	n.platte(Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z), farbe, schicht, art)


static func _erdgeschoss(n: RefCounted, breit: float, farbe: Color, s: Dictionary, eingang: bool, rng: RandomNumberGenerator, links_haus: bool, rechts_haus: bool, offen: int, art: String) -> void:
	var stein := farbe.darkened(0.45)
	var klein: RefCounted = n.fuer_klein()
	var zahl := maxi(1, int(round(breit / 6.0)))
	var feld := breit / zahl
	var tuer := zahl / 2 if eingang else (rng.randi() % zahl if rng.randf() < 0.4 else -1)
	var markise := Color.html(MARKISEN[rng.randi() % MARKISEN.size()])
	var mit_markise := rng.randf() < 0.45
	# Sturz ueber allem und das Gurtgesims darueber
	_k(n, _ende(0.1, links_haus), breit - _ende(0.1, rechts_haus), 4.7, SOCKEL, -TIEF, 0.1, stein)
	_k(n, _ende(0.3, links_haus), breit - _ende(0.3, rechts_haus), SOCKEL - 0.15, SOCKEL + 0.35, -0.1, 0.35, farbe.lightened(0.15))
	for i in zahl + 1:
		var x := clampf(i * feld - 0.4, 0.0, breit - 0.8)
		_k(n, maxf(x, 0.03), minf(x + 0.8, breit - 0.03), 0.0, 4.75, -TIEF, 0.1, stein)
		# Sockelstein und Kapitell
		var x_von := maxf(x - 0.06, _ende(0.06, links_haus))
		var x_bis := minf(x + 0.86, breit - _ende(0.06, rechts_haus))
		_k(klein, x_von, x_bis, 0.0, 0.5, -0.1, 0.18, stein.darkened(0.2))
		_k(klein, x_von, x_bis, 4.4, 4.64, -0.1, 0.18, farbe)
	for i in zahl:
		var a := i * feld + (0.8 if i == 0 else 0.4)
		var b := (i + 1) * feld - (0.8 if i == zahl - 1 else 0.4)
		if i == tuer:
			if i != offen:
				_tuer(n, a, b, farbe, eingang)
				continue
		if i == offen:
			# rng genauso weiterdrehen wie sonst: der Rest der Stadt bleibt gleich
			_laden_front(n, a, b, (a + b) * 0.5, stein, art, rng.randf())
			rng.randi()
			continue
		_k(n, a, b, 0.0, 0.55, -TIEF, -0.05, stein.lightened(0.1))
		n.scheibe(a, b, 0.55, 4.7, -TIEF + 0.02, rng.randf())
		# Rahmen
		var m := (a + b) * 0.5
		for x in [a, m - 0.04, b - 0.08]:
			_f(klein, x, x + 0.08, 0.55, 4.7, -TIEF + 0.06, METALL, Netz.GLATT, Netz.METALL)
		_k(klein, a, b, 3.35, 3.45, -TIEF, -TIEF + 0.09, METALL, Netz.GLATT, Netz.METALL)
		if mit_markise:
			n.fest_huelle(Vector3(m, 3.35, 0.5), Vector3(b - a, 1.2, 1.05))
			var o := Vector3(a, 3.9, -TIEF + 0.1)
			var p := Vector3(b, 3.9, -TIEF + 0.1)
			var q := Vector3(b, 3.1, 1.0)
			var r := Vector3(a, 3.1, 1.0)
			n.platte(r, q, p, o, markise, Netz.GLATT)
			var u := Vector3(0, -0.12, 0)
			n.fest_dach([o, p, q, r, o + u, p + u, q + u, r + u])
			n.platte(o, p, q, r, markise.darkened(0.45), Netz.GLATT)
			_f(n, a, b, 2.78, 3.1, 1.0, markise.darkened(0.15))
			Schrift.schreibe(klein, Vector3(m, 2.94, 1.03), LAEDEN[rng.randi() % LAEDEN.size()], 0.22, Color(0.96, 0.93, 0.82), Netz.MATT)
		else:
			_k(klein, m - 1.6, m + 1.6, 3.85, 4.55, -TIEF + 0.02, -TIEF + 0.12, markise)
			Schrift.schreibe(klein, Vector3(m, 4.2, -TIEF + 0.14), LAEDEN[rng.randi() % LAEDEN.size()], 0.36, Color(0.96, 0.93, 0.82), Netz.MATT)


static func _tuer(n: RefCounted, a: float, b: float, farbe: Color, haupt: bool) -> void:
	var klein: RefCounted = n.fuer_klein()
	var m := (a + b) * 0.5
	var halb := minf((b - a) * 0.5, 1.6 if haupt else 0.8)
	var z := -TIEF - 0.25
	var holz := farbe.darkened(0.65)
	# Laibung: Seitenwaende und Decke der Nische
	_k(n, a, m - halb, 0.0, 4.7, z - 0.1, -0.05, farbe.darkened(0.35))
	_k(n, m + halb, b, 0.0, 4.7, z - 0.1, -0.05, farbe.darkened(0.35))
	_k(n, m - halb, m + halb, 3.2, 4.7, z - 0.1, -TIEF, farbe.darkened(0.25))
	_f(n, m - halb, m + halb, 0.0, 3.2, z, holz, Netz.BLECH)
	for x in ([m - halb * 0.5, m + halb * 0.5] if haupt else [m]):
		var w := halb * (0.36 if haupt else 0.6)
		n.scheibe(x - w, x + w, 0.35, 2.6, z + 0.03, fposmod(x * 0.137, 1.0))
		_k(klein, x - 0.04 + (w - 0.12) * signf(m - x), x + 0.04 + (w - 0.12) * signf(m - x), 1.0, 1.5, z + 0.03, z + 0.1, Color(0.75, 0.65, 0.4), Netz.GLATT, Netz.METALL)
	if haupt:
		# Vordach mit Zugstangen und Lampen
		n.fest_huelle(Vector3(m, 3.5, 0.85), Vector3(halb * 2.0 + 0.8, 0.4, 1.7))
		_k(n, m - halb - 0.4, m + halb + 0.4, 3.35, 3.6, -0.3, 1.7, METALL, Netz.BLECH)
		n.fest_kiste(Vector3(m, 3.475, 0.85), Vector3(halb * 2.0 + 0.8, 0.25, 1.7))
		for x in [m - halb, m + halb]:
			klein.schlauch([Vector3(x, 3.6, 1.5), Vector3(x, 4.65, 0.1)], 0.025, METALL, Netz.METALL)
		for x in [m - 0.9, m + 0.9]:
			_k(klein, x - 0.15, x + 0.15, 3.29, 3.36, 0.5, 0.8, Color(1.0, 0.86, 0.55), Netz.GLATT, Netz.LEUCHT)


## Erdgeschoss zur Gasse: Mauer mit Nischen, Stahltueren, Rolltoren und Rohren.
static func _rueckwand(n: RefCounted, breit: float, rng: RandomNumberGenerator) -> void:
	var farbe := Color.html(["#8a5443", "#74483c", "#93705a", "#817a72"][rng.randi() % 4])
	var klein: RefCounted = n.fuer_klein()
	_f(n, 0.0, breit, 0.0, SOCKEL, 0.0, farbe, Netz.ZIEGEL)
	var x := rng.randf_range(1.5, 4.0)
	var tor := true
	while x < breit - 5.0:
		var w := 3.6 if tor else 1.1
		var h := 3.8 if tor else 2.3
		var ton := Color(0.42, 0.43, 0.44) if tor else Color(0.2, 0.24, 0.27)
		_f(n, x, x + w, 0.0, h, 0.02, ton, Netz.BLECH)
		# Rahmen und Sturz stehen vor: die Tuer wirkt eingelassen
		_k(n, x - 0.25, x, 0.0, h, 0.0, 0.22, farbe.darkened(0.2), Netz.ZIEGEL)
		_k(n, x + w, x + w + 0.25, 0.0, h, 0.0, 0.22, farbe.darkened(0.2), Netz.ZIEGEL)
		_k(n, x - 0.25, x + w + 0.25, h, h + 0.3, 0.0, 0.26, Color(0.55, 0.53, 0.5))
		x += w + rng.randf_range(4.0, 9.0)
		tor = not tor
	var r := 0.6
	while r < breit:
		klein.schlauch([Vector3(r, 0.0, 0.12), Vector3(r, SOCKEL, 0.12)], 0.07, Color(0.3, 0.3, 0.32), Netz.METALL)
		r += rng.randf_range(9.0, 17.0)


## Was an den oberen Waenden vorsteht: Gesimse, Pfeiler, Rippen, Fensterbaenke, Balkone.
static func _zierde(n: RefCounted, breit: float, unten: float, oben: float, farbe: Color, s: Dictionary, strasse: bool, links_haus: bool, rechts_haus: bool) -> void:
	var m: int = s.muster
	var achse: float = ACHSE[m]
	var zahl := int(floor((breit - 1.2) / achse))
	var start := (breit - zahl * achse) * 0.5
	var klein: RefCounted = n.fuer_klein()
	var hell := farbe.lightened(0.18)
	var etagen := int(round((oben - unten) / STOCK))
	# Pfeiler und Rippen beginnen ueber dem Gurtgesims
	var fuss := unten + (0.37 if unten < SOCKEL + 0.1 else 0.0)
	# Traufgesims
	_k(n, _ende(0.45, links_haus), breit - _ende(0.45, rechts_haus), oben - 0.35, oben + 0.3, -0.1, 0.45, hell)
	if s.has("simse"):
		for e in range(int(s.simse), etagen, int(s.simse)):
			_k(n, _ende(0.2, links_haus), breit - _ende(0.2, rechts_haus), unten + e * STOCK - 0.15, unten + e * STOCK + 0.1, -0.1, 0.22, hell)
	if s.has("pfeiler"):
		var w: float = s.pfeiler
		for i in zahl + 1:
			var x := start + i * achse
			_k(n, x - w * 0.5, x + w * 0.5, fuss, oben + (0.9 if m == 1 else 0.18), -0.1, 0.2, farbe.lightened(0.06), s.schicht)
	if s.has("stege"):
		for i in zahl + 1:
			var x := start + i * achse
			_k(klein, x - 0.05, x + 0.05, fuss, oben, 0.0, float(s.stege), farbe.lightened(0.1), Netz.GLATT, Netz.METALL)
	# echte Fensterbaenke und Stuerze in den unteren Stockwerken
	if strasse and m != 2 and m != 3 and m != 6:
		var rand: float = (1.0 - float(BREIT[m])) * 0.5 * achse
		for e in mini(etagen, 3):
			var y := unten + e * STOCK
			for i in zahl:
				var x := start + i * achse
				_k(klein, x + rand - 0.08, x + achse - rand + 0.08, y + STOCK * UNTEN[m] - 0.14, y + STOCK * UNTEN[m], -0.05, 0.16, hell)
				_k(klein, x + rand - 0.05, x + achse - rand + 0.05, y + STOCK * OBEN[m], y + STOCK * OBEN[m] + 0.16, -0.05, 0.09, hell)
	if s.get("balkone", false) and strasse and zahl >= 3:
		for i in range(1, zahl - 1, 3 if m == 4 else 2):
			var x := start + i * achse
			var bis := unten + (mini(etagen, 14) - 1) * STOCK + STOCK * UNTEN[m] + 1.0
			if etagen > 1:
				var von := unten + STOCK * (1.0 + UNTEN[m]) - 0.2
				n.fest_huelle(Vector3(x + achse * 0.5, (von + bis) * 0.5, 0.55), Vector3(achse, bis - von, 1.1))
			for e in range(1, mini(etagen, 14)):
				var y := unten + e * STOCK + STOCK * UNTEN[m]
				_k(n, x + 0.1, x + achse - 0.1, y - 0.18, y, 0.0, 1.1, hell)
				n.fest_teil(x + 0.1, x + achse - 0.1, y - 0.18, y, 0.0, 1.1)
				n.fest_teil(x + 0.12, x + achse - 0.12, y, y + 1.04, 1.0, 1.07)
				for g: float in [x + 0.12, x + achse - 0.18]:
					n.fest_teil(g, g + 0.06, y, y + 1.04, 0.0, 1.0)
				_k(klein, x + 0.12, x + achse - 0.12, y + 0.98, y + 1.04, 1.0, 1.07, METALL, Netz.GLATT, Netz.METALL)
				for g in [x + 0.12, x + achse - 0.18]:
					_k(klein, g, g + 0.06, y + 0.98, y + 1.04, 0.0, 1.0, METALL, Netz.GLATT, Netz.METALL)
				# Staebe rundum, von allen Seiten zu sehen
				var staebe := maxi(3, roundi((achse - 0.3) / 0.36))
				for q in staebe + 1:
					var p := lerpf(x + 0.12, x + achse - 0.16, float(q) / staebe)
					var d := 0.05 if q == 0 or q == staebe else 0.028
					_k(klein, p, p + d, y - 0.02, y + 1.0, 1.02, 1.02 + d, METALL, Netz.GLATT, Netz.METALL)
				for g in [x + 0.135, x + achse - 0.165]:
					for q in 2:
						_k(klein, g, g + 0.028, y - 0.02, y + 1.0, 0.32 + q * 0.34, 0.348 + q * 0.34, METALL, Netz.GLATT, Netz.METALL)


## Feuerleiter: Podeste mit Gelaender, schraege Treppen, unten eine Leiter.
static func _feuerleiter(n: RefCounted, breit: float, oben: float, m: int, rng: RandomNumberGenerator) -> void:
	var achse: float = ACHSE[m]
	var zahl := int(floor((breit - 1.2) / achse))
	var start := (breit - zahl * achse) * 0.5
	var w := 4.0
	if breit < w + 2.0:
		return
	var x := start + rng.randi_range(0, maxi(0, zahl - 2)) * achse
	x = clampf(x, 0.6, breit - w - 0.6)
	var klein: RefCounted = n.fuer_klein()
	var eisen := Color(0.13, 0.13, 0.15) if rng.randf() < 0.7 else Color(0.36, 0.15, 0.11)
	var etagen := int((oben - SOCKEL) / STOCK)
	for e in mini(etagen, 15):
		var y := SOCKEL + e * STOCK + STOCK * UNTEN[m] - 0.1
		_k(n, x, x + w, y - 0.07, y, 0.0, 1.15, eisen, Netz.BLECH)
		n.fest_teil(x, x + w, y - 0.07, y, 0.0, 1.15)
		n.fest_teil(x, x + w, y, y + 1.06, 1.09, 1.15)
		_k(klein, x, x + w, y + 1.0, y + 1.06, 1.09, 1.15, eisen, Netz.GLATT, Netz.METALL)
		var p := x
		while p <= x + w:
			_k(klein, p, p + 0.04, y, y + 1.0, 1.1, 1.14, eisen, Netz.GLATT, Netz.METALL)
			p += w / 5.0 - 0.005
		if e + 1 < mini(etagen, 15):
			# Treppe zum naechsten Podest, abwechselnd hin und her
			var links := e % 2 == 0
			var von := Vector3(x + (0.5 if links else w - 0.5), y, 0.75)
			var bis := Vector3(x + (w - 0.9 if links else 0.9), y + STOCK, 0.75)
			for z in [-0.3, 0.3]:
				klein.schlauch([von + Vector3(0, 0, z), bis + Vector3(0, 0, z)], 0.045, eisen, Netz.METALL)
			for t in range(1, 8):
				var q := von.lerp(bis, t / 8.0)
				_k(klein, q.x - 0.13, q.x + 0.13, q.y - 0.02, q.y + 0.02, 0.45, 1.05, eisen, Netz.GLATT, Netz.METALL)
	# Leiter nach unten, endet ueber Kopfhoehe
	var fuss := SOCKEL + STOCK * UNTEN[m] - 0.1
	var ende := fuss + (mini(etagen, 15) - 1) * STOCK + 1.0
	n.fest_huelle(Vector3(x + w * 0.5, (3.0 + ende) * 0.5, 0.58), Vector3(w, ende - 3.0, 1.16))
	for lx in [x + 0.5, x + 1.0]:
		n.schlauch([Vector3(lx, 3.0, 1.05), Vector3(lx, fuss, 1.05)], 0.035, eisen, Netz.METALL)
	var y2 := 3.2
	while y2 < fuss:
		_k(klein, x + 0.5, x + 1.0, y2, y2 + 0.035, 1.03, 1.07, eisen, Netz.GLATT, Netz.METALL)
		y2 += 0.35


## Flaches Dach mit hochgezogenem Rand.
static func _dachflaeche(n: RefCounted, x0: float, z0: float, x1: float, z1: float, y: float, farbe: Color) -> void:
	n.platte(Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y, z0), Vector3(x0, y, z0), Color(0.36, 0.35, 0.34), Netz.DACH)
	var r := farbe.darkened(0.1)
	for k in [[x0, z0, x1, z0 + 0.3], [x0, z1 - 0.3, x1, z1], [x0, z0 + 0.3, x0 + 0.3, z1 - 0.3], [x1 - 0.3, z0 + 0.3, x1, z1 - 0.3]]:
		_k(n, k[0], k[2], y, y + 0.95, k[1], k[3], r)
		n.fest_duenn(Vector3((k[0] + k[2]) * 0.5, y + 0.48, (k[1] + k[3]) * 0.5), Vector3(k[2] - k[0], 0.96, k[3] - k[1]))


## Treppenhaus, Klimageraete, Rohre, Wassertank oder Antennen.
static func _aufbauten(n: RefCounted, x0: float, z0: float, x1: float, z1: float, y: float, rng: RandomNumberGenerator) -> void:
	var bx := x1 - x0
	var bz := z1 - z0
	var m := Vector3((x0 + x1) * 0.5, y, (z0 + z1) * 0.5)
	var grau := Color(0.55, 0.56, 0.57)
	var haus := Vector3(bx * 0.25, rng.randf_range(3.0, 4.5), bz * 0.2)
	n.kiste(m + Vector3(-bx * 0.18, haus.y * 0.5, -bz * 0.2), haus, Color(0.5, 0.46, 0.42), Netz.ZIEGEL, Netz.MATT, 0.0, 0.0, true)
	for i in rng.randi_range(3, 6):
		var p := m + Vector3(rng.randf_range(-0.38, 0.38) * bx, 0.6, rng.randf_range(0.02, 0.38) * bz)
		n.kiste(p, Vector3(1.8, 1.2, 1.4), grau, Netz.BLECH, Netz.MATT, 0.0)
		n.fest_duenn(p, Vector3(1.8, 1.2, 1.4))
		n.rolle(p + Vector3(0, 0.6, 0), 0.5, 0.45, 0.2, METALL, Netz.GLATT, Netz.METALL, 8)
	if rng.randf() < 0.55:
		# Wassertank aus Holz auf Stahlbeinen
		var p := m + Vector3(bx * 0.22, 0, -bz * 0.22)
		for dx in [-1.3, 1.3]:
			for dz in [-1.3, 1.3]:
				n.schlauch([p + Vector3(dx, 0, dz), p + Vector3(dx, 3.2, dz)], 0.11, METALL, Netz.METALL)
		n.fest_kiste(p + Vector3(0, 5.0, 0), Vector3(3.8, 3.6, 3.8))
		n.rolle(p + Vector3(0, 3.2, 0), 2.1, 2.1, 3.4, Color(0.47, 0.32, 0.22), Netz.PUTZ, Netz.MATT, 12)
		for h in [3.5, 4.9, 6.3]:
			n.rolle(p + Vector3(0, h, 0), 2.14, 2.14, 0.12, METALL, Netz.GLATT, Netz.METALL, 12)
		n.rolle(p + Vector3(0, 6.6, 0), 2.3, 0.05, 1.5, Color(0.25, 0.26, 0.28), Netz.BLECH, Netz.MATT, 12)
	else:
		var hoch := rng.randf_range(8.0, 22.0)
		var p := m + Vector3(bx * 0.2, 0, -bz * 0.2)
		n.fest_duenn(p + Vector3(0, hoch * 0.5, 0), Vector3(0.4, hoch, 0.4))
		n.rolle(p, 0.35, 0.08, hoch, Color(0.75, 0.75, 0.77), Netz.GLATT, Netz.METALL, 6)
		n.kiste(p + Vector3(0, hoch * 0.7, 0), Vector3(2.4, 0.1, 0.1), grau, Netz.GLATT, Netz.METALL, 0.0)
