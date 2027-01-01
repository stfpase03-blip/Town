extends RefCounted
## Das Armenviertel am Huegel: Plattenbauten in Stufen, dazwischen verwahrloste Hoefe.
## Das Gelaende steht in plan.gd (PROFILE, gelaende): tief = Norden (zur Stadt), hoch = Sueden.
## Alles in Koordinaten der Zelle: x, z ab Mitte des Grundstuecks, y ueber der unteren Strasse der Zelle.
## Fenster malt der Shader (Muster 8): Stockwerke 3 m, Achsen 3 m, waagrechte Fugen bei Vielfachen von 3 m Welthoehe.

const Plan := preload("res://stadt/plan.gd")
const Netz := preload("res://bau/netz.gd")
const Schrift := preload("res://bau/schrift.gd")
const Moebel := preload("res://stadt/moebel.gd")
const Baum := preload("res://stadt/baum.gd")
const Kram := preload("res://stadt/siedlung_kram.gd")
const Innen := preload("res://stadt/innen.gd")

const STOCK := 3.0
const ACHSE := 3.0
const PLATTE := 8               # Fenstermuster
const BETON := Color(0.62, 0.61, 0.57)
const TRIST := ["#a8a49a", "#b8ab90", "#93979a", "#aa9c8c", "#a3a894", "#b5b0a8"]
const AKZENT := ["#7a3b30", "#3f6a72", "#a8823a", "#5a6a48", "#6a4a5c", "#4a5a78"]
const GLAS := Color(0.12, 0.16, 0.19)


## Steigende Flaeche als Koerper (Strasse, Gehweg)
static func schraeg(n: RefCounted, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float) -> void:
	n.fest_dach([Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x0, y1, z1), Vector3(x1, y1, z1),
		Vector3(x0, y0 - 2.0, z0), Vector3(x1, y0 - 2.0, z0), Vector3(x0, y1 - 2.0, z1), Vector3(x1, y1 - 2.0, z1)])


static func baue(n: RefCounted, zelle: Vector2i, m: Vector3, rng: RandomNumberGenerator) -> void:
	var T := Transform3D(Basis(), Vector3(m.x, Plan.STEIGUNG * (zelle.y - Plan.HUEGEL_REIHE), m.z))
	Kram.setze(n, T)
	_boden(n, zelle)
	if not zelle in [Vector2i(0, 3), Vector2i(-2, 4)]:
		_kahl(n, zelle, rng)
	_haufen(n, zelle, rng)
	match zelle:
		Vector2i(-2, 3): _garagen(n, T, rng)
		Vector2i(-1, 3): _hof(n, T, rng)
		Vector2i(0, 3): _zentrum(n, T, rng)
		Vector2i(1, 3): _riegel(n, T, rng)
		Vector2i(2, 3): _terrassen(n, T, rng)
		Vector2i(-2, 4): _schrottplatz(n, T, rng)
		Vector2i(-1, 4): _rohbau(n, T, rng)
		Vector2i(0, 4): _tuerme(n, T, rng)
		Vector2i(1, 4): _lager(n, T, rng)
		Vector2i(2, 4): _gipfel(n, T, rng)
		Vector2i(4, 3): _hafenblick(n, T, rng)
		Vector2i(4, 4): _zwinger(n, T, rng)
	for i in 4:
		_strassenrand(n, zelle, T, i, rng)
	Kram.setze(n, Transform3D())
	n.nimm_mittel()


# ---------------------------------------------------------------- Gelaende

static func _boden(n: RefCounted, zelle: Vector2i) -> void:
	var p: Array = Plan.PROFILE[0 if zelle in Plan.STUFIG else 1]
	var xs := [-50.0, -50.0 + Plan.RANDSTREIFEN, 50.0 - Plan.RANDSTREIFEN, 50.0]
	for j in p.size() - 1:
		for i in 3:
			var e := []
			for q in [[i, j + 1], [i + 1, j + 1], [i + 1, j], [i, j]]:
				e.append(Vector3(xs[q[0]], Plan.KANTE + Plan.gelaende(zelle, xs[q[0]], p[q[1]][0]), p[q[1]][0]))
			var hang: bool = p[j + 1][1] - p[j][1] > 0.1
			var farbe := Color(0.4, 0.44, 0.24) if hang else Color(0.47, 0.45, 0.31)
			if i == 1:
				n.platte(e[0], e[1], e[2], e[3], farbe, Netz.GRAS)
				# Loch fuer den Aufzug zum Bunker
				var m := Plan.mitte(zelle)
				var stuecke := Plan.ohne_schacht(m.x + xs[1], m.x + xs[2], m.z + p[j][0], m.z + p[j + 1][0])
				if stuecke.size() == 1:
					_keil(n, e)
				else:
					for s in stuecke:
						var y: float = Plan.KANTE + p[j][1]
						_keil(n, [Vector3(s[0] - m.x, y, s[3] - m.z), Vector3(s[1] - m.x, y, s[3] - m.z), Vector3(s[1] - m.x, y, s[2] - m.z), Vector3(s[0] - m.x, y, s[2] - m.z)])
			else:
				for d in [[e[0], e[1], e[2]], [e[0], e[2], e[3]]]:
					n.platte(d[0], d[1], d[2], d[2], farbe, Netz.GRAS)
					_keil(n, d)


## Zertrampelte Stellen ohne Gras auf den Ebenen
static func _kahl(n: RefCounted, zelle: Vector2i, rng: RandomNumberGenerator) -> void:
	var p: Array = Plan.PROFILE[0 if zelle in Plan.STUFIG else 1]
	for j in p.size() - 1:
		if p[j + 1][1] - p[j][1] > 0.1 or p[j + 1][0] - p[j][0] < 12.0:
			continue
		var y: float = Plan.KANTE + p[j][1] + 0.015
		for i in int((p[j + 1][0] - p[j][0]) / 2.6):
			var rx := rng.randf_range(2.0, 6.5)
			var rz := rng.randf_range(1.6, 3.6)
			var m := Vector3(rng.randf_range(-36.0, 36.0), y + 0.0005 * i, rng.randf_range(p[j][0] + rz * 1.3, p[j + 1][0] - rz * 1.3))
			var ecken := []
			for k in 11:
				var w := TAU * k / 11.0
				ecken.append(m + Vector3(cos(w) * rx, 0, -sin(w) * rz) * rng.randf_range(0.7, 1.2))
			for k in 11:
				n.platte(m, ecken[k], ecken[(k + 1) % 11], ecken[(k + 1) % 11], Color(0.44, 0.38, 0.29), Netz.KIES)


## Kleine Muellhaufen ueberall auf den Ebenen
static func _haufen(n: RefCounted, zelle: Vector2i, rng: RandomNumberGenerator) -> void:
	var p: Array = Plan.PROFILE[0 if zelle in Plan.STUFIG else 1]
	for j in p.size() - 1:
		if p[j + 1][1] - p[j][1] > 0.1 or p[j + 1][0] - p[j][0] < 5.0:
			continue
		for i in int((p[j + 1][0] - p[j][0]) / 5.0):
			var o := Vector3(rng.randf_range(-40.0, 40.0), Plan.KANTE + p[j][1] + 0.03, rng.randf_range(p[j][0] + 1.5, p[j + 1][0] - 1.5))
			var weit := rng.randf_range(0.7, 1.8)
			var w: Vector3 = n.basis * o - Plan.BUNKER
			var ziel := n
			if absf(w.x) < 3.4 + weit and absf(w.z) < 2.8 + weit:
				ziel = Netz.new()          # nicht in meiner Garage
			Kram.streu(ziel, o, weit, 10, rng)


static func _keil(n: RefCounted, oben: Array) -> void:
	var alle := oben.duplicate()
	for p: Vector3 in oben:
		alle.append(p + Vector3.DOWN * 3.0)
	n.fest_dach(alle)


## Belag auf einem ebenen Stueck: Asphalt, Platten, Schotter
static func _belag(n: RefCounted, x0: float, x1: float, z0: float, z1: float, g: float, farbe := Color(0.36, 0.36, 0.37), schicht := Netz.ASPHALT, hoch := 0.03) -> void:
	n.platte(Vector3(x0, g + hoch, z1), Vector3(x1, g + hoch, z1), Vector3(x1, g + hoch, z0), Vector3(x0, g + hoch, z0), farbe, schicht)


# ---------------------------------------------------------------- Haeuser

## Wand i des Rechtecks (0 = +z, 1 = +x, 2 = -z, 3 = -x) in Wand-Koordinaten, y wie in der Zelle.
static func _wand(n: RefCounted, T: Transform3D, x0: float, z0: float, x1: float, z1: float, i: int) -> float:
	var ecken := [Vector3(x0, 0, z1), Vector3(x1, 0, z1), Vector3(x1, 0, z0), Vector3(x0, 0, z0)]
	var a: Vector3 = ecken[i]
	var d: Vector3 = ecken[(i + 1) % 4] - a
	var x := d.normalized()
	Kram.setze(n, T * Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), a))
	return d.length()


## Boden im Erdgeschoss: die erste Fuge mindestens 60 cm ueber dem Gelaende
static func _erd(g: float) -> float:
	return ceilf((g + 0.6) / STOCK) * STOCK


## Plattenbau. g = Gelaende, tuer = Wand mit den Eingaengen, balkone = Waende mit Balkonen. Zurueck: Dachhoehe
static func _haus(n: RefCounted, T: Transform3D, x0: float, x1: float, z0: float, z1: float, g: float, stock: int, rng: RandomNumberGenerator,
		tuer := 2, balkone := [0], schmier := 0.8, name := "") -> float:
	var farbe := Color.html(TRIST[rng.randi() % TRIST.size()])
	var akzent := Color.html(AKZENT[rng.randi() % AKZENT.size()])
	var erd := _erd(g)
	var top := erd + stock * STOCK + 0.5
	for i in 4:
		var L := _wand(n, T, x0, z0, x1, z1, i)
		_front(n, L, g, erd, top, farbe, _offen(L) if i == tuer and Innen.BEGEHBAR else [])
		if L < 15.0:
			n.flaechen.pop_back()          # Giebel ohne Fenster
			_k(n, L * 0.5 - 1.1, L * 0.5 + 1.1, erd, top, 0.0, 0.07, akzent, Netz.BETON)
		# Dachrand
		_k(n, -0.12, L + 0.12, top - 0.35, top + 0.55, -0.3, 0.12, farbe.darkened(0.25), Netz.BETON)
		n.fest_kiste(Vector3(L * 0.5, top + 0.2, -0.09), Vector3(L, 0.7, 0.42))
		if L >= 15.0:
			_laengswand(n, L, g, erd, stock, farbe, akzent, i == tuer, i in balkone, schmier, rng, name)
		elif g < erd:
			Kram.beschmiere(n, L, g, schmier, rng)
	Kram.setze(n, T)
	if not Innen.BEGEHBAR:
		n.platte(Vector3(x0, top, z1), Vector3(x1, top, z1), Vector3(x1, top, z0), Vector3(x0, top, z0), Color(0.3, 0.3, 0.31), Netz.DACH)
		n.fest_kiste(Vector3((x0 + x1) * 0.5, (top + g - 1.5) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, top - g + 1.5, z1 - z0))
		_dach(n, x0, x1, z0, z1, top, rng)
		return top
	var L := _wand(n, T, x0, z0, x1, z1, tuer)
	_koerper(n, L, (z1 - z0) if tuer % 2 == 0 else (x1 - x0), g, erd, stock, top, _offen(L), rng)
	Kram.setze(n, T)
	return top


## Haustueren einer Wand: [Mitte, links Platz fuer eine Wohnung?, rechts?]. Die Tueren sitzen wie in _laengswand.
static func _offen(L: float) -> Array:
	var zahl := int(floorf((L - 1.2) / ACHSE))
	var ab := (L - zahl * ACHSE) * 0.5
	var aus := []
	var i := 2 if zahl > 6 else zahl / 2
	while i < zahl - 1:
		var u := ab + (i + 0.5) * ACHSE
		aus.append([u, u > 7.75, L - u > 7.75])
		i += 8
	return aus


## Sockel und Fassade einer Wand, mit Loechern fuer die Haustueren
static func _front(n: RefCounted, L: float, g: float, erd: float, top: float, farbe: Color, offen: Array) -> void:
	var loch := []
	for e: Array in offen:
		loch.append([e[0] - Innen.TUER_B, e[0] + Innen.TUER_B, g, g + Innen.TUER_H])
	for t: Array in Innen.stuecke(0.0, L, g - 1.5, erd, loch) if not loch.is_empty() else [[0.0, L, g - 1.5, erd]]:
		n.platte(Vector3(t[0], t[2], 0), Vector3(t[1], t[2], 0), Vector3(t[1], t[3], 0), Vector3(t[0], t[3], 0), farbe.darkened(0.35), Netz.BETON)
	if g + Innen.TUER_H > erd:
		n.fassade_offen(L, erd, top, farbe, Netz.BETON, PLATTE, 0.0, STOCK, loch.map(func(l): return [l[0], l[1], l[3]]))
	else:
		n.fassade(Vector3.ZERO, Vector3(L, 0, 0), erd, top, farbe, Netz.BETON, PLATTE, 0.0, STOCK)


## Fester, innen hohler Koerper mit Dach und Ausstiegen, in Koordinaten der Eingangswand; D = Tiefe des Hauses.
static func _koerper(n: RefCounted, L: float, D: float, g: float, erd: float, stock: int, top: float, offen: Array, rng: RandomNumberGenerator) -> void:
	Innen.hohl(n, L, D, g, erd, top, offen)
	Innen.dachflaeche(n, L, D, top, offen, Color(0.3, 0.3, 0.31))
	var eigen := RandomNumberGenerator.new()
	eigen.seed = rng.randi()
	for i in maxi(1, int(maxf(L, D) / 26.0)) * 9 - 1:
		rng.randi()             # damit ringsum alles bleibt, wie es war
	for e: Array in offen:
		var u: float = e[0]
		Innen.dachhaus(n, u, top, BETON)
		n.tueren.append([n.basis * Transform3D(Basis(), Vector3(u, erd, 0)), erd - g, stock, e[1], e[2], eigen.randi() % 100000])
		# Antennenwald
		for j in 3:
			var q := Vector3(u + eigen.randf_range(-6.0, 6.0), top, eigen.randf_range(-D + 1.0, -8.0))
			if absf(q.x - u) < 1.3:
				q.x += 2.6
			var h := eigen.randf_range(2.2, 4.4)
			var nah: RefCounted = n.fuer_mittel()
			nah.rolle(q, 0.03, 0.03, h, Color(0.35, 0.35, 0.36), Netz.GLATT, Netz.MATT, 3, Basis(), false)
			for a in 3:
				nah.kiste(q + Vector3(0, h - 0.2 - a * 0.35, 0), Vector3(1.0 - a * 0.2, 0.03, 0.03), Color(0.45, 0.45, 0.46), Netz.GLATT, Netz.MATT, 0.0, 0.6 * j)


static func _k(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	n.kiste(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0), farbe, schicht, art, 0.0)


## Wie _k, aber nur die genannten Seiten: v vorn, h hinten, l links, r rechts, o oben, u unten (spart Dreiecke)
static func _q(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht: int, seiten: String) -> void:
	var a := Vector3(x0, y0, z1)
	var b := Vector3(x1, y0, z1)
	var c := Vector3(x1, y0, z0)
	var d := Vector3(x0, y0, z0)
	var h := Vector3(0, y1 - y0, 0)
	for s in seiten:
		match s:
			"v": n.platte(a, b, b + h, a + h, farbe, schicht)
			"h": n.platte(c, d, d + h, c + h, farbe, schicht)
			"r": n.platte(b, c, c + h, b + h, farbe, schicht)
			"l": n.platte(d, a, a + h, d + h, farbe, schicht)
			"o": n.platte(a + h, b + h, c + h, d + h, farbe, schicht)
			"u": n.platte(d, c, b, a, farbe, schicht)


static func _laengswand(n: RefCounted, L: float, g: float, erd: float, stock: int, farbe: Color, akzent: Color, tuer: bool, balkone: bool, schmier: float, rng: RandomNumberGenerator, name: String) -> void:
	var zahl := int(floorf((L - 1.2) / ACHSE))
	var ab := (L - zahl * ACHSE) * 0.5
	var top := erd + stock * STOCK
	var eingaenge: Array[int] = []
	if tuer:
		var i := 2 if zahl > 6 else zahl / 2
		while i < zahl - 1:
			eingaenge.append(i)
			i += 8
	# farbige Streifen neben den Treppenhaeusern
	for i in range(2 if zahl > 6 else 1, zahl, 8 if zahl > 9 else 4):
		for s in [i, i + 1]:
			var x: float = ab + s * ACHSE
			_q(n, x - 0.4, x + 0.4, erd, top + 0.1, 0.0, 0.07, akzent, Netz.BETON, "vlr")
	if balkone:
		# immer zwei Spalten Balkone nebeneinander, dann zwei Achsen ohne
		for i in zahl:
			if i % 4 in [0, 3] and not (i in eingaenge) and zahl > 4 or zahl <= 4 and i % 2 == 0:
				for e in stock:
					_balkon(n, ab + i * ACHSE, erd + e * STOCK, farbe, akzent, e, rng)
	for i in eingaenge:
		_eingang(n, ab + (i + 0.5) * ACHSE, g, erd, akzent, rng, name if i == eingaenge[0] else "")
	Kram.beschmiere(n, L, g, schmier * (0.55 if tuer else 1.0), rng)
	# Muell an der Hauswand
	var w := rng.randf_range(2.0, 8.0)
	while w < L - 3.0:
		if not eingaenge.any(func(i): return absf(ab + (i + 0.5) * ACHSE - w) < 4.6):
			if rng.randf() < 0.3:
				Kram.sperrmuell(n, Vector3(w, g, 0.75), 0.0, rng)
			else:
				Kram.saecke(n.fuer_mittel(), Vector3(w, g, 0.7), rng.randi_range(4, 9), rng)
				Kram.streu(n, Vector3(w, g + 0.02, 1.4), 1.8, 8, rng, 0.9)
		w += rng.randf_range(6.0, 15.0)
	# einzelne Klimageraete und Schuesseln direkt an der Wand
	var k: RefCounted = n.fuer_mittel()
	for i in zahl:
		if rng.randf() < 0.45 and not balkone:
			var x := ab + i * ACHSE + 0.1
			var y := erd + rng.randi_range(0, stock - 1) * STOCK
			if rng.randf() < 0.5:
				_k(k, x - 0.3, x + 0.34, y + 0.3, y + 0.85, 0.0, 0.32, Color(0.75, 0.74, 0.7), Netz.BLECH)
			else:
				_schuessel(k, Vector3(x, y + 1.0, 0.0), true)


## Schuessel mit Halter. p = Oberkante der Bruestung (Aussenseite) oder, mit wand, Ort an der Hauswand.
static func _schuessel(n: RefCounted, p: Vector3, wand := false) -> void:
	var rohr := Color(0.34, 0.35, 0.36)
	var mast := Vector3(p.x, p.y, p.z + (0.3 if wand else 0.05))
	if wand:
		_k(n, p.x - 0.08, p.x + 0.08, p.y - 0.1, p.y + 0.1, p.z, p.z + 0.03, rohr)
		_k(n, p.x - 0.025, p.x + 0.025, p.y - 0.025, p.y + 0.025, p.z, mast.z, rohr)
		_k(n, p.x - 0.025, p.x + 0.025, p.y - 0.025, p.y + 0.34, mast.z - 0.025, mast.z + 0.025, rohr)
	else:
		# aussen an die Bruestung geklemmt
		_k(n, p.x - 0.025, p.x + 0.025, p.y - 0.42, p.y + 0.42, mast.z - 0.025, mast.z + 0.025, rohr)
		for h: float in [-0.36, -0.12]:
			_k(n, p.x - 0.09, p.x + 0.09, p.y + h, p.y + h + 0.05, p.z - 0.01, p.z + 0.08, rohr)
	# flache Schale: Mitte am Mast, Rand davor, beide Seiten gezeichnet
	var b := Basis(Vector3.UP, 0.35) * Basis(Vector3.RIGHT, -0.42)
	var m := mast + Vector3(0, 0.33 if wand else 0.4, 0.05)
	var r := 0.36
	var hell := Color(0.76, 0.75, 0.72)
	for i in 10:
		var e := m + b * Vector3(cos(TAU * i / 10.0) * r, sin(TAU * i / 10.0) * r, 0.12)
		var f := m + b * Vector3(cos(TAU * (i + 1) / 10.0) * r, sin(TAU * (i + 1) / 10.0) * r, 0.12)
		n.platte(m, e, f, f, hell, Netz.GLATT)
		n.platte(m, f, e, e, hell.darkened(0.3), Netz.GLATT)
	# Arm vom unteren Rand nach vorn, daran der Empfaenger
	n.kiste(m + b * Vector3(0, -0.2, 0.27), Vector3(0.03, 0.03, 0.42), rohr, Netz.GLATT, Netz.MATT, 0.0, 0.0, false, b * Basis(Vector3.RIGHT, -0.8))
	n.kiste(m + b * Vector3(0, -0.05, 0.42), Vector3(0.07, 0.07, 0.12), Color(0.2, 0.2, 0.22), Netz.GLATT, Netz.MATT, 0.0, 0.0, false, b)


## Tuch oder Teppich ueber der Bruestung: oben = Oberkante, t = Aussenseite, dick = Dicke der Bruestung
static func _tuch(n: RefCounted, a: float, b: float, oben: float, t: float, dick: float, rng: RandomNumberGenerator) -> void:
	var f: Color = [Color(0.7, 0.68, 0.62), Color(0.5, 0.18, 0.18), Color(0.2, 0.32, 0.5), Color(0.62, 0.52, 0.22), Color(0.3, 0.42, 0.34)][rng.randi() % 5]
	var g := f.lightened(0.45) if rng.randf() < 0.5 else f.darkened(0.45)
	var lang := rng.randf_range(0.5, 0.85)
	var o := oben + 0.02
	var teile := maxi(3, roundi((b - a) / 0.22))
	var wirf := func(i: int) -> float: return t + 0.05 + 0.02 * sin(i * 2.1 + a)
	for i in teile:
		var x0 := lerpf(a, b, float(i) / teile)
		var x1 := lerpf(a, b, float(i + 1) / teile)
		var z0: float = wirf.call(i)
		var z1: float = wirf.call(i + 1)
		n.platte(Vector3(x0, o, t + 0.02), Vector3(x1, o, t + 0.02), Vector3(x1, o, t - dick - 0.02), Vector3(x0, o, t - dick - 0.02), f, Netz.STOFF)
		var y := o
		# drei Baender: Stoff, Streifen, Saum
		for q: Array in [[0.62, f], [0.8, g], [1.0, f]]:
			var u := o - lang * float(q[0]) - (0.02 * sin(i * 1.7) if q[0] == 1.0 else 0.0)
			var v := o - lang * float(q[0]) - (0.02 * sin((i + 1) * 1.7) if q[0] == 1.0 else 0.0)
			n.platte(Vector3(x0, u, z0), Vector3(x1, v, z1), Vector3(x1, y, z1 if y < o else t + 0.02), Vector3(x0, y, z0 if y < o else t + 0.02), q[1], Netz.STOFF)
			y = o - lang * float(q[0])
		n.platte(Vector3(x1, o - 0.28, t - dick - 0.03), Vector3(x0, o - 0.28, t - dick - 0.03), Vector3(x0, o, t - dick - 0.02), Vector3(x1, o, t - dick - 0.02), f.darkened(0.15), Netz.STOFF)


## Balkon vor der Achse, die bei x beginnt. Jeder hat etwas anderes daraus gemacht.
static func _balkon(n: RefCounted, x: float, y: float, farbe: Color, akzent: Color, stock: int, rng: RandomNumberGenerator) -> void:
	var a := x + 0.12
	var b := x + ACHSE - 0.12
	var t := 1.15
	_q(n, a, b, y - 0.1, y + 0.08, 0.0, t, farbe.darkened(0.2), Netz.BETON, "vulro")
	var art := rng.randf()
	var f := akzent
	var schicht := Netz.BETON
	if art < 0.18:
		f = Color.html(["#4f8078", "#b59a4a", "#8a8f94", "#7a4a3a"][rng.randi() % 4])
		schicht = Netz.BLECH
	elif art < 0.3:
		f = Color(0.45, 0.34, 0.24)
		schicht = Netz.BRETTER
	elif art < 0.42:
		f = farbe
	f = f.darkened(rng.randf() * 0.15)
	_q(n, a, b, y + 0.08, y + 1.02, t - 0.07, t, f, schicht, "vho")
	for s in [a, b - 0.07]:
		_q(n, s, s + 0.07, y + 0.08, y + 1.02, 0.0, t, f, schicht, "lro")
	n.fest_huelle(Vector3((a + b) * 0.5, y + 0.46, t * 0.5), Vector3(b - a, 1.12, t))
	n.fest_teil(a, b, y - 0.1, y + 0.08, 0.0, t)
	var dazu := rng.randf()
	if dazu < 0.27:
		# zugebaut: ganz voll, sonst sitzt man darin gefangen
		n.fest_kiste(Vector3((a + b) * 0.5, y + 1.465, t * 0.5), Vector3(b - a, 2.77, t))
	else:
		n.fest_teil(a, b, y + 0.08, y + 1.02, t - 0.07, t)
		for s: float in [a, b - 0.07]:
			n.fest_teil(s, s + 0.07, y + 0.08, y + 1.02, 0.0, t - 0.07)
	if dazu < 0.27:
		# selbst zugebaut: Glas in Holzrahmen, ein Feld vernagelt
		var holz: Color = [Color(0.72, 0.7, 0.64), Color(0.42, 0.32, 0.22), Color(0.5, 0.52, 0.52)][rng.randi() % 3]
		var nah: RefCounted = n.fuer_mittel()
		n.platte(Vector3(a + 0.02, y + 1.02, t - 0.05), Vector3(b - 0.02, y + 1.02, t - 0.05), Vector3(b - 0.02, y + 2.72, t - 0.05), Vector3(a + 0.02, y + 2.72, t - 0.05), GLAS, Netz.GLATT, Netz.METALL)
		n.merke_scheibe(a, b, y + 1.02, y + 2.72, t - 0.04)
		_q(n, a, b, y + 2.7, y + 2.85, 0.0, t, holz, Netz.BRETTER, "vlro")
		for i in 4:
			var q := lerpf(a, b - 0.07, i / 3.0)
			_q(nah, q, q + 0.07, y + 1.02, y + 2.72, t - 0.05, t - 0.01, holz, Netz.GLATT, "vlr")
		for s in [a + 0.01, b - 0.05]:
			_q(n, s, s + 0.04, y + 1.02, y + 2.72, 0.0, t - 0.06, GLAS.lightened(0.1), Netz.GLATT, "l" if s < b - 1.0 else "r")
		if rng.randf() < 0.4:
			_k(nah, a + 0.1, a + 0.95, y + 1.1, y + 2.68, t - 0.04, t, Color(0.45, 0.34, 0.2), Netz.BRETTER)
	elif dazu < 0.42:
		_schuessel(n.fuer_mittel(), Vector3(b - 0.45, y + 1.02, t))
	elif dazu < 0.6:
		# Waesche ueber der Bruestung oder ein Laken als Sonnenschutz
		var o: RefCounted = n.fuer_mittel()
		_tuch(o, a + 0.25, a + 1.25, y + 1.02, t, 0.07, rng)
		_tuch(o, b - 0.85, b - 0.3, y + 1.02, t, 0.07, rng)
	elif dazu < 0.74:
		var o: RefCounted = n.fuer_mittel()
		for i in 3:
			var ho := 0.7 + 0.5 * (i % 2) + rng.randf() * 0.3
			# (ohne Luecke zwischen den Kisten: dort klemmte die Figur)
			n.fest_teil(a + 0.2 + i * 0.75, a + 0.95 + i * 0.75, y + 0.08, y + ho, 0.15, 0.8)
			_k(o, a + 0.2 + i * 0.75, a + 0.75 + i * 0.75, y + 0.08, y + ho, 0.15, 0.8, [Color(0.55, 0.42, 0.26), Color(0.5, 0.5, 0.5), Color(0.3, 0.22, 0.2)][i], Netz.GLATT)


## offen: richtige Haustuer (begehbar: dahinter ein Treppenhaus, die Tuer haengt kern/haeuser.gd ein), sonst zugenagelt
static func _eingang(n: RefCounted, x: float, g: float, erd: float, akzent: Color, rng: RandomNumberGenerator, name: String, offen := true) -> void:
	var o := maxf(erd, g + 2.7) + 0.05
	for t: Array in Innen.stuecke(x - 1.7, x + 1.7, g, o, [[x - Innen.TUER_B, x + Innen.TUER_B, g, g + Innen.TUER_H]] if offen else []):
		_k(n, t[0], t[1], t[2], t[3], 0.0, 0.12, akzent.darkened(0.2), Netz.BETON)
	if offen and not Innen.BEGEHBAR:
		Innen.zu(n, Transform3D(Basis(), Vector3(x - Innen.TUER_B + 0.01, g, 0.05)), func(): Innen.blatt("haus", 0, n))
	# Vordach auf zwei Scheiben
	_k(n, x - 1.8, x + 1.8, g + 2.5, g + 2.68, 0.1, 1.9, BETON, Netz.BETON)
	n.fest_huelle(Vector3(x, g + 2.6, 1.0), Vector3(3.6, 0.2, 1.8))
	n.fest_kiste(Vector3(x, g + 2.59, 1.0), Vector3(3.6, 0.18, 1.8))
	_k(n, x + 1.55, x + 1.75, g, g + 2.5, 0.12, 1.8, BETON, Netz.BETON)
	n.fest_kiste(Vector3(x + 1.65, g + 1.25, 0.95), Vector3(0.22, 2.5, 1.7))
	# Tuer: verbeultes Blech, Drahtglas
	if not offen:
		_k(n, x - 0.62, x + 0.62, g, g + 2.12, 0.12, 0.17, Color(0.3, 0.32, 0.33), Netz.BLECH)
		for i in 5:
			n.kiste(Vector3(x, g + 0.35 + i * 0.4, 0.2 + 0.012 * (i % 2)), Vector3(1.7, 0.2, 0.05), Color(0.4, 0.3, 0.2).darkened(0.1 * (i % 3)), Netz.BRETTER, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.BACK, [0.05, -0.12, 0.08, -0.04, 0.14][i]))
	var k: RefCounted = n.fuer_klein()
	# Klingeln
	_k(k, x - 1.35, x - 0.85, g + 1.05, g + 1.75, 0.12, 0.17, Color(0.62, 0.62, 0.6), Netz.GLATT, Netz.METALL)
	for i in 10:
		_k(k, x - 1.28 + (i % 2) * 0.22, x - 1.13 + (i % 2) * 0.22, g + 1.12 + (i / 2) * 0.12, g + 1.18 + (i / 2) * 0.12, 0.17, 0.185, Color(0.15, 0.15, 0.16))
	if name != "":
		Schrift.schreibe(n, Vector3(x, g + 2.6, 1.93), name, 0.32, Color(0.92, 0.9, 0.82), Netz.MATT, 0.03)
	Kram.tag(n, x - 1.6, g + 0.25, 0.7, Color(0.08, 0.08, 0.1), rng)
	if rng.randf() < 0.7:
		Kram.saecke(n, Vector3(x - 2.4, g, 0.6), rng.randi_range(4, 8), rng)
	Kram.streu(n, Vector3(x, g + 0.05, 2.2), 2.4, 9, rng, 1.6)
	# hier lungern sie
	n.platz("rauchen", Vector3(x + 2.15, g, 0.5), 0.0)
	n.platz("kauern", Vector3(x - 3.6, g, 0.42), 0.0)
	if rng.randf() < 0.5:
		n.platz("trinken", Vector3(x + 1.0, g, 2.9), PI)


static func _dach(n: RefCounted, x0: float, x1: float, z0: float, z1: float, y: float, rng: RandomNumberGenerator) -> void:
	var lang_x := x1 - x0 > z1 - z0
	var L := maxf(x1 - x0, z1 - z0)
	var mx := (x0 + x1) * 0.5
	var mz := (z0 + z1) * 0.5
	for i in maxi(1, int(L / 26.0)):
		var u := -L * 0.5 + (i + 0.5) * L / maxi(1, int(L / 26.0))
		var p := Vector3(mx + (u if lang_x else 0.0), y + 1.3, mz + (0.0 if lang_x else u))
		n.kiste(p, Vector3(4.4, 2.6, 4.0), BETON, Netz.BETON, Netz.MATT, 0.0, 0.0, true)
		n.kiste(p + Vector3(0, 1.4, 0), Vector3(4.8, 0.2, 4.4), Color(0.35, 0.35, 0.36), Netz.DACH, Netz.MATT, 0.0)
		# Antennenwald
		for j in 3:
			var q := p + Vector3(rng.randf_range(-5.5, 5.5) if lang_x else rng.randf_range(-3.5, 3.5), -1.3, rng.randf_range(2.6, 4.2) if lang_x else rng.randf_range(2.8, 6.0))
			var h := rng.randf_range(2.2, 4.4)
			var nah: RefCounted = n.fuer_mittel()
			nah.rolle(q, 0.03, 0.03, h, Color(0.35, 0.35, 0.36), Netz.GLATT, Netz.MATT, 3, Basis(), false)
			for a in 3:
				nah.kiste(q + Vector3(0, h - 0.2 - a * 0.35, 0), Vector3(1.0 - a * 0.2, 0.03, 0.03), Color(0.45, 0.45, 0.46), Netz.GLATT, Netz.MATT, 0.0, 0.6 * j)


## Dunkelgraue Umrandung: alte Bilder an der Giebelwand (Sonne, Haende, Taube)
static func _wandbild(n: RefCounted, T: Transform3D, x: float, z0: float, z1: float, y0: float, y1: float, links: bool) -> void:
	var L := _wand(n, T, x, z0, x, z1, 3) if links else _wand(n, T, x, z0, x, z1, 1)
	var mx := L * 0.5
	var z := 0.1
	var farben := [Color(0.62, 0.3, 0.18), Color(0.74, 0.5, 0.2), Color(0.8, 0.66, 0.36)]
	n.platte(Vector3(0.8, y0, z), Vector3(L - 0.8, y0, z), Vector3(L - 0.8, y1, z), Vector3(0.8, y1, z), Color(0.26, 0.4, 0.46), Netz.BETON)
	# Strahlen
	var o := Vector3(mx, lerpf(y0, y1, 0.62), z + 0.03)
	for i in 16:
		var w := TAU * i / 16.0
		var r := 4.6
		var a := o + Vector3(cos(w - 0.1), sin(w - 0.1), 0) * r
		var b := o + Vector3(cos(w + 0.1), sin(w + 0.1), 0) * r
		n.platte(o, a, b, b, farben[i % 3], Netz.BETON)
	for k in 3:
		var r: float = [2.6, 1.9, 1.1][k]
		for i in 14:
			var w := TAU * i / 14.0
			var v := TAU * (i + 1) / 14.0
			var c := o + Vector3(0, 0, 0.03 * (k + 1))
			n.platte(c, c + Vector3(cos(w), sin(w), 0) * r, c + Vector3(cos(v), sin(v), 0) * r, c + Vector3(cos(v), sin(v), 0) * r, farben[2 - k], Netz.BETON)
	# zwei Haende, die nach oben greifen
	for s in [-1.0, 1.0]:
		var u: Vector3 = Vector3(mx + s * 2.6, y0 + 0.3, z + 0.14)
		_k(n, u.x - 0.7, u.x + 0.7, y0 + 0.3, y0 + 7.0, z + 0.03, z + 0.08, Color(0.78, 0.6, 0.46), Netz.BETON)
		_k(n, u.x - 1.0, u.x + 1.0, y0 + 7.0, y0 + 8.8, z + 0.03, z + 0.08, Color(0.78, 0.6, 0.46), Netz.BETON)
		for f in 4:
			_k(n, u.x - 1.0 + f * 0.52, u.x - 0.58 + f * 0.52, y0 + 8.8, y0 + 10.2 + (0.4 if f in [1, 2] else 0.0), z + 0.03, z + 0.08, Color(0.78, 0.6, 0.46), Netz.BETON)
	Kram.setze(n, T)


# ---------------------------------------------------------------- Strassenrand

## Gehweg an Seite i: Laternen (viele kaputt), Muell, Stoppschild. Seiten 1 und 3 steigen.
static func _strassenrand(n: RefCounted, zelle: Vector2i, T: Transform3D, i: int, rng: RandomNumberGenerator) -> void:
	var a := Plan.BLOCK * 0.5 + Plan.GEHWEG
	var L := a * 2.0
	var hier := func(u: float) -> void:
		_wand(n, T, -a, -a, a, a, i)
		var p: Vector3 = n.basis * Vector3(u, 0, 0)
		Kram.setze(n, n.basis * Transform3D(Basis(), Vector3(0, Plan.hang(p.x, p.z + 0.001) - T.origin.y, 0)))
	hier.call(1.2)
	Moebel.stoppschild(n, 1.2)
	var u := 9.0
	var nr := 0
	while u < L - 6.0:
		hier.call(u)
		var y := Plan.KANTE
		match nr % 4:
			0, 2:
				Kram.laterne(n, Vector3(u, y, -0.6), 0.0, rng.randf() < 0.35)
			1:
				if rng.randf() < 0.55:
					n.ding("container", Vector3(u, y + 0.74, -2.2), PI * 0.5 + rng.randf_range(-0.2, 0.2), [Color(0.3, 0.42, 0.32), Color(0.35, 0.36, 0.38), Color(0.5, 0.36, 0.2)][rng.randi() % 3])
					Kram.saecke(n, Vector3(u + 2.2, y, -2.6), rng.randi_range(3, 7), rng)
				else:
					Moebel.muelleimer(n, u)
			3:
				if rng.randf() < 0.45:
					Kram.sperrmuell(n, Vector3(u, y, -3.2), rng.randf_range(-0.2, 0.2), rng)
				else:
					Moebel.hydrant(n, u)
		for j in 5:
			# auf den steigenden Gehwegen jedes Stueck in seiner Hoehe
			var w := u + rng.randf_range(-3.4, 3.4)
			hier.call(w)
			Kram.streu(n, Vector3(w, y + 0.01, rng.randf_range(-3.6, -0.6)), 0.3, 1, rng)
		u += 11.0
		nr += 1
	Kram.setze(n, T)


static func _ast(n: RefCounted, a: Vector3, b: Vector3, r0: float, r1: float, farbe: Color) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.FORWARD).normalized()
	n.rolle(a - y * r0, r0, r1, a.distance_to(b) + r0 * 1.5, farbe, Netz.BRETTER, Netz.MATT, 4, Basis(x, y, x.cross(y)), false)


static func _baeume(n: RefCounted, orte: Array, rng: RandomNumberGenerator) -> void:
	for p: Vector3 in orte:
		if rng.randf() < 0.3:
			# kahl und krumm
			var h := rng.randf_range(4.0, 6.0)
			var schief := Basis(Vector3.BACK, rng.randf_range(-0.15, 0.15))
			var holz := Color(0.4, 0.36, 0.32)
			n.rolle(p, 0.16, 0.05, h, holz, Netz.BRETTER, Netz.MATT, 6, schief, false)
			for i in 6:
				# die Aeste fangen mitten im schiefen Stamm an
				var w := rng.randf() * TAU + i
				var y := h * lerpf(0.45, 0.93, i / 5.0)
				var a := p + schief * Vector3(0, y, 0)
				var lang := lerpf(1.25, 0.6, i / 5.0)
				var b := a + Vector3(cos(w) * 0.8, 0.75, sin(w) * 0.8) * lang
				var c := b + Vector3(cos(w + 0.4) * 0.75, 0.55, sin(w + 0.4) * 0.75) * lang
				var d := b + Vector3(cos(w - 0.7) * 0.5, 0.6, sin(w - 0.7) * 0.5) * lang
				_ast(n, a, b, 0.065, 0.04, holz)
				_ast(n, b, c, 0.04, 0.015, holz)
				_ast(n, b, d, 0.03, 0.012, holz)
			n.fest_duenn(p + Vector3(0, 1.2, 0), Vector3(0.3, 2.4, 0.3))
		else:
			Baum.pflanze(n, p, rng.randf_range(6.0, 9.0), rng)


# ---------------------------------------------------------------- die zehn Grundstuecke (G* = Hoehe der Ebenen)

const S0 := 0.15        # Stufen: -50..-24, -14..8, 18..34, 44..50
const MEINE := [4, 5]     # diese Plaetze der hinteren Garagenreihe gehoeren mir (kern/bunker.gd)
const S1 := 5.15
const S2 := 10.15
const P1 := 7.15        # grosser Platz: -32..34


## Garagenhof unten, zwei niedrige Bloecke darueber
static func _garagen(n: RefCounted, T: Transform3D, rng: RandomNumberGenerator) -> void:
	_belag(n, -43.0, 43.0, -49.5, -24.5, S0, Color(0.38, 0.37, 0.36))
	var farben := ["#5a6a58", "#7a4a38", "#4a5a6a", "#8a8274", "#6a5a4a", "#3f4a50"]
	for reihe in 2:
		var alt := Kram.ein(n, Vector3(0, S0, -45.8 if reihe == 0 else -27.6), 0.0 if reihe == 0 else PI)
		var in_stadt := n
		for i in 24:
			n = in_stadt
			if reihe == 1 and i in MEINE:
				n = Netz.new()          # wegwerfen: hier steht die Garage aus kern/bunker.gd (nur der Zufall laeuft weiter)
				n.basis = in_stadt.basis
			if i in [11, 12] and reihe == 0:
				continue           # Einfahrt von der Strasse
			var x := -39.6 + i * 3.3
			var f := Color.html(farben[rng.randi() % farben.size()])
			var offen := rng.randf() < 0.12
			_k(n, x + 0.02, x + 3.28, 0.0, 2.5, -2.9, 2.5 if not offen else -2.7, Color(0.56, 0.5, 0.44).darkened(rng.randf() * 0.2), Netz.ZIEGEL)
			if offen:
				for s in [x + 0.02, x + 3.1]:
					_k(n, s, s + 0.18, 0.0, 2.5, -2.7, 2.5, Color(0.5, 0.45, 0.4), Netz.ZIEGEL)
				_k(n, x + 0.2, x + 3.1, 2.3, 2.5, -2.7, 2.5, Color(0.3, 0.3, 0.3), Netz.BETON)
				for s in [x + 0.1, x + 3.2]:
					n.fest_kiste(Vector3(s, 1.25, -0.1), Vector3(0.2, 2.5, 5.2))
				n.fest_kiste(Vector3(x + 1.65, 1.25, -2.8), Vector3(3.3, 2.5, 0.2))
				n.fest_kiste(Vector3(x + 1.65, 2.42, -0.1), Vector3(3.3, 0.2, 5.4))
				# Tor steht offen
				n.kiste(Vector3(x + 0.1, 1.15, 3.5), Vector3(0.06, 2.1, 1.5), f, Netz.BLECH, Netz.MATT, 0.0, 0.2)
				Kram.reifen(n, Vector3(x + 0.8, 0, -1.8), 4)
				n.ding("fass", Vector3(x + 2.3, 0.45, -1.7), 0.0, Color(0.3, 0.4, 0.5))
				Kram.sofa(n.fuer_mittel(), Vector3(x + 1.65, 0, 0.6), 0.0, rng)
			else:
				_k(n, x + 0.3, x + 3.0, 0.02, 2.15, 2.5, 2.56, f, Netz.BLECH)
				n.fest_kiste(Vector3(x + 1.65, 1.25, -0.2), Vector3(3.3, 2.5, 5.4))
				if rng.randf() < 0.55:
					var w: Transform3D = n.basis
					Kram.setze(n, w * Transform3D(Basis(), Vector3(0, 0, 2.55)))
					Kram.tag(n, x + 0.5, 0.5, 0.95, Color.html(Kram.GRELL[rng.randi() % 8]), rng)
					Kram.setze(n, w)
		n = in_stadt
		_k(n, -39.9, 39.9 if reihe else -3.4, 2.5, 2.62, -3.1, 2.75, Color(0.27, 0.27, 0.28), Netz.DACH)
		if reihe == 0:
			_k(n, 3.4, 39.9, 2.5, 2.62, -3.1, 2.75, Color(0.27, 0.27, 0.28), Netz.DACH)
		Kram.setze(n, alt)
	Kram.auto(n, Vector3(-22, S0, -36.5), 1.2, "limousine", Color(0.09, 0.08, 0.08), false)      # ausgebrannt
	Kram.auto(n, Vector3(16, S0, -37.6), 0.3, "kombi", Color(0.35, 0.42, 0.45), false)
	Kram.auto(n, Vector3(33, S0, -36.0), 1.5, "lieferwagen", Color(0.6, 0.58, 0.52))
	Kram.reifen(n, Vector3(13, S0, -36), 3)
	Kram.reifen(n, Vector3(-18.8, S0, -38.4), 2)
	Kram.feuertonne(n, Vector3(-4, S0, -37))
	Kram.sofa(n.fuer_mittel(), Vector3(-7.6, S0, -37.2), 1.4, rng)
	Kram.streu(n, Vector3(0, S0 + 0.05, -36.5), 36.0, 46, rng, 4.5)
	n.platz("hocken", Vector3(14.2, S0, -40.3), 0.4)
	n.platz("hocken", Vector3(17.6, S0, -40.6), -0.5)
	_haus(n, T, -40, 30, -9.5, 2.5, S1, 5, rng, 2, [0], 0.7, "NR 12")
	Kram.treppe(n, 37.0, -24, S0, -14, S1)
	Kram.treppe(n, -43.0, 8, S1, 18, S2)
	_belag(n, -43.5, 43.5, -13.8, -9.6, S1)
	Kram.waesche(n, Vector3(-30, S1, 5.6), 0.0, 9.0, rng)
	Kram.stange(n, Vector3(-12, S1, 5.6), 0.0)
	Kram.bank(n, Vector3(4, S1, 6.4), PI, false)
	_haus(n, T, -36, 0, 21.5, 33.0, S2, 6, rng, 2, [0], 0.8, "NR 14")
	Kram.spielplatz(n, Vector3(14, S2, 26), 0.0, rng)
	Kram.bank(n, Vector3(10, S2, 31.5), PI, true)
	Kram.bank(n, Vector3(28, S2, 31.5), PI, false)
	n.platz("gebeugt", Vector3(30.5, S2, 27.0), 2.0)
	_baeume(n, [Vector3(35, S1, 0), Vector3(40, S1, 5), Vector3(34, S2, 22), Vector3(-42, S1, -4), Vector3(20, S1, 6), Vector3(40, S2, 31)], rng)
	Kram.sperrmuell(n, Vector3(36, S1, -8), 0.6, rng)


## Hof ueber der Stadt: neun Stockwerke hinten, zwei Fluegel
static func _hof(n: RefCounted, T: Transform3D, rng: RandomNumberGenerator) -> void:
	_haus(n, T, -42, 42, 21, 33, P1, 9, rng, 2, [2], 0.8, "HAUS 3")
	_haus(n, T, -42, -30, -22, 14, P1, 5, rng, 1, [3], 0.9)
	_haus(n, T, 30, 42, -22, 14, P1, 5, rng, 3, [1], 0.9)
	Kram.treppe(n, -8.0, -46, S0, -32, P1)
	_belag(n, -29.8, 29.8, 14.2, 20.9, P1)
	_belag(n, -11.0, -5.0, -31.8, 14.2, P1, Color(0.55, 0.54, 0.5), Netz.BETON)
	Kram.spielplatz(n, Vector3(8, P1, -6), 0.0, rng)
	_belag(n, 3.0, 17.0, -9.5, -2.5, P1, Color(0.62, 0.55, 0.4), Netz.KIES, 0.05)
	Kram.feuertonne(n, Vector3(-18, P1, 2))
	Kram.sofa(n.fuer_mittel(), Vector3(-18, P1, 5.2), PI, rng)
	Kram.sofa(n.fuer_mittel(), Vector3(-21.6, P1, 1.5), 1.5, rng)
	for i in 4:
		Kram.bank(n, Vector3(-16 + i * 12.5, P1, -28.5), PI if i != 2 else PI + 0.15, i == 1)
	Kram.waesche(n, Vector3(12, P1, 8.5), 0.0, 11.0, rng)
	Kram.stange(n, Vector3(-1, P1, 9.5), 0.0)
	Kram.sperrmuell(n, Vector3(-26, P1, -16), 1.57, rng)
	Kram.sperrmuell(n, Vector3(25, P1, 11), -1.57, rng)
	for i in 3:
		n.ding("container", Vector3(20.5 + i * 2.9, P1 + 0.74, 15.6), PI * 0.5 + 0.1 * i, [Color(0.25, 0.4, 0.3), Color(0.5, 0.42, 0.15), Color(0.3, 0.34, 0.4)][i])
	Kram.saecke(n, Vector3(24, P1, 17.2), 9, rng)
	Kram.auto(n, Vector3(-24, P1, 17.2), 1.57, "limousine", Color(0.42, 0.12, 0.1))
	Kram.auto(n, Vector3(12, P1, 17.4), 1.6, "kombi", Color(0.5, 0.5, 0.46), false)
	Kram.einkaufswagen(n, Vector3(-3, P1, -24), 0.7, true, rng)
	n.platz("gebeugt", Vector3(-1.5, P1, -20), 0.7)
	n.platz("liegen", Vector3(4.0, P1, -24.5), 1.2)
	n.platz("hocken", Vector3(20, P1, -13), 2.6)
	n.platz("hocken", Vector3(21.2, P1, -14.8), 0.3)
	Kram.streu(n, Vector3(0, P1 + 0.02, -8), 28.0, 60, rng, 20.0)
	_baeume(n, [Vector3(-24, P1, -8), Vector3(24, P1, -22), Vector3(-14, P1, -12), Vector3(20, P1, 2), Vector3(-25, P1, 10), Vector3(0, P1, -14)], rng)


## Das Zentrum: Ladenzeile, toter Brunnen, zwei Tuerme
static func _zentrum(n: RefCounted, T: Transform3D, rng: RandomNumberGenerator) -> void:
	_belag(n, -43.5, 43.5, -31.5, 33.5, P1, Color(0.56, 0.55, 0.52), Netz.BETON)
	_haus(n, T, 12, 36, 14, 32, P1, 14, rng, 2, [1, 3], 0.8, "HAUS 1")
	# Ladenzeile
	var x0 := -42.0
	var x1 := 2.0
	var y := P1
	_k(n, x0 - 0.6, x1 + 0.6, y + 4.4, y + 4.7, 14.6, 31.5, Color(0.42, 0.42, 0.42), Netz.BETON)
	n.fest_kiste(Vector3((x0 + x1) * 0.5, y + 4.55, 23.05), Vector3(x1 - x0 + 1.2, 0.3, 16.9))
	var L := _wand(n, T, x0, 18.0, x1, 31.0, 2)
	var laeden := [["KIOSK", "#d8a82a"], ["WETTBÜRO", "#c8342a"], ["LEIHHAUS", "#3a7a4a"], ["SPIELHALLE", "#7a3aa8"], ["GETRÄNKE", "#2f6ab0"]]
	var b := L / laeden.size()
	# Mauern: vorn mit Loechern fuer die Tueren, innen hohl (stadt/innen.gd laden)
	var grau := Color(0.55, 0.54, 0.5)
	var loch := []
	for i in laeden.size():
		if i != 2 and Innen.BEGEHBAR:
			loch.append([i * b + Innen.LT0, i * b + Innen.LT0 + Innen.LT_B, y, y + Innen.LT_H])
			Innen.laden_hohl(n, i * b, y, 4.4)
			n.tueren.append([n.basis * Transform3D(Basis(), Vector3(i * b, y, 0)), Innen.LAEDEN[[0, 1, 0, 2, 3][i]]])
		elif i != 2:
			Innen.zu(n, Transform3D(Basis(), Vector3(i * b + Innen.LT0, y, 0.045)), func(): Innen.blatt("laden", 0, n))
	if Innen.BEGEHBAR:
		n.fest_kiste(Vector3(L * 0.5, y + 2.2, (-13.0 + Innen.LADEN_T) * 0.5), Vector3(L, 4.4, 13.0 + Innen.LADEN_T))
		n.fest_kiste(Vector3(2.5 * b, y + 2.2, Innen.LADEN_T * 0.5), Vector3(b, 4.4, -Innen.LADEN_T))
	else:
		n.fest_kiste(Vector3(L * 0.5, y + 2.2, -6.5), Vector3(L, 4.4, 13.0))
	for t: Array in Innen.stuecke(0.0, L, y, y + 4.4, loch):
		n.platte(Vector3(t[0], t[2], 0), Vector3(t[1], t[2], 0), Vector3(t[1], t[3], 0), Vector3(t[0], t[3], 0), grau, Netz.BETON)
	n.platte(Vector3(0, y, -13), Vector3(0, y, 0), Vector3(0, y + 4.4, 0), Vector3(0, y + 4.4, -13), grau, Netz.BETON)
	n.platte(Vector3(L, y, 0), Vector3(L, y, -13), Vector3(L, y + 4.4, -13), Vector3(L, y + 4.4, 0), grau, Netz.BETON)
	n.platte(Vector3(L, y, -13), Vector3(0, y, -13), Vector3(0, y + 4.4, -13), Vector3(L, y + 4.4, -13), grau, Netz.BETON)
	for i in laeden.size():
		var a := i * b
		var f := Color.html(laeden[i][1])
		_k(n, a + 0.15, a + b - 0.15, y + 3.0, y + 3.95, 0.0, 0.16, f.darkened(0.35), Netz.GLATT)
		Schrift.schreibe(n, Vector3(a + b * 0.5, y + 3.47, 0.19), laeden[i][0], 0.62, Color(0.95, 0.92, 0.82), Netz.NEON if i in [0, 3] else Netz.MATT, 0.04)
		if i == 2:
			# zu: Rollladen
			_k(n, a + 0.5, a + b - 0.5, y, y + 2.8, 0.0, 0.08, Color(0.45, 0.46, 0.46), Netz.BLECH)
			for r in 9:
				_k(n, a + 0.5, a + b - 0.5, y + 0.2 + r * 0.29, y + 0.23 + r * 0.29, 0.08, 0.11, Color(0.33, 0.34, 0.34))
			Kram.setze(n, n.basis * Transform3D(Basis(), Vector3(0, 0, 0.08)))
			Kram.bild(n, a + b * 0.5, y + 1.4, 0.95, rng)
			Kram.setze(n, n.basis * Transform3D(Basis(), Vector3(0, 0, -0.08)))
		else:
			for r: Array in Innen.stuecke(a + 0.3, a + b - 2.1, y + 0.6, y + 2.9, [[a + 0.4, a + b - 2.2, y + 0.7, y + 2.8]]):
				_k(n, r[0], r[1], r[2], r[3], 0.0, 0.1, Color(0.25, 0.25, 0.26))
			var wand: Transform3D = n.basis
			Kram.setze(n, wand * Transform3D(Basis(), Vector3(0, y, 0)))
			n.scheibe(a + 0.4, a + b - 2.2, 0.7, 2.8, 0.09, rng.randf())
			Kram.setze(n, wand)
			for g in 7:
				var q := lerpf(a + 0.5, a + b - 2.3, g / 6.0)
				_k(n, q - 0.02, q + 0.02, y + 0.7, y + 2.8, 0.12, 0.16, Color(0.2, 0.2, 0.2))
			for r: Array in Innen.stuecke(a + b - 1.9, a + b - 0.5, y, y + 2.4, [[a + b - 1.8, a + b - 0.6, y, y + 2.3]]):
				_k(n, r[0], r[1], r[2], r[3], 0.0, 0.1, f.darkened(0.55), Netz.BLECH)
			n.platz("rauchen", Vector3(a + b - 2.6, y, 0.7), 0.2)
			if i % 2 == 0:
				n.platz("trinken", Vector3(a + 2.0, y, 1.0), 0.4)
				n.platz("kauern", Vector3(a + 3.4, y, 0.45), 0.0)
	Kram.beschmiere(n, L, y - 0.1, 0.35, rng)
	Kram.setze(n, T)
	for i in 6:
		_k(n, x0 + 1.0 + i * 8.4, x0 + 1.35 + i * 8.4, y, y + 4.4, 15.0, 15.35, BETON, Netz.BETON)
		n.fest_kiste(Vector3(x0 + 1.17 + i * 8.4, y + 2.2, 15.17), Vector3(0.4, 4.4, 0.4))
	Kram.saecke(n, Vector3(-20, y, 16.6), 8, rng)
	# toter Brunnen: Becken mit Muell, Betonsaeule in der Mitte
	var c := Vector3(-14, y, -8)
	for i in 8:
		var w := TAU * i / 8.0
		n.kiste(c + Vector3(cos(w) * 4.6, 0.3, sin(w) * 4.6), Vector3(0.5, 0.6, 3.9), BETON, Netz.BETON, Netz.MATT, 0.0, -w)
		n.fest_kiste(c + Vector3(cos(w) * 4.6, 0.3, sin(w) * 4.6), Vector3(0.5, 0.6, 3.9), -w)
		if i % 2 == 0:
			n.platz("sitzen", c + Vector3(cos(w) * 4.75, 0.12, sin(w) * 4.75), PI * 0.5 - w)
	for i in 3:
		n.kiste(c + Vector3(0, 0.9 + i * 1.7, 0), Vector3(1.7 - i * 0.35, 1.8, 1.7 - i * 0.35), BETON.darkened(0.08 * i), Netz.BETON, Netz.MATT, 0.0, 0.5 * i)
	n.kugel(c + Vector3(0, 6.6, 0), Vector3(1.3, 1.3, 1.3), Color(0.5, 0.42, 0.3), Netz.GLATT, Netz.METALL, 12, 7)
	n.rolle(c + Vector3(0, 6.6, 0), 2.1, 2.1, 0.08, Color(0.45, 0.4, 0.32), Netz.GLATT, Netz.METALL, 12, Basis(Vector3.BACK, 0.5))
	n.fest_kiste(c + Vector3(0, 3.0, 0), Vector3(1.6, 6.0, 1.6))
	Kram.saecke(n, c + Vector3(2.4, 0.1, 1.2), 5, rng)
	Kram.einkaufswagen(n, c + Vector3(-2.4, 0.05, 1.5), 0.9, true, rng)
	Kram.streu(n, c + Vector3(0, 0.06, 0), 3.4, 24, rng)
	Kram.streu(n, Vector3(0, y + 0.05, -6), 40.0, 70, rng, 22.0)
	# Buden und Bruestung zur Stadt
	for b2 in [[14.0, "DÖNER", Color(0.5, 0.16, 0.12)], [24.0, "BIER", Color(0.18, 0.3, 0.42)]]:
		var o := Kram.ein(n, Vector3(b2[0], y, -14), PI)
		_k(n, -2.4, 2.4, 0.0, 2.7, -1.5, 1.2, b2[2], Netz.BLECH)
		_k(n, -2.1, 2.1, 1.1, 2.3, 1.2, 1.26, Color(0.95, 0.8, 0.5), Netz.GLATT, Netz.LEUCHT)
		_k(n, -2.5, 2.5, 0.98, 1.08, 1.2, 1.7, Color(0.6, 0.6, 0.58))
		_k(n, -2.6, 2.6, 2.7, 2.82, -1.6, 2.3, Color(0.3, 0.3, 0.3), Netz.BLECH)
		_k(n, -2.4, 2.4, 2.85, 3.55, 1.1, 1.25, Color(0.9, 0.86, 0.74))
		Schrift.schreibe(n, Vector3(0, 3.2, 1.28), b2[1], 0.5, Color(0.6, 0.1, 0.08), Netz.MATT, 0.03)
		n.fest_kiste(Vector3(0, 1.4, 0), Vector3(4.8, 2.8, 3.0))
		n.platz("verkauf", Vector3(1.9, 0, 2.1), -0.6)
		n.platz("trinken", Vector3(-0.8, 0, 2.7), PI)
		n.platz("kunde", Vector3(0.4, 0, 2.9), PI)
		Kram.setze(n, o)
	for i in 5:
		Kram.bank(n, Vector3(-36 + i * 15.0, y, -29.5), PI, i == 3)
	Kram.feuertonne(n, Vector3(6, y, 4))
	n.platz("gebeugt", Vector3(-26, y, -4), 1.0)
	n.platz("gebeugt", Vector3(9.5, y, -21), 2.4)
	n.platz("liegen", Vector3(-34, y, 13.0), 1.57)
	n.platz("hocken", Vector3(-30, y, -16), 0.5)
	n.platz("hocken", Vector3(-29, y, -14.2), 3.4)
	Kram.auto(n, Vector3(38, y, -6), 0.0, "gelaende", Color(0.12, 0.12, 0.14))
	Kram.auto(n, Vector3(33.6, y, -7), 0.08, "limousine", Color(0.5, 0.52, 0.55))
	Kram.auto(n, Vector3(29.4, y, -6), -0.05, "kombi", Color(0.1, 0.09, 0.09), false)
	Kram.treppe(n, -14.0, -46, S0, -32, P1)
	Kram.treppe(n, 26.0, -46, S0, -32, P1)
	_baeume(n, [Vector3(-38, y, -20), Vector3(-38, y, 4), Vector3(3, y, -24), Vector3(40, y, -20)], rng)


## Lange Riegel hintereinander, am Giebel ein altes Wandbild
static func _riegel(n: RefCounted, T: Transform3D, rng: RandomNumberGenerator) -> void:
	_haus(n, T, -42, -3, -44, -32, S0, 11, rng, 2, [0, 2], 0.9, "BLOCK A")
	_haus(n, T, 3, 42, -44, -32, S0, 8, rng, 2, [0, 2], 0.9, "BLOCK B")
	_wandbild(n, T, -42.0, -44, -32, 9.0, 33.5, true)
	Kram.treppe(n, 0.0, -24, S0, -14, S1)
	Kram.treppe(n, 38.0, 8, S1, 18, S2)
	_belag(n, -2.9, 2.9, -49.5, -24.2, S0, Color(0.55, 0.54, 0.5), Netz.BETON)
	for s in [-1.0, 1.0]:          # links und rechts vom Betonweg, nie darunter (flackert)
		_belag(n, minf(s * 2.9, s * 43.5), maxf(s * 2.9, s * 43.5), -31.8, -25.2, S0)
	Kram.rohre(n, Vector3(-43, S1, 6.0), 0.0, 78.0, 43.0)
	Kram.waesche(n, Vector3(-34, S1, -6), 0.0, 10.0, rng)
	Kram.waesche(n, Vector3(-20, S1, -6), 0.0, 8.0, rng)
	Kram.stange(n, Vector3(-6, S1, -3), 0.0)
	Kram.spielplatz(n, Vector3(22, S1, -5), 0.0, rng)
	Kram.bank(n, Vector3(10, S1, 1.5), PI, false)
	Kram.bank(n, Vector3(14, S1, 1.5), PI, true)
	Kram.feuertonne(n, Vector3(-28, S1, 0.5))
	Kram.sperrmuell(n, Vector3(-12, S1, -11), 0.0, rng)
	Kram.sperrmuell(n, Vector3(33, S0, -27.5), 0.1, rng)
	Kram.auto(n, Vector3(-30, S0, -28.5), 1.57, "pritsche", Color(0.4, 0.32, 0.2))
	Kram.auto(n, Vector3(12, S0, -28.4), 1.5, "limousine", Color(0.3, 0.36, 0.3), false)
	Kram.auto(n, Vector3(21, S0, -28.3), 1.6, "kombi", Color(0.62, 0.6, 0.54))
	Kram.einkaufswagen(n, Vector3(5, S1, -8), 0.3, false, rng)
	Kram.streu(n, Vector3(0, S1 + 0.02, -3), 40.0, 50, rng, 9.0)
	Kram.streu(n, Vector3(0, S0 + 0.05, -28.5), 40.0, 30, rng, 2.6)
	n.platz("hocken", Vector3(-8, S1, 1.8), 2.8)
	n.platz("hocken", Vector3(-9.6, S1, 0.6), 1.2)
	n.platz("gebeugt", Vector3(4.5, S1, -3), 0.2)
	n.platz("kauern", Vector3(-3.6, S0, -31.55), 0.0)
	n.platz("liegen", Vector3(30, S1, 2.6), 1.4)
	_haus(n, T, -38, 26, 21, 33, S2, 9, rng, 2, [0], 0.8, "BLOCK C")
	_baeume(n, [Vector3(34, S2, 25), Vector3(41, S2, 30), Vector3(-41, S1, -2), Vector3(40, S1, -3), Vector3(8, S1, -11)], rng)


## Wie in Medinghoven: Haeuser klettern in Terrassen den Hang hinauf
static func _terrassen(n: RefCounted, T: Transform3D, rng: RandomNumberGenerator) -> void:
	for s in 3:
		var x0 := -42.0 + s * 28.5
		var x1 := x0 + 24.5
		var farbe := Color.html(["#a8a094", "#9c9a92", "#b0a48e"][s])
		var hoch := 7 + s % 2
		var ruck := 3.1
		var z1 := -14.5
		var erd := _erd(S0)
		var hinten_vor := z1
		for e in hoch:
			var zf := -46.0 + e * ruck
			var y := erd + e * STOCK if e > 0 else S0
			var oben := erd + (e + 1) * STOCK
			var hinten := z1 if oben < S1 + 1.0 else 4.0
			var L := _wand(n, T, x0, zf, x1, hinten, 2)
			if e == 0:
				n.platte(Vector3(0, S0 - 1.0, 0), Vector3(L, S0 - 1.0, 0), Vector3(L, erd, 0), Vector3(0, erd, 0), farbe.darkened(0.3), Netz.BETON)
			n.fassade(Vector3.ZERO, Vector3(L, 0, 0), erd + e * STOCK, oben, farbe, Netz.BETON, PLATTE, 0.0, STOCK)
			# Bruestungen aus Sichtbeton mit Pflanztroegen, darueber wuchert es
			if e > 0:
				var zz := ruck - 0.02
				_k(n, 0.0, L, y - 0.35, y + 0.95, zz, zz + 0.4, farbe.darkened(0.15), Netz.BETON)
				n.fest_kiste(Vector3(L * 0.5, y + 0.3, zz + 0.2), Vector3(L, 1.3, 0.42))
				for t in range(0, 5):
					_k(n, t * L / 4.0 - 0.1, t * L / 4.0 + 0.1, y, y + 1.9, 0.0, ruck, farbe.darkened(0.25), Netz.BETON)
					n.fest_kiste(Vector3(t * L / 4.0, y + 0.95, ruck * 0.5), Vector3(0.22, 1.9, ruck))
					if t < 4:
						var mx := (t + 0.5) * L / 4.0
						var was := rng.randf()
						if was < 0.4:
							n.baeume.append([n.basis * Vector3(mx + rng.randf_range(-1.5, 1.5), y + 1.05, zz + 0.2), 0.6, rng.randf() * TAU, 3 + rng.randi() % 3])
						elif was < 0.6:
							_schuessel(n.fuer_mittel(), Vector3(mx, y + 0.95, zz + 0.4))
						elif was < 0.8:
							_tuch(n.fuer_mittel(), mx - 1.2, mx + 0.2, y + 0.95, zz + 0.4, 0.4, rng)
						if rng.randf() < 0.5:
							_k(n.fuer_mittel(), mx - 0.6, mx + 0.3, y, y + 0.7, 0.3, 1.0, Color(0.5, 0.4, 0.28))
							n.fest_duenn(Vector3(mx - 0.15, y + 0.35, 0.65), Vector3(0.9, 0.7, 0.7))
			else:
				Kram.beschmiere(n, L, S0, 1.0, rng)
				_eingang(n, L * 0.5, S0, erd, Color(0.4, 0.3, 0.26), rng, ["AM HANG 1", "AM HANG 3", "AM HANG 5"][s], false)
			Kram.setze(n, T)
			var unten := S0 - 1.5 if e == 0 else erd + e * STOCK - 0.3
			for wd in [1, 3]:
				var W := _wand(n, T, x0, zf, x1, hinten, wd)
				var ton := farbe.darkened(0.12 + 0.05 * (e % 2))
				var naht := erd + e * STOCK if e > 0 else unten
				n.platte(Vector3(0, naht, 0), Vector3(W, naht, 0), Vector3(W, oben, 0), Vector3(0, oben, 0), ton, Netz.BETON)
				# wo das Haus nach hinten breiter wird, geht die Wand bis unter die Decke
				if hinten > hinten_vor and e > 0:
					var a := 0.0 if wd == 1 else W - (hinten - hinten_vor)
					var c := a + hinten - hinten_vor
					n.platte(Vector3(a, unten, 0), Vector3(c, unten, 0), Vector3(c, naht, 0), Vector3(a, naht, 0), ton, Netz.BETON)
			hinten_vor = hinten
			if hinten > 0.0:
				var W := _wand(n, T, x0, zf, x1, hinten, 0)
				var ab := maxf(erd + e * STOCK, _erd(S1))
				if ab < oben - 0.1:
					n.fassade(Vector3.ZERO, Vector3(W, 0, 0), ab, oben, farbe, Netz.BETON, PLATTE, 0.0, STOCK)
				if erd + e * STOCK <= S1:
					n.platte(Vector3(0, S1 - 1.0, 0), Vector3(W, S1 - 1.0, 0), Vector3(W, _erd(S1), 0), Vector3(0, _erd(S1), 0), farbe.darkened(0.3), Netz.BETON)
					Kram.beschmiere(n, W, S1, 0.8, rng)
			Kram.setze(n, T)
			n.fest_kiste(Vector3((x0 + x1) * 0.5, (unten + oben) * 0.5, (zf + hinten) * 0.5), Vector3(x1 - x0, oben - unten, hinten - zf))
			var bis := zf + ruck if e < hoch - 1 else hinten
			n.platte(Vector3(x0, oben, bis), Vector3(x1, oben, bis), Vector3(x1, oben, zf), Vector3(x0, oben, zf), Color(0.45, 0.44, 0.42), Netz.BETON)
			if e == hoch - 1:
				_dach(n, x0, x1, zf, hinten, oben, rng)
	Kram.treppe(n, -15.5, -24, S0, -14, S1)
	Kram.treppe(n, 13.0, -24, S0, -14, S1)
	Kram.treppe(n, 42.0, 8, S1, 18, S2)
	_haus(n, T, -40, -4, 20.5, 32.5, S2, 7, rng, 2, [0], 0.8, "NR 40")
	_haus(n, T, 8, 32, 19.5, 33, S2, 13, rng, 3, [2, 0], 0.8)
	Kram.feuertonne(n, Vector3(-15.5, S1, 6.3))
	Kram.bank(n, Vector3(13, S1, 6.6), PI, false)
	Kram.sperrmuell(n, Vector3(2, S2, 24), 1.57, rng)
	Kram.sperrmuell(n, Vector3(-14.4, S0, -40), 1.57, rng)
	Kram.reifen(n, Vector3(14, S0, -42), 3)
	n.platz("hocken", Vector3(13, S0, -45), 3.0)
	n.platz("hocken", Vector3(12, S0, -47), 0.6)
	n.platz("gebeugt", Vector3(3.5, S2, 29), 0.4)
	n.platz("liegen", Vector3(-15.6, S0, -30), 0.1)
	Kram.streu(n, Vector3(0, S1 + 0.02, 6), 40.0, 34, rng, 1.6)
	Kram.streu(n, Vector3(0, S0 + 0.05, -48), 40.0, 24, rng, 1.4)
	_baeume(n, [Vector3(2, S2, 31), Vector3(38, S2, 28), Vector3(-41, S1, 6.5)], rng)


## Schrottplatz: Autostapel, Presse, Bude, ringsum Betonzaun
static func _schrottplatz(n: RefCounted, T: Transform3D, rng: RandomNumberGenerator) -> void:
	_belag(n, -43.5, 43.5, -31.5, 33.5, P1, Color(0.42, 0.37, 0.3), Netz.KIES)
	Kram.betonzaun(n, Vector3(-4, P1, -31.2), PI, 39.0, rng)
	Kram.betonzaun(n, Vector3(43, P1, -31.2), PI, 40.0, rng)
	Kram.betonzaun(n, Vector3(-43, P1, 33.2), 0.0, 60.0, rng, false)
	Kram.betonzaun(n, Vector3(-43.3, P1, -31.2), -PI * 0.5, 64.0, rng)
	Kram.betonzaun(n, Vector3(43.3, P1, 33.2), PI * 0.5, 64.0, rng)
	var arten := ["limousine", "kombi", "gelaende", "lieferwagen", "pritsche"]
	var farben := ["#6a3a2c", "#4a5560", "#75704f", "#3a4a40", "#8a8478", "#5a2f2a", "#30343c", "#7a5a2c"]
	for reihe in 2:
		for i in 6:
			var hoch := 1 + (i * 3 + reihe) % 3
			var p := Vector3(-38.0 + i * 5.2 + (24.0 if reihe and i > 3 else 0.0), P1, 26.0 if reihe == 0 else 10.0)
			for h in hoch:
				Kram.auto(n, p + Vector3(rng.randf_range(-0.15, 0.15), h * 1.02, rng.randf_range(-0.2, 0.2)), (PI if h % 2 else 0.0) + rng.randf_range(-0.07, 0.07), arten[(i + h * 2 + reihe) % 3], Color.html(farben[rng.randi() % farben.size()]), false, 0.72)
	# Ladekran mit Greifer
	var c := Vector3(6, P1, -2)
	n.kiste(c + Vector3(0, 0.6, 0), Vector3(3.0, 0.9, 4.4), Color(0.2, 0.2, 0.2), Netz.GLATT, Netz.MATT, 0.0, 0.0, true)
	n.kiste(c + Vector3(0, 1.9, -0.3), Vector3(2.6, 1.6, 3.2), Color(0.78, 0.58, 0.16), Netz.BLECH, Netz.MATT, 0.0, 0.4, true)
	n.kiste(c + Vector3(0.9, 3.1, 0.5), Vector3(1.1, 1.3, 1.3), GLAS, Netz.GLATT, Netz.METALL, 0.0, 0.4)
	n.schlauch([c + Vector3(0, 2.6, 0.6), c + Vector3(-2.2, 8.2, 4.6), c + Vector3(-4.6, 7.4, 9.0)], 0.24, Color(0.78, 0.58, 0.16), Netz.MATT, 6)
	n.schlauch([c + Vector3(-4.6, 7.4, 9.0), c + Vector3(-4.6, 4.7, 9.2)], 0.05, Color(0.15, 0.15, 0.15))
	for i in 4:
		var w := TAU * i / 4.0
		n.schlauch([c + Vector3(-4.6, 4.7, 9.2), c + Vector3(-4.6 + cos(w) * 0.9, 4.2, 9.2 + sin(w) * 0.9), c + Vector3(-4.6 + cos(w) * 0.4, 3.4, 9.2 + sin(w) * 0.4)], 0.09, Color(0.3, 0.26, 0.22))
	# Presse, Wuerfel aus Blech
	_k(n, 22.0, 30.0, P1, P1 + 3.4, 18.0, 23.0, Color(0.25, 0.33, 0.36), Netz.BLECH)
	_k(n, 21.6, 30.4, P1 + 3.4, P1 + 3.8, 17.6, 23.4, Color(0.62, 0.5, 0.14), Netz.BLECH)
	n.fest_kiste(Vector3(26, P1 + 1.9, 20.5), Vector3(8.4, 3.8, 5.4))
	for i in 9:
		n.kiste(Vector3(33.4 + (i % 3) * 1.6, P1 + 0.62 + (i / 6) * 1.25, 15.0 + ((i / 3) % 2) * 1.6), Vector3(1.4, 1.22, 1.4), Color.html(farben[i % 8]), Netz.BLECH, Netz.MATT, 0.0, rng.randf_range(-0.1, 0.1), true)
	# Bude des Schrotthaendlers
	_k(n, 24.0, 32.0, P1 + 0.4, P1 + 3.0, -26.0, -22.6, Color(0.42, 0.5, 0.46), Netz.BLECH)
	_k(n, 23.8, 32.2, P1 + 3.0, P1 + 3.12, -26.2, -22.2, Color(0.3, 0.3, 0.3), Netz.BLECH)
	n.fest_kiste(Vector3(28, P1 + 1.5, -24.3), Vector3(8.2, 3.2, 3.8))
	_k(n, 25.0, 27.4, P1 + 1.4, P1 + 2.4, -22.6, -22.54, GLAS, Netz.GLATT, Netz.METALL)
	_k(n, 29.4, 30.4, P1 + 0.4, P1 + 2.5, -22.6, -22.52, Color(0.3, 0.2, 0.15), Netz.BRETTER)
	Schrift.schreibe(n, Vector3(27.6, P1 + 3.7, -22.4), "SCHROTT IWAN", 0.7, Color(0.85, 0.3, 0.15), Netz.MATT, 0.08)
	Kram.reifen(n, Vector3(19, P1, -25), 6)
	Kram.reifen(n, Vector3(19.8, P1, -24.2), 4)
	Kram.reifen(n, Vector3(18.3, P1, -24.1), 5)
	Kram.feuertonne(n, Vector3(27, P1, -17))
	Kram.sofa(n.fuer_mittel(), Vector3(27, P1, -13.7), PI, rng)
	Kram.auto(n, Vector3(-16, P1, -20), 0.6, "pritsche", Color(0.3, 0.36, 0.45))
	Kram.auto(n, Vector3(-28, P1, -14), 2.0, "limousine", Color(0.08, 0.08, 0.08), false)
	Kram.auto(n, Vector3(14, P1, 27), 0.4, "lieferwagen", Color(0.55, 0.5, 0.42), false)
	for i in 10:
		n.ding("fass", Vector3(-8.0 + (i % 5) * 0.75, P1 + 0.45, -27.5 + (i / 5) * 0.8), rng.randf(), Color.html(farben[i % 8]).lightened(0.15))
	n.platz("hocken", Vector3(-12.6, P1, -17), -1.0)
	n.platz("hocken", Vector3(24.2, P1, -15.2), 0.8)
	n.platz("trinken", Vector3(31.4, P1, -21.6), 0.2)
	Kram.sperrmuell(n, Vector3(39, P1, -24), -1.4, rng)
	Kram.streu(n, Vector3(0, P1 + 0.03, 0), 40.0, 60, rng, 29.0)
	Kram.treppe(n, -1.6, -46, S0, -32, P1)
	_baeume(n, [Vector3(20, P1, 31), Vector3(28, P1, 32), Vector3(36, P1, 30)], rng)


## Betontreppe im Rohbau von (a, y) nach (b, y + 3.2): Laufplatte, darauf die Stufen, oben und unten in den Decken
static func _lauf(n: RefCounted, y: float, a: float, b: float, z: float) -> void:
	var zahl := 16
	var d := (b - a) / zahl
	for i in zahl:
		var x0 := a + i * d
		_k(n, minf(x0, x0 + d), maxf(x0, x0 + d), y + i * 0.2 - 0.2, y + (i + 1) * 0.2, z, z + 2.0, BETON.darkened(0.07 + 0.05 * (i % 2)), Netz.BETON)
	var lang := Vector2(b - a, 3.2)
	var kipp := atan2(lang.y, lang.x) if b > a else atan2(-lang.y, -lang.x)
	n.kiste(Vector3((a + b) * 0.5, y + 1.37, z + 1.0), Vector3(lang.length() - 0.1, 0.26, 1.94), BETON.darkened(0.14), Netz.BETON, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.BACK, kipp))
	n.fest_dach([Vector3(a, y + 0.1, z), Vector3(a, y + 0.1, z + 2.0), Vector3(b, y + 3.2, z), Vector3(b, y + 3.2, z + 2.0),
		Vector3(a, y - 0.25, z), Vector3(a, y - 0.25, z + 2.0), Vector3(b, y + 2.85, z), Vector3(b, y + 2.85, z + 2.0)])


## Neun Stockwerke unten, dahinter ein nie fertiger Rohbau, in dem Leute hausen
static func _rohbau(n: RefCounted, T: Transform3D, rng: RandomNumberGenerator) -> void:
	_haus(n, T, -42, 42, -45, -33, S0, 9, rng, 2, [0, 2], 0.9, "HAUS 7")
	_belag(n, -43.5, 43.5, -32.8, -24.5, S0)
	Kram.treppe(n, -38.0, -24, S0, -14, S1)
	Kram.treppe(n, 38.0, -24, S0, -14, S1)
	Kram.treppe(n, 0.0, 8, S1, 18, S2)
	# Skelett aus Beton: Decken, Stuetzen, Treppe innen
	var x0 := -26.0
	var x1 := 28.0
	var z0 := -10.0
	var z1 := 5.0
	var stock := 6
	for e in stock + 1:
		var y := S1 + e * 3.2
		if e > 0:
			# Oeffnung fuer die Treppe bei x 8..14
			var weit := x1 - (9.0 if e == stock else 0.0)
			for t in [[x0, 6.0, z0, z1], [6.0, 14.5, z0, -2.0], [14.5, weit, z0, z1]]:
				_k(n, t[0], t[1], y - 0.28, y, t[2], t[3], BETON.darkened(0.06 * (e % 2)), Netz.BETON)
				n.fest_kiste(Vector3((t[0] + t[1]) * 0.5, y - 0.14, (t[2] + t[3]) * 0.5), Vector3(t[1] - t[0], 0.28, t[3] - t[2]))
		if e < stock:
			for i in 7:
				var x := x0 + 0.4 + i * (x1 - x0 - 0.8) / 6.0
				if e == stock - 1 and i > 4:
					continue
				for z in [z0 + 0.4, z1 - 0.4]:
					# bis in die Decke hinein; im Treppenloch ist keine Decke, dort bis zur naechsten Stuetze
					_k(n, x - 0.25, x + 0.25, y - 0.1, y + 3.1, z - 0.25, z + 0.25, BETON, Netz.BETON)
					n.fest_kiste(Vector3(x, y + 1.5, z), Vector3(0.5, 3.2, 0.5))
			_lauf(n, y, 6.0 if e % 2 == 0 else 14.5, 14.5 if e % 2 == 0 else 6.0, 0.0 if e % 2 == 0 else 2.2)
			# Stuetzen an allen vier Ecken des Treppenlochs
			for x in [5.7, 14.8]:
				for z in [-2.3, z1 - 0.4]:
					_k(n, x - 0.22, x + 0.22, y - 0.1, y + 3.1, z - 0.22, z + 0.22, BETON.darkened(0.04), Netz.BETON)
					n.fest_kiste(Vector3(x, y + 1.5, z), Vector3(0.44, 3.2, 0.44))
			# einzelne Waende, voll geschmiert
			for i in 6:
				if rng.randf() < 0.42:
					var wx := x0 + 0.7 + i * (x1 - x0 - 0.8) / 6.0
					if e == stock - 1 and i > 3:
						continue
					_k(n, wx, wx + 8.4, y, y + (2.9 if rng.randf() < 0.7 else 1.4), z0 + 0.3, z0 + 0.5, Color(0.55, 0.36, 0.28), Netz.ZIEGEL)
					n.fest_kiste(Vector3(wx + 4.2, y + 1.4, z0 + 0.4), Vector3(8.4, 2.8, 0.22))
					var alt := Kram.ein(n, Vector3(wx, y, z0 + 0.5))
					Kram.bild(n, 4.0, 1.4, 0.95, rng)
					Kram.setze(n, alt)
	# Bewehrung ragt oben heraus
	for i in 26:
		var x := x0 + 0.4 + (i % 13) * 3.0
		n.fuer_mittel().schlauch([Vector3(x, S1 + stock * 3.2, z0 + 0.4 if i < 13 else z1 - 0.4), Vector3(x + rng.randf_range(-0.3, 0.3), S1 + stock * 3.2 + rng.randf_range(0.7, 1.4), z0 + 0.4 if i < 13 else z1 - 0.4)], 0.025, Kram.ROST)
	Kram.sofa(n.fuer_mittel(), Vector3(-14, S1, -3), 0.4, rng)
	Kram.feuertonne(n, Vector3(-13, S1, 0.5))
	Kram.zelt(n, Vector3(-22, S1, -4), 1.2, rng)
	Kram.zelt(n, Vector3(24, S1, -4), -1.0, rng)
	n.platz("kauern", Vector3(2.0, S1, -8.9), 0.0)
	n.platz("liegen", Vector3(-6, S1, -5), 0.8)
	Kram.streu(n, Vector3(0, S1 + 0.02, -3), 40.0, 50, rng, 9.0)
	Kram.sperrmuell(n, Vector3(-36, S1, 2), 0.6, rng)
	Kram.betonzaun(n, Vector3(-30, S1, 7.4), 0.0, 26.0, rng)
	Kram.betonzaun(n, Vector3(34, S1, 7.4), PI, 30.0, rng)
	Kram.auto(n, Vector3(26, S0, -28), 1.6, "limousine", Color(0.5, 0.2, 0.15))
	Kram.auto(n, Vector3(-20, S0, -28.4), 1.5, "gelaende", Color(0.2, 0.22, 0.2), false)
	Kram.sperrmuell(n, Vector3(4, S0, -27), 0.0, rng)
	_haus(n, T, 6, 42, 21, 33, S2, 5, rng, 2, [0], 0.8, "HAUS 8")
	Kram.bank(n, Vector3(-12, S2, 24), PI, true)
	Kram.bank(n, Vector3(-20, S2, 24), PI, false)
	n.platz("gebeugt", Vector3(-16, S2, 22), 2.9)
	_baeume(n, [Vector3(-34, S2, 26), Vector3(-28, S2, 30), Vector3(-22, S2, 31), Vector3(-10, S2, 30), Vector3(-40, S2, 32), Vector3(40, S1, 0), Vector3(-41, S1, -9), Vector3(-4, S2, 32)], rng)


## Drei Tuerme auf dem Huegel, davor Rohre und Hof
static func _tuerme(n: RefCounted, T: Transform3D, rng: RandomNumberGenerator) -> void:
	for i in 3:
		_haus(n, T, -40.0 + i * 31.0, -22.0 + i * 31.0, 13, 31, P1, [16, 13, 17][i], rng, 2, [1, 3], 0.9, "TURM %d" % (i + 1))
	Kram.rohre(n, Vector3(-42, P1, -17), 0.0, 84.0, 42.0)
	Kram.treppe(n, 0.0, -46, S0, -32, P1)
	_belag(n, -43.5, 43.5, 3.5, 12.9, P1)
	_belag(n, -2.4, 2.4, -31.8, 3.4, P1, Color(0.55, 0.54, 0.5), Netz.BETON)
	Kram.spielplatz(n, Vector3(-26, P1, -4), 0.2, rng)
	Kram.feuertonne(n, Vector3(12, P1, -7))
	Kram.sofa(n.fuer_mittel(), Vector3(12, P1, -3.6), PI, rng)
	Kram.sofa(n.fuer_mittel(), Vector3(15.6, P1, -7.4), -1.5, rng)
	Kram.bank(n, Vector3(-8, P1, -26), PI, false)
	Kram.bank(n, Vector3(8, P1, -26), PI, true)
	Kram.bank(n, Vector3(22, P1, -26), PI, false)
	Kram.waesche(n, Vector3(24, P1, -8), 0.3, 10.0, rng)
	Kram.stange(n, Vector3(34, P1, -1), 0.0)
	Kram.sperrmuell(n, Vector3(-15.6, P1, 20), 1.57, rng)
	Kram.sperrmuell(n, Vector3(15.6, P1, 22), 1.57, rng)
	Kram.auto(n, Vector3(-30, P1, 8.6), 1.57, "kombi", Color(0.42, 0.44, 0.4), false)
	Kram.auto(n, Vector3(-16, P1, 8.4), 1.5, "limousine", Color(0.55, 0.5, 0.35))
	Kram.auto(n, Vector3(24, P1, 8.6), 1.6, "lieferwagen", Color(0.1, 0.09, 0.09), false)
	for i in 3:
		n.ding("container", Vector3(4.6 + i * 2.8, P1 + 0.74, 6.0), PI * 0.5, [Color(0.25, 0.4, 0.3), Color(0.35, 0.35, 0.36), Color(0.5, 0.42, 0.15)][i])
	Kram.saecke(n, Vector3(13, P1, 6.6), 9, rng)
	n.platz("gebeugt", Vector3(-6, P1, -10), 0.6)
	n.platz("gebeugt", Vector3(-8.5, P1, -8), 2.2)
	n.platz("liegen", Vector3(20, P1, -21), 0.9)
	n.platz("hocken", Vector3(5.5, P1, 0), 0.4)
	n.platz("hocken", Vector3(6.6, P1, 1.9), 3.6)
	Kram.streu(n, Vector3(0, P1 + 0.02, -8), 40.0, 64, rng, 20.0)
	_baeume(n, [Vector3(-38, P1, -10), Vector3(-12, P1, -24), Vector3(30, P1, -24), Vector3(38, P1, -12), Vector3(-34, P1, -27), Vector3(0, P1, 24) + Vector3(-14, 0, 6)], rng)


## Bolzkaefig, Zeltlager unter Baeumen, dahinter ein langer Block
static func _lager(n: RefCounted, T: Transform3D, rng: RandomNumberGenerator) -> void:
	_haus(n, T, -42, 42, 21, 33, P1, 7, rng, 2, [2, 0], 0.9, "HAUS 9")
	_belag(n, -43.5, 43.5, 14.5, 20.9, P1)
	Kram.treppe(n, -4.0, -46, S0, -32, P1)
	# Kaefig: Maschendraht als Stangen, zwei Tore
	var a := Vector3(-42, P1, -28)
	var b := Vector3(-12, P1, 10)
	_belag(n, a.x, b.x, a.z, b.z, P1, Color(0.44, 0.4, 0.36))
	var o: RefCounted = n.fuer_mittel()
	var draht := Color(0.42, 0.43, 0.42)
	for s in 4:
		var L := 30.0 if s % 2 == 0 else 38.0
		var alt := Kram.ein(o, [Vector3(a.x, P1, b.z), Vector3(b.x, P1, b.z), Vector3(b.x, P1, a.z), Vector3(a.x, P1, a.z)][s], [0.0, PI * 0.5, PI, -PI * 0.5][s])
		var teile := [[0.0, L]] if s != 1 else [[0.0, 17.0], [19.5, L]]
		for t in teile:
			var x: float = t[0]
			while x < t[1] + 0.01:
				_k(o, x - 0.04, x + 0.04, 0.0, 4.0, -0.04, 0.04, draht)
				x += (t[1] - t[0]) / maxi(1, roundi((t[1] - t[0]) / 3.0))
			for y in 9:
				_k(o, t[0], t[1], 0.4 + y * 0.44, 0.425 + y * 0.44, -0.012, 0.012, draht)
			o.fest_duenn(Vector3((t[0] + t[1]) * 0.5, 2.0, 0), Vector3(t[1] - t[0], 4.0, 0.12))
		Kram.setze(o, alt)
	for z in [a.z + 1.0, b.z - 1.0]:
		for x in [-29.0, -25.0]:
			_k(n, x - 0.06, x + 0.06, P1, P1 + 2.2, z - 0.06, z + 0.06, Color(0.8, 0.79, 0.74))
			n.fest_duenn(Vector3(x, P1 + 1.1, z), Vector3(0.14, 2.2, 0.14))
		_k(n, -29.0, -25.0, P1 + 2.14, P1 + 2.26, z - 0.06, z + 0.06, Color(0.8, 0.79, 0.74))
	for l in [[a.x + 0.6, b.x - 0.6, -9.05, -8.95], [a.x + 0.6, a.x + 0.7, a.z + 0.6, b.z - 0.6], [b.x - 0.7, b.x - 0.6, a.z + 0.6, b.z - 0.6]]:
		_belag(n, l[0], l[1], l[2], l[3], P1, Color(0.75, 0.74, 0.68), Netz.GLATT, 0.05)
	n.ding("ball", Vector3(-24, P1 + 0.18, -4), 0.4)
	n.platz("rauchen", Vector3(-13.0, P1, -2), -1.5)
	n.platz("hocken", Vector3(-39.5, P1, 6), 0.8)
	n.platz("hocken", Vector3(-38, P1, 8), 2.6)
	# Zeltlager
	var g := 0
	for p in [Vector3(8, P1, -22), Vector3(17, P1, -26), Vector3(26, P1, -19), Vector3(35, P1, -25), Vector3(12, P1, -9), Vector3(33, P1, -8), Vector3(24, P1, 2)]:
		Kram.zelt(n, p, [0.3, -0.4, 0.8, -0.9, 1.9, -1.8, 3.0][g], rng)
		g += 1
	Kram.feuertonne(n, Vector3(21, P1, -10))
	Kram.sofa(n.fuer_mittel(), Vector3(21, P1, -6.6), PI, rng)
	Kram.einkaufswagen(n, Vector3(15, P1, -17), 0.4, false, rng)
	Kram.einkaufswagen(n, Vector3(30, P1, -13), 2.4, false, rng)
	Kram.sperrmuell(n, Vector3(5, P1, 4), 0.4, rng)
	Kram.sperrmuell(n, Vector3(40, P1, -1), -1.4, rng)
	n.platz("gebeugt", Vector3(2.5, P1, -14), 1.2)
	n.platz("gebeugt", Vector3(28.4, P1, -4), 2.0)
	n.platz("liegen", Vector3(18, P1, -14.5), 0.4)
	n.platz("trinken", Vector3(9, P1, 9), 0.7)
	Kram.streu(n, Vector3(22, P1 + 0.02, -10), 20.0, 60, rng, 19.0)
	_baeume(n, [Vector3(4, P1, -28), Vector3(22, P1, -28), Vector3(40, P1, -17), Vector3(3, P1, -4), Vector3(17, P1, 8), Vector3(38, P1, 8), Vector3(30, P1, 10)], rng)


## Ganz oben am Fluss: niedriger Block, hoher Riegel, alter Wasserturm
static func _gipfel(n: RefCounted, T: Transform3D, rng: RandomNumberGenerator) -> void:
	_haus(n, T, -42, 20, -43, -31, S0, 5, rng, 2, [0], 0.9, "NR 50")
	_haus(n, T, -40, 36, -9.5, 2.5, S1, 12, rng, 2, [0, 2], 0.8, "NR 52")
	_wandbild(n, T, 36.0, -9.5, 2.5, 12.0, 38.0, false)
	Kram.treppe(n, 27.0, -24, S0, -14, S1)
	Kram.treppe(n, 41.0, 8, S1, 18, S2)
	_belag(n, 21.0, 43.0, -49.5, -24.5, S0)
	Kram.auto(n, Vector3(26, S0, -44), 0.1, "limousine", Color(0.3, 0.1, 0.1))
	Kram.auto(n, Vector3(30, S0, -44), 0.0, "kombi", Color(0.36, 0.4, 0.44), false)
	Kram.auto(n, Vector3(38, S0, -44.4), -0.1, "gelaende", Color(0.1, 0.1, 0.11))
	Kram.feuertonne(n, Vector3(33, S0, -33))
	Kram.sofa(n.fuer_mittel(), Vector3(36.6, S0, -33), -1.57, rng)
	Kram.sperrmuell(n, Vector3(24, S0, -28), 0.2, rng)
	# Wasserturm
	var c := Vector3(-22, S2, 26)
	for i in 8:
		var w := TAU * i / 8.0
		n.schlauch([c + Vector3(cos(w) * 4.6, -0.5, sin(w) * 4.6), c + Vector3(cos(w) * 3.4, 17.0, sin(w) * 3.4)], 0.26, BETON, Netz.MATT, 6)
		n.fest_kiste(c + Vector3(cos(w) * 4.5, 1.6, sin(w) * 4.5), Vector3(0.6, 3.2, 0.6))
	for y in [5.0, 11.0]:
		n.rolle(c + Vector3(0, y, 0), 4.35 - y * 0.06, 4.35 - y * 0.06, 0.35, BETON.darkened(0.1), Netz.BETON, Netz.MATT, 12)
	n.rolle(c, 1.1, 1.1, 17.0, Color(0.5, 0.4, 0.34), Netz.ZIEGEL, Netz.MATT, 10)
	n.fest_kiste(c + Vector3(0, 8.5, 0), Vector3(1.9, 17.0, 1.9))
	n.rolle(c + Vector3(0, 16.8, 0), 3.8, 5.8, 2.4, Color(0.56, 0.55, 0.5), Netz.BETON, Netz.MATT, 12)
	n.rolle(c + Vector3(0, 19.2, 0), 5.8, 5.8, 5.0, Color(0.6, 0.58, 0.52), Netz.BETON, Netz.MATT, 12)
	n.rolle(c + Vector3(0, 24.2, 0), 6.1, 0.5, 2.0, Kram.ROST, Netz.BLECH, Netz.MATT, 12)
	n.fest_kiste(c + Vector3(0, 21.0, 0), Vector3(9.6, 7.0, 9.6))
	n.fest_kiste(c + Vector3(0, 21.0, 0), Vector3(9.0, 7.0, 9.0), PI * 0.25)
	Kram.betonzaun(n, Vector3(-40, S2, 33.4), 0.0, 36.0, rng)
	_haus(n, T, 4, 32, 21, 33, S2, 8, rng, 2, [0], 0.8, "NR 54")
	Kram.zelt(n, Vector3(-34, S2, 28), 0.4, rng)
	Kram.zelt(n, Vector3(-10, S2, 29), -0.5, rng)
	Kram.waesche(n, Vector3(-30, S1, 6), 0.0, 10.0, rng)
	Kram.bank(n, Vector3(0, S1, 6.4), PI, false)
	Kram.bank(n, Vector3(12, S1, 6.4), PI, true)
	n.platz("gebeugt", Vector3(6, S1, 5.8), 0.3)
	n.platz("liegen", Vector3(-4, S2, 23), 0.8)
	n.platz("hocken", Vector3(23, S0, -36), 1.0)
	n.platz("hocken", Vector3(24.8, S0, -35), -1.4)
	Kram.streu(n, Vector3(30, S0 + 0.05, -36), 12.0, 24, rng)
	Kram.streu(n, Vector3(0, S1 + 0.02, 5), 38.0, 30, rng, 2.4)
	_baeume(n, [Vector3(39, S1, -2), Vector3(-10, S2, 21), Vector3(38, S2, 26), Vector3(-38, S2, 21), Vector3(24, S1, 6.5), Vector3(-20, S0, -27)], rng)


# ---------------------------------------------------------------- jenseits des Flusses, ueber dem Meer

## Unten langer Riegel und Turm, in der Mitte ein Markt aus Containern, oben ein stiller Block
static func _hafenblick(n: RefCounted, T: Transform3D, rng: RandomNumberGenerator) -> void:
	_haus(n, T, -42, 9, -45, -33, S0, 10, rng, 2, [0, 2], 0.9, "HAFEN 1")
	_haus(n, T, 20, 41, -45, -33, S0, 15, rng, 2, [0, 2], 0.9, "HAFEN 3")
	_wandbild(n, T, 41.0, -45, -33, 14.0, 44.0, false)
	_belag(n, -43.5, 43.5, -32.8, -24.5, S0)
	Kram.treppe(n, -36.0, -24, S0, -14, S1)
	Kram.treppe(n, 14.5, -24, S0, -14, S1)
	Kram.treppe(n, 36.0, 8, S1, 18, S2)
	Kram.auto(n, Vector3(-28, S0, -28.4), 1.5, "lieferwagen", Color(0.4, 0.42, 0.4))
	Kram.auto(n, Vector3(4, S0, -28.4), 1.6, "limousine", Color(0.1, 0.09, 0.09), false)
	Kram.auto(n, Vector3(28, S0, -28.2), 1.55, "kombi", Color(0.4, 0.22, 0.18))
	# Markt: Container mit Klappe, Waren davor
	var worte := ["HANDY", "DÖNER", "KIOSK", "REIFEN", "WETTEN"]
	for i in 5:
		var alt := Kram.ein(n, Vector3(-32.0 + i * 13.5, S1, 3.0), PI)
		var f := Color.html(["#3f6a7c", "#9a4a2e", "#7a7f4a", "#5b4a6a", "#a8702e"][i])
		_k(n, -3.0, 3.0, 0.0, 2.6, -1.25, 1.25, f, Netz.BLECH)
		n.fest_kiste(Vector3(0, 1.3, 0), Vector3(6.0, 2.6, 2.5))
		_k(n, -2.4, 1.0, 1.0, 2.2, 1.25, 1.3, Color(0.1, 0.1, 0.11))
		_k(n, -2.5, 1.1, 0.9, 1.0, 1.25, 1.75, Color(0.45, 0.35, 0.25), Netz.BRETTER)
		n.kiste(Vector3(-0.7, 2.45, 1.95), Vector3(3.6, 0.05, 1.5), f.darkened(0.2), Netz.BLECH, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.RIGHT, 0.2))
		n.fest_huelle(Vector3(-0.7, 2.45, 1.95), Vector3(3.6, 0.4, 1.5))
		n.fest_schraeg(Vector3(-0.7, 2.45, 1.95), Vector3(3.6, 0.08, 1.5), Basis(Vector3.RIGHT, 0.2))
		_k(n, 1.5, 2.6, 0.0, 2.1, 1.25, 1.31, f.darkened(0.35), Netz.BLECH)
		Schrift.schreibe(n, Vector3(0, 2.72, 1.2), worte[i], 0.62, Color(1.0, 0.85, 0.5) if i % 2 else Color(1.0, 0.45, 0.4), Netz.LEUCHT, 0.06)
		Kram.tag(n, 1.4, 0.3, 0.8, Color.html(Kram.GRELL[i]), rng)
		n.platz("kunde", Vector3(-1.4, 0, 2.4), PI)
		n.platz("rauchen", Vector3(2.0, 0, 1.75), 0.0)
		n.ding("kiste", Vector3(-2.6, 0.35, 2.6), rng.randf())
		if i == 3:
			for k in 4:
				Kram.reifen(n, Vector3(2.6 + (k % 2) * 0.9, 0, 3.0 + (k / 2) * 0.9), 1 + k)
		Kram.setze(n, alt)
	Kram.feuertonne(n, Vector3(-18, S1, -7))
	Kram.sofa(n.fuer_mittel(), Vector3(-18, S1, -10.4), 0.0, rng)
	Kram.waesche(n, Vector3(10, S1, -9), 0.0, 10.0, rng)
	Kram.sperrmuell(n, Vector3(30, S1, -10), 0.2, rng)
	Kram.streu(n, Vector3(0, S1 + 0.02, -3), 40.0, 60, rng, 9.0)
	n.platz("gebeugt", Vector3(-6, S1, -6), 0.8)
	n.platz("hocken", Vector3(24, S1, -5), 2.0)
	_haus(n, T, -40, 28, 21, 33, S2, 7, rng, 2, [0], 0.8, "HAFEN 5")
	_baeume(n, [Vector3(34, S2, 25), Vector3(40, S2, 31), Vector3(-41, S1, -9), Vector3(41, S1, -4), Vector3(4, S1, -11)], rng)


## Drei riesige Bloecke um einen engen Hof: hier kommt kaum Sonne hin
static func _zwinger(n: RefCounted, T: Transform3D, rng: RandomNumberGenerator) -> void:
	_haus(n, T, -42, 42, 21, 33, P1, 14, rng, 2, [2, 0], 0.9, "HAUS 60")
	_haus(n, T, -42, -30, -30, 12, P1, 11, rng, 1, [1, 3], 0.9, "HAUS 61")
	_haus(n, T, 30, 42, -30, 12, P1, 9, rng, 3, [3, 1], 0.9, "HAUS 62")
	Kram.treppe(n, 0.0, -46, S0, -32, P1)
	_belag(n, -28.0, 28.0, 8.0, 19.5, P1)
	_belag(n, -2.4, 2.4, -31.8, 8.0, P1, Color(0.55, 0.54, 0.5), Netz.BETON)
	_belag(n, 6.0, 24.0, -24.0, -4.0, P1, Color(0.4, 0.42, 0.4))
	# Korbplatz
	for s in [-1.0, 1.0]:
		var z: float = -14.0 + s * 9.4
		_k(n, 14.92, 15.08, P1, P1 + 3.6, z - 0.08, z + 0.08, Kram.ROST)
		_k(n, 14.1, 15.9, P1 + 2.9, P1 + 4.0, z - s * 0.5 - 0.04, z - s * 0.5 + 0.04, Color(0.72, 0.7, 0.64), Netz.BRETTER)
		n.fest_duenn(Vector3(15.0, P1 + 2.0, z), Vector3(0.2, 4.0, 0.2))
		var ring := []
		for i in 11:
			ring.append(Vector3(15.0 + cos(TAU * i / 10.0) * 0.24, P1 + 3.05, z - s * 0.82 + sin(TAU * i / 10.0) * 0.24))
		n.fuer_mittel().schlauch(ring, 0.02, Color(0.8, 0.3, 0.15), Netz.MATT, 4)
	_belag(n, 6.0, 24.0, -14.05, -13.95, P1, Color(0.75, 0.74, 0.68), Netz.GLATT, 0.05)
	n.ding("ball", Vector3(17, P1 + 0.18, -11), 0.4)
	Kram.feuertonne(n, Vector3(-14, P1, -10))
	Kram.sofa(n.fuer_mittel(), Vector3(-14, P1, -6.6), PI, rng)
	Kram.sofa(n.fuer_mittel(), Vector3(-17.6, P1, -10.0), 1.5, rng)
	Kram.waesche(n, Vector3(-24, P1, -24), 0.2, 9.0, rng)
	Kram.stange(n, Vector3(-9, P1, -22), 0.4)
	Kram.sperrmuell(n, Vector3(-22, P1, 3), 0.4, rng)
	Kram.sperrmuell(n, Vector3(24, P1, 3), -0.4, rng)
	Kram.auto(n, Vector3(-20, P1, 13), 1.5, "limousine", Color(0.1, 0.09, 0.09), false)
	Kram.auto(n, Vector3(-6, P1, 13.4), 1.6, "gelaende", Color(0.14, 0.14, 0.16))
	Kram.auto(n, Vector3(10, P1, 13), 1.5, "kombi", Color(0.45, 0.42, 0.34))
	for i in 3:
		n.ding("container", Vector3(19.6 + i * 2.8, P1 + 0.74, 9.6), PI * 0.5, [Color(0.25, 0.4, 0.3), Color(0.35, 0.35, 0.36), Color(0.5, 0.42, 0.15)][i])
	n.platz("gebeugt", Vector3(-4.6, P1, -15), 0.6)
	n.platz("hocken", Vector3(4.5, P1, -8), 1.2)
	n.platz("hocken", Vector3(4.4, P1, -10.4), 1.9)
	n.platz("liegen", Vector3(-26, P1, 5.6), 0.9)
	Kram.streu(n, Vector3(0, P1 + 0.02, -8), 28.0, 60, rng, 20.0)
	_baeume(n, [Vector3(-10, P1, -28), Vector3(12, P1, -29), Vector3(-24, P1, -15), Vector3(26, P1, -28), Vector3(-4.8, P1, 3)], rng)
