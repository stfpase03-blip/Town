extends RefCounted
## Hafenviertel an Land (Spalte vor dem Kai). Koordinaten ab Mitte der Zelle, Grundstueck -50 ... 50.
## Je Reihe: Tanklager, Containerplatz, Lagerhallen, Fischmarkt mit Kneipen, Werft.

const Netz := preload("res://bau/netz.gd")
const Plan := preload("res://stadt/plan.gd")
const Fluss := preload("res://stadt/fluss.gd")
const S := preload("res://stadt/schiffe.gd")
const Kai := preload("res://stadt/kai.gd")
const Schrift := preload("res://bau/schrift.gd")
const Altbauten := preload("res://stadt/altbauten.gd")
const Baum := preload("res://stadt/baum.gd")

const Y := 0.15
const BETON := Color(0.6, 0.59, 0.56)
const EISEN := Color(0.11, 0.13, 0.12)
const WEISS := Color(0.88, 0.88, 0.85)
const GELB := Color(0.9, 0.7, 0.14)
const HOLZ := Color(0.46, 0.35, 0.25)


static func _k(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	Fluss._k(n, x0, x1, y0, y1, z0, z1, farbe, schicht, art)


static func _kf(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	S._kf(n, x0, x1, y0, y1, z0, z1, farbe, schicht, art)


static func baue(n: RefCounted, zelle: Vector2i, m: Vector3, rng: RandomNumberGenerator) -> void:
	var t := Transform3D(Basis(), m)
	Fluss._setze(n, t)
	var art := zelle.y - (Plan.VIERTEL["hafen"] as Rect2i).position.y
	var boden := BETON.darkened(0.12) if art != 3 else Color(0.6, 0.55, 0.5)
	Fluss._flach(n, -50.0, -50.0, 50.0, 50.0, Y, boden, Netz.BETON if art != 3 else Netz.STEINE)
	Fluss._fest(n, -50.0, 50.0, 0.0, Y, -50.0, 50.0)
	match art:
		0: _tanklager(n, t, rng)
		1: _containerplatz(n, t, rng)
		2: _lagerhallen(n, t, rng)
		3: _fischmarkt(n, t, rng)
		_: _werft(n, t, rng)
	Fluss._setze(n, Transform3D())


## Zaun rings um das Grundstueck. tore: je Seite (-x, +x, -z, +z) die Mitte der Oeffnung(en)
static func _zaun(n: RefCounted, tore: Array) -> void:
	var k: RefCounted = n.fuer_klein()
	var stahl := Color(0.42, 0.48, 0.5)
	for seite in 4:
		var stellen: Array = tore[seite].duplicate()
		stellen.append(1000.0)
		var von := -49.4
		for tor: float in stellen:
			var bis := minf(tor - 5.0, 49.4)
			if bis > von:
				var quer: float = [-49.4, 49.4, -49.4, 49.4][seite]
				var l := bis - von
				var mi := (von + bis) * 0.5
				for y in [0.35, 1.2, 2.1]:
					if seite < 2:
						_k(n, quer - 0.045, quer + 0.045, Y + y, Y + y + 0.07, von, bis, stahl, Netz.GLATT, Netz.METALL)
					else:
						_k(n, von, bis, Y + y, Y + y + 0.07, quer - 0.045, quer + 0.045, stahl, Netz.GLATT, Netz.METALL)
				var p := von + (3.1 if seite > 1 and von < -49.0 else 0.0)      # Eckpfosten nur einmal
				while p <= bis:
					var o := Vector3(quer, Y, p) if seite < 2 else Vector3(p, Y, quer)
					_k(n, o.x - 0.09, o.x + 0.09, Y, Y + 2.35, o.z - 0.09, o.z + 0.09, stahl)
					p += 3.1
				p = von
				while p <= bis:
					var o := Vector3(quer, Y, p) if seite < 2 else Vector3(p, Y, quer)
					_k(k, o.x - 0.015, o.x + 0.015, Y + 0.3, Y + 2.2, o.z - 0.015, o.z + 0.015, stahl)
					p += 0.42
				n.fest_duenn(Vector3(quer, Y + 1.15, mi) if seite < 2 else Vector3(mi, Y + 1.15, quer), Vector3(0.14, 2.3, l) if seite < 2 else Vector3(l, 2.3, 0.14))
			# Torpfosten
			if tor < 100.0:
				for d in [-4.9, 4.9]:
					var o := Vector3([-49.4, 49.4][seite], Y, tor + d) if seite < 2 else Vector3(tor + d, Y, [-49.4, 49.4][seite - 2])
					_k(n, o.x - 0.25, o.x + 0.25, Y, Y + 2.7, o.z - 0.25, o.z + 0.25, GELB, Netz.BETON)
					n.fest_duenn(o + Vector3(0, 1.35, 0), Vector3(0.5, 2.7, 0.5))
			von = tor + 5.0


# ---------------------------------------------------------------- Tanklager

static func _tanklager(n: RefCounted, t: Transform3D, rng: RandomNumberGenerator) -> void:
	_zaun(n, [[0.0], [2.0], [16.0], [16.0]])
	var nr := 1
	for x in [-34.0, -5.0]:
		for z in [-33.0, -2.0, 32.0]:
			var r := 10.0 if nr % 3 != 1 else 8.8
			_tank(n, t, Vector3(x, Y, z), r, 11.0 + (nr % 3) * 1.6, Color.html(["#d9d6cc", "#cfd4d2", "#d8c9ae"][nr % 3]), nr, rng)
			nr += 1
	Fluss._setze(n, t)
	# Kugeltanks fuer Gas
	for z in [-31.0, -12.0]:
		var p := Vector3(33.0, Y, z)
		n.kugel(p + Vector3(0, 8.6, 0), Vector3(6.2, 6.2, 6.2), Color(0.86, 0.87, 0.86), Netz.GLATT, Netz.LACK, 12, 7)
		n.rolle(p + Vector3(0, 8.2, 0), 6.27, 6.27, 0.7, Color("#b8432c"), Netz.GLATT, Netz.MATT, 12, Basis(), false)
		var ecken := []
		for i in 10:
			var d := Vector3(cos(TAU * i / 10.0), 0, sin(TAU * i / 10.0))
			for q in [[2.0, 2.8], [5.3, 5.4], [6.1, 8.6], [5.3, 11.8], [2.0, 14.4]]:
				ecken.append(p + d * q[0] + Vector3(0, q[1], 0))
			if i % 2 == 0:
				n.schlauch([p + d * 5.9, p + d * 5.9 + Vector3(0, 7.6, 0)], 0.3, Color(0.7, 0.72, 0.72), Netz.MATT, 7)
				n.fest_duenn(p + d * 5.9 + Vector3(0, 3.8, 0), Vector3(0.55, 7.6, 0.55))
		n.fest_dach(ecken)
	# Rohre am Boden, Sammelleitung auf Boecken; der Anfang der Rohrbruecke zum Schiff
	for i in 5:
		var z := -25.6 + i * 0.8
		var f: Color = [Color("#b0532f"), Color(0.7, 0.7, 0.68), Color("#c9a02f"), Color(0.7, 0.7, 0.68), Color("#4a6f86")][i]
		n.schlauch([Vector3(44.9, 6.95, z), Vector3(44.0, 6.7, z), Vector3(44.0, 0.9, z), Vector3(12.4 + i * 0.7, 0.9, z), Vector3(12.4 + i * 0.7, 0.9, 40.0)], 0.24, f, Netz.MATT, 7)
	n.fest_duenn(Vector3(44.0, 3.6, -24.0), Vector3(0.5, 7.0, 3.7))
	n.fest_duenn(Vector3(28.5, 0.72, -24.0), Vector3(31.0, 1.14, 3.7))
	n.fest_duenn(Vector3(13.8, 0.72, 8.0), Vector3(3.3, 1.14, 64.0))
	# Bruecke mit Stufen ueber die Rohre
	for z in [2.0, 26.0]:
		_ueberstieg(n, 13.8, z)
	# Fackel, die brennt
	var fp := Vector3(40.0, Y, 38.0)
	n.rolle(fp, 0.55, 0.35, 30.0, Color(0.72, 0.72, 0.7), Netz.GLATT, Netz.METALL, 8)
	n.fest_duenn(fp + Vector3(0, 15.0, 0), Vector3(0.9, 30.0, 0.9))
	for i in 3:
		var w := TAU * i / 3.0
		n.schlauch([fp + Vector3(0, 21.0, 0), fp + Vector3(cos(w) * 7.0, 0, sin(w) * 7.0)], 0.05, EISEN)
		_kf(n, fp.x + cos(w) * 7.0 - 0.4, fp.x + cos(w) * 7.0 + 0.4, Y, Y + 0.6, fp.z + sin(w) * 7.0 - 0.4, fp.z + sin(w) * 7.0 + 0.4, BETON, Netz.BETON)
	n.rolle(fp + Vector3(0, 30.0, 0), 0.5, 0.95, 1.2, Color(1.0, 0.75, 0.25), Netz.GLATT, Netz.LEUCHT, 8)
	n.rolle(fp + Vector3(0.2, 31.2, 0), 0.95, 0.1, 2.8, Color(1.0, 0.5, 0.12), Netz.GLATT, Netz.LEUCHT, 8)
	Kai._haeuschen(n, 30.0, 10.0, 11.0, 7.0, Color("#7f9aa0"), "LEITSTAND")
	Kai._faesser(n, 22.0, 34.0, rng)
	Kai._faesser(n, 27.0, 34.0, rng)
	Kai._tankwagen(n, 28.0, 25.5, Color("#b8432c"))


## Kleine Treppe ueber ein Rohrbuendel (laeuft in x)
static func _ueberstieg(n: RefCounted, x: float, z: float) -> void:
	for s in [-1.0, 1.0]:
		for i in 6:
			var a := 2.0 + i * 0.3
			var h := Y + 1.35 - i * 0.22
			_k(n, x + (a if s > 0 else -a - 0.32), x + (a + 0.32 if s > 0 else -a), Y, h, z - 1.0, z + 1.0, GELB.darkened(0.1 + 0.05 * (i % 2)), Netz.BLECH)
		n.fest_dach([Vector3(x + s * 1.9, Y + 1.4, z - 1.0), Vector3(x + s * 1.9, Y + 1.4, z + 1.0), Vector3(x + s * 4.0, Y, z - 1.0), Vector3(x + s * 4.0, Y, z + 1.0), Vector3(x + s * 1.9, Y, z - 1.0), Vector3(x + s * 1.9, Y, z + 1.0)])
	_kf(n, x - 2.0, x + 2.0, Y + 1.25, Y + 1.4, z - 1.0, z + 1.0, GELB, Netz.BLECH)


## Oeltank mit Wendeltreppe, die man hochlaufen kann
static func _tank(n: RefCounted, t: Transform3D, p: Vector3, r: float, h: float, farbe: Color, nr: int, rng: RandomNumberGenerator) -> void:
	Fluss._setze(n, t * Transform3D(Basis(), p))
	var k: RefCounted = n.fuer_klein()
	S.rund(n, Vector3.ZERO, r + 0.5, r + 0.5, 0.35, BETON, Netz.BETON, 28)
	S.rund(n, Vector3.ZERO, r, r, h, farbe, Netz.BLECH, 28)
	for y in [h * 0.33, h * 0.66, h - 0.25]:
		_ring(n, r + 0.05, y, 0.12, farbe.darkened(0.25))
	_ring(n, r - 0.15, h + 1.05, 0.04, GELB)
	for i in 20:
		var d := Vector3(cos(TAU * i / 20.0), 0, sin(TAU * i / 20.0)) * (r - 0.15)
		k.schlauch([d + Vector3(0, h, 0), d + Vector3(0, h + 1.05, 0)], 0.03, GELB)
	n.rolle(Vector3(0, h, 0), 0.8, 0.8, 0.5, farbe.darkened(0.3), Netz.GLATT, Netz.MATT, 10)
	n.fest_duenn(Vector3(0, h + 0.25, 0), Vector3(1.4, 0.5, 1.4))
	# Treppe: 14 gerade Stuecke auf einem Dreiviertelkreis
	var stueck := 14
	var start := rng.randf() * TAU
	var winkel := (h + 0.05) / 0.42 / (r + 0.75) / stueck
	for i in stueck:
		var a := start + i * winkel
		var b := a + winkel
		var y0 := h * i / stueck
		var y1 := h * (i + 1) / stueck
		var pa := Vector3(cos(a), 0, sin(a)) * (r + 0.75) + Vector3(0, y0, 0)
		var pb := Vector3(cos(b), 0, sin(b)) * (r + 0.75) + Vector3(0, y1, 0)
		var weg := pb - pa
		var flach := Vector2(weg.x, weg.z).length()
		var dreh := atan2(-weg.z, weg.x)
		var alt: Transform3D = n.basis
		n.basis = alt * Transform3D(Basis(Vector3.UP, dreh), (pa + pb) * 0.5)
		n.fest_rampe(Vector3(0, -0.14, 0), Vector3(weg.length() + 0.35, 0.25, 1.15), atan2(weg.y, flach))
		for s in 4:
			var u := (s + 0.5) / 4.0 - 0.5
			_k(n, u * flach - flach * 0.14, u * flach + flach * 0.14, u * weg.y - 0.03, u * weg.y + 0.03, -0.55, 0.55, GELB.darkened(0.2), Netz.BLECH)
		n.basis = alt
		var aussen := 1.0 + 0.55 / (r + 0.75)
		var ga := Vector3(pa.x * aussen, pa.y, pa.z * aussen)
		var gb := Vector3(pb.x * aussen, pb.y, pb.z * aussen)
		n.schlauch([ga + Vector3(0, 1.0, 0), gb + Vector3(0, 1.0, 0)], 0.035, GELB)
		k.schlauch([ga, ga + Vector3(0, 1.0, 0)], 0.03, GELB)
	# Nummer zur Strasse und nach Sueden
	for w in [0.0, -PI * 0.5]:
		var alt: Transform3D = n.basis
		Fluss._setze(n, alt * Transform3D(Basis(Vector3.UP, w), Vector3.ZERO))
		Schrift.schreibe(k, Vector3(0, h * 0.5, r + 0.05), "T%d" % nr, 2.6, Color(0.25, 0.32, 0.4), Netz.MATT, 0.12)
		Fluss._setze(n, alt)


static func _ring(n: RefCounted, r: float, y: float, dick: float, farbe: Color) -> void:
	var kreis := []
	for i in 25:
		kreis.append(Vector3(cos(TAU * i / 24.0) * r, y, sin(TAU * i / 24.0) * r))
	n.schlauch(kreis, dick, farbe, Netz.MATT, 4)


# ---------------------------------------------------------------- Containerplatz

static func _containerplatz(n: RefCounted, t: Transform3D, rng: RandomNumberGenerator) -> void:
	_zaun(n, [[0.0], [0.0], [27.0], [27.0]])
	var g0 := -45.0
	# zwei Felder, je drei Doppelreihen mit Gassen dazwischen
	for feld in 2:
		for reihe in 4:
			for spalte in 2:
				var x := -43.0 + feld * 31.0 + reihe * 7.2 + spalte * 2.5
				if feld == 1 and reihe == 3:
					continue
				for bucht in 6:
					var z := -40.5 + bucht * 13.4 + (13.6 if bucht > 2 else 0.0)
					if z > 46.0:
						continue
					if rng.randf() < 0.1:
						continue
					var hoch := rng.randi_range(1, 4)
					for y in hoch:
						var f := Color.html(S.BUNT[rng.randi() % S.BUNT.size()])
						var p := Vector3(x + rng.randf_range(-0.04, 0.04), Y + y * 2.6, z + rng.randf_range(-0.08, 0.08))
						if rng.randf() < 0.25:
							# zwei kurze statt einem langen
							S.container(n, p + Vector3(0, 0, -3.05), 6.05, f)
							S.container(n, p + Vector3(0, 0, 3.05), 6.05, Color.html(S.BUNT[rng.randi() % S.BUNT.size()]))
						else:
							S.container(n, p, 12.2, f)
						S.container_tuer(n, p, p.z + 6.1, 1.0, f)
						if y == 1 and spalte == 1 and rng.randf() < 0.35:
							var alt: Transform3D = n.basis
							Fluss._setze(n, alt * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(p.x + 1.24, p.y + 1.5, p.z)))
							Schrift.schreibe(n.fuer_klein(), Vector3.ZERO, ["NORDSEE", "ATLAS", "KOMET", "HANSE"][rng.randi() % 4], 1.0, WEISS, Netz.MATT, 0.08)
							Fluss._setze(n, alt)
					Fluss._fest(n, x - 1.23, x + 1.23, Y, Y + hoch * 2.6, z - 6.15, z + 6.15)
		# fahrbarer Kran ueber dem Feld
		_portal(n, -47.6 + feld * 31.0 - (0.0 if feld == 0 else 0.6), -14.6 + feld * 31.0 - (0.0 if feld == 0 else 7.0), [-14.0, 22.0][feld], Color("#d09a24"))
	# gelbe Linien und Fahrweg
	for x in [22.5, 32.0]:
		_k(n, x, x + 0.18, Y - 0.05, Y + 0.03, g0, 45.0, GELB)
	# Lastwagen mit Containern
	for i in 2:
		var x := 25.0 + i * 4.6
		var z := -22.0 + i * 44.0
		Kai._lkw(n, x, z, Color.html(["#2c5f8c", "#c4572c"][i]))
		var f := Color.html(S.BUNT[i * 3 + 1])
		S.container(n, Vector3(x, 1.2, z + 0.3), 10.6, f)
		Fluss._fest(n, x - 1.21, x + 1.21, 1.2, 3.8, z - 5.5, z + 5.6)
	# Bueros aus Containern, zweistoeckig, mit Treppe
	for y in 2:
		for i in 3:
			var z := -32.0 + i * 6.2
			_kf(n, 39.0, 46.0, Y + y * 2.8, Y + y * 2.8 + 2.7, z, z + 6.0, Color.html(["#d9d4c4", "#8fb0b8"][y]), Netz.BLECH)
			for wz in [z + 0.8, z + 3.4]:
				_k(n, 38.9, 39.1, Y + y * 2.8 + 1.0, Y + y * 2.8 + 2.1, wz, wz + 1.7, S.GLAS, Netz.GLATT, Netz.METALL)
	_kf(n, 37.4, 39.0, Y + 2.62, Y + 2.76, -32.0, -13.6, Color(0.5, 0.52, 0.52), Netz.BLECH)
	n.schlauch([Vector3(37.45, Y + 3.8, -32.0), Vector3(37.45, Y + 3.8, -13.6)], 0.035, GELB)
	n.fest_duenn(Vector3(37.42, Y + 3.3, -22.8), Vector3(0.08, 1.05, 18.4))
	Fluss._treppe(n, 37.5, 38.9, -13.6, Y + 2.76, Y, 0.0, Y)
	Schrift.schreibe(n.fuer_klein(), Vector3(42.5, Y + 4.9, -13.3), "BÜRO", 0.7, Color(0.2, 0.3, 0.4), Netz.MATT)
	# leere Paletten, Faesser, Kisten zum Werfen
	Kai._faesser(n, 40.0, 4.0, rng)
	for i in 10:
		n.ding("kiste", Vector3(37.0 + (i % 5) * 0.95, Y + 0.35, 12.0 + (i / 5) * 1.0), rng.randf_range(-0.1, 0.1))
	Kai._mast(n, 35.0, 8.0)
	Kai._mast(n, 35.0, -40.0)
	Kai._haeuschen(n, 41.0, 37.0, 9.0, 6.0, Color("#b8a24a"), "ZOLL")
	Kai._stapler(n, 38.0, 22.0)
	Kai._stapler(n, 36.5, 28.0)


static func _portal(n: RefCounted, x0: float, x1: float, z: float, farbe: Color) -> void:
	for x in [x0, x1]:
		for d in [-3.6, 3.6]:
			_k(n, x - 0.4, x + 0.4, Y + 1.3, 15.0, z + d - 0.4, z + d + 0.4, farbe, Netz.BLECH)
			Fluss._fest(n, x - 0.4, x + 0.4, Y, 15.0, z + d - 0.4, z + d + 0.4)
			n.rolle(Vector3(x - 0.3, Y + 0.75, z + d), 0.75, 0.75, 0.6, Color(0.09, 0.09, 0.1), Netz.GLATT, Netz.MATT, 12, Basis(Vector3.BACK, -PI * 0.5))
		_kf(n, x - 0.35, x + 0.35, Y + 1.5, Y + 2.2, z - 3.6, z + 3.6, farbe, Netz.BLECH)
	for d in [-3.6, 3.6]:
		_kf(n, x0 - 1.2, x1 + 1.2, 14.6, 16.0, z + d - 0.4, z + d + 0.4, farbe, Netz.BLECH)
	var m := lerpf(x0, x1, 0.62)
	_kf(n, m - 1.6, m + 1.6, 16.05, 17.4, z - 3.9, z + 3.9, WEISS, Netz.BLECH)
	_kf(n, m - 3.4, m - 1.7, 12.6, 14.5, z - 0.9, z + 0.9, WEISS)
	_k(n, m - 3.46, m - 1.64, 12.9, 13.9, z - 0.96, z + 0.8, S.GLAS, Netz.GLATT, Netz.METALL)
	for dz in [-2.4, 2.4]:
		n.schlauch([Vector3(m, 16.0, z + dz), Vector3(m, 12.9, z + dz)], 0.05, EISEN, Netz.METALL, 4)
	_kf(n, m - 1.2, m + 1.2, 12.5, 12.9, z - 3.0, z + 3.0, EISEN, Netz.BLECH)


# ---------------------------------------------------------------- Lagerhallen

static func _lagerhallen(n: RefCounted, t: Transform3D, rng: RandomNumberGenerator) -> void:
	_halle(n, t, -47.0, -15.0, Color("#96543f"), false, rng)
	_halle(n, t, 15.0, 47.0, Color("#6f8288"), true, rng)
	Fluss._setze(n, t)
	# Gleise im Hof mit Gueterwagen
	for x in [-1.6, 5.6]:
		for d in [-0.72, 0.72]:
			_k(n, x + d - 0.05, x + d + 0.05, Y - 0.05, Y + 0.05, -50.0, 50.0, Color(0.42, 0.37, 0.33), Netz.GLATT, Netz.METALL)
	for i in 4:
		_wagen(n, -1.6, -33.0 + i * 14.5, i)
	for i in 2:
		_wagen(n, 5.6, 8.0 + i * 14.5, i + 2)
	# Prellboecke
	for x in [-1.6, 5.6]:
		_kf(n, x - 1.3, x + 1.3, Y, Y + 1.1, 47.4, 48.4, GELB, Netz.BETON)
	for i in 6:
		var p := Vector3(11.4 - (i % 2) * 1.2, Y, [-45.0, -25.0, -18.0, -9.0, 8.0, 14.0][i])
		for q in 5:
			n.ding("kiste", p + Vector3((q % 2) * 0.78, 0.35 + (0.7 if q == 4 else 0.0), (q / 2) % 2 * 0.78), rng.randf_range(-0.08, 0.08))
	Kai._faesser(n, 10.0, 21.0, rng)
	Kai._saecke(n, 11.0, 42.0, rng)
	Kai._mast(n, 9.6, 0.0)


static func _wagen(n: RefCounted, x: float, z: float, nr: int) -> void:
	var f := Color.html(["#7a3a2a", "#4a5a4a", "#7a3a2a", "#3f5468"][nr % 4])
	_k(n, x - 1.3, x + 1.3, 1.0, 1.35, z - 6.2, z + 6.2, EISEN, Netz.BLECH)
	for rz in [-4.6, -3.0, 3.0, 4.6]:
		for s in [-0.8, 0.66]:
			n.rolle(Vector3(x + s, Y + 0.5, z + rz), 0.46, 0.46, 0.14, EISEN, Netz.GLATT, Netz.METALL, 10, Basis(Vector3.BACK, -PI * 0.5))
	for s in [-0.8, 0.8]:
		for e in [-6.6, 6.2]:
			n.rolle(Vector3(x + s, 1.15, z + e), 0.2, 0.2, 0.4, EISEN, Netz.GLATT, Netz.METALL, 7, Basis(Vector3.RIGHT, PI * 0.5))
	if nr % 3 == 2:
		# offener Wagen mit Kisten
		for s in [-1.3, 1.22]:
			_k(n, x + s, x + s + 0.08, 1.35, 2.0, z - 6.1, z + 6.1, f, Netz.BRETTER)
		Fluss._fest(n, x - 1.3, x + 1.3, Y, 1.35, z - 6.2, z + 6.2)
		for s in [-1.26, 1.26]:
			n.fest_duenn(Vector3(x + s, 1.68, z), Vector3(0.1, 0.65, 12.2))
		for i in 8:
			n.ding("kiste", Vector3(x - 0.45 + (i % 2) * 0.9, 1.72, z - 4.6 + (i / 2) * 1.6), 0.05 * i)
		return
	_kf(n, x - 1.3, x + 1.3, 1.35, 3.7, z - 6.1, z + 6.1, f, Netz.BRETTER)
	Fluss._fest(n, x - 1.3, x + 1.3, Y, 1.35, z - 6.2, z + 6.2)
	_k(n, x - 1.4, x + 1.4, 3.7, 3.9, z - 6.25, z + 6.25, f.darkened(0.4), Netz.DACH)
	for s in [-1.0, 1.0]:
		_k(n, x + s * 1.34 - 0.06, x + s * 1.34 + 0.06, 1.4, 3.6, z - 1.3, z + 1.3, f.darkened(0.18), Netz.BRETTER)


## Halle von x0 bis x1 mit Saegezahndach. offen: man kann durch grosse Tore hinein.
static func _halle(n: RefCounted, t: Transform3D, x0: float, x1: float, farbe: Color, offen: bool, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	var z0 := -47.0
	var z1 := 47.0
	var h := 8.4
	var schicht := Netz.BLECH if offen else Netz.ZIEGEL
	var tore := []
	if offen:
		tore = [-32.0, 0.0, 32.0]
	# Laengswaende
	for s in 2:
		var x := x0 if s == 0 else x1
		var von := z0
		for m: float in (tore + [1000.0]):
			var bis := minf(m - 4.0, z1)
			if bis > von:
				_kf(n, x - 0.2, x + 0.2, 0.0, h, von, bis, farbe, schicht)
			if m < 100.0:
				_kf(n, x - 0.2, x + 0.2, 5.6, h, m - 4.0, m + 4.0, farbe, schicht)
				_k(n, x - 0.3, x + 0.3, 5.3, 5.65, m - 4.3, m + 4.3, GELB)
				for d in [-4.15, 4.15]:
					_k(n, x - 0.32, x + 0.32, Y, 5.6, m + d - 0.17, m + d + 0.17, GELB)
			von = m + 4.0
	# Stirnwaende
	for s in 2:
		var z := z0 if s == 0 else z1
		if offen:
			var mi := (x0 + x1) * 0.5
			_kf(n, x0 + 0.2, mi - 5.0, 0.0, h, z - 0.2, z + 0.2, farbe, schicht)
			_kf(n, mi + 5.0, x1 - 0.2, 0.0, h, z - 0.2, z + 0.2, farbe, schicht)
			_kf(n, mi - 5.0, mi + 5.0, 6.0, h, z - 0.2, z + 0.2, farbe, schicht)
			_k(n, mi - 5.2, mi + 5.2, 5.7, 6.05, z - 0.3, z + 0.3, GELB)
		else:
			_kf(n, x0 + 0.2, x1 - 0.2, 0.0, h, z - 0.2, z + 0.2, farbe, schicht)
	# Saegezahndach: Glas nach Norden
	var zaehne := 9
	var l := (z1 - z0) / zaehne
	for i in zaehne:
		var a := z0 + i * l
		var b := a + l
		var o := h + 3.2
		var dach := Color("#5a5f62") if i % 2 else Color("#646a6c")
		# Schraege steigt nach +z an, senkrechtes Glas bei b
		n.platte(Vector3(x0 - 0.4, h, b), Vector3(x1 + 0.4, h, b), Vector3(x1 + 0.4, o, b), Vector3(x0 - 0.4, o, b), S.GLAS.lightened(0.1), Netz.GLATT, Netz.METALL)
		n.platte(Vector3(x0 - 0.4, o, b), Vector3(x1 + 0.4, o, b), Vector3(x1 + 0.4, h, a), Vector3(x0 - 0.4, h, a), dach, Netz.DACH)
		n.platte(Vector3(x1 + 0.4, h, b), Vector3(x1 + 0.4, h, a), Vector3(x1 + 0.4, o, b), Vector3(x1 + 0.4, o, b), farbe.darkened(0.15), schicht)
		n.platte(Vector3(x0 - 0.4, h, a), Vector3(x0 - 0.4, h, b), Vector3(x0 - 0.4, o, b), Vector3(x0 - 0.4, o, b), farbe.darkened(0.15), schicht)
		var gx := x0 + 1.5
		while gx < x1:
			_k(n, gx - 0.06, gx + 0.06, h, o, b - 0.02, b + 0.07, WEISS)
			gx += 3.05
		_k(n, x0 - 0.4, x1 + 0.4, o - 0.12, o + 0.1, b - 0.3, b + 0.14, WEISS.darkened(0.2))
		if offen:
			# von innen: Decke und Glas
			n.platte(Vector3(x0, h - 0.1, a), Vector3(x1, h - 0.1, a), Vector3(x1, o - 0.15, b), Vector3(x0, o - 0.15, b), Color(0.55, 0.57, 0.56), Netz.BLECH)
			n.platte(Vector3(x1, h, b - 0.12), Vector3(x0, h, b - 0.12), Vector3(x0, o, b - 0.12), Vector3(x1, o, b - 0.12), Color(0.75, 0.88, 0.95), Netz.GLATT, Netz.LEUCHT)
			n.fest_dach([Vector3(x0 - 0.4, h, a), Vector3(x1 + 0.4, h, a), Vector3(x0 - 0.4, o, b), Vector3(x1 + 0.4, o, b), Vector3(x0 - 0.4, h - 0.2, a), Vector3(x1 + 0.4, h - 0.2, a), Vector3(x0 - 0.4, o - 0.25, b), Vector3(x1 + 0.4, o - 0.25, b)])
			Fluss._fest(n, x0 - 0.4, x1 + 0.4, h, o, b - 0.12, b + 0.05)
			# Fachwerktraeger und Stuetzen
			if i > 0:
				_k(n, x0 + 0.2, x1 - 0.2, h - 0.75, h - 0.35, a - 0.12, a + 0.12, Color(0.35, 0.42, 0.45), Netz.BLECH)
				_kf(n, (x0 + x1) * 0.5 - 0.2, (x0 + x1) * 0.5 + 0.2, Y, h - 0.35, a - 0.2, a + 0.2, Color(0.35, 0.42, 0.45), Netz.BLECH)
				k.kugel(Vector3((x0 + x1) * 0.5 - 7.5, h - 1.1, a), Vector3(0.35, 0.25, 0.35), Color(1.0, 0.92, 0.7), Netz.GLATT, Netz.LEUCHT, 7, 4)
				k.kugel(Vector3((x0 + x1) * 0.5 + 7.5, h - 1.1, a), Vector3(0.35, 0.25, 0.35), Color(1.0, 0.92, 0.7), Netz.GLATT, Netz.LEUCHT, 7, 4)
		else:
			n.fest_dach([Vector3(x0 - 0.4, h, a), Vector3(x1 + 0.4, h, a), Vector3(x0 - 0.4, o, b), Vector3(x1 + 0.4, o, b), Vector3(x0 - 0.4, h, b), Vector3(x1 + 0.4, h, b)])
	if offen:
		_regale(n, x0, x1, rng)
	else:
		# Pfeiler und Tore an der Strasse und im Hof, dort mit Laderampe
		for s in [-1.0, 1.0]:
			var x := x0 if s < 0.0 else x1
			for i in 10:
				var z := z0 + 0.6 + i * (z1 - z0 - 1.2) / 9.0
				_k(n, x - 0.36, x + 0.36, 0.0, h - 0.1, z - 0.4, z + 0.4, farbe.darkened(0.2), Netz.ZIEGEL)
			_k(n, x - 0.42, x + 0.42, h - 0.5, h - 0.05, z0 - 0.1, z1 + 0.1, WEISS.darkened(0.25), Netz.BETON)
			for i in 9:
				var z := z0 + (i + 0.5) * (z1 - z0) / 9.0
				if i % 2 == 0:
					var u := Y + (1.05 if s > 0.0 else 0.0)
					_k(n, x - 0.28, x + 0.28, u, u + 4.0, z - 2.1, z + 2.1, Color.html(["#3f5f58", "#7a4a2c", "#3a5068"][i / 2 % 3]), Netz.BLECH)
					_k(n, x - 0.34, x + 0.34, u + 4.0, u + 4.3, z - 2.4, z + 2.4, WEISS.darkened(0.3), Netz.BETON)
					var alt: Transform3D = n.basis
					Fluss._setze(n, alt * Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(x + s * 0.4, 6.4, z)))
					Schrift.schreibe(k, Vector3.ZERO, str(i / 2 + 1), 1.3, WEISS, Netz.MATT, 0.08)
					Fluss._setze(n, alt)
				else:
					for d in [-1.6, 1.6]:
						_k(n, x - 0.3, x + 0.3, 3.4, 5.8, z + d - 0.9, z + d + 0.9, WEISS.darkened(0.25))
						_k(n, x - 0.34, x + 0.34, 3.55, 5.65, z + d - 0.75, z + d + 0.75, S.GLAS, Netz.GLATT, Netz.METALL)
		# Rampe im Hof mit Vordach
		_kf(n, x1 + 0.2, x1 + 3.2, 0.0, Y + 1.05, -40.0, 40.0, BETON, Netz.BETON)
		_k(n, x1 + 3.15, x1 + 3.3, Y + 0.7, Y + 1.12, -40.0, 40.0, GELB)
		Fluss._treppe(n, x1 + 0.3, x1 + 3.2, 40.0, Y + 1.05, Y, 0.0, Y)
		_k(n, x1 + 0.2, x1 + 4.0, 5.9, 6.1, -40.0, 40.0, Color("#5a5f62"), Netz.BLECH)
		n.fest_huelle(Vector3(x1 + 2.1, 6.0, 0), Vector3(3.8, 0.2, 80.0))
		for i in 6:
			n.ding("kiste", Vector3(x1 + 0.65 + (i % 2) * 0.75, Y + 1.05 + 0.35, -30.0 + i * 11.0), rng.randf_range(-0.2, 0.2))


## Innen in der offenen Halle: hohe Regale mit Kisten, Gang in der Mitte frei
static func _regale(n: RefCounted, x0: float, x1: float, rng: RandomNumberGenerator) -> void:
	var blau := Color("#2f5a86")
	var k: RefCounted = n.fuer_klein()
	for x in [x0 + 6.0, x1 - 6.0]:
		for z in [-22.5, -9.5, 9.5, 22.5]:
			for y in [0.1, 1.9, 3.7]:
				_k(n, x - 0.7, x + 0.7, Y + y, Y + y + 0.14, z - 4.0, z + 4.0, Color("#c4572c"), Netz.BLECH)
			for dz in [-4.0, 0.0, 4.0]:
				for dx in [-0.65, 0.65]:
					_k(n, x + dx - 0.06, x + dx + 0.06, Y, Y + 5.2, z + dz - 0.06, z + dz + 0.06, blau, Netz.BLECH)
			for y in 3:
				var p: float = z - 3.4
				while p < z + 3.5:
					var g := rng.randf_range(0.8, 1.35)
					if rng.randf() < 0.85:
						_k(k, x - 0.55, x + 0.55, Y + 0.26 + y * 1.8, Y + 0.26 + y * 1.8 + g * 0.9, p - g * 0.42, p + g * 0.42, [Color(0.62, 0.48, 0.3), Color(0.68, 0.55, 0.36), Color(0.4, 0.46, 0.5)][rng.randi() % 3], Netz.BRETTER)
					p += g + 0.1
			n.fest_duenn(Vector3(x, Y + 2.6, z), Vector3(1.45, 5.2, 8.1))
	for i in 12:
		n.ding("kiste", Vector3((x0 + x1) * 0.5 + 4.5 + (i % 3) * 0.85, Y + 0.35 + (i / 6) * 0.7, -4.0 + (i / 3 % 2) * 0.85), rng.randf_range(-0.05, 0.05))
	Kai._faesser(n, (x0 + x1) * 0.5 - 6.0, 3.0, rng)
	Kai._stapler(n, (x0 + x1) * 0.5 - 3.5, -14.0)
	Kai._stapler(n, (x0 + x1) * 0.5 + 4.0, 16.0)


# ---------------------------------------------------------------- Fischmarkt und Kneipen

static func _fischmarkt(n: RefCounted, t: Transform3D, rng: RandomNumberGenerator) -> void:
	# Osten: Speicher zum Kai. Westen: bunte Kneipen zur Strasse
	for i in 8:
		var z := -50.0 + i * 12.5
		Fluss._speicher(n, t, z, z + 12.5, [4, 3, 5, 4, 3, 5, 3, 4][i], Color.html(Fluss.ZIEGEL[(i * 5 + 2) % 6]), i, rng)
	Fluss._setze(n, t)
	var z := -50.0
	for i in 9:
		var b: float = [11.0, 9.5, 12.5, 10.5, 12.0, 9.5, 12.5, 10.5, 12.0][i]
		_kneipe(n, t, z, b, i, rng)
		z += b
	Fluss._setze(n, t)
	_markthalle(n, rng)
	# Hof davor: Lindenbaeume, Tische, Laternen
	for bz in [-46.0, -26.0, 26.0, 46.0]:
		for bx in [-24.0, 15.5]:
			n.rolle(Vector3(bx, Y, bz), 1.5, 1.5, 0.45, BETON, Netz.STEINE, Netz.MATT, 12)
			n.fest_duenn(Vector3(bx, Y + 0.22, bz), Vector3(2.6, 0.45, 2.6))
			Baum.pflanze(n, Vector3(bx, Y + 0.4, bz), rng.randf_range(6.0, 7.5), rng)
	for i in 8:
		Kai._tisch(n, -27.5 + (i % 2) * 2.6, -39.0 + i * 11.0, rng)
	for lz in [-36.0, -12.0, 12.0, 36.0]:
		Fluss._laterne(n, 18.0, Y, lz)
		Fluss._laterne(n, -22.0, Y, lz)
	# bunte Marktstaende auf beiden Seiten der Halle
	for i in 12:
		var alt: Transform3D = n.basis
		var sued := i % 2 == 0
		Fluss._setze(n, alt * Transform3D(Basis(Vector3.UP, PI if sued else 0.0), Vector3(-16.0 + (i / 4) * 9.5, Y, (31.0 if sued else -31.0) + (9.0 if i % 4 > 1 else 0.0) * (1.0 if sued else -1.0))))
		Altbauten._stand(n, Color.html(["#b8432c", "#2f6488", "#d0a040", "#3c7a5a", "#8a4a7a"][i % 5]), i, rng)
		Fluss._setze(n, alt)
	for i in 6:
		var p := Vector3(19.5, Y + 0.35, -42.0 + i * 15.0)
		n.ding("kiste", p)
		n.ding("kiste", p + Vector3(0.1, 0.7, 0), 0.3)
		n.ding("fass", p + Vector3(-1.3, 0.1, 0.4), 0.0, Color("#6d4a30"))


## Halle ohne Waende auf Eisensaeulen, darunter Fischstaende
static func _markthalle(n: RefCounted, rng: RandomNumberGenerator) -> void:
	var gruen := Color("#2f5a4c")
	var x0 := -14.0
	var x1 := 9.0
	var z0 := -22.0
	var z1 := 22.0
	var m := (x0 + x1) * 0.5
	var h := 5.4
	var o := 9.0
	for x in [x0 + 0.6, m, x1 - 0.6]:
		var z := z0 + 0.6
		while z < z1:
			var hoch := h if x != m else o - 0.4
			n.rolle(Vector3(x, Y, z), 0.24, 0.24, 0.5, gruen.darkened(0.3), Netz.GLATT, Netz.MATT, 8)
			n.rolle(Vector3(x, Y + 0.5, z), 0.14, 0.12, hoch - 0.6, gruen, Netz.GLATT, Netz.MATT, 7)
			n.fest_duenn(Vector3(x, hoch * 0.5, z), Vector3(0.4, hoch, 0.4))
			if x != m:
				var s := 1.0 if x < m else -1.0
				n.schlauch([Vector3(x, h - 1.5, z), Vector3(x + s * 1.2, h - 0.2, z)], 0.06, gruen)
			z += 8.56
	for s in [-1.0, 1.0]:
		var x: float = x0 if s < 0.0 else x1
		_k(n, x - s * 0.6 - 0.14, x - s * 0.6 + 0.14, h - 0.35, h - 0.05, z0, z1, gruen)
		var a := Vector3(x + s * 1.0, h - 0.4, 0)
		var b := Vector3(m, o, 0)
		var e0 := Vector3(0, 0, z0 - 1.0)
		var e1 := Vector3(0, 0, z1 + 1.0)
		var f := Color("#7f9a94")
		var u := Vector3(0, -0.14, 0)
		if s > 0.0:
			n.platte(a + e1, a + e0, b + e0, b + e1, f, Netz.BLECH)
			n.platte(a + e0 + u, a + e1 + u, b + e1 + u, b + e0 + u, f.darkened(0.35), Netz.BRETTER)
		else:
			n.platte(a + e0, a + e1, b + e1, b + e0, f, Netz.BLECH)
			n.platte(a + e1 + u, a + e0 + u, b + e0 + u, b + e1 + u, f.darkened(0.35), Netz.BRETTER)
		n.fest_dach([a + e0, a + e1, b + e0, b + e1, a + e0 + u, a + e1 + u, b + e0 + u, b + e1 + u])
		_k(n, minf(a.x, a.x + s * 0.1), maxf(a.x, a.x + s * 0.1), a.y - 0.3, a.y + 0.06, z0 - 1.0, z1 + 1.0, gruen)
	# Giebel mit Schrift
	for s in [-1.0, 1.0]:
		var z: float = z1 + 0.6 if s > 0.0 else z0 - 0.6
		_k(n, m - 5.0, m + 5.0, h + 0.4, h + 1.8, z - 0.1, z + 0.1, gruen)
		n.fest_huelle(Vector3(m, h + 1.1, z), Vector3(10.0, 1.4, 0.3))
		n.fest_kiste(Vector3(m, h + 1.1, z), Vector3(10.0, 1.4, 0.2))
		var alt: Transform3D = n.basis
		Fluss._setze(n, alt * Transform3D(Basis(Vector3.UP, 0.0 if s > 0.0 else PI), Vector3(m, h + 1.1, z + s * 0.16)))
		Schrift.schreibe(n, Vector3.ZERO, "FISCHMARKT", 0.95, Color(0.95, 0.88, 0.65), Netz.MATT, 0.08)
		Fluss._setze(n, alt)
	var stoffe := ["#b8432c", "#2f6488", "#d0a040", "#3c7a5a", "#c86a4a", "#4a6f9a"]
	for i in 10:
		var x := x0 + 5.0 if i % 2 else x1 - 5.0
		var z := z0 + 4.6 + (i / 2) * 8.56
		var alt: Transform3D = n.basis
		Fluss._setze(n, alt * Transform3D(Basis(Vector3.UP, PI * (0.5 if i % 2 else -0.5)), Vector3(x, 0, z)))
		Kai._fischstand(n, Color.html(stoffe[i % 6]), rng)
		Fluss._setze(n, alt)


## Schmales Haus mit Kneipe im Erdgeschoss, Vorderseite zur Strasse (Westen)
static func _kneipe(n: RefCounted, t: Transform3D, z0: float, b: float, nr: int, rng: RandomNumberGenerator) -> void:
	var tief := 15.0
	var h: float = [10.6, 13.6, 10.2, 13.2, 9.8, 13.8, 10.4, 13.0, 10.8][nr]
	var first := h + 4.0
	var farbe := Color.html(["#a34a3a", "#d6b45a", "#4f7f86", "#d9d0bc", "#6f8f5a", "#c0704a", "#39566e", "#d8a8a0", "#8a6a4a"][nr])
	var holz := Color.html(["#26362f", "#5a2f22", "#1f2f3f", "#6a2430", "#3a2a1f"][nr % 5])
	var dach := Color.html(["#5a3b33", "#474c50", "#6a4236"][nr % 3])
	var k: RefCounted = n.fuer_klein()
	# Wand-Koordinaten: x entlang der Front, z nach vorn (Westen)
	Fluss._setze(n, t * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-50.0, 0, z0)))
	Fluss._fest(n, 0.0, b, 0.0, h, -tief, 0.0)
	n.platte(Vector3(0, 0, 0), Vector3(b, 0, 0), Vector3(b, 4.4, 0), Vector3(0, 4.4, 0), farbe.darkened(0.15), Netz.PUTZ)
	n.fassade(Vector3.ZERO, Vector3(b, 0, 0), 4.4, h, farbe, Netz.PUTZ, 6, 4.4, 3.1)
	n.platte(Vector3(b, 0, -tief), Vector3(0, 0, -tief), Vector3(0, 4.4, -tief), Vector3(b, 4.4, -tief), farbe.darkened(0.15), Netz.PUTZ)
	n.fassade(Vector3(b, 0, -tief), Vector3(0, 0, -tief), 4.4, h, farbe, Netz.PUTZ, 6, 4.4, 3.1)
	# Brandwaende mit Giebel, Dach mit First laengs zur Strasse
	for s in 2:
		var x := 0.0 if s == 0 else b
		var a := Vector3(x, 0, -tief if s == 0 else 0.0)
		var c := Vector3(x, 0, 0.0 if s == 0 else -tief)
		n.platte(a, c, c + Vector3(0, h, 0), a + Vector3(0, h, 0), farbe.darkened(0.12), Netz.PUTZ)
		n.platte(a + Vector3(0, h, 0), c + Vector3(0, h, 0), Vector3(x, first, -tief * 0.5), Vector3(x, first, -tief * 0.5), farbe.darkened(0.12), Netz.PUTZ)
	n.platte(Vector3(0, h - 0.15, 0.35), Vector3(b, h - 0.15, 0.35), Vector3(b, first, -tief * 0.5), Vector3(0, first, -tief * 0.5), dach, Netz.DACH)
	n.platte(Vector3(b, h - 0.15, -tief - 0.35), Vector3(0, h - 0.15, -tief - 0.35), Vector3(0, first, -tief * 0.5), Vector3(b, first, -tief * 0.5), dach, Netz.DACH)
	n.fest_dach([Vector3(0, h - 0.15, 0.35), Vector3(b, h - 0.15, 0.35), Vector3(0, h - 0.15, -tief - 0.35), Vector3(b, h - 0.15, -tief - 0.35), Vector3(0, first, -tief * 0.5), Vector3(b, first, -tief * 0.5)])
	_k(n, 0.04, b - 0.04, h - 0.45, h - 0.2, -0.05, 0.3, WEISS, Netz.BETON)
	_kf(n, b * 0.7, b * 0.7 + 1.0, h + 1.0, first + 1.1, -tief * 0.5 - 1.6, -tief * 0.5 - 0.7, Color("#8a4a38"), Netz.ZIEGEL)
	# Kneipenfront: dunkles Holz, zwei Fenster, Tuer, Leuchtschrift
	_k(n, 0.35, b - 0.35, Y - 0.1, 0.9, -0.05, 0.12, holz, Netz.BRETTER)
	_k(n, 0.35, b - 0.35, 3.45, 4.3, -0.05, 0.16, holz, Netz.BRETTER)
	var tx := b * (0.5 if nr % 2 else 0.24)
	for f in ([[0.6, tx - 0.95], [tx + 0.95, b - 0.6]] if nr % 2 else [[0.6, tx - 0.95], [tx + 0.95, b - 0.6]]):
		if f[1] - f[0] > 0.9:
			n.scheibe(f[0], f[1], 0.9, 3.45, 0.06, rng.randf())
			var x: float = f[0]
			while x <= f[1] + 0.05:
				_k(n, x - 0.06, x + 0.06, 0.85, 3.5, 0.0, 0.14, holz)
				x += maxf((f[1] - f[0]) / 2.0, 0.6)
	_k(n, tx - 0.95, tx + 0.95, Y - 0.1, 3.5, -0.05, 0.1, holz.lightened(0.08), Netz.BRETTER)
	_k(n, tx - 0.55, tx + 0.55, Y, 2.5, 0.0, 0.17, holz.lightened(0.2), Netz.BRETTER)
	_k(k, tx - 0.35, tx + 0.35, 1.3, 2.2, 0.1, 0.2, Color(1.0, 0.8, 0.45), Netz.GLATT, Netz.LEUCHT)
	var name: String = ["ZUM ANKER", "KOMBÜSE", "BLAUER WAL", "LEUCHTTURM", "HAIFISCH", "MATROSE", "SEEBÄR", "KOGGE", "LETZTE BOJE"][nr]
	var gr := minf(0.62, (b - 1.4) / (name.length() * 0.82))
	Schrift.schreibe(n, Vector3(b * 0.5, 3.88, 0.24), name, gr, [Color(1.0, 0.35, 0.25), Color(0.4, 0.85, 1.0), Color(1.0, 0.8, 0.35), Color(0.5, 1.0, 0.6)][nr % 4], Netz.NEON, 0.06)
	# Wirtshausschild quer zur Wand, Wandlampen
	_k(n, b - 1.1, b - 1.02, 4.7, 5.6, 0.25, 1.15, holz, Netz.BRETTER)
	k.schlauch([Vector3(b - 1.06, 5.75, 0.0), Vector3(b - 1.06, 5.75, 1.2)], 0.03, EISEN, Netz.METALL)
	for x in [tx - 1.25, tx + 1.25]:
		k.kugel(Vector3(x, 2.75, 0.3), Vector3(0.14, 0.18, 0.14), Color(1.0, 0.82, 0.5), Netz.GLATT, Netz.LEUCHT, 7, 4)
	# Hofseite: Tuer und kleine Fenster
	for x in [b * 0.3, b * 0.72]:
		_k(n, x - 0.65, x + 0.65, 1.3, 3.0, -tief - 0.1, -tief + 0.05, WEISS)
		_k(n, x - 0.53, x + 0.53, 1.42, 2.88, -tief - 0.14, -tief + 0.05, S.GLAS, Netz.GLATT, Netz.METALL)
	_k(n, b * 0.5 - 0.55, b * 0.5 + 0.55, Y, 2.4, -tief - 0.12, -tief + 0.05, holz, Netz.BRETTER)


# ---------------------------------------------------------------- Werft

static func _werft(n: RefCounted, t: Transform3D, rng: RandomNumberGenerator) -> void:
	_zaun(n, [[-30.0, 30.0], [30.0], [-14.0], [-14.0]])
	var k: RefCounted = n.fuer_klein()
	# Schiff im Bau auf Pallhoelzern
	var sx := 12.0
	var sz := -2.0
	var kiel := 1.7
	var deck := 10.4
	Fluss._setze(n, t * Transform3D(Basis(), Vector3(sx, 0, sz)))
	S.rumpf(n, 14.0, 72.0, deck, Color("#9a5a3a"), kiel, 5.2, Color(0.42, 0.24, 0.18))
	for i in 9:
		for x in [-4.2, 0.0, 4.2]:
			_kf(n, x - 0.6, x + 0.6, Y, kiel, -26.0 + i * 6.8 - 0.5, -26.0 + i * 6.8 + 0.5, HOLZ, Netz.BRETTER)
	# frisch gestrichene Platten, Rohbau-Aufbau
	for i in 5:
		for s in [-1.0, 1.0]:
			_k(n, s * 6.93 - 0.1, s * 6.93 + 0.12, 6.2, 9.0, -14.0 + i * 8.5, -9.0 + i * 8.5, Color.html(["#c4703a", "#7d8a8c", "#b0482c"][i % 3]), Netz.BLECH)
	_kf(n, -5.0, 5.0, deck, deck + 3.0, 18.0, 30.0, Color("#b06a42"), Netz.BLECH)
	_kf(n, -4.0, 4.0, deck + 3.0, deck + 5.8, 18.5, 27.0, Color("#a8623c"), Netz.BLECH)
	for i in 5:
		_k(n, -4.4 + i * 2.0, -3.6 + i * 2.0, deck + 1.2, deck + 2.0, 17.94, 18.1, Color(0.12, 0.1, 0.09))
	for i in 5:
		var z := -20.0 + i * 7.0
		for s in [-1.0, 1.0]:
			_k(n, s * 6.0 - 0.15, s * 6.0 + 0.15, deck, deck + 3.2, z - 0.15, z + 0.15, Color("#b06a42"), Netz.BLECH)
			n.fest_duenn(Vector3(s * 6.0, deck + 1.6, z), Vector3(0.3, 3.2, 0.3))
		_k(n, -6.1, 6.1, deck + 3.0, deck + 3.3, z - 0.15, z + 0.15, Color("#b06a42"), Netz.BLECH)
	# Schraube und Ruder
	n.rolle(Vector3(0, 4.0, 34.4), 0.7, 0.35, 1.4, Color("#c79a3e"), Netz.GLATT, Netz.METALL, 10, Basis(Vector3.RIGHT, PI * 0.5))
	for i in 4:
		n.kiste(Vector3(cos(TAU * i / 4.0) * 1.3, 4.0 + sin(TAU * i / 4.0) * 1.3, 35.3), Vector3(1.9, 1.0, 0.14), Color("#c79a3e"), Netz.GLATT, Netz.METALL, 0.0, 0.0, false, Basis(Vector3.BACK, TAU * i / 4.0) * Basis(Vector3.RIGHT, 0.5))
	n.fest_duenn(Vector3(0, 4.0, 35.2), Vector3(4.0, 4.0, 1.2))
	# Geruest auf beiden Seiten: Boeden zum Laufen, Pfosten
	for s in [-1.0, 1.0]:
		var x0: float = 7.4 if s > 0.0 else -9.0
		for e in 4:
			var y := 2.5 + e * 2.5
			_kf(n, x0, x0 + 1.6, y, y + 0.1, -16.0, 28.0, HOLZ.lightened(0.1), Netz.BRETTER)
			n.schlauch([Vector3(s * 9.0, y + 1.1, -16.0), Vector3(s * 9.0, y + 1.1, 28.0)], 0.035, Color(0.6, 0.62, 0.62), Netz.METALL)
		for i in 12:
			var z := -16.0 + i * 4.0
			for x in [7.45, 9.0]:
				n.schlauch([Vector3(s * x, Y, z), Vector3(s * x, 11.2, z)], 0.05, Color(0.6, 0.62, 0.62), Netz.METALL)
			n.fest_duenn(Vector3(s * 9.0, 5.6, z), Vector3(0.12, 11.2, 0.12))
			if i < 11:
				k.schlauch([Vector3(s * 9.0, 0.3 + (i % 4) * 2.5, z), Vector3(s * 9.0, 2.6 + (i % 4) * 2.5, z + 4.0)], 0.035, Color(0.6, 0.62, 0.62), Netz.METALL)
	Fluss._setze(n, t)
	# breite Rampe vom Boden auf den ersten Geruestboden und weiter bis zum Deck
	for e in 4:
		var y0 := Y if e == 0 else 2.6 + (e - 1) * 2.5
		var y1 := 2.6 + e * 2.5
		var rx := sx + (10.0 if e % 2 == 0 else 11.9)      # hin und zurueck nebeneinander
		var a := Vector3(rx, y0, sz + (-14.0 if e % 2 == 0 else -7.0))
		var b := Vector3(rx, y1, sz + (-7.0 if e % 2 == 0 else -14.0))
		_lauframpe(n, a, b)
		_kf(n, sx + 9.05, sx + 12.8, y1 - 0.1, y1, b.z - (0.0 if e % 2 == 0 else 1.8), b.z + (1.8 if e % 2 == 0 else 0.0), HOLZ, Netz.BRETTER)
	# letzter Steg: ueber die Bordwand aufs Deck
	_lauframpe(n, Vector3(sx + 8.2, 10.1, sz - 13.5), Vector3(sx + 8.2, 11.6, sz - 9.0))
	_kf(n, sx + 5.6, sx + 9.0, 11.5, 11.6, sz - 9.0, sz - 6.6, HOLZ, Netz.BRETTER)
	_werftkran(n, sx, sz + 12.0)
	# Halle mit offenem Tor im Westen
	_kf(n, -46.0, -20.0, 0.0, 11.0, -20.0, 20.0, Color("#5f7f88"), Netz.BLECH)
	n.platte(Vector3(-46.4, 11.0, 20.4), Vector3(-19.6, 11.0, 20.4), Vector3(-19.6, 14.0, 0), Vector3(-46.4, 14.0, 0), Color("#4a5052"), Netz.DACH)
	n.platte(Vector3(-19.6, 11.0, -20.4), Vector3(-46.4, 11.0, -20.4), Vector3(-46.4, 14.0, 0), Vector3(-19.6, 14.0, 0), Color("#4a5052"), Netz.DACH)
	for x in [-46.0, -20.0]:
		var a := Vector3(x, 11.0, 20.0 if x > -30.0 else -20.0)
		var b := Vector3(x, 11.0, -20.0 if x > -30.0 else 20.0)
		n.platte(a, b, Vector3(x, 14.0, 0), Vector3(x, 14.0, 0), Color("#5f7f88"), Netz.BLECH)
	n.fest_dach([Vector3(-46.4, 11.0, 20.4), Vector3(-19.6, 11.0, 20.4), Vector3(-46.4, 11.0, -20.4), Vector3(-19.6, 11.0, -20.4), Vector3(-46.4, 14.0, 0), Vector3(-19.6, 14.0, 0)])
	for z in [-12.0, 0.0, 12.0]:
		_k(n, -20.1, -19.85, Y, 7.5, z - 4.4, z + 4.4, Color("#c79a3e") if z != 0.0 else Color("#3f5560"), Netz.BLECH)
		_k(n, -46.15, -45.9, 4.0, 7.0, z - 4.4, z + 4.4, S.GLAS, Netz.GLATT, Netz.METALL)
	for s in [-1.0, 1.0]:
		var alt: Transform3D = n.basis
		Fluss._setze(n, alt * Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(-33.0 + s * 13.12, 9.2, 0)))
		Schrift.schreibe(n, Vector3.ZERO, "WERFT TOWN", 1.7, WEISS, Netz.MATT, 0.1)
		Fluss._setze(n, alt)
	# Material: Platten, Rohre, eine neue Schraube, Ketten
	for i in 3:
		var z := 28.0 + i * 7.0
		for y in 5:
			_k(n, -44.0 + y * 0.12, -38.0 + y * 0.12, Y + y * 0.12, Y + y * 0.12 + 0.08, z - 2.4, z + 2.4, Color(0.42, 0.3, 0.24).lightened(0.05 * (y % 2)), Netz.BLECH)
		n.fest_duenn(Vector3(-40.8, Y + 0.3, z), Vector3(6.4, 0.6, 4.8))
	for i in 6:
		n.rolle(Vector3(-32.0 + (i % 3 if i < 3 else i % 3 + 0.5) * 0.95, Y + 0.45 + (i / 3) * 0.8, 26.0), 0.45, 0.45, 14.0, Color(0.5, 0.34, 0.25), Netz.BLECH, Netz.MATT, 10, Basis(Vector3.RIGHT, PI * 0.5))
	n.fest_duenn(Vector3(-30.8, Y + 0.8, 33.0), Vector3(3.2, 1.6, 14.0))
	var pr := Vector3(-34.0, Y, -34.0)
	_kf(n, pr.x - 1.5, pr.x + 1.5, Y, Y + 0.5, pr.z - 1.5, pr.z + 1.5, HOLZ, Netz.BRETTER)
	n.rolle(pr + Vector3(0, 0.5, 0), 1.0, 0.7, 1.5, Color("#c79a3e"), Netz.GLATT, Netz.METALL, 12)
	for i in 5:
		var w := TAU * i / 5.0
		n.kiste(pr + Vector3(cos(w) * 2.3, 1.25, sin(w) * 2.3), Vector3(3.4, 0.2, 1.9), Color("#c79a3e"), Netz.GLATT, Netz.METALL, 0.0, -w, false, Basis(Vector3.RIGHT, 0.55))
	n.fest_duenn(pr + Vector3(0, 1.1, 0), Vector3(5.6, 1.9, 5.6))
	Kai._faesser(n, -24.0, -32.0, rng)
	Kai._faesser(n, 30.0, 38.0, rng)
	Kai._haeuschen(n, 36.0, -38.0, 9.0, 6.0, Color("#c4703a"), "MEISTER")
	for i in 8:
		n.ding("kiste", Vector3(34.0 + (i % 4) * 1.0, Y + 0.35, 14.0 + (i / 4) * 1.1), rng.randf_range(-0.1, 0.1))
	Kai._mast(n, 40.0, 0.0)
	Kai._schuppen(n, 38.0, 46.0, 6.0, 24.0, Color("#6f7f6a"))
	Kai._schuppen(n, 38.0, 46.0, -26.0, -8.0, Color("#8a5a44"))
	Kai._lkw(n, 33.0, -6.0, Color("#d8d4c8"))
	Kai._stapler(n, 32.0, 12.0)
	Kai._stapler(n, -14.0, -26.0)
	for i in 4:
		_kf(n, -14.0, -9.0, Y + i * 0.42, Y + i * 0.42 + 0.36, 24.0 + (i % 2) * 0.3, 36.0 + (i % 2) * 0.3, Color(0.5, 0.33, 0.24).lightened(0.04 * i), Netz.BLECH)


static func _lauframpe(n: RefCounted, a: Vector3, b: Vector3) -> void:
	var alt: Transform3D = n.basis
	var weg := b - a
	n.basis = alt * Transform3D(Basis(Vector3.UP, -PI * 0.5 if weg.z > 0.0 else PI * 0.5), (a + b) * 0.5)
	var lang := weg.length()
	var kipp := atan2(weg.y, absf(weg.z))
	n.kiste(Vector3(0, -0.08, 0), Vector3(lang, 0.12, 1.7), HOLZ.lightened(0.05), Netz.BRETTER, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.BACK, kipp))
	n.fest_rampe(Vector3(0, -0.13, 0), Vector3(lang + 0.25, 0.25, 1.7), kipp)
	n.basis = alt


## Bockkran ueber dem Bauplatz, 27 m hoch
static func _werftkran(n: RefCounted, x: float, z: float) -> void:
	var f := Color("#c9b02e")
	for s in [-1.0, 1.0]:
		var fx: float = x + s * 14.5
		for d in [-1.0, 1.0]:
			var unten := Vector3(fx, Y + 0.9, z + d * 6.0)
			n.schlauch([unten, Vector3(fx, 24.0, z + d * 1.6)], 0.55, f, Netz.MATT, 7)
			n.fest_duenn(Vector3(fx, 6.0, z + d * 5.0), Vector3(1.1, 12.0, 1.6))
			n.fest_duenn(Vector3(fx, 18.0, z + d * 2.8), Vector3(1.1, 12.0, 1.6))
			_kf(n, fx - 0.7, fx + 0.7, Y, Y + 1.2, z + d * 6.0 - 1.7, z + d * 6.0 + 1.7, EISEN, Netz.BLECH)
		_kf(n, fx - 0.4, fx + 0.4, 8.0, 9.0, z - 4.6, z + 4.6, f, Netz.BLECH)
		_k(n, fx - 0.08, fx + 0.08, Y - 0.05, Y + 0.05, -46.0, 46.0, Color(0.42, 0.37, 0.33), Netz.GLATT, Netz.METALL)
	_kf(n, x - 17.5, x + 17.5, 23.6, 26.4, z - 1.7, z + 1.7, f, Netz.BLECH)
	for s in [-1.0, 1.0]:
		var alt: Transform3D = n.basis
		Fluss._setze(n, alt * Transform3D(Basis(Vector3.UP, 0.0 if s > 0.0 else PI), Vector3(x, 25.0, z + s * 1.76)))
		Schrift.schreibe(n, Vector3.ZERO, "TOWN", 2.0, Color(0.2, 0.25, 0.3), Netz.MATT, 0.1)
		Fluss._setze(n, alt)
	_kf(n, x - 7.0, x - 4.0, 26.4, 28.2, z - 1.9, z + 1.9, WEISS, Netz.BLECH)
	n.schlauch([Vector3(x - 5.5, 23.6, z - 0.8), Vector3(x - 5.5, 18.4, z - 0.8)], 0.05, EISEN)
	n.schlauch([Vector3(x - 5.5, 23.6, z + 0.8), Vector3(x - 5.5, 18.4, z + 0.8)], 0.05, EISEN)
	_kf(n, x - 8.0, x - 3.0, 18.2, 18.4, z - 2.4, z + 2.4, Color("#9a5a3a"), Netz.BLECH)
