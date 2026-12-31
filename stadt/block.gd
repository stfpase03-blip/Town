extends RefCounted
## Baut eine Zelle: Strassen, Gehwege, Hintergasse, Hochhaeuser.
## Laeuft im Nebenfaden: nur rechnen, keine Knoten anfassen.

const Plan := preload("res://stadt/plan.gd")
const Netz := preload("res://bau/netz.gd")
const Hochhaus := preload("res://stadt/hochhaus.gd")
const Wohnblock := preload("res://stadt/wohnblock.gd")
const Moebel := preload("res://stadt/moebel.gd")
const Bahn := preload("res://stadt/hochbahn.gd")
const Fluss := preload("res://stadt/fluss.gd")
const Altstadt := preload("res://stadt/altstadt.gd")
const Hafen := preload("res://stadt/hafen.gd")
const Kai := preload("res://stadt/kai.gd")
const Siedlung := preload("res://stadt/siedlung.gd")
const Villen := preload("res://stadt/villen.gd")
const Koloss := preload("res://stadt/koloss.gd")
const Kaskade := preload("res://stadt/kaskade.gd")
const Kueste := preload("res://stadt/kueste.gd")
const Schlucht := preload("res://stadt/schlucht.gd")
const Strand := preload("res://stadt/strand.gd")
const Schrottstrand := preload("res://stadt/schrottstrand.gd")

const ASPHALT := Color(0.34, 0.35, 0.37)
const GASSE := Color(0.29, 0.28, 0.28)
const GEHWEG := Color(0.66, 0.65, 0.62)
const FUGE := Color(0.5, 0.49, 0.47)
const BORD := Color(0.72, 0.71, 0.68)
const WEISS := Color(0.9, 0.9, 0.86)
const GELB := Color(0.93, 0.72, 0.18)


static func baue(z: Vector2i, n: RefCounted) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(z) + 4711
	var m := Plan.mitte(z)
	var h := Plan.BLOCK * 0.5
	var links := m.x - h - Plan.STRASSE
	var oben := m.z - h - Plan.STRASSE
	var rechts_offen := Plan.offen(z + Vector2i(1, 0))
	var unten_offen := Plan.offen(z + Vector2i(0, 1))

	if Plan.viertel(z) == "kueste":
		Kueste.baue(n, z, m, rng)
		return

	# die Altstadt hat ihre eigenen Gassen, nur der Gehweg an der Strasse im Osten gehoert dazu
	if Plan.viertel(z) == "altstadt":
		if Plan.viertel(z + Vector2i(1, 0)) != "altstadt":
			_gehweg(n, m.x + h, m.z - h, m.x + h + Plan.GEHWEG, m.z + h, [true, true, false, false])
			_gehwege_moeblieren(n, z, m, false, rng, [1])
		Altstadt.baue(n, z, m, rng)
		return

	# am Huegel: Schlucht und Meer
	if Plan.viertel(z) in ["schlucht", "strand", "schrott"]:
		_huegel_rand(n, z, m, links, oben, unten_offen)
		match Plan.viertel(z):
			"schlucht": Schlucht.baue(n, z, m, rng)
			"strand": Strand.baue(n, z, m, rng)
			"schrott": Schrottstrand.baue(n, z, m, rng)
		return

	# der Blockbau hat keine Strassen
	if Plan.viertel(z) == "koloss":
		Koloss.baue(n, z, rng)
		return

	# Kai: nur die Strasse im Westen, der Rest ist Ufer und Meer
	if Plan.viertel(z) == "kai":
		unten_offen = Plan.viertel(z + Vector2i(0, 1)) != "kai"
		_kreuzung(n, links, oben)
		_strasse(n, links, m.z - h, true, false, false)
		if unten_offen:
			_kreuzung(n, links, m.z + h)
		_gehweg(n, m.x - h - Plan.GEHWEG, m.z - h, m.x - h, m.z + h, [true, false, false, false])
		_gehwege_moeblieren(n, z, m, false, rng, [3])
		Kai.baue(n, z, m, unten_offen, rng)
		return

	# der Garten in Stufen: nur die Querstrasse oben, unten steht die Stadtmauer
	if Plan.viertel(z) == "kaskade":
		n.basis = Transform3D(Basis(), Vector3(0, Plan.STEIGUNG, 0))
		_kreuzung(n, links, oben)
		_strasse(n, m.x - h, oben, false, false, false)
		_gehweg(n, m.x - h, m.z - h - Plan.GEHWEG, m.x + h, m.z - h, [false, false, true, false])
		n.fest_kiste(Vector3(m.x, -1.0, oben + Plan.STRASSE * 0.5), Vector3(Plan.BLOCK + Plan.STRASSE * 2.0, 2.0, Plan.STRASSE))
		n.basis = Transform3D()
		Kaskade.baue(n, z, rng)
		return

	if Plan.viertel(z) == "siedlung":
		_huegel(n, z, m, links, oben, rechts_offen, unten_offen)
		Siedlung.baue(n, z, m, rng)
		return
	if Plan.viertel(z) == "villen":
		_huegel(n, z, m, links, oben, rechts_offen, false)
		Villen.baue(n, z, m, rng)
		return

	# Kreuzung oben links, Strasse links (laengs Z), Strasse oben (laengs X)
	_kreuzung(n, links, oben)
	_strasse(n, links, m.z - h, true, Plan.offen(z + Vector2i(-1, 0)), false)
	var fluss := Plan.viertel(z) == "fluss"
	if not fluss:
		_strasse(n, m.x - h, oben, false, Plan.offen(z + Vector2i(0, -1)), false)
	elif Plan.BRUECKEN.has(z.y):
		_strasse(n, m.x - h, oben, false, true, true)
	# am Rand der Stadt die abschliessenden Strassen
	if rechts_offen:
		_kreuzung(n, m.x + h, oben)
		_strasse(n, m.x + h, m.z - h, true, false, true)
	if unten_offen:
		_kreuzung(n, links, m.z + h)
		if not fluss:
			_strasse(n, m.x - h, m.z + h, false, false, true)
	if rechts_offen and unten_offen:
		_kreuzung(n, m.x + h, m.z + h)

	if fluss:
		_gehweg(n, m.x - h - Plan.GEHWEG, m.z - h, m.x - h, m.z + h, [true, false, false, false])
		_gehweg(n, m.x + h, m.z - h, m.x + h + Plan.GEHWEG, m.z + h, [false, true, false, false])
		_gehwege_moeblieren(n, z, m, false, rng, [1, 3])
		Fluss.baue(n, z, m, oben, unten_offen, rng)
	else:
		if Plan.viertel(z) == "hafen":
			_ringsum(n, m)
			_gehwege_moeblieren(n, z, m, false, rng)
			Hafen.baue(n, z, m, rng)
		else:
			_grundstueck(n, z, m, rng)
	if z.y == Plan.BAHN_REIHE:
		_hochbahn(n, z, m, links, rechts_offen or Plan.viertel(z + Vector2i(1, 0)) == "kai")


## Strassen am Huegel: Querstrassen eben (Hoehe je Reihe), Laengsstrassen steigen.
static func _huegel(n: RefCounted, z: Vector2i, m: Vector3, links: float, oben: float, rechts_offen: bool, unten_offen: bool) -> void:
	var h := Plan.BLOCK * 0.5
	var s := Plan.STRASSE
	var g := Plan.GEHWEG
	var y := Plan.STEIGUNG * Plan.stufe(z)
	var nord := z.y < 0
	# Hoehe der oberen (-z) und der unteren (+z) Querstrasse: im Norden steigt es nach -z
	var y0 := y + Plan.STEIGUNG if nord else y
	var y1 := y if nord else y + Plan.STEIGUNG
	var a := h + g
	for r: Array in [[y0, oben], [y1, m.z + h]]:
		var erste: bool = r[1] == oben
		n.basis = Transform3D(Basis(), Vector3(0, r[0], 0))
		_gehweg(n, m.x - h, m.z - a if erste else m.z + h, m.x + h, m.z - h if erste else m.z + a, [false, false, erste, not erste])
		if erste or unten_offen:
			_kreuzung(n, links, r[1])
			_strasse(n, m.x - h, r[1], false, erste and Plan.offen(z + Vector2i(0, -1)), not erste)
			# die Kreuzung rechts oben gehoert sonst der Zelle darueber (Fluss)
			if rechts_offen and not (erste and Plan.gibt(z + Vector2i(1, -1))):
				_kreuzung(n, m.x + h, r[1])
			if r[0] > 0.0:
				n.fest_kiste(Vector3(m.x, -1.0, r[1] + s * 0.5), Vector3(Plan.BLOCK + s * 2.0, 2.0, s))
	# die steigenden Strassen links (und am Rand rechts): alles geschert zeichnen, eigene Koerper
	var steil := (y1 - y0) / Plan.BLOCK
	n.basis = Transform3D(Basis(Vector3.RIGHT, Vector3.UP, Vector3(0, steil, 1)), Vector3(0, y0 - steil * (m.z - h), 0))
	var zahl: int = n.kisten.size()
	var links_offen: bool = Plan.viertel(z + Vector2i(-1, 0)) in ["", "koloss", "kaskade", "kueste"]
	_strasse(n, links, m.z - h, true, links_offen, false)
	if rechts_offen:
		_strasse(n, m.x + h, m.z - h, true, false, true)
	_gehweg(n, m.x - a, m.z - h, m.x - h, m.z + h, [true, false, false, false])
	_gehweg(n, m.x + h, m.z - h, m.x + a, m.z + h, [false, true, false, false])
	n.kisten.resize(zahl)
	n.basis = Transform3D()
	var streifen := [[links, m.x - h, 0.0], [m.x - a, m.x - h, Plan.KANTE], [m.x + h, m.x + a, Plan.KANTE]]
	if links_offen:
		streifen.append([links, links + g, Plan.KANTE])
	if rechts_offen:
		streifen += [[m.x + h, m.x + h + s, 0.0], [m.x + h + s - g, m.x + h + s, Plan.KANTE]]
	for t in streifen:
		Siedlung.schraeg(n, t[0], t[1], m.z - h, m.z + h, y0 + t[2], y1 + t[2])


## Spalten am Huegel ohne Grundstueck: nur die steigende Strasse links mit ihren Kreuzungen, dazu die hohe Bruecke.
static func _huegel_rand(n: RefCounted, z: Vector2i, m: Vector3, links: float, oben: float, unten_offen: bool) -> void:
	var h := Plan.BLOCK * 0.5
	var s := Plan.STRASSE
	var g := Plan.GEHWEG
	var schlucht := Plan.viertel(z) == "schlucht"
	var y := Plan.STEIGUNG * Plan.stufe(z)
	var y0 := y + Plan.STEIGUNG if z.y < 0 else y
	var y1 := y if z.y < 0 else y + Plan.STEIGUNG
	for r: Array in [[y0, oben, z.y], [y1, m.z + h, z.y + 1]]:
		if r[1] != oben and (z.y < 0 or not unten_offen):
			continue
		if r[0] == 0.0 and not schlucht:
			continue             # diese Kreuzung gehoert zum Kai
		n.basis = Transform3D(Basis(), Vector3(0, r[0], 0))
		_kreuzung(n, links, r[1])
		if r[0] > 0.0:
			n.fest_kiste(Vector3(links + s * 0.5, -1.0, r[1] + s * 0.5), Vector3(s, 2.0, s))
		if schlucht and Plan.BRUECKEN.has(r[2]):
			_strasse(n, m.x - h, r[1], false, true, true)
	var steil := (y1 - y0) / Plan.BLOCK
	n.basis = Transform3D(Basis(Vector3.RIGHT, Vector3.UP, Vector3(0, steil, 1)), Vector3(0, y0 - steil * (m.z - h), 0))
	var zahl: int = n.kisten.size()
	_strasse(n, links, m.z - h, true, false, false)
	var streifen := [[links, m.x - h, 0.0], [m.x - h - g, m.x - h, Plan.KANTE]]
	_gehweg(n, m.x - h - g, m.z - h, m.x - h, m.z + h, [true, false, false, false])
	if schlucht:
		_gehweg(n, m.x + h, m.z - h, m.x + h + g, m.z + h, [false, true, false, false])
		streifen.append([m.x + h, m.x + h + g, Plan.KANTE])
	n.kisten.resize(zahl)
	n.basis = Transform3D()
	for t in streifen:
		Siedlung.schraeg(n, t[0], t[1], m.z - h, m.z + h, y0 + t[2], y1 + t[2])


static func _hochbahn(n: RefCounted, z: Vector2i, m: Vector3, links: float, rechts_offen: bool) -> void:
	var ende := m.x + Plan.BLOCK * 0.5 + (Plan.STRASSE if rechts_offen else 0.0)
	# Stuetzen: beiderseits der Kreuzung, dann alle 20 m
	var stuetzen: Array = [links + 2.0, links + 22.0]
	for i in range(1, 5):
		stuetzen.append(links + 22.0 + i * 20.0)
	if rechts_offen:
		stuetzen.append(ende - 2.0)
	Bahn.baue(n, links, ende, m.z - Plan.BLOCK * 0.5 - Plan.STRASSE * 0.5, stuetzen, z == Plan.BAHNHOF, m.x)


static func _boden(n: RefCounted, x0: float, z0: float, x1: float, z1: float, y: float, farbe: Color, schicht: int) -> void:
	n.platte(Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y, z0), Vector3(x0, y, z0), farbe, schicht)


## Erhoehter Gehweg mit Kollision. seiten: Bordsteinkanten [-x, +x, -z, +z]
static func _gehweg(n: RefCounted, x0: float, z0: float, x1: float, z1: float, seiten := [false, false, false, false]) -> void:
	var y := Plan.KANTE
	_boden(n, x0, z0, x1, z1, y, GEHWEG, Netz.BETON)
	# Fugen der Betonplatten, quer zur Laufrichtung
	var laengs_z := z1 - z0 > x1 - x0
	var p := (z0 if laengs_z else x0) + 2.0
	while p < (z1 if laengs_z else x1) - 0.5:
		if laengs_z:
			_boden(n, x0, p, x1, p + 0.04, y + 0.01, FUGE, Netz.GLATT)
		else:
			_boden(n, p, z0, p + 0.04, z1, y + 0.01, FUGE, Netz.GLATT)
		p += 2.0
	if seiten[0]:
		n.platte(Vector3(x0, 0, z0), Vector3(x0, 0, z1), Vector3(x0, y, z1), Vector3(x0, y, z0), BORD, Netz.BETON)
	if seiten[1]:
		n.platte(Vector3(x1, 0, z1), Vector3(x1, 0, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), BORD, Netz.BETON)
	if seiten[2]:
		n.platte(Vector3(x1, 0, z0), Vector3(x0, 0, z0), Vector3(x0, y, z0), Vector3(x1, y, z0), BORD, Netz.BETON)
	if seiten[3]:
		n.platte(Vector3(x0, 0, z1), Vector3(x1, 0, z1), Vector3(x1, y, z1), Vector3(x0, y, z1), BORD, Netz.BETON)
	n.fest_kiste(Vector3((x0 + x1) * 0.5, y * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, y, z1 - z0))


## Quadrat STRASSE x STRASSE: Fahrbahnen kreuzen sich, in den Ecken Gehweg.
static func _kreuzung(n: RefCounted, x: float, z: float) -> void:
	var s := Plan.STRASSE
	var g := Plan.GEHWEG
	_boden(n, x, z, x + s, z + s, 0.0, ASPHALT, Netz.ASPHALT)
	_gehweg(n, x, z, x + g, z + g, [false, true, false, true])
	_gehweg(n, x + s - g, z, x + s, z + g, [true, false, false, true])
	_gehweg(n, x, z + s - g, x + g, z + s, [false, true, true, false])
	_gehweg(n, x + s - g, z + s - g, x + s, z + s, [true, false, true, false])


## Strassenstueck zwischen zwei Kreuzungen, BLOCK lang. laengs_z: verlaeuft in Z-Richtung.
## rand_vor / rand_nach: auf dieser Seite gibt es keinen Block, der Gehweg wird hier mitgebaut
## (sonst gehoert er zum Grundstueck der Nachbarzelle und wird dort gebaut).
static func _strasse(n: RefCounted, x: float, z: float, laengs_z: bool, rand_vor: bool, rand_nach: bool) -> void:
	var s := Plan.STRASSE
	var g := Plan.GEHWEG
	var b := Plan.BLOCK
	# Koordinaten: q = quer zur Strasse, l = laengs
	var rechteck := func(q0: float, l0: float, q1: float, l1: float) -> Array:
		return [x + q0, z + l0, x + q1, z + l1] if laengs_z else [x + l0, z + q0, x + l1, z + q1]
	var flach := func(q0: float, l0: float, q1: float, l1: float, y: float, farbe: Color, schicht: int) -> void:
		var r: Array = rechteck.call(q0, l0, q1, l1)
		_boden(n, r[0], r[1], r[2], r[3], y, farbe, schicht)
	# nur zwischen den Gehwegen: unter der Gassen-Einfahrt liegt sonst ein zweiter Boden
	flach.call(g, 0.0, s - g, b, 0.0, ASPHALT, Netz.ASPHALT)
	if rand_vor:
		var r: Array = rechteck.call(0.0, 0.0, g, b)
		_gehweg(n, r[0], r[1], r[2], r[3], [false, true, false, false] if laengs_z else [false, false, false, true])
	if rand_nach:
		var r: Array = rechteck.call(s - g, 0.0, s, b)
		_gehweg(n, r[0], r[1], r[2], r[3], [true, false, false, false] if laengs_z else [false, false, true, false])
	var m := s * 0.5
	# doppelte gelbe Mittellinie
	for v in [-0.22, 0.1]:
		flach.call(m + v, 5.0, m + v + 0.12, b - 5.0, 0.012, GELB, Netz.GLATT)
	# gestrichelte Spurlinien
	for v in [-3.75, 3.75]:
		var l := 7.0
		while l < b - 9.0:
			flach.call(m + v - 0.07, l, m + v + 0.07, l + 3.0, 0.012, WEISS, Netz.GLATT)
			l += 9.0
	# Zebrastreifen und Haltelinien an beiden Enden
	for ende in [0.0, b - 3.4]:
		var q := g + 0.5
		while q < s - g - 0.6:
			flach.call(q, ende + 0.4, q + 0.55, ende + 3.0, 0.014, WEISS, Netz.GLATT)
			q += 1.15
	flach.call(g + 0.2, 4.2, m - 0.3, 4.6, 0.014, WEISS, Netz.GLATT)
	flach.call(m + 0.3, b - 4.6, s - g - 0.2, b - 4.2, 0.014, WEISS, Netz.GLATT)


## Gehweg rings um den Block ohne Gasse.
static func _ringsum(n: RefCounted, m: Vector3) -> void:
	var h := Plan.BLOCK * 0.5
	var a := h + Plan.GEHWEG
	_gehweg(n, m.x - a, m.z - h, m.x - h, m.z + h, [true, false, false, false])
	_gehweg(n, m.x + h, m.z - h, m.x + a, m.z + h, [false, true, false, false])
	_gehweg(n, m.x - h, m.z - a, m.x + h, m.z - h, [false, false, true, false])
	_gehweg(n, m.x - h, m.z + h, m.x + h, m.z + a, [false, false, false, true])


## Gehweg rings um den Block, Hintergasse in der Mitte, links und rechts davon die Haeuser.
static func _grundstueck(n: RefCounted, zelle: Vector2i, m: Vector3, rng: RandomNumberGenerator) -> void:
	var h := Plan.BLOCK * 0.5
	var g := Plan.GEHWEG
	var a := h + g          # Aussenkante des Gehwegs
	var ga := Plan.GASSE * 0.5
	# Gehweg: links und rechts durchgehend, oben und unten von der Gasse unterbrochen
	_gehweg(n, m.x - a, m.z - h, m.x - h, m.z + h, [true, false, false, false])
	_gehweg(n, m.x + h, m.z - h, m.x + a, m.z + h, [false, true, false, false])
	for s in [-1.0, 1.0]:
		var zi: float = m.z + s * h
		var za: float = m.z + s * a
		var z0 := minf(zi, za)
		var z1 := maxf(zi, za)
		_gehweg(n, m.x - h, z0, m.x - ga, z1, [false, true, s < 0, s > 0])
		_gehweg(n, m.x + ga, z0, m.x + h, z1, [true, false, s < 0, s > 0])
		_boden(n, m.x - ga, z0, m.x + ga, z1, 0.0, GASSE, Netz.BETON)
	_boden(n, m.x - ga, m.z - h, m.x + ga, m.z + h, 0.0, GASSE, Netz.BETON)

	var stadt := Plan.viertel(zelle) == "innenstadt"
	_gehwege_moeblieren(n, zelle, m, stadt, rng)
	if not stadt:
		Wohnblock.baue(n, m, zelle, rng)
		return
	Moebel.gasse(n, m, rng)

	# zwei Haelften, jede in 2 oder 3 Haeuser geteilt.
	# In einer Zelle hat jedes Haus einen anderen Stil; Nachbarzellen nehmen
	# eine andere Farbe - so stehen nie zwei gleiche Haeuser nebeneinander.
	var stile: Array = range(Hochhaus.STILE.size())
	for i in range(stile.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: int = stile[i]
		stile[i] = stile[j]
		stile[j] = t
	var ton := posmod(zelle.x, 2) + 2 * posmod(zelle.y, 2)
	var nr := 0
	for seite in [-1.0, 1.0]:
		var x0: float = m.x - h if seite < 0 else m.x + ga
		var x1: float = m.x - ga if seite < 0 else m.x + h
		var anzahl := 2 if rng.randf() < 0.45 else 3
		var teile: Array[float] = []
		var summe := 0.0
		for i in anzahl:
			teile.append(rng.randf_range(0.7, 1.4))
			summe += teile[i]
		var z := m.z - h
		for i in anzahl:
			var lang := Plan.BLOCK * teile[i] / summe
			Hochhaus.baue(n, x0, z, x1, z + lang, rng, 1 if seite < 0 else 3, stile[nr], ton,
				([0] if i < anzahl - 1 else []) + ([2] if i > 0 else []), nr + zelle.x * 2 + zelle.y * 3)
			nr += 1
			z += lang


## Laternen, Baeume, Baenke, Schilder rings um den Block.
static func _gehwege_moeblieren(n: RefCounted, zelle: Vector2i, m: Vector3, stadt: bool, rng: RandomNumberGenerator, seiten := [0, 1, 2, 3]) -> void:
	var a := Plan.BLOCK * 0.5 + Plan.GEHWEG
	for i: int in seiten:
		# Seite 0 = +z, 1 = +x, 2 = -z, 3 = -x (wie bei den Hauswaenden)
		var L := Hochhaus._wand_setzen(n, m.x - a, m.z - a, m.x + a, m.z + a, i)
		var quer_x := i == 0 or i == 2
		# gleiche Strasse = gleicher Name, auch von der anderen Seite
		var reihe := zelle.y + (1 if i == 0 else 0)
		var spalte := zelle.x + (1 if i == 1 else 0)
		var entlang: String = Moebel.STRASSEN_X[posmod(reihe + 2, 7)] if quer_x else Moebel.STRASSEN_Z[posmod(spalte + 2, 7)]
		var quer: String = Moebel.STRASSEN_Z[posmod(zelle.x + (1 if i == 0 else 0) + 2, 7)] if quer_x else Moebel.STRASSEN_X[posmod(zelle.y + (1 if i == 3 else 0) + 2, 7)]
		var frei := Vector2(-10, -9)
		if zelle == Plan.BAHNHOF and i == 2:
			# hier steigt die Bahnhofstreppe auf
			# diese Seite zaehlt von +x nach -x
			frei = Vector2(a + 15.0, a + 38.0)
		if Plan.viertel(zelle) in ["hafen", "kai"]:
			Moebel.hafen_seite(n, L, entlang, quer, rng)
		elif stadt:
			Moebel.stadt_seite(n, L, quer_x, frei, entlang, quer, rng)
		else:
			Moebel.wohn_seite(n, L, quer_x, frei, entlang, quer, rng)
	n.basis = Transform3D()
	n.klein.basis = Transform3D()
