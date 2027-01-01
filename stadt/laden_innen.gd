extends RefCounted
## Begehbare Laeden im Erdgeschoss der Hochhaeuser (stadt/hochhaus.gd _laden_front, _sockel_fest): sechs fertige Bausteine (gebacken/innen.bin).
## kern/haeuser.gd stellt sie auf, wenn ich nah bin, wie die Villen. In die Stockwerke darueber kommt man nicht (sein Wunsch).
## Koordinaten: x = 0 Mitte des Schaufensterfeldes, y = 0 Fussboden, z = 0 Wand hinter der Fensternische, innen negativ.
## Zum Ausbauen: neue Art in HAEUSER, NAMEN und baue() eintragen.

const Netz := preload("res://bau/netz.gd")
const Schrift := preload("res://bau/schrift.gd")
const Kram := preload("res://stadt/siedlung_kram.gd")
const Innen := preload("res://stadt/innen.gd")
const VI := preload("res://stadt/villa_innen.gd")

const HALB := 4.5             # halbe Breite des Raums
const TIEFE := 8.5
const HOCH := 3.8
const F := -0.42              # Innenseite der Vorderwand
const BODEN := 0.17           # Fussboden ueber dem Grund (Gehweg = 0,15)
const TUER := [0.7, 2.0, 2.4] # von, bis, Hoehe
const FENSTER := [-2.1, 0.5, 0.4, 3.1]

## Baustein -> [Schild, Leute darin]
const HAEUSER := {"stadt_baeckerei": ["BÄCKEREI", 3], "stadt_cafe": ["CAFE", 4], "stadt_pizza": ["PIZZA", 4],
	"stadt_buecher": ["BÜCHER", 3], "stadt_schuhe": ["SCHUHE", 3], "stadt_frisoer": ["FRISÖR", 4]}

const WEISS := Color(0.88, 0.87, 0.83)
const DUNKEL := Color(0.15, 0.15, 0.16)
const HOLZ := Color(0.5, 0.34, 0.2)
const HELL := Color(0.68, 0.52, 0.34)
const STAHL := Color(0.62, 0.63, 0.65)
const WARM := Color(1.0, 0.86, 0.62)
const KRUSTE := [Color(0.72, 0.44, 0.18), Color(0.58, 0.32, 0.12), Color(0.84, 0.6, 0.28), Color(0.45, 0.25, 0.11)]


static func raeume(_name: String, _s: float) -> Array:
	return [AABB(Vector3(-HALB, -0.3, -TIEFE), Vector3(HALB * 2.0, HOCH + 0.3, TIEFE - 0.1))]


static func tueren(_name: String, _s: float) -> Array:
	return [[Transform3D(Basis(), Vector3(TUER[0], 0.01, 0)), TUER[1] - TUER[0], TUER[2] - 0.01, VI.TUER]]


static func _k(m: Dictionary, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	Innen._k(m.n, x0, x1, y0, y1, z0, z1, farbe, schicht, art)


static func _raum(m: Dictionary, wand: Color, boden: Color, schicht: int, decke: Color, hinten: Color) -> void:
	var n: RefCounted = m.n
	var x := HALB - 0.1
	Innen._wy(n, 0.0, 1.0, -x, x, -TIEFE, F, boden, schicht)
	Innen._wy(n, 0.0, 1.0, TUER[0], TUER[1], F, 0.0, boden.darkened(0.15), schicht)
	Innen._wy(n, HOCH, -1.0, -x, x, -TIEFE, F, decke, Netz.PUTZ)
	Innen._wx(n, -x, 1.0, -TIEFE, F, 0.0, HOCH, wand)
	Innen._wx(n, x, -1.0, -TIEFE, F, 0.0, HOCH, wand)
	Innen._wz(n, -TIEFE, 1.0, -x, x, 0.0, HOCH, hinten)
	for t: Array in Innen.stuecke(-x, x, 0.0, HOCH, [FENSTER, [TUER[0], TUER[1], 0.0, TUER[2]]]):
		if t[1] - t[0] > 0.001 and t[3] - t[2] > 0.001:
			Innen._wz(n, F, -1.0, t[0], t[1], t[2], t[3], wand)
	for q: Array in [FENSTER, [TUER[0], TUER[1], 0.0, TUER[2]]]:
		Innen._wx(n, q[0], 1.0, F, 0.0, q[2], q[3], WEISS)
		Innen._wx(n, q[1], -1.0, F, 0.0, q[2], q[3], WEISS)
		Innen._wy(n, q[3], -1.0, q[0], q[1], F, 0.0, WEISS, Netz.PUTZ)
	Innen._wy(n, FENSTER[2], 1.0, FENSTER[0], FENSTER[1], F, 0.0, WEISS, Netz.PUTZ)
	# Fussleiste
	for s: float in [-1.0, 1.0]:
		_k(m, s * x - 0.03, s * x + 0.03, 0.0, 0.12, -TIEFE, F, wand.darkened(0.5))
	# Fussmatte
	_k(m, 0.75, 1.95, 0.0, 0.025, -1.45, -0.6, Color(0.2, 0.19, 0.18), Netz.STOFF)


## Tresen von x0 bis x1, Mitte z, mit Kasse; dahinter steht jemand
static func _theke(m: Dictionary, x0: float, x1: float, z: float, farbe: Color, platte: Color, kasse: float, schicht := Netz.BRETTER) -> void:
	Innen._m(m, x0, x1, 0.0, 1.0, z - 0.32, z + 0.32, farbe, schicht)
	_k(m, x0 - 0.05, x1 + 0.05, 1.0, 1.06, z - 0.36, z + 0.38, platte, Netz.GLATT, Netz.LACK)
	_k(m, x0 + 0.05, x1 - 0.05, 0.0, 0.1, z + 0.32, z + 0.34, DUNKEL)
	_k(m, kasse - 0.2, kasse + 0.2, 1.06, 1.16, z - 0.2, z + 0.16, DUNKEL)
	_k(m, kasse - 0.17, kasse + 0.17, 1.2, 1.44, z - 0.04, z, DUNKEL.lightened(0.05))
	_k(m, kasse - 0.02, kasse + 0.02, 1.14, 1.24, z - 0.03, z - 0.01, DUNKEL)
	_k(m, kasse - 0.15, kasse + 0.15, 1.22, 1.42, z - 0.046, z - 0.04, Color(0.35, 0.6, 0.8), Netz.GLATT, Netz.LEUCHT)
	m.n.platz("verkauf", Vector3(kasse - 0.1, 0, z - 0.85), 0.0)


## An der Wand (z = 0): offenes Regal, gibt die Hoehen der Bretter zurueck
static func _regal(m: Dictionary, breit: float, hoch: float, faecher: int, holz: Color, tief := 0.4) -> Array:
	var h := breit * 0.5
	Innen._steht(m, -h, h, 0.0, hoch, 0.0, tief)
	_k(m, -h + 0.02, h - 0.02, 0.0, hoch - 0.01, 0.0, 0.03, holz.darkened(0.35), Netz.BRETTER)
	var aus := []
	for i in faecher + 1:
		var y := lerpf(0.1, hoch - 0.04, float(i) / faecher)
		_k(m, -h + 0.02, h - 0.02, y, y + 0.03, 0.03, tief, holz, Netz.BRETTER)
		if i < faecher:
			aus.append(y + 0.035)
	for x: float in [-h, h - 0.04]:
		_k(m, x, x + 0.04, 0.0, hoch, 0.01, tief + 0.02, holz.darkened(0.1), Netz.BRETTER)
	return aus


## Runder Tisch mit zwei Stuehlen links und rechts
static func _tisch(m: Dictionary, x: float, z: float, platte: Color, stoff: Color, sitzt := -1) -> void:
	var n: RefCounted = m.n
	n.rolle(Vector3(x, 0, z), 0.26, 0.24, 0.03, DUNKEL, Netz.GLATT, Netz.METALL, 12)
	n.rolle(Vector3(x, 0.03, z), 0.03, 0.03, 0.69, DUNKEL, Netz.GLATT, Netz.METALL, 6)
	n.rolle(Vector3(x, 0.72, z), 0.4, 0.4, 0.035, platte, Netz.GLATT, Netz.LACK, 18)
	n.fest_duenn(Vector3(x, 0.38, z), Vector3(0.6, 0.76, 0.6))
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		VI._stuhl(m, x + s * 0.72, z, -s * PI * 0.5, stoff, i == sitzt)
		_tasse(n, Vector3(x + s * 0.2, 0.755, z + 0.08))


static func _tasse(n: RefCounted, p: Vector3, farbe := WEISS) -> void:
	n.rolle(p, 0.07, 0.075, 0.012, farbe, Netz.GLATT, Netz.LACK, 10)
	n.rolle(p + Vector3(0, 0.012, 0), 0.028, 0.042, 0.06, farbe, Netz.GLATT, Netz.LACK, 9)
	n.rolle(p + Vector3(0, 0.066, 0), 0.034, 0.034, 0.01, Color(0.26, 0.15, 0.08), Netz.GLATT, Netz.MATT, 8)


## Brote, Broetchen, Baguettes in ein Fach (x0..x1, Hoehe y, Mitte z)
static func _brote(m: Dictionary, x0: float, x1: float, y: float, z: float, art: int) -> void:
	var n: RefCounted = m.n
	var x := x0
	while x < x1:
		var f: Color = KRUSTE[m.rng.randi() % 4]
		match art:
			0:
				n.kugel(Vector3(x + 0.14, y + 0.07, z), Vector3(0.13, 0.085, 0.16), f, Netz.GLATT, Netz.MATT, 9, 6)
				for i in 3:
					_k(m, x + 0.06, x + 0.22, y + 0.148, y + 0.156, z - 0.08 + i * 0.07, z - 0.06 + i * 0.07, f.lightened(0.35))
				x += 0.32
			1:
				for i in 3:
					n.kugel(Vector3(x + 0.07, y + 0.04, z - 0.12 + i * 0.12), Vector3(0.06, 0.045, 0.055), f.lightened(0.15), Netz.GLATT, Netz.MATT, 7, 4)
				x += 0.135
			2:
				n.kugel(Vector3(x + 0.05, y + 0.045, z), Vector3(0.045, 0.045, 0.19), f, Netz.GLATT, Netz.MATT, 7, 5)
				x += 0.115
			3:
				# Kuchen
				var g: Color = [Color(0.9, 0.5, 0.55), Color(0.35, 0.2, 0.13), Color(0.93, 0.85, 0.6), Color(0.75, 0.15, 0.15)][m.rng.randi() % 4]
				n.rolle(Vector3(x + 0.15, y, z), 0.14, 0.14, 0.09, g, Netz.GLATT, Netz.LACK, 14)
				n.rolle(Vector3(x + 0.15, y + 0.09, z), 0.145, 0.13, 0.02, WEISS, Netz.GLATT, Netz.LACK, 14)
				for i in 6:
					n.kugel(Vector3(x + 0.15 + cos(i * 1.047) * 0.1, y + 0.125, z + sin(i * 1.047) * 0.1), Vector3.ONE * 0.018, Color(0.75, 0.08, 0.1), Netz.GLATT, Netz.LACK, 5, 4)
				x += 0.36


## Glasaufsatz auf dem Tresen: Rahmen und Lichtleiste, innen Ware
static func _vitrine(m: Dictionary, x0: float, x1: float, z: float, art: int) -> void:
	for x: float in [x0, x1 - 0.03]:
		for t: float in [-0.24, 0.24]:
			_k(m, x, x + 0.03, 1.06, 1.44, z + t, z + t + 0.03, STAHL, Netz.GLATT, Netz.METALL)
	_k(m, x0 - 0.02, x1 + 0.02, 1.44, 1.47, z - 0.27, z + 0.3, STAHL, Netz.GLATT, Netz.METALL)
	_k(m, x0 + 0.05, x1 - 0.05, 1.41, 1.44, z + 0.18, z + 0.22, WARM, Netz.GLATT, Netz.LEUCHT)
	_k(m, x0 + 0.03, x1 - 0.03, 1.06, 1.08, z - 0.22, z + 0.24, WEISS)
	Innen._f(m.n, x0, x1, 1.0, 1.47, z - 0.3, z + 0.3)
	_brote(m, x0 + 0.08, x1 - 0.32, 1.085, z, art)


## Tafel mit Preisen, an der Wand (z = 0)
static func _tafel(m: Dictionary, x: float, y: float, titel: String, zeilen: Array) -> void:
	_k(m, x - 0.85, x + 0.85, y - 0.55, y + 0.55, 0.0, 0.04, HOLZ, Netz.BRETTER)
	_k(m, x - 0.8, x + 0.8, y - 0.5, y + 0.5, 0.04, 0.045, Color(0.1, 0.12, 0.11))
	Schrift.schreibe(m.n, Vector3(x, y + 0.33, 0.055), titel, 0.16, Color(0.95, 0.8, 0.45), Netz.MATT, 0.008)
	for i in zeilen.size():
		Schrift.schreibe(m.n, Vector3(x, y + 0.08 - i * 0.19, 0.055), zeilen[i], 0.1, WEISS, Netz.MATT, 0.008)


static func baue(name: String) -> Dictionary:
	var m := Innen._neu(960 + HAEUSER.keys().find(name))
	match name:
		"stadt_baeckerei": _baeckerei(m)
		"stadt_cafe": _cafe(m)
		"stadt_pizza": _pizza(m)
		"stadt_buecher": _buecher(m)
		"stadt_schuhe": _schuhe(m)
		"stadt_frisoer": _frisoer(m)
	Kram.setze(m.n, Transform3D())
	return m


static func _licht(m: Dictionary, orte: Array) -> void:
	for i in orte.size():
		VI._spot(m, orte[i][0], orte[i][1], HOCH, true)


static func _baeckerei(m: Dictionary) -> void:
	_raum(m, Color(0.9, 0.82, 0.66), Color(0.72, 0.62, 0.5), Netz.STEINE, WEISS, Color(0.62, 0.36, 0.22))
	_theke(m, -4.3, 2.4, -5.7, HELL, Color(0.88, 0.85, 0.78), 1.7)
	_vitrine(m, -4.1, -1.8, -5.7, 3)
	_vitrine(m, -1.7, 0.9, -5.7, 1)
	var alt := VI._an(m, -1.2, -TIEFE, 0.0)
	var y := _regal(m, 5.6, 2.5, 4, HELL, 0.46)
	for i in y.size():
		_brote(m, -2.7, 2.4, y[i], 0.25, [0, 0, 1, 2][i])
	_tafel(m, -1.4, 3.12, "TÄGLICH FRISCH", ["BRÖTCHEN  BROT  KUCHEN"])
	VI._zurueck(m, alt)
	# Backofen
	alt = VI._an(m, 3.2, -TIEFE, 0.0)
	Innen._m(m, -0.75, 0.75, 0.0, 2.1, 0.0, 0.8, STAHL, Netz.GLATT, Netz.METALL)
	for i in 3:
		_k(m, -0.6, 0.6, 0.3 + i * 0.58, 0.74 + i * 0.58, 0.8, 0.82, DUNKEL, Netz.GLATT, Netz.LACK)
		_k(m, -0.5, 0.5, 0.38 + i * 0.58, 0.64 + i * 0.58, 0.82, 0.825, Color(1.0, 0.55, 0.2), Netz.GLATT, Netz.LEUCHT)
		_k(m, -0.5, 0.5, 0.69 + i * 0.58, 0.72 + i * 0.58, 0.82, 0.87, STAHL, Netz.GLATT, Netz.METALL)
	VI._zurueck(m, alt)
	_tisch(m, -3.0, -1.7, HELL, Color(0.6, 0.3, 0.2), 0)
	_tisch(m, -3.0, -3.4, HELL, Color(0.6, 0.3, 0.2))
	# Brotkoerbe an der rechten Wand
	alt = VI._an(m, 4.4, -3.2, -PI * 0.5)
	y = _regal(m, 2.6, 1.7, 3, HELL, 0.42)
	for i in y.size():
		_brote(m, -1.2, 1.0, y[i], 0.23, [2, 0, 1][i])
	VI._zurueck(m, alt)
	VI._pflanze(m, 3.9, -1.0, 1.4, Color(0.62, 0.36, 0.22))
	m.n.platz("stehen", Vector3(1.4, 0, -4.7), PI)
	m.n.platz("ofen", Vector3(3.2, 1.0, -7.6))
	_licht(m, [[-1.6, -3.0], [1.6, -3.0], [-1.6, -6.9], [2.2, -6.9]])


static func _cafe(m: Dictionary) -> void:
	var n: RefCounted = m.n
	_raum(m, Color(0.3, 0.42, 0.38), Color(0.5, 0.34, 0.2), Netz.BRETTER, WEISS, Color(0.24, 0.33, 0.3))
	_theke(m, -4.3, 1.6, -6.0, HOLZ.darkened(0.25), Color(0.85, 0.83, 0.79), 1.0)
	_vitrine(m, -1.4, 0.5, -6.0, 3)
	# Kaffeemaschine
	_k(m, -3.7, -2.6, 1.06, 1.56, -6.25, -5.8, STAHL, Netz.GLATT, Netz.METALL)
	_k(m, -3.72, -2.58, 1.56, 1.62, -6.3, -5.76, Color(0.6, 0.14, 0.1), Netz.GLATT, Netz.LACK)
	for i in 3:
		n.schlauch([Vector3(-3.45 + i * 0.3, 1.36, -6.25), Vector3(-3.45 + i * 0.3, 1.33, -6.42)], 0.025, DUNKEL, Netz.LACK, 6)
		_tasse(n, Vector3(-3.45 + i * 0.3, 1.62, -6.0), [WEISS, Color(0.6, 0.14, 0.1), WEISS][i])
	var alt := VI._an(m, -1.4, -TIEFE, 0.0)
	var y := _regal(m, 5.4, 2.3, 4, HOLZ, 0.36)
	for i in y.size():
		var x := -2.55
		while x < 2.4:
			if i % 2 == 0:
				n.rolle(Vector3(x + 0.08, y[i], 0.2), 0.07, 0.07, 0.24, [Color(0.6, 0.14, 0.1), DUNKEL, Color(0.75, 0.62, 0.4)][m.rng.randi() % 3], Netz.GLATT, Netz.LACK, 10)
				n.rolle(Vector3(x + 0.08, y[i] + 0.24, 0.2), 0.074, 0.074, 0.03, STAHL, Netz.GLATT, Netz.METALL, 10)
				x += 0.22
			else:
				_tasse(n, Vector3(x + 0.08, y[i], 0.2), WEISS if m.rng.randf() < 0.7 else Color(0.85, 0.6, 0.3))
				x += 0.19
	_tafel(m, -0.9, 3.05, "KAFFEE", ["ESPRESSO  2,20", "CAPPUCCINO  3,40", "KUCHEN  3,80"])
	VI._zurueck(m, alt)
	# Sofaecke links, Tische
	VI._sofa(m, -3.7, -2.5, PI * 0.5, 1.8, Color(0.62, 0.34, 0.18), 1, Color(0.85, 0.7, 0.4))
	VI._tischchen(m, -2.3, -2.5, 0.7, 1.0, HOLZ)
	_tisch(m, 3.2, -2.2, HOLZ, Color(0.2, 0.3, 0.27), 1)
	_tisch(m, 3.2, -4.4, HOLZ, Color(0.2, 0.3, 0.27))
	alt = VI._an(m, 4.4, -3.3, -PI * 0.5)
	VI._bild(m, -0.9, 1.9, 0.9, 1.1, 0)
	VI._bild(m, 0.9, 1.9, 0.9, 1.1, 3)
	VI._zurueck(m, alt)
	VI._pflanze(m, -3.9, -4.6, 1.7)
	VI._pflanze(m, 3.9, -7.9, 1.8, DUNKEL)
	for p: Array in [[-2.3, -2.5, true], [3.2, -2.2, true], [3.2, -4.4, false], [-3.2, -6.0, true], [-0.6, -6.0, false]]:
		VI._haenge(m, Vector3(p[0], 2.1, p[1]), HOCH, p[2])
	n.platz("handy", Vector3(0.9, 0, -5.0), PI)
	n.platz("kaffee", Vector3(-3.1, 1.2, -6.0))
	_licht(m, [[0.6, -3.6]])


static func _pizza(m: Dictionary) -> void:
	var n: RefCounted = m.n
	var rot := Color(0.7, 0.13, 0.1)
	_raum(m, Color(0.88, 0.8, 0.64), Color(0.62, 0.3, 0.18), Netz.STEINE, WEISS, Color(0.6, 0.26, 0.18))
	_theke(m, -4.3, 1.8, -5.4, rot.darkened(0.15), MARMOR, 1.2)
	# Pizzaofen: Kuppel aus Stein mit Feuer
	n.fest_kiste(Vector3(-2.6, 1.1, -7.6), Vector3(2.4, 2.2, 1.8))
	_k(m, -3.8, -1.4, 0.0, 1.0, -8.5, -6.75, Color(0.55, 0.5, 0.44), Netz.STEINE)
	n.kugel(Vector3(-2.6, 1.0, -7.62), Vector3(1.18, 1.25, 0.86), Color(0.72, 0.42, 0.3), Netz.ZIEGEL, Netz.MATT, 18, 12)
	_k(m, -3.15, -2.05, 1.0, 1.72, -7.0, -6.72, Color(0.5, 0.28, 0.2), Netz.ZIEGEL)
	_k(m, -3.0, -2.2, 1.04, 1.56, -6.72, -6.71, Color(0.06, 0.04, 0.03))
	for i in 6:
		var h := 0.1 + 0.12 * absf(sin(i * 2.1))
		n.kugel(Vector3(-2.9 + i * 0.12, 1.06 + h, -6.7), Vector3(0.06, h, 0.02), Color(1.0, 0.45, 0.1) if i % 2 else Color(1.0, 0.72, 0.25), Netz.GLATT, Netz.LEUCHT, 6, 5)
	n.schlauch([Vector3(-2.6, 2.1, -7.7), Vector3(-2.6, HOCH, -7.7)], 0.16, STAHL, Netz.METALL, 10)
	n.platz("kamin", Vector3(-2.6, 1.2, -6.8))
	VI._lampe(m, Vector3(-2.6, 1.6, -6.2))
	# Pizzen auf dem Tresen, Kartons
	for i in 4:
		var p := Vector3(-3.9 + i * 0.62, 1.06, -5.38)
		n.rolle(p, 0.25, 0.25, 0.012, HELL, Netz.BRETTER, Netz.MATT, 16)
		n.rolle(p + Vector3(0, 0.012, 0), 0.22, 0.21, 0.025, KRUSTE[2], Netz.GLATT, Netz.MATT, 16)
		n.rolle(p + Vector3(0, 0.037, 0), 0.185, 0.18, 0.006, Color(0.93, 0.7, 0.28) if i % 2 else rot, Netz.GLATT, Netz.MATT, 16)
		for j in 7:
			var w := j * 2.4
			n.rolle(p + Vector3(cos(w) * (0.05 + 0.016 * j), 0.043, sin(w) * (0.05 + 0.016 * j)), 0.026, 0.026, 0.008, [Color(0.6, 0.1, 0.08), Color(0.2, 0.4, 0.14)][j % 2], Netz.GLATT, Netz.MATT, 7)
	for i in 7:
		_k(m, -1.2, -0.75, 1.06 + i * 0.046, 1.1 + i * 0.046, -5.62, -5.17, WEISS if i % 2 else WEISS.darkened(0.08))
	var alt := VI._an(m, 0.9, -TIEFE, 0.0)
	_tafel(m, 0.0, 2.7, "PIZZA", ["MARGHERITA  8,50", "SALAMI  9,50", "FUNGHI  9,80"])
	var y := _regal(m, 2.6, 1.9, 4, HOLZ, 0.36)
	for i in y.size():
		for j in 14:
			VI._flasche(n, Vector3(-1.16 + j * 0.175, y[i], 0.2), [Color(0.12, 0.22, 0.1), Color(0.6, 0.12, 0.08), Color(0.7, 0.6, 0.2)][(i + j / 4) % 3], WEISS)
	VI._zurueck(m, alt)
	for t: Array in [[-2.9, -1.7, 0], [-2.9, -3.5, -1], [3.2, -2.0, 1], [3.2, -4.0, -1]]:
		_tisch(m, t[0], t[1], rot, HOLZ, t[2])
		n.rolle(Vector3(t[0], 0.755, t[1] - 0.18), 0.03, 0.02, 0.16, Color(0.12, 0.22, 0.1), Netz.GLATT, Netz.LACK, 7)
		n.kugel(Vector3(t[0], 0.93, t[1] - 0.18), Vector3(0.012, 0.03, 0.012), WARM, Netz.GLATT, Netz.LEUCHT, 5, 4)
	alt = VI._an(m, 4.4, -3.0, -PI * 0.5)
	VI._bild(m, 0.0, 1.95, 1.8, 1.1, 3)
	VI._zurueck(m, alt)
	VI._pflanze(m, 3.9, -7.6, 1.7, rot)
	n.platz("stehen", Vector3(0.9, 0, -4.4), PI)
	_licht(m, [[-1.4, -3.2], [2.4, -3.2], [1.0, -6.8]])


static func _buecher(m: Dictionary) -> void:
	var n: RefCounted = m.n
	var holz := Color(0.4, 0.25, 0.14)
	_raum(m, Color(0.78, 0.72, 0.58), Color(0.42, 0.28, 0.17), Netz.BRETTER, WEISS, Color(0.3, 0.2, 0.14))
	var alt := VI._an(m, -0.6, -TIEFE, 0.0)
	VI._buecher(m, 7.4, 3.0, holz)
	VI._zurueck(m, alt)
	alt = VI._an(m, -4.4, -4.6, PI * 0.5)
	VI._buecher(m, 6.4, 3.0, holz)
	VI._zurueck(m, alt)
	alt = VI._an(m, 4.4, -3.4, -PI * 0.5)
	VI._buecher(m, 4.4, 2.4, holz)
	VI._zurueck(m, alt)
	# Regale mitten im Raum, Ruecken an Ruecken
	for s: float in [0.0, PI]:
		alt = VI._an(m, -0.9 + 0.02 * cos(s), -5.4, PI * 0.5 + s)
		VI._buecher(m, 2.6, 1.5, holz.lightened(0.05))
		VI._zurueck(m, alt)
	# Tische mit Stapeln
	for t: Array in [[-1.6, -2.4, 1.7, 0.9]]:
		Innen._m(m, t[0] - t[2] * 0.5, t[0] + t[2] * 0.5, 0.0, 0.72, t[1] - t[3] * 0.5, t[1] + t[3] * 0.5, holz, Netz.BRETTER)
		_k(m, t[0] - t[2] * 0.5 - 0.05, t[0] + t[2] * 0.5 + 0.05, 0.72, 0.76, t[1] - t[3] * 0.5 - 0.05, t[1] + t[3] * 0.5 + 0.05, holz.lightened(0.08), Netz.BRETTER)
		for i in 10:
			var x: float = t[0] - 0.7 + (i % 5) * 0.32
			var z: float = t[1] - 0.32 + (i / 5) * 0.4
			for j in 2 + (i * 7) % 5:
				_k(m, x + 0.006 * (j % 3), x + 0.2 + 0.006 * (j % 3), 0.76 + j * 0.036, 0.794 + j * 0.036, z, z + 0.28, Color.html(["#7a2a24", "#2a4a66", "#d8c8a0", "#3a5a3c", "#c07a2a"][(i + j / 2) % 5]))
	# Kasse, Sessel mit Lampe
	_theke(m, 2.0, 3.7, -6.7, holz, holz.lightened(0.15), 3.1)
	VI._sofa(m, -3.3, -0.95, PI, 0.9, Color(0.24, 0.36, 0.3), 1)
	n.rolle(Vector3(-2.35, 0, -0.85), 0.14, 0.12, 0.03, DUNKEL, Netz.GLATT, Netz.METALL, 10)
	n.rolle(Vector3(-2.35, 0.03, -0.85), 0.015, 0.015, 1.4, Color(0.8, 0.62, 0.26), Netz.GLATT, Netz.METALL, 5)
	n.rolle(Vector3(-2.35, 1.4, -0.85), 0.2, 0.12, 0.24, WARM, Netz.GLATT, Netz.LEUCHT, 12)
	n.fest_duenn(Vector3(-2.35, 0.8, -0.85), Vector3(0.2, 1.6, 0.2))
	# Standuhr
	Innen._m(m, 3.95, 4.38, 0.0, 2.1, -6.2, -5.8, NUSS, Netz.BRETTER)
	alt = VI._an(m, 3.95, -6.0, -PI * 0.5)
	n.rolle(Vector3(0, 1.75, 0.01), 0.15, 0.15, 0.015, WEISS, Netz.GLATT, Netz.LACK, 16, Basis(Vector3.RIGHT, PI * 0.5))
	_k(m, -0.008, 0.008, 1.75, 1.87, 0.03, 0.036, DUNKEL)
	_k(m, 0.0, 0.08, 1.743, 1.757, 0.036, 0.042, DUNKEL)
	_k(m, -0.1, 0.1, 0.5, 1.45, 0.005, 0.012, Color(0.12, 0.08, 0.05))
	n.rolle(Vector3(0.02, 0.8, 0.014), 0.06, 0.06, 0.015, Color(0.8, 0.62, 0.26), Netz.GLATT, Netz.METALL, 12, Basis(Vector3.RIGHT, PI * 0.5))
	VI._zurueck(m, alt)
	n.platz("uhr", Vector3(3.9, 1.5, -6.0))
	n.platz("stehen", Vector3(-3.3, 0, -4.2), -PI * 0.5)
	_licht(m, [[-2.6, -3.6], [1.4, -3.0], [-2.6, -7.0], [2.0, -6.4]])


## Ein Paar Schuhe, Spitze nach +z
static func _paar(m: Dictionary, p: Vector3, farbe: Color, stiefel: bool) -> void:
	for s: float in [-0.055, 0.055]:
		var q := p + Vector3(s, 0, 0)
		_k(m, q.x - 0.04, q.x + 0.04, q.y, q.y + 0.025, q.z - 0.13, q.z + 0.13, WEISS if not stiefel else DUNKEL)
		m.n.kugel(q + Vector3(0, 0.05, 0.05), Vector3(0.04, 0.04, 0.085), farbe, Netz.GLATT, Netz.LACK, 7, 5)
		_k(m, q.x - 0.036, q.x + 0.036, q.y + 0.025, q.y + (0.26 if stiefel else 0.11), q.z - 0.125, q.z - 0.02, farbe)


static func _schuhe(m: Dictionary) -> void:
	var n: RefCounted = m.n
	var bunt := [Color(0.75, 0.12, 0.1), Color(0.1, 0.1, 0.12), Color(0.9, 0.88, 0.82), Color(0.12, 0.28, 0.6), Color(0.5, 0.3, 0.16), Color(0.85, 0.6, 0.12), Color(0.15, 0.45, 0.32)]
	_raum(m, Color(0.85, 0.84, 0.82), Color(0.58, 0.58, 0.6), Netz.BETON, WEISS, Color(0.16, 0.24, 0.42))
	for q: Array in [[-4.4, -4.0, PI * 0.5, 5.6], [4.4, -4.0, -PI * 0.5, 5.6], [-2.2, -8.5, 0.0, 3.6]]:
		var alt := VI._an(m, q[0], q[1], q[2])
		var b: float = q[3]
		var y := _regal(m, b, 2.5, 5, HELL, 0.36)
		for i in y.size():
			var x := -b * 0.5 + 0.18
			while x < b * 0.5 - 0.15:
				if i == 0:
					# Kartons unten
					var f: Color = bunt[m.rng.randi() % 7]
					for j in 3:
						_k(m, x - 0.12, x + 0.16, y[i] + j * 0.125, y[i] + 0.118 + j * 0.125, 0.06, 0.34, f if j % 2 else f.lightened(0.15))
				elif m.rng.randf() < 0.92:
					_paar(m, Vector3(x, y[i], 0.2), bunt[m.rng.randi() % 7], i == 4 and m.rng.randf() < 0.5)
				x += 0.3
		_k(m, -b * 0.5 + 0.05, b * 0.5 - 0.05, 2.5, 2.53, 0.3, 0.34, WARM, Netz.GLATT, Netz.LEUCHT)
		VI._zurueck(m, alt)
	# Baenke zum Anprobieren
	VI._teppich(m, -0.6, -3.4, 3.4, 2.6, Color(0.24, 0.34, 0.55), Color(0.16, 0.24, 0.42))
	for z: float in [-3.0, -3.8]:
		_k(m, -1.7, 0.4, 0.34, 0.43, z - 0.2, z + 0.2, Color(0.6, 0.16, 0.12), Netz.STOFF)
		for x: float in [-1.55, 0.2]:
			_k(m, x, x + 0.05, 0.03, 0.34, z - 0.15, z + 0.15, STAHL, Netz.GLATT, Netz.METALL)
		n.fest_duenn(Vector3(-0.65, 0.22, z), Vector3(2.1, 0.43, 0.4))
	n.platz("sitzen", Vector3(-1.0, 0, -2.99), 0.0)
	_paar(m, Vector3(-0.2, 0.03, -2.45), bunt[0], false)
	_theke(m, 0.6, 2.9, -6.6, DUNKEL.lightened(0.1), HELL, 2.2)
	for i in 3:
		_paar(m, Vector3(0.85 + i * 0.32, 1.06, -6.55), bunt[(i * 3) % 7], false)
	# Spiegel
	var alt := VI._an(m, 1.7, -8.5, 0.0)
	_k(m, -0.5, 0.5, 0.1, 2.3, 0.0, 0.04, HELL, Netz.BRETTER)
	_k(m, -0.45, 0.45, 0.15, 2.25, 0.04, 0.045, Color(0.62, 0.7, 0.74), Netz.GLATT, Netz.METALL)
	VI._zurueck(m, alt)
	n.platz("stehen", Vector3(-3.1, 0, -5.2), -PI * 0.5)
	n.platz("klavier", Vector3(1.0, 3.0, -5.0))
	_licht(m, [[-1.8, -2.4], [1.9, -2.4], [-1.8, -6.2], [1.9, -6.2]])


static func _frisoer(m: Dictionary) -> void:
	var n: RefCounted = m.n
	var rot := Color(0.62, 0.12, 0.12)
	_raum(m, Color(0.82, 0.84, 0.82), Color(0.8, 0.79, 0.76), Netz.STEINE, WEISS, Color(0.2, 0.36, 0.38))
	# drei Plaetze an der linken Wand
	for i in 3:
		var z := -2.2 - i * 1.9
		var alt := VI._an(m, -4.4, z, PI * 0.5)
		Innen._m(m, -0.7, 0.7, 0.72, 0.8, 0.0, 0.42, HOLZ, Netz.BRETTER)
		_k(m, -0.55, 0.55, 1.0, 2.1, 0.0, 0.03, Color(0.8, 0.62, 0.26), Netz.GLATT, Netz.METALL)
		_k(m, -0.51, 0.51, 1.04, 2.06, 0.03, 0.036, Color(0.62, 0.7, 0.74), Netz.GLATT, Netz.METALL)
		for s: float in [-0.64, 0.64]:
			for j in 4:
				n.kugel(Vector3(s, 1.12 + j * 0.28, 0.05), Vector3.ONE * 0.04, WARM, Netz.GLATT, Netz.LEUCHT, 8, 5)
		for j in 5:
			VI._flasche(n, Vector3(-0.6 + j * 0.1, 0.8, 0.14), [rot, WEISS, Color(0.2, 0.5, 0.6)][(i + j) % 3], DUNKEL)
		# Foehn
		n.schlauch([Vector3(0.35, 0.84, 0.3), Vector3(0.55, 0.84, 0.24)], 0.04, DUNKEL, Netz.LACK, 8)
		VI._zurueck(m, alt)
		# Stuhl, Blick zum Spiegel
		alt = VI._an(m, -3.05, z, -PI * 0.5)
		n.rolle(Vector3.ZERO, 0.3, 0.28, 0.04, STAHL, Netz.GLATT, Netz.METALL, 14)
		n.rolle(Vector3(0, 0.04, 0), 0.05, 0.05, 0.28, STAHL, Netz.GLATT, Netz.METALL, 8)
		_k(m, -0.27, 0.27, 0.32, 0.42, -0.28, 0.2, rot, Netz.STOFF)
		_k(m, -0.25, 0.25, 0.42, 1.0, -0.36, -0.28, rot.darkened(0.08), Netz.STOFF)
		for s: float in [-0.31, 0.31]:
			_k(m, s - 0.03, s + 0.03, 0.6, 0.65, -0.3, 0.1, DUNKEL, Netz.GLATT, Netz.LACK)
			_k(m, s - 0.02, s + 0.02, 0.36, 0.6, -0.25, -0.2, STAHL, Netz.GLATT, Netz.METALL)
		n.fest_duenn(Vector3(0, 0.21, -0.04), Vector3(0.6, 0.42, 0.5))
		if i != 1:
			n.platz("sitzen", Vector3.ZERO)
		VI._zurueck(m, alt)
	n.platz("verkauf", Vector3(-2.2, 0, -2.2), -PI * 0.5)
	n.platz("foehn", Vector3(-3.0, 1.4, -2.2))
	# Haare auf dem Boden
	for i in 50:
		var c := Vector3(-3.0 + m.rng.randf_range(-0.7, 1.0), 0.012 + 0.0004 * i, -2.2 - (i % 3) * 1.9 + m.rng.randf_range(-0.6, 0.6))
		var w: float = m.rng.randf() * TAU
		var a := Vector3(cos(w), 0, sin(w)) * 0.05
		var b := Vector3(-a.z, 0, a.x) * 0.16
		n.platte(c - a - b, c + b - a, c + a + b, c + a - b, [Color(0.2, 0.12, 0.07), Color(0.42, 0.28, 0.13), Color(0.08, 0.07, 0.06)][i % 3])
	# Waschbecken hinten
	for x: float in [-3.2, -1.7]:
		Innen._m(m, x - 0.45, x + 0.45, 0.0, 0.85, -8.5, -7.9, DUNKEL.lightened(0.06), Netz.GLATT, Netz.LACK)
		n.rolle(Vector3(x, 0.85, -8.18), 0.16, 0.26, 0.14, WEISS, Netz.GLATT, Netz.LACK, 14)
		n.rolle(Vector3(x, 0.94, -8.18), 0.2, 0.2, 0.01, Color(0.4, 0.55, 0.6), Netz.GLATT, Netz.METALL, 12)
		n.schlauch([Vector3(x, 0.85, -8.44), Vector3(x, 1.2, -8.44), Vector3(x, 1.16, -8.28)], 0.015, STAHL, Netz.METALL)
	var alt := VI._an(m, 1.4, -8.5, 0.0)
	var y := _regal(m, 3.2, 2.2, 4, HOLZ, 0.34)
	for i in y.size():
		for j in 17:
			if (i * 3 + j) % 6 != 0:
				VI._flasche(n, Vector3(-1.44 + j * 0.18, y[i], 0.18), [rot, WEISS, Color(0.2, 0.5, 0.6), Color(0.8, 0.6, 0.2)][(i + j / 3) % 4], WEISS)
	_tafel(m, 0.0, 2.95, "HAARE", ["SCHNEIDEN  24", "FÄRBEN  45"])
	VI._zurueck(m, alt)
	_theke(m, 0.9, 3.0, -6.2, Color(0.2, 0.36, 0.38), MARMOR, 2.4)
	# Warteecke rechts
	VI._sofa(m, 3.7, -3.2, -PI * 0.5, 1.8, DUNKEL.lightened(0.08), 1, rot)
	VI._pflanze(m, 3.9, -1.2, 1.5)
	alt = VI._an(m, 4.4, -3.2, -PI * 0.5)
	VI._bild(m, 0.0, 1.95, 1.6, 1.0, 2)
	VI._zurueck(m, alt)
	_licht(m, [[-2.2, -2.4], [-2.2, -5.4], [2.4, -3.2], [1.9, -7.0]])


const MARMOR := Color(0.86, 0.85, 0.83)
const NUSS := Color(0.3, 0.19, 0.12)


## Ladentuer: Metallrahmen mit Glas (Angel links unten, z nach aussen), Rahmen in der Farbe des Ladens
static func blatt(name: String, breit: float, hoch: float, ziel: RefCounted = null) -> Dictionary:
	var m := Innen._neu(970)
	if ziel:
		m.n = ziel
	var n: RefCounted = m.n
	var f: Color = {"stadt_baeckerei": Color(0.5, 0.3, 0.16), "stadt_cafe": Color(0.16, 0.3, 0.26), "stadt_pizza": Color(0.6, 0.12, 0.1),
		"stadt_buecher": Color(0.34, 0.2, 0.12), "stadt_schuhe": Color(0.14, 0.22, 0.42), "stadt_frisoer": Color(0.16, 0.34, 0.36)}[name]
	for q: Array in [[0.01, 0.13, 0.004, hoch - 0.01], [breit - 0.13, breit - 0.01, 0.004, hoch - 0.01], [0.13, breit - 0.13, 0.004, 0.3], [0.13, breit - 0.13, hoch - 0.14, hoch - 0.01]]:
		_k(m, q[0], q[1], q[2], q[3], -0.1, -0.04, f, Netz.GLATT, Netz.LACK)
	var glas := Color(0.13, 0.2, 0.26)
	n.platte(Vector3(0.13, 0.3, -0.07), Vector3(breit - 0.13, 0.3, -0.07), Vector3(breit - 0.13, hoch - 0.14, -0.07), Vector3(0.13, hoch - 0.14, -0.07), glas, Netz.GLATT, Netz.METALL)
	# Schild "offen" an der Scheibe, von aussen
	if ziel == null:
		_k(m, breit * 0.5 - 0.26, breit * 0.5 + 0.26, 1.5, 1.74, -0.066, -0.05, Color(0.1, 0.1, 0.1))
		Schrift.schreibe(n, Vector3(breit * 0.5, 1.62, -0.04), "OFFEN", 0.12, Color(0.5, 1.0, 0.6), Netz.NEON, 0.008)
	for z: float in [0.02, -0.16]:
		n.schlauch([Vector3(breit - 0.17, 0.95, z), Vector3(breit - 0.17, 1.45, z)], 0.018, STAHL, Netz.METALL, 6)
		for y: float in [1.0, 1.4]:
			n.schlauch([Vector3(breit - 0.17, y, z), Vector3(breit - 0.08, y, -0.045 if z > 0.0 else -0.095)], 0.012, STAHL, Netz.METALL, 5)
	return m


static func alle() -> Dictionary:
	var aus := {}
	for name: String in HAEUSER:
		aus[name] = baue(name)
		aus["blatt_%s_0" % name] = blatt(name, TUER[1] - TUER[0], TUER[2] - 0.01)
	return aus
