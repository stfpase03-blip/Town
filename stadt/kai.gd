extends RefCounted
## Kai und Meer (oestlichste Spalte). x ab Mitte der Zelle: -50 Strasse ... -16 Kaikante ... 74 Stadtgrenze im Wasser.
## Je Reihe: Tanker, Containerkai, Frachter, Fischerhafen, Leuchtturm mit Yachthafen.

const Netz := preload("res://bau/netz.gd")
const Plan := preload("res://stadt/plan.gd")
const Fluss := preload("res://stadt/fluss.gd")
const S := preload("res://stadt/schiffe.gd")
const Schrift := preload("res://bau/schrift.gd")
const Baum := preload("res://stadt/baum.gd")

const Y := 0.15
const X := Plan.KAIKANTE
const WASSER := Plan.WASSER_Y
const BETON := Color(0.6, 0.59, 0.56)
const EISEN := Color(0.11, 0.13, 0.12)
const WEISS := Color(0.88, 0.88, 0.85)
const GELB := Color(0.9, 0.7, 0.14)
const HOLZ := Color(0.46, 0.35, 0.25)


static func _k(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	Fluss._k(n, x0, x1, y0, y1, z0, z1, farbe, schicht, art)


static func _kf(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	S._kf(n, x0, x1, y0, y1, z0, z1, farbe, schicht, art)


static func baue(n: RefCounted, zelle: Vector2i, m: Vector3, unten_offen: bool, rng: RandomNumberGenerator) -> void:
	var t := Transform3D(Basis(), m)
	Fluss._setze(n, t)
	var z0 := -74.0
	var z1 := 74.0 if unten_offen else 50.0
	var art := zelle.y - (Plan.VIERTEL["kai"] as Rect2i).position.y
	# Treppe ins Wasser: dort, wo kein Schiff liegt
	var treppe: float = [-72.0, -72.0, -66.0, -60.0, -66.0][art]
	_kante(n, z0, z1, treppe, rng)
	match art:
		0: _oel(n, t, rng)
		1: _containerkai(n, t, rng)
		2: _stueckgut(n, t, rng)
		3: _fischer(n, t, rng)
		_: _leuchtturm(n, t, z1, rng)
	Fluss._setze(n, Transform3D())


## Boden, Kaimauer, Fender, Poller, Schienen, hohe Lichtmasten
static func _kante(n: RefCounted, z0: float, z1: float, treppe: float, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	Fluss._flach(n, -50.0, z0, X, z1, Y, BETON, Netz.BETON)
	Fluss._fest(n, -50.0, X, 0.0, Y, z0, z1)
	for z in [[z0, -50.0], [50.0, z1]]:
		if z[1] > z[0]:
			n.platte(Vector3(-50, 0, z[0]), Vector3(-50, 0, z[1]), Vector3(-50, Y, z[1]), Vector3(-50, Y, z[0]), BETON, Netz.BETON)
	# geflickte Stellen und Fugen
	for i in 9:
		var x := rng.randf_range(-47.0, -30.0)
		var z := lerpf(z0 + 4.0, z1 - 12.0, i / 9.0) + rng.randf_range(0.0, 5.0)
		Fluss._flach(n, x, z, x + rng.randf_range(3.0, 7.0), z + rng.randf_range(3.0, 7.0), Y + 0.02 + 0.002 * i, BETON.darkened(rng.randf_range(0.08, 0.22)), Netz.BETON if i % 2 else Netz.ASPHALT)
	# Mauer zum Wasser
	n.platte(Vector3(X, WASSER - 0.4, z1), Vector3(X, WASSER - 0.4, z0), Vector3(X, 0.14, z0), Vector3(X, 0.14, z1), BETON.darkened(0.25), Netz.BETON)
	_k(n, X - 0.7, X + 0.12, Y - 0.5, Y + 0.16, z0, z1, BETON.lightened(0.12), Netz.BETON)
	Fluss._fest(n, X - 0.7, X + 0.1, 0.0, Y + 0.16, z0, z1)
	_k(n, X - 0.02, X + 0.05, WASSER - 0.4, WASSER + 0.6, z0, z1, Color(0.2, 0.26, 0.19), Netz.STEINE)
	_k(n, X - 1.0, X - 0.8, Y - 0.05, Y + 0.03, z0, z1, GELB)
	var z := z0 + 4.0
	while z < z1 - 2.0:
		# Reifen als Fender
		if absf(z - treppe - 5.0) > 8.0:
			for y in [-1.0, -2.6]:
				n.rolle(Vector3(X + 0.08, y, z), 0.75, 0.75, 0.36, Color(0.09, 0.09, 0.1), Netz.GLATT, Netz.MATT, 10, Basis(Vector3.BACK, -PI * 0.5))
			k.schlauch([Vector3(X + 0.2, 0.1, z), Vector3(X + 0.3, -1.2, z)], 0.04, EISEN, Netz.METALL)
		if absf(z + 3.0 - treppe + 0.8) < 2.5:      # nicht vor der Treppe
			z += 12.0
			continue
		n.rolle(Vector3(X - 1.6, Y, z + 3.0), 0.3, 0.24, 0.55, GELB.darkened(0.15), Netz.GLATT, Netz.MATT, 9)
		n.rolle(Vector3(X - 1.6, Y + 0.55, z + 3.0), 0.42, 0.34, 0.2, GELB.darkened(0.15), Netz.GLATT, Netz.MATT, 9)
		n.fest_duenn(Vector3(X - 1.6, Y + 0.38, z + 3.0), Vector3(0.65, 0.76, 0.65))
		z += 12.0
	Fluss._treppe(n, X + 0.14, X + 2.6, treppe, Y, Plan.GRUND, 1.6, Plan.GRUND)
	# Lichtmasten
	z = z0 + 12.0
	while z < z1:
		_mast(n, -47.5, z)
		z += 41.0


static func _mast(n: RefCounted, x: float, z: float) -> void:
	_k(n, x - 0.6, x + 0.6, Y, Y + 0.7, z - 0.6, z + 0.6, BETON, Netz.BETON)
	n.rolle(Vector3(x, Y + 0.7, z), 0.26, 0.14, 19.0, Color(0.62, 0.65, 0.67), Netz.GLATT, Netz.METALL, 7)
	n.rolle(Vector3(x, Y + 19.3, z), 1.1, 1.1, 0.25, EISEN, Netz.GLATT, Netz.METALL, 8)
	for i in 4:
		var w := TAU * i / 4.0 + 0.4
		n.kiste(Vector3(x + cos(w) * 1.1, Y + 19.0, z + sin(w) * 1.1), Vector3(0.7, 0.35, 0.5), Color(1.0, 0.95, 0.8), Netz.GLATT, Netz.LEUCHT, 0.0, -w)
	n.fest_duenn(Vector3(x, Y + 0.4, z), Vector3(1.2, 0.8, 1.2))
	n.fest_duenn(Vector3(x, Y + 10.0, z), Vector3(0.45, 19.5, 0.45))


## Schraege Gangway vom Kai (x0) zum Deck (x1, Hoehe y)
static func _gangway(n: RefCounted, x0: float, x1: float, y: float, z: float) -> void:
	var a := Vector3(x0, Y, z)
	var b := Vector3(x1, y, z)
	var weg := b - a
	var kipp := atan2(weg.y, weg.x)
	n.kiste((a + b) * 0.5 - Vector3(0, 0.08, 0), Vector3(weg.length(), 0.14, 1.5), Color(0.62, 0.64, 0.65), Netz.BLECH, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.BACK, kipp))
	n.fest_rampe((a + b) * 0.5 - Vector3(-sin(kipp), cos(kipp), 0) * 0.12, Vector3(weg.length() + 0.3, 0.25, 1.5), kipp)
	for s in [-0.72, 0.72]:
		n.schlauch([a + Vector3(0, 1.0, s), b + Vector3(0, 1.0, s)], 0.035, WEISS)
		for i in 5:
			var p := a.lerp(b, i / 4.0) + Vector3(0, 0, s)
			n.fuer_klein().schlauch([p, p + Vector3(0, 1.0, 0)], 0.025, WEISS)


## Schiff mit seiner Mitte (x0 = Kaikante + Fender + halbe Breite), dazu Taue
static func _liegt(n: RefCounted, t: Transform3D, breit: float, z: float) -> void:
	Fluss._setze(n, t * Transform3D(Basis(), Vector3(X + 1.1 + breit * 0.5, 0, z)))


static func _taue(n: RefCounted, breit: float, lang: float, deck: float, z: float) -> void:
	var x := X + 1.1
	for s in [-1.0, 1.0]:
		S.tau(n, Vector3(x + breit * (0.12 if s < 0.0 else 0.02), deck + 0.6, z + s * lang * 0.44), Vector3(X - 1.6, Y + 0.5, z + s * (lang * 0.5 + 3.0) if s < 0.0 else z + lang * 0.38))


# ---------------------------------------------------------------- Reihe 0: Tanker

static func _oel(n: RefCounted, t: Transform3D, rng: RandomNumberGenerator) -> void:
	_liegt(n, t, 17.0, -4.0)
	S.tanker(n, rng)
	Fluss._setze(n, t)
	_taue(n, 17.0, 100.0, 1.8, -4.0)
	_gangway(n, X - 5.0, X + 1.4, 1.85, 20.5)
	# drei Ladearme
	for i in 3:
		var z := -9.5 + i * 3.4
		var f := Color("#c4572c")
		n.rolle(Vector3(X - 4.0, Y, z), 0.55, 0.45, 8.0, Color(0.75, 0.75, 0.72), Netz.GLATT, Netz.MATT, 9)
		n.fest_duenn(Vector3(X - 4.0, Y + 4.0, z), Vector3(0.9, 8.0, 0.9))
		n.schlauch([Vector3(X - 6.6, Y + 6.6, z), Vector3(X - 4.0, Y + 8.0, z), Vector3(X + 2.4, Y + 12.0, z), Vector3(X + 2.7, 3.2, z)], 0.24, f, Netz.MATT, 7)
		_kf(n, X - 7.6, X - 6.2, Y + 5.6, Y + 7.4, z - 0.6, z + 0.6, BETON.darkened(0.3), Netz.BETON)
	# Rohrbruecke zum Tanklager ueber die Strasse
	for z in [-26.0, -22.0]:
		for x in [-51.8, -43.0, -34.0, -25.0]:
			_k(n, x - 0.2, x + 0.2, 0.0, 6.6, z - 0.2, z + 0.2, Color(0.35, 0.42, 0.45), Netz.BLECH)
			n.fest_duenn(Vector3(x, 3.3, z), Vector3(0.45, 6.6, 0.45))
	for x in [-76.5, -51.8, -43.0, -34.0, -25.0]:
		_k(n, x - 0.18, x + 0.18, 6.3, 6.7, -26.4, -21.6, Color(0.35, 0.42, 0.45), Netz.BLECH)
	for i in 5:
		var z := -25.6 + i * 0.8
		n.schlauch([Vector3(-79.0, 6.95, z), Vector3(-24.0, 6.95, z)], 0.24, [Color("#b0532f"), Color(0.7, 0.7, 0.68), Color("#c9a02f"), Color(0.7, 0.7, 0.68), Color("#4a6f86")][i], Netz.MATT, 7)
	Fluss._fest(n, -79.0, -24.0, 6.7, 7.2, -26.0, -21.9)
	for i in 3:
		var z := -25.0 + i * 1.5
		n.schlauch([Vector3(-24.2, 6.95, z), Vector3(-23.6, 6.5, z), Vector3(-23.6, 0.8, z), Vector3(X - 4.0, 0.8, z + 3.0), Vector3(X - 4.0, 0.8, -9.5 + i * 3.4)], 0.2, Color(0.7, 0.7, 0.68), Netz.MATT, 7)
	n.fest_duenn(Vector3(-23.6, 3.6, -23.5), Vector3(0.5, 7.0, 3.6))
	n.fest_duenn(Vector3(X - 4.0, 0.6, -13.5), Vector3(0.6, 0.9, 15.0))
	_haeuschen(n, -36.0, 6.0, 9.0, 6.0, Color("#8fa7a3"), "PUMPEN")
	_faesser(n, -29.0, 30.0, rng)
	_faesser(n, -40.0, -44.0, rng)
	_haeuschen(n, -38.0, 36.0, 8.0, 5.0, Color("#b4574a"), "FEUERWEHR")
	_tankwagen(n, -43.0, -58.0, Color("#2c5f8c"))
	_tankwagen(n, -38.5, -60.0, Color("#c4572c"))
	for i in 3:
		S.rund(n, Vector3(-42.0, Y, -13.0 + i * 5.2), 2.1, 2.1, 5.0 + i % 2, Color("#d8d3c6"), Netz.BLECH, 16)
	n.schlauch([Vector3(-39.6, 0.7, -14.0), Vector3(-39.6, 0.7, -2.0), Vector3(-36.0, 0.7, -2.0), Vector3(-36.0, 0.7, 3.2)], 0.16, Color("#c9a02f"), Netz.MATT, 6)
	n.fest_duenn(Vector3(-39.6, 0.5, -8.0), Vector3(0.36, 0.75, 12.0))


static func _faesser(n: RefCounted, x: float, z: float, rng: RandomNumberGenerator) -> void:
	for i in 9:
		n.ding("fass", Vector3(x + (i % 3) * 0.72, Y + 0.45, z + (i / 3) * 0.72), rng.randf() * TAU, Color.html(["#2f5f8a", "#a83c2a", "#c79a2c"][(i / 3 + int(absf(x))) % 3]))
	for i in 2:
		n.ding("fass", Vector3(x + 0.4 + i * 0.75, Y + 1.36, z + 0.72), rng.randf() * TAU, Color("#2f5f8a"))


## Kleines Betriebshaus mit Tuer, Fenstern und Schild (Vorderseite +z)
static func _haeuschen(n: RefCounted, x: float, z: float, b: float, t: float, farbe: Color, text: String) -> void:
	var k: RefCounted = n.fuer_klein()
	_kf(n, x - b * 0.5, x + b * 0.5, Y, Y + 3.2, z - t * 0.5, z + t * 0.5, farbe, Netz.BLECH)
	_k(n, x - b * 0.5 - 0.25, x + b * 0.5 + 0.25, Y + 3.2, Y + 3.45, z - t * 0.5 - 0.25, z + t * 0.5 + 0.4, farbe.darkened(0.4), Netz.DACH)
	var v := z + t * 0.5
	_k(n, x - b * 0.5 + 0.6, x - b * 0.5 + 1.6, Y, Y + 2.2, v - 0.05, v + 0.08, farbe.darkened(0.45), Netz.BLECH)
	var fx := x - b * 0.5 + 2.4
	while fx < x + b * 0.5 - 1.2:
		_k(n, fx - 0.08, fx + 1.18, Y + 1.0, Y + 2.2, v - 0.05, v + 0.07, WEISS)
		_k(n, fx, fx + 1.1, Y + 1.08, Y + 2.12, v - 0.05, v + 0.11, S.GLAS, Netz.GLATT, Netz.METALL)
		fx += 1.7
	Schrift.schreibe(k, Vector3(x, Y + 2.75, v + 0.07), text, 0.42, WEISS, Netz.MATT)


# ---------------------------------------------------------------- Reihe 1: Containerkai

static func _containerkai(n: RefCounted, t: Transform3D, rng: RandomNumberGenerator) -> void:
	_liegt(n, t, 18.0, -10.0)
	S.containerschiff(n, rng)
	Fluss._setze(n, t)
	_taue(n, 18.0, 104.0, 2.6, -10.0)
	_gangway(n, X - 5.6, X + 1.4, 2.65, 37.5)
	for x in [X - 3.4, -40.0]:
		_k(n, x - 0.08, x + 0.08, Y - 0.05, Y + 0.05, -74.0, 50.0, Color(0.42, 0.37, 0.33), Netz.GLATT, Netz.METALL)
	_bruecke(n, -34.0, Color("#2c5f8c"), 7.0, rng)
	_bruecke(n, 11.0, Color("#b8432c"), 1.0, rng)
	# abgestellte Container unter den Kraenen
	for i in 7:
		var z := -62.0 + i * 15.5
		if i in [2, 5]:
			continue
		for x in 2:
			var hoch := rng.randi_range(1, 2)
			for y in hoch:
				var f := Color.html(S.BUNT[rng.randi() % S.BUNT.size()])
				var p := Vector3(-35.0 + x * 3.6, Y + y * 2.6, z)
				S.container(n, p, 12.2, f)
				S.container_tuer(n, p, z + 6.1, 1.0, f)
				S.container_tuer(n, p, z - 6.1, -1.0, f)
			Fluss._fest(n, -36.25 + x * 3.6, -33.75 + x * 3.6, Y, Y + hoch * 2.6, z - 6.1, z + 6.1)
	_faesser(n, -45.0, 40.0, rng)
	_containerwagen(n, -45.5, -62.0, Color("#2c5f8c"), Color("#3c7a5a"))
	_containerwagen(n, -45.5, -8.0, Color("#d8d4c8"), Color("#a8402c"))
	_stapler(n, -28.5, -8.0)
	for i in 4:
		n.ding("kiste", Vector3(-28.0 + i * 0.9, Y + 0.35, 28.0), 0.1 * i)


## Grosse Containerbruecke auf Schienen, Ausleger ueber dem Schiff.
static func _bruecke(n: RefCounted, z: float, farbe: Color, katze: float, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	var xa := -40.0
	var xb := X - 3.4
	for x in [xa, xb]:
		for d in [-7.5, 7.5]:
			_k(n, x - 0.55, x + 0.55, Y + 1.2, 28.0, z + d - 0.45, z + d + 0.45, farbe, Netz.BLECH)
			Fluss._fest(n, x - 0.55, x + 0.55, Y, 28.0, z + d - 0.45, z + d + 0.45)
			_k(n, x - 0.6, x + 0.6, Y + 0.45, Y + 1.25, z + d - 2.0, z + d + 2.0, EISEN, Netz.BLECH)
			for r in 4:
				n.rolle(Vector3(x - 0.25, Y + 0.42, z + d - 1.5 + r), 0.36, 0.36, 0.5, Color(0.2, 0.2, 0.21), Netz.GLATT, Netz.METALL, 8, Basis(Vector3.BACK, -PI * 0.5))
			n.fest_duenn(Vector3(x, Y + 0.6, z + d), Vector3(1.2, 1.2, 4.0))
		# Querriegel
		_kf(n, x - 0.45, x + 0.45, 11.0, 12.2, z - 7.5, z + 7.5, farbe, Netz.BLECH)
		_kf(n, x - 0.45, x + 0.45, 26.6, 28.0, z - 7.5, z + 7.5, farbe, Netz.BLECH)
	for d in [-7.5, 7.5]:
		_kf(n, xa, xb, 11.0, 12.0, z + d - 0.35, z + d + 0.35, farbe, Netz.BLECH)
		n.schlauch([Vector3(xa, 12.2, z + d), Vector3(xb, 26.8, z + d)], 0.28, farbe, Netz.MATT, 6)
		n.schlauch([Vector3(xb, 28.0, z + d), Vector3(xb - 1.5, 42.0, z + signf(d) * 1.6)], 0.32, farbe, Netz.MATT, 6)
	# Ausleger: zwei Traeger mit Laufsteg
	var weit := 13.0
	for d in [-2.4, 2.4]:
		_k(n, -47.0, weit, 28.0, 29.7, z + d - 0.35, z + d + 0.35, farbe, Netz.BLECH)
	_k(n, -47.0, weit, 28.0, 28.16, z - 2.1, z + 2.1, Color(0.45, 0.46, 0.46), Netz.BLECH)
	Fluss._fest(n, -47.0, weit, 28.0, 28.16, z - 2.75, z + 2.75)
	for d in [-2.4, 2.4]:
		Fluss._fest(n, -47.0, weit, 28.0, 29.7, z + d - 0.35, z + d + 0.35)
	var x := -46.0
	while x < weit:
		_k(n, x - 0.15, x + 0.15, 29.4, 29.65, z - 2.1, z + 2.1, farbe.darkened(0.2))
		x += 6.5
	# Spitze mit Zugstangen
	_kf(n, xb - 2.0, xb - 1.0, 41.4, 42.4, z - 2.4, z + 2.4, farbe, Netz.BLECH)
	for d in [-2.2, 2.2]:
		for ende in [weit - 1.0, -4.0, xa - 2.0]:
			n.schlauch([Vector3(xb - 1.5, 42.0, z + d), Vector3(ende, 29.7, z + d)], 0.13, farbe.lightened(0.1), Netz.MATT, 5)
	k.kugel(Vector3(xb - 1.5, 42.7, z), Vector3(0.25, 0.25, 0.25), Color(1.0, 0.25, 0.15), Netz.GLATT, Netz.LEUCHT, 6, 4)
	# Maschinenhaus, Fuehrerkabine, Laufkatze mit Container
	_kf(n, -45.0, -37.0, 29.75, 33.2, z - 2.6, z + 2.6, WEISS, Netz.BLECH)
	_k(n, -45.2, -36.8, 33.2, 33.4, z - 2.8, z + 2.8, farbe, Netz.BLECH)
	_k(n, katze - 1.6, katze + 1.6, 27.4, 28.0, z - 2.0, z + 2.0, EISEN, Netz.BLECH)
	_kf(n, katze - 4.6, katze - 2.4, 25.2, 27.7, z - 1.2, z + 1.2, WEISS)
	_k(n, katze - 4.66, katze - 2.34, 25.6, 27.0, z - 1.26, z + 1.0, S.GLAS, Netz.GLATT, Netz.METALL)
	var hoehe := 17.5
	for dx in [-1.0, 1.0]:
		for dz in [-1.8, 1.8]:
			n.schlauch([Vector3(katze + dx, 27.4, z + dz), Vector3(katze + dx, hoehe + 3.0, z + dz)], 0.04, EISEN, Netz.METALL, 4)
	_k(n, katze - 1.25, katze + 1.25, hoehe + 2.65, hoehe + 3.0, z - 6.1, z + 6.1, GELB, Netz.BLECH)
	S.container(n, Vector3(katze, hoehe, z), 12.2, Color.html(S.BUNT[rng.randi() % 4]))
	Fluss._fest(n, katze - 1.25, katze + 1.25, hoehe, hoehe + 3.0, z - 6.1, z + 6.1)
	# Leiter an einem Bein
	for s in [-0.25, 0.25]:
		k.schlauch([Vector3(xa - 0.75, Y, z - 7.5 + s), Vector3(xa - 0.75, 28.0, z - 7.5 + s)], 0.03, GELB)
	var y := 0.6
	while y < 28.0:
		_k(k, xa - 0.78, xa - 0.72, y, y + 0.05, z - 7.75, z - 7.25, GELB)
		y += 0.45


# ---------------------------------------------------------------- Reihe 2: Stueckgut

static func _stueckgut(n: RefCounted, t: Transform3D, rng: RandomNumberGenerator) -> void:
	_liegt(n, t, 13.0, -6.0)
	S.frachter(n, rng)
	# zwei Schlepper dahinter
	Fluss._setze(n, t)
	_taue(n, 13.0, 78.0, 1.6, -6.0)
	Fluss._schlepper(n, X + 4.0, 42.0)
	_gangway(n, X - 5.0, X + 1.4, 1.65, 8.5)
	# zwei alte Kraene, Ausleger ueber das Wasser gedreht
	Fluss._setze(n, t * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO))
	Fluss._kran(n, 25.0)
	Fluss._kran(n, -21.0)
	Fluss._setze(n, t)
	for x in [-23.7, -19.3]:
		_k(n, x - 0.06, x + 0.06, Y - 0.05, Y + 0.05, -74.0, 50.0, Color(0.42, 0.37, 0.33), Netz.GLATT, Netz.METALL)
	# Paletten und Kistenberge
	for i in 6:
		var p := Vector3(-32.0 + (i % 2) * 3.4, Y, -44.0 + i * 15.0)
		for q in 7:
			n.ding("kiste", p + Vector3((q % 2) * 0.78, 0.35 + (0.7 if q > 3 else 0.0), (q % 4) / 2 * 0.78 + (0.3 if q > 3 else 0.0)), rng.randf_range(-0.08, 0.08))
	for i in 4:
		_saecke(n, -30.0 + (i % 2) * 2.2, 14.0 + (i / 2) * 2.4, rng)
	_schuppen(n, -46.0, -36.5, -44.0, -12.0, Color("#7a5a44"))
	_schuppen(n, -46.0, -36.5, 2.0, 34.0, Color("#5f6f62"))
	_stapler(n, -33.0, -52.0)
	_stapler(n, -34.0, -3.0)
	_lkw(n, -42.0, 43.5, Color("#b8432c"))
	# grosse Kabelrollen
	for i in 3:
		var p := Vector3(-28.0, Y, 34.0 + i * 3.2)
		var quer := Basis(Vector3.BACK, -PI * 0.5)
		for x in [-0.9, 0.7]:
			n.rolle(p + Vector3(x, 1.3, 0), 1.3, 1.3, 0.2, HOLZ, Netz.BRETTER, Netz.MATT, 12, quer)
		n.rolle(p + Vector3(-0.7, 1.3, 0), 0.95, 0.95, 1.4, EISEN, Netz.GLATT, Netz.MATT, 12, quer)
		n.fest_duenn(p + Vector3(0, 1.3, 0), Vector3(1.8, 2.5, 2.3))
	# Denkmal: grosser Anker
	var f := Vector3(-40.0, Y, -62.0)
	S.rund(n, f, 3.0, 2.8, 0.7, BETON.darkened(0.15), Netz.STEINE, 16)
	n.schlauch([f + Vector3(0, 0.7, 0), f + Vector3(0, 6.2, 0)], 0.28, EISEN, Netz.METALL, 8)
	n.schlauch([f + Vector3(-1.4, 5.0, 0), f + Vector3(1.4, 5.0, 0)], 0.17, EISEN, Netz.METALL, 6)
	n.schlauch([f + Vector3(-2.2, 2.9, 0), f + Vector3(-1.7, 1.6, 0), f + Vector3(0, 0.85, 0), f + Vector3(1.7, 1.6, 0), f + Vector3(2.2, 2.9, 0)], 0.26, EISEN, Netz.METALL, 7)
	n.fest_duenn(f + Vector3(0, 3.6, 0), Vector3(0.6, 5.8, 0.5))
	n.fest_duenn(f + Vector3(0, 1.7, 0), Vector3(4.0, 2.0, 0.6))
	for i in 3:
		Fluss._bank(n, -45.0, -67.0 + i * 5.0)


static func _saecke(n: RefCounted, x: float, z: float, rng: RandomNumberGenerator) -> void:
	var f := Color(0.72, 0.64, 0.48)
	_k(n, x - 0.9, x + 0.9, Y, Y + 0.16, z - 0.9, z + 0.9, HOLZ, Netz.BRETTER)
	for y in 3:
		for i in 4:
			var p := Vector3(x + (i % 2) * 0.85 - 0.42, Y + 0.32 + y * 0.28, z + (i / 2) * 0.85 - 0.42)
			n.kiste(p, Vector3(0.8, 0.3, 0.76), f.darkened(rng.randf_range(0.0, 0.15)), Netz.STOFF, Netz.MATT, 0.12, rng.randf_range(-0.08, 0.08))
	n.fest_duenn(Vector3(x, Y + 0.5, z), Vector3(1.75, 1.0, 1.75))


# ---------------------------------------------------------------- Reihe 3: Fischerhafen

static func _fischer(n: RefCounted, t: Transform3D, rng: RandomNumberGenerator) -> void:
	var farben := ["#2f6f86", "#a8402c", "#3c7a5a", "#d0a040", "#2c3f66", "#8a3f5a"]
	var namen := ["MARLIN", "ELSE", "MÖWE 7", "HEIMAT", "SEEHUND", "TAIFUN"]
	var nr := 0
	for pz in [-26.0, 18.0]:
		_steg(n, pz, 36.0)
		for s in [-1.0, 1.0]:
			for i in 2:
				if pz > 0.0 and s > 0.0 and i == 1:
					continue
				# Kutter laengs am Steg, Bug nach Osten oder Westen
				var dreh := -PI * 0.5 if (nr % 2 == 0) else PI * 0.5
				Fluss._setze(n, t * Transform3D(Basis(Vector3.UP, dreh), Vector3(-5.0 + i * 18.0, 0, pz + s * 5.4)))
				S.kutter(n, Color.html(farben[nr % 6]), namen[nr % 6])
				Fluss._setze(n, t)
				nr += 1
	# Raeucherei mit Schornstein, Netze zum Trocknen, Kisten mit Eis
	_haeuschen(n, -42.0, 32.0, 10.0, 6.0, Color("#6d4a38"), "RÄUCHEREI")
	n.rolle(Vector3(-39.0, Y + 3.3, 32.0), 0.5, 0.42, 2.6, Color("#8a4030"), Netz.ZIEGEL, Netz.MATT, 8)
	_haeuschen(n, -42.0, -34.0, 8.0, 5.0, Color("#3d6f82"), "FISCHBUDE")
	_haeuschen(n, -42.0, -4.0, 6.0, 5.0, Color("#c9a24a"), "KÖDER")
	for i in 4:
		_netz(n, -29.0, -46.0 + i * 24.0, rng)
	for i in 8:
		var p := Vector3(-22.0 + (i % 2) * 1.0, Y + 0.35, -40.0 + (i / 2) * 22.0)
		n.ding("kiste", p, rng.randf_range(-0.2, 0.2))
		if i % 3 == 0:
			n.ding("kiste", p + Vector3(0.1, 0.7, 0.05), rng.randf_range(-0.3, 0.3))
	# Hummerkoerbe und Bojen
	var k: RefCounted = n.fuer_klein()
	for i in 6:
		var p := Vector3(-24.5 + (i % 3) * 1.15, Y + 0.3, 40.0 + (i / 3) * 0.05)
		_k(n, p.x - 0.5, p.x + 0.5, p.y - 0.3 + (i / 3) * 0.6, p.y + 0.27 + (i / 3) * 0.6, p.z - 0.4, p.z + 0.4, Color(0.36, 0.3, 0.2), Netz.BRETTER)
	n.fest_duenn(Vector3(-23.35, Y + 0.6, 40.0), Vector3(3.3, 1.18, 0.85))
	for i in 7:
		k.kugel(Vector3(-37.4 + i * 0.45, Y + 2.2 - absf(i - 3.0) * 0.06, 35.3), Vector3(0.2, 0.24, 0.2), [Color(0.95, 0.45, 0.1), Color(0.9, 0.88, 0.8)][i % 2], Netz.GLATT, Netz.LACK, 7, 4)
	for z in [-14.0, 6.0, 44.0]:
		Fluss._bank(n, -20.5, z)
	# Fischstaende am Weg, dahinter Tische und Baeume
	for i in 6:
		var z := -21.0 + i * 7.0
		Fluss._setze(n, t * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-35.0, 0, z)))
		_fischstand(n, Color.html(farben[i]), rng)
		Fluss._setze(n, t)
		for d in [-1.75, 1.75]:
			for x in [-35.9, -33.8]:
				n.rolle(Vector3(x, Y, z + d), 0.05, 0.05, 2.5, HOLZ, Netz.GLATT, Netz.MATT, 5)
		n.platte(Vector3(-33.3, Y + 2.3, z + 2.1), Vector3(-33.3, Y + 2.3, z - 2.1), Vector3(-36.3, Y + 2.85, z - 2.1), Vector3(-36.3, Y + 2.85, z + 2.1), Color.html(farben[i]), Netz.STOFF)
		n.platte(Vector3(-33.3, Y + 2.24, z - 2.1), Vector3(-33.3, Y + 2.24, z + 2.1), Vector3(-36.3, Y + 2.79, z + 2.1), Vector3(-36.3, Y + 2.79, z - 2.1), Color.html(farben[i]).darkened(0.3), Netz.STOFF)
		n.fest_dach([Vector3(-33.3, Y + 2.3, z + 2.1), Vector3(-33.3, Y + 2.3, z - 2.1), Vector3(-36.3, Y + 2.85, z - 2.1), Vector3(-36.3, Y + 2.85, z + 2.1), Vector3(-33.3, Y + 2.2, z + 2.1), Vector3(-33.3, Y + 2.2, z - 2.1), Vector3(-36.3, Y + 2.75, z - 2.1), Vector3(-36.3, Y + 2.75, z + 2.1)])
	for i in 7:
		_tisch(n, -41.5 + (i % 2) * 2.4, -24.0 + i * 2.4, rng)
	for z in [-67.0, -57.0, -47.0, 6.0, 15.0, 24.0, 42.0]:
		_baumtrog(n, -44.0, z, rng)
	# Ruderboote kieloben und ein Kutter auf dem Trockenen
	for i in 3:
		var p := Vector3(-33.0 + i * 3.4, 0, -64.0)
		n.kugel(p + Vector3(0, Y, 0), Vector3(0.95, 0.85, 2.3), Color.html(farben[i + 1]), Netz.BRETTER, Netz.MATT, 10, 5, 0.0)
		n.fest_duenn(p + Vector3(0, Y + 0.4, 0), Vector3(1.6, 0.8, 4.0))


## Holzsteg auf Pfaehlen, laeuft nach Osten ins Meer
static func _steg(n: RefCounted, z: float, x1: float) -> void:
	var k: RefCounted = n.fuer_klein()
	_k(n, X, x1, Y - 0.2, Y + 0.02, z - 2.0, z + 2.0, HOLZ, Netz.BRETTER)
	Fluss._fest(n, X, x1, Y - 0.3, Y + 0.02, z - 2.0, z + 2.0)
	for d in [-1.5, 1.5]:
		_k(n, X, x1, Y - 0.55, Y - 0.2, z + d - 0.15, z + d + 0.15, HOLZ.darkened(0.3), Netz.BRETTER)
	var x := X + 4.0
	var i := 0
	while x < x1:
		for d in [-2.15, 2.15]:
			n.rolle(Vector3(x, Plan.GRUND, z + d), 0.2, 0.18, 6.05 + (0.9 if i % 2 else 0.0), HOLZ.darkened(0.35), Netz.BRETTER, Netz.MATT, 7)
			n.fest_duenn(Vector3(x, Plan.GRUND + 3.2 + (0.45 if i % 2 else 0.0), z + d), Vector3(0.36, 6.4 + (0.9 if i % 2 else 0.0), 0.36))
			if i % 2:
				k.schlauch([Vector3(x, 0.8, z + d), Vector3(x + 1.2, -1.6, z + d * 1.5)], 0.035, Color(0.66, 0.58, 0.42), Netz.MATT, 4)
		x += 4.5
		i += 1
	for lx in [X + 9.0, x1 - 6.0]:
		n.rolle(Vector3(lx, Y, z - 1.7), 0.09, 0.07, 3.6, EISEN, Netz.GLATT, Netz.METALL, 6)
		n.rolle(Vector3(lx, Y + 3.6, z - 1.7), 0.16, 0.26, 0.4, Color(1.0, 0.9, 0.65), Netz.GLATT, Netz.LEUCHT, 7)
		n.fest_duenn(Vector3(lx, Y + 1.8, z - 1.7), Vector3(0.22, 3.6, 0.22))


## Fischernetz auf einem Gestell zum Trocknen
static func _netz(n: RefCounted, x: float, z: float, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	for d in [-3.0, 0.0, 3.0]:
		n.rolle(Vector3(x, Y, z + d), 0.08, 0.07, 2.3, HOLZ, Netz.GLATT, Netz.MATT, 6)
	n.schlauch([Vector3(x, Y + 2.25, z - 3.1), Vector3(x, Y + 2.25, z + 3.1)], 0.06, HOLZ)
	var f := Color.html(["#2f6f6a", "#8a5a2c", "#3a5f86"][rng.randi() % 3])
	for i in 13:
		var a := z - 3.0 + i * 0.5
		k.schlauch([Vector3(x, Y + 2.25, a), Vector3(x + 0.12, Y + 1.2, a + 0.2), Vector3(x + 0.3, Y + 0.25, a - 0.1)], 0.02, f, Netz.MATT, 3)
	for y in 5:
		k.schlauch([Vector3(x + 0.03 + y * 0.05, Y + 1.9 - y * 0.38, z - 3.0), Vector3(x + 0.03 + y * 0.05, Y + 1.8 - y * 0.38, z), Vector3(x + 0.03 + y * 0.05, Y + 1.9 - y * 0.38, z + 3.0)], 0.02, f, Netz.MATT, 3)
	n.fest_duenn(Vector3(x + 0.12, Y + 1.15, z), Vector3(0.4, 2.3, 6.2))


# ---------------------------------------------------------------- Reihe 4: Mole mit Leuchtturm, Yachthafen

static func _leuchtturm(n: RefCounted, t: Transform3D, z1: float, rng: RandomNumberGenerator) -> void:
	var stein := Color(0.55, 0.53, 0.49)
	var mz := 34.0
	var mx := 60.0
	# Mole: Damm aus Stein mit schraegen Seiten
	var oben := 0.6
	var quer := [[-9.5, Plan.GRUND], [-3.4, oben], [3.4, oben], [9.5, Plan.GRUND]]
	for i in 3:
		var a: Array = quer[i]
		var b: Array = quer[i + 1]
		n.platte(Vector3(mx, a[1], mz + a[0]), Vector3(X, a[1], mz + a[0]), Vector3(X, b[1], mz + b[0]), Vector3(mx, b[1], mz + b[0]), stein if i != 1 else stein.lightened(0.15), Netz.STEINE)
	var ecken := []
	for q in quer:
		for x in [X, mx]:
			ecken.append(Vector3(x, q[1], mz + q[0]))
	n.fest_dach(ecken)
	# flache Rampe vom Kai hinauf
	n.platte(Vector3(X - 3.0, Y, mz + 3.4), Vector3(X, oben, mz + 3.4), Vector3(X, oben, mz - 3.4), Vector3(X - 3.0, Y, mz - 3.4), stein.lightened(0.15), Netz.STEINE)
	n.fest_dach([Vector3(X - 3.0, Y, mz + 3.4), Vector3(X, oben, mz + 3.4), Vector3(X, oben, mz - 3.4), Vector3(X - 3.0, Y, mz - 3.4), Vector3(X, Y, mz + 3.4), Vector3(X, Y, mz - 3.4)])
	for s in [-1.0, 1.0]:
		_k(n, X - 3.0, X + 0.1, Y - 0.1, oben + 0.1, mz + s * 3.55 - 0.15, mz + s * 3.55 + 0.15, stein, Netz.STEINE)
	# Felsbrocken an den Flanken
	for i in 74:
		var s := -1.0 if i % 2 else 1.0
		var u := rng.randf()
		var x := X + 1.5 + (mx - X - 2.0) * (i / 74.0)
		var r := rng.randf_range(0.7, 1.25)
		var p := Vector3(x, lerpf(oben - 0.6, WASSER - 0.2, u), mz + s * lerpf(3.9, 8.3, u))
		n.kiste(p, Vector3(r * 1.7, r * 1.2, r * 1.5), stein.darkened(rng.randf_range(0.0, 0.3)), Netz.STEINE, Netz.MATT, 0.3, rng.randf() * TAU, false, Basis(Vector3.RIGHT, rng.randf_range(-0.5, 0.5)))
		n.fest_kiste(p, Vector3(r * 1.5, r * 1.1, r * 1.4), 0.0)
	# runder Kopf mit dem Turm
	S.rund(n, Vector3(mx, Plan.GRUND, mz), 14.0, 9.5, oben + 0.3 - Plan.GRUND, stein, Netz.STEINE, 20)
	S.rund(n, Vector3(mx, oben + 0.2, mz), 5.6, 5.4, 0.55, stein.lightened(0.2), Netz.STEINE, 18)
	_turm(n, Vector3(mx, oben + 0.7, mz))
	for x in [X + 14.0, X + 34.0, X + 54.0]:
		Fluss._laterne(n, x, oben, mz - 2.8)
	for x in [X + 24.0, X + 44.0]:
		var alt: Transform3D = n.basis
		Fluss._setze(n, alt * Transform3D(Basis(), Vector3(x, oben - Y, mz + 3.6)))
		preload("res://stadt/moebel.gd").bank(n, 0.0)
		Fluss._setze(n, alt)
	# Yachthafen: Schwimmsteg, Treppe hinunter, Segelboote
	var sy := WASSER + 0.55
	var sz := -14.0
	# fest bis zum Grund: sonst klemmt man darunter fest
	_k(n, X + 0.14, 46.0, sy - 0.5, sy, sz - 1.4, sz + 1.4, HOLZ.lightened(0.15), Netz.BRETTER)
	Fluss._fest(n, X, 46.0, Plan.GRUND - 1.0, sy, sz - 1.4, sz + 1.4)
	Fluss._treppe(n, X + 0.14, X + 2.6, sz - 14.2, Y, sy, 1.6, WASSER - 0.6)
	_k(n, X + 0.14, X + 2.9, sy - 0.5, sy - 0.02, sz - 7.0, sz - 1.3, HOLZ.lightened(0.1), Netz.BRETTER)
	Fluss._fest(n, X, X + 2.9, Plan.GRUND - 1.0, sy - 0.02, sz - 7.0, sz - 1.3)
	var farben := ["#dfe3e4", "#2c4f7a", "#7d2f2c", "#e4dcc6", "#2f6a5c", "#dfe3e4"]
	for i in 11:
		var hin := i % 2 == 0
		var x := -7.0 + (i / 2) * 9.6 + (0.0 if hin else 2.0)
		if x > 45.0:
			continue
		Fluss._setze(n, t * Transform3D(Basis(Vector3.UP, 0.0 if hin else PI), Vector3(x, 0, sz + (-6.6 if hin else 6.6))))
		S.segler(n, Color.html(farben[i * 5 % 6]))
		Fluss._setze(n, t)
		_k(n, x + 1.7, x + 2.4, sy - 0.3, sy - 0.03, (sz - 7.0) if hin else (sz + 1.4), (sz - 1.4) if hin else (sz + 7.0), HOLZ.lightened(0.1), Netz.BRETTER)
		Fluss._fest(n, x + 1.7, x + 2.4, Plan.GRUND - 1.0, sy - 0.03, (sz - 7.0) if hin else (sz + 1.4), (sz - 1.4) if hin else (sz + 7.0))
	var px := X + 6.0
	while px < 46.0:
		n.rolle(Vector3(px, Plan.GRUND, sz + 1.55), 0.17, 0.17, 4.6, WEISS, Netz.GLATT, Netz.MATT, 7)
		n.fest_duenn(Vector3(px, Plan.GRUND + 2.3, sz + 1.55), Vector3(0.32, 4.6, 0.32))
		px += 9.6
	# Uferpromenade: Baenke, Eisbude, Hafenmeister
	_haeuschen(n, -41.0, -8.0, 9.0, 6.0, Color("#e2ddd0"), "YACHTHAFEN")
	_haeuschen(n, -40.0, 22.0, 5.0, 4.0, Color("#d98a94"), "EIS")
	for z in [-40.0, -30.0, 4.0, 12.0, 50.0, 58.0]:
		if z < z1 - 4.0:
			Fluss._bank(n, -20.0, z)
	for i in 5:
		n.ding("muelleimer", Vector3(-22.5, Y + 0.55, -44.0 + i * 24.0))
	for z in [-44.0, -34.0, -24.0, 2.0, 12.0, 32.0, 42.0, 52.0, 62.0]:
		if z < z1 - 4.0:
			_baumtrog(n, -45.0, z, rng)
	for i in 8:
		var p := Vector3(-34.0 + (i % 2) * 3.4, Y, 14.0 + (i / 2) * 3.6)
		_tisch(n, p.x, p.z, rng)
		n.rolle(p + Vector3(0, 1.0, 0), 0.04, 0.04, 1.5, WEISS, Netz.GLATT, Netz.MATT, 5)
		n.rolle(p + Vector3(0, 2.35, 0), 1.5, 0.06, 0.5, Color.html(["#d98a94", "#e4dcc6", "#4a7f9a"][i % 3]), Netz.STOFF, Netz.MATT, 8)
	# Rasenstuecke mit Blumen und drei Fahnen
	for z in [-34.0, 42.0]:
		_k(n, -38.0, -27.0, Y, Y + 0.35, z - 6.0, z + 6.0, BETON.lightened(0.1), Netz.BETON)
		n.fest_kiste(Vector3(-32.5, Y + 0.175, z), Vector3(11.0, 0.35, 12.0))
		Fluss._flach(n, -37.6, z - 5.6, -27.4, z + 5.6, Y + 0.42, Color(0.42, 0.56, 0.28), Netz.GRAS)
		Fluss._fest(n, -37.6, -27.4, Y, Y + 0.42, z - 5.6, z + 5.6)
		for i in 8:
			Baum.busch(n, Vector3(-36.4 + (i % 4) * 2.6, Y + 0.4, z + (-4.4 if i < 4 else 4.4)), 0.55, rng)
		for i in 3:
			var p := Vector3(-35.0 + i * 2.5, Y + 0.4, z)
			n.rolle(p, 0.08, 0.05, 9.0, WEISS, Netz.GLATT, Netz.METALL, 6)
			n.fest_duenn(p + Vector3(0, 4.5, 0), Vector3(0.18, 9.0, 0.18))
			for y in 3:
				_k(n, p.x + 0.04, p.x + 0.09, p.y + 7.2 + y * 0.55, p.y + 7.75 + y * 0.55, p.z + 0.05, p.z + 2.5, [[Color("#b3362a"), WEISS, Color("#b3362a")], [Color("#24507a"), Color("#24507a"), GELB], [WEISS, Color("#2f6a5c"), WEISS]][i][y], Netz.STOFF)
	# Aufgebockte Boote an Land
	for i in 3:
		var p := Vector3(-38.0, 0, -58.0 + i * 8.0)
		Fluss._setze(n, t * Transform3D(Basis(Vector3.UP, PI * 0.5), p + Vector3(0, 6.1, 0)))
		Fluss._rumpf(n, 0, 0, 2.4, 7.0, WASSER + 0.4, Color.html(["#4a7f9a", "#e0dccf", "#a84a34"][i]))
		Fluss._setze(n, t)
		for x in [-1.9, 1.9]:
			_k(n, p.x + x - 0.15, p.x + x + 0.15, Y, 1.4, p.z - 1.0, p.z + 1.0, HOLZ, Netz.BRETTER)
		Fluss._fest(n, p.x - 3.0, p.x + 3.0, Y, 1.9, p.z - 1.1, p.z + 1.1)


## Leuchtturm, 27 m: rot-weiss geringelt, Umgang, Laterne
static func _turm(n: RefCounted, p: Vector3) -> void:
	var rot := Color("#b3362a")
	var h := 20.0
	for i in 5:
		var a := lerpf(3.1, 2.0, i / 5.0)
		var b := lerpf(3.1, 2.0, (i + 1) / 5.0)
		S.rund(n, p + Vector3(0, h * i / 5.0, 0), a, b, h / 5.0, rot if i % 2 == 0 else WEISS, Netz.PUTZ, 20)
	# Umgang
	var o := p + Vector3(0, h, 0)
	S.rund(n, o, 2.0, 3.1, 0.5, WEISS, Netz.BETON, 20)
	for y in [0.95, 1.5]:
		var kreis := []
		for i in 17:
			kreis.append(o + Vector3(cos(TAU * i / 16.0) * 2.95, y, sin(TAU * i / 16.0) * 2.95))
		n.schlauch(kreis, 0.04, EISEN)
	for i in 16:
		var d := Vector3(cos(TAU * i / 16.0), 0, sin(TAU * i / 16.0))
		n.schlauch([o + d * 2.95 + Vector3(0, 0.5, 0), o + d * 2.95 + Vector3(0, 1.5, 0)], 0.03, EISEN)
		n.fest_duenn(o + d * 2.95 + Vector3(0, 1.0, 0), Vector3(0.12, 1.05, 1.2), -TAU * i / 16.0)
	# Laterne mit Licht und Kuppel
	S.rund(n, o + Vector3(0, 0.5, 0), 1.5, 1.5, 0.8, WEISS, Netz.GLATT, 14)
	n.rolle(o + Vector3(0, 1.3, 0), 0.8, 0.8, 2.1, Color(1.0, 0.86, 0.5), Netz.GLATT, Netz.LEUCHT, 10)
	for i in 8:
		var d := Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0)) * 1.42
		n.schlauch([o + d + Vector3(0, 1.3, 0), o + d + Vector3(0, 3.4, 0)], 0.05, EISEN)
	n.fest_duenn(o + Vector3(0, 2.3, 0), Vector3(2.2, 2.2, 2.2))
	S.rund(n, o + Vector3(0, 3.4, 0), 1.8, 0.35, 1.3, rot, Netz.GLATT, 14)
	n.rolle(o + Vector3(0, 4.7, 0), 0.06, 0.04, 1.6, EISEN, Netz.GLATT, Netz.METALL, 5)
	# Tuer und kleine Fenster zur Mole hin (Westen)
	_k(n, p.x - 3.2, p.x - 2.7, p.y, p.y + 2.3, p.z - 0.6, p.z + 0.6, Color(0.2, 0.32, 0.4), Netz.BRETTER)
	for i in 3:
		var y := 5.5 + i * 5.0
		var r := lerpf(3.1, 2.0, y / h)
		_k(n, p.x - r - 0.06, p.x - r + 0.4, p.y + y, p.y + y + 1.1, p.z - 0.35, p.z + 0.35, S.GLAS, Netz.GLATT, Netz.METALL)


# ---------------------------------------------------------------- Fahrzeuge, Tische, Staende

## Lastwagen: Fahrerhaus vorn (-z). aufbau: Tank oder Container
static func _lkw(n: RefCounted, x: float, z: float, farbe: Color) -> void:
	_k(n, x - 1.2, x + 1.2, 0.75, 3.1, z - 7.6, z - 5.5, farbe)
	_k(n, x - 1.12, x + 1.12, 1.9, 2.8, z - 7.66, z - 6.0, S.GLAS, Netz.GLATT, Netz.METALL)
	_k(n, x - 1.24, x + 1.24, 0.6, 0.95, z - 7.72, z - 7.4, EISEN)
	for s in [-0.85, 0.85]:
		_k(n, x + s - 0.2, x + s + 0.2, 1.05, 1.3, z - 7.68, z - 7.5, Color(1.0, 0.95, 0.8), Netz.GLATT, Netz.LEUCHT)
	_k(n, x - 1.0, x + 1.0, 0.85, 1.15, z - 7.0, z + 5.6, EISEN, Netz.BLECH)
	for rz in [-6.4, -3.6, 2.6, 3.8, 5.0]:
		for s in [-1.0, 1.0]:
			n.rolle(Vector3(x + s * 1.0 - 0.17, Y + 0.5, z + rz), 0.5, 0.5, 0.34, Color(0.08, 0.08, 0.09), Netz.GLATT, Netz.MATT, 10, Basis(Vector3.BACK, -PI * 0.5))
	Fluss._fest(n, x - 1.2, x + 1.2, Y, 3.1, z - 7.6, z - 5.5)
	Fluss._fest(n, x - 1.2, x + 1.2, Y, 1.2, z - 5.5, z + 5.7)


static func _tankwagen(n: RefCounted, x: float, z: float, farbe: Color) -> void:
	_lkw(n, x, z, farbe)
	n.rolle(Vector3(x, 2.35, z - 5.0), 1.15, 1.15, 10.4, Color(0.82, 0.83, 0.82), Netz.GLATT, Netz.LACK, 12, Basis(Vector3.RIGHT, PI * 0.5))
	Fluss._fest(n, x - 1.0, x + 1.0, 1.2, 3.4, z - 5.5, z + 5.4)       # bis ans Fahrerhaus, sonst klemmt man im Spalt


static func _stapler(n: RefCounted, x: float, z: float) -> void:
	var f := Color("#d58a1e")
	_k(n, x - 0.6, x + 0.6, Y + 0.3, Y + 1.1, z - 1.1, z + 1.1, f)
	_k(n, x - 0.55, x + 0.55, Y + 1.05, Y + 1.35, z + 0.3, z + 1.1, EISEN)
	for dx in [-0.52, 0.52]:
		for dz in [-0.8, 0.7]:
			_k(n, x + dx - 0.04, x + dx + 0.04, Y + 1.1, Y + 2.2, z + dz - 0.04, z + dz + 0.04, EISEN)
			n.rolle(Vector3(x + dx - 0.12, Y + 0.32, z + dz), 0.32, 0.32, 0.24, Color(0.08, 0.08, 0.09), Netz.GLATT, Netz.MATT, 9, Basis(Vector3.BACK, -PI * 0.5))
		_k(n, x + dx * 0.6 - 0.06, x + dx * 0.6 + 0.06, Y + 0.05, Y + 2.7, z - 1.3, z - 1.15, EISEN)
		_k(n, x + dx * 0.6 - 0.07, x + dx * 0.6 + 0.07, Y + 0.1, Y + 0.17, z - 2.3, z - 1.2, EISEN)
	_k(n, x - 0.62, x + 0.62, Y + 2.2, Y + 2.28, z - 0.9, z + 0.8, f)
	n.fest_duenn(Vector3(x, Y + 1.15, z), Vector3(1.2, 2.3, 2.6))


static func _tisch(n: RefCounted, x: float, z: float, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	n.rolle(Vector3(x, Y, z), 0.3, 0.3, 0.95, HOLZ, Netz.BRETTER, Netz.MATT, 9)
	n.rolle(Vector3(x, Y + 0.95, z), 0.5, 0.5, 0.07, HOLZ.lightened(0.15), Netz.BRETTER, Netz.MATT, 10)
	n.fest_duenn(Vector3(x, Y + 0.5, z), Vector3(0.8, 1.02, 0.8))
	for i in rng.randi_range(1, 3):
		var w := rng.randf() * TAU
		k.rolle(Vector3(x + cos(w) * 0.27, Y + 1.02, z + sin(w) * 0.27), 0.05, 0.055, 0.16, Color(0.9, 0.65, 0.2), Netz.GLATT, Netz.LACK, 6)


## Stand mit Eis und Fischen (Vorderseite +z)
static func _fischstand(n: RefCounted, farbe: Color, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	_k(n, -1.9, 1.9, Y, Y + 0.85, -0.5, 0.6, farbe, Netz.BRETTER)
	n.platte(Vector3(-1.95, Y + 0.95, 0.72), Vector3(1.95, Y + 0.95, 0.72), Vector3(1.95, Y + 1.25, -0.55), Vector3(-1.95, Y + 1.25, -0.55), Color(0.82, 0.9, 0.95), Netz.GLATT, Netz.LACK)
	_k(n, -1.98, 1.98, Y + 0.8, Y + 1.0, 0.6, 0.78, WEISS)
	n.fest_duenn(Vector3(0, Y + 0.6, 0.1), Vector3(3.9, 1.18, 1.25))
	n.platz("verkauf", Vector3(0.2, Y, -1.05))
	n.platz("kunde", Vector3(-0.9, Y, 1.4), PI)
	n.platz("kunde", Vector3(0.6, Y, 1.4), PI)
	var fische := [Color(0.55, 0.62, 0.68), Color(0.85, 0.5, 0.35), Color(0.4, 0.46, 0.5), Color(0.75, 0.72, 0.62)]
	for i in 16:
		var p := Vector3(-1.65 + (i % 8) * 0.47, Y + 1.04 + (i / 8) * 0.13, 0.45 - (i / 8) * 0.55)
		k.kugel(p, Vector3(0.09, 0.045, 0.23), fische[(i / 3) % 4], Netz.GLATT, Netz.LACK, 6, 3)
	_k(k, -1.5, -0.9, Y + 1.5, Y + 1.85, -0.5, -0.44, Color(0.12, 0.13, 0.13))
	if rng.randf() < 0.6:
		n.ding("kiste", Vector3(2.7, Y + 0.35, -0.2), rng.randf_range(-0.3, 0.3))


## Runder Trog mit Baum
static func _baumtrog(n: RefCounted, x: float, z: float, rng: RandomNumberGenerator) -> void:
	n.rolle(Vector3(x, Y, z), 1.35, 1.45, 0.6, BETON.lightened(0.1), Netz.BETON, Netz.MATT, 12)
	n.fest_duenn(Vector3(x, Y + 0.3, z), Vector3(2.5, 0.6, 2.5))
	Baum.pflanze(n, Vector3(x, Y + 0.5, z), rng.randf_range(5.0, 6.5), rng)
	for i in 4:
		Baum.busch(n, Vector3(x + cos(i * 1.6) * 0.9, Y + 0.55, z + sin(i * 1.6) * 0.9), 0.4, rng)


## Langer Holzschuppen mit Satteldach, Tore nach Osten
static func _schuppen(n: RefCounted, x0: float, x1: float, z0: float, z1: float, farbe: Color) -> void:
	var h := 4.6
	var o := 7.0
	var m := (x0 + x1) * 0.5
	_kf(n, x0, x1, 0.0, h, z0, z1, farbe, Netz.BRETTER)
	n.platte(Vector3(x1 + 0.7, h - 0.3, z1 + 0.5), Vector3(x1 + 0.7, h - 0.3, z0 - 0.5), Vector3(m, o, z0 - 0.5), Vector3(m, o, z1 + 0.5), Color("#55504c"), Netz.DACH)
	n.platte(Vector3(x0 - 0.7, h - 0.3, z0 - 0.5), Vector3(x0 - 0.7, h - 0.3, z1 + 0.5), Vector3(m, o, z1 + 0.5), Vector3(m, o, z0 - 0.5), Color("#55504c"), Netz.DACH)
	n.platte(Vector3(x0, h, z1), Vector3(x1, h, z1), Vector3(m, o - 0.1, z1), Vector3(m, o - 0.1, z1), farbe, Netz.BRETTER)
	n.platte(Vector3(x1, h, z0), Vector3(x0, h, z0), Vector3(m, o - 0.1, z0), Vector3(m, o - 0.1, z0), farbe, Netz.BRETTER)
	var e := []
	for z in [z0 - 0.5, z1 + 0.5]:
		e.append_array([Vector3(x0 - 0.7, h - 0.3, z), Vector3(x1 + 0.7, h - 0.3, z), Vector3(m, o, z)])
	n.fest_dach(e)
	var z := z0 + 4.0
	var i := 0
	while z < z1 - 3.0:
		_k(n, x1 - 0.05, x1 + 0.12, Y, 3.4, z - 1.7, z + 1.7, farbe.darkened(0.3), Netz.BRETTER)
		for d in [-1.7, 0.0, 1.7]:
			_k(n, x1 + 0.05, x1 + 0.18, Y, 3.5, z + d - 0.08, z + d + 0.08, WEISS)
		_k(n, x1 + 0.05, x1 + 0.18, 3.36, 3.54, z - 1.78, z + 1.78, WEISS)
		_k(n, x0 - 0.1, x0 + 0.05, 1.6, 2.8, z - 0.8, z + 0.8, WEISS)
		_k(n, x0 - 0.15, x0 + 0.05, 1.72, 2.68, z - 0.68, z + 0.68, S.GLAS, Netz.GLATT, Netz.METALL)
		z += 7.0
		i += 1


## Container auf einem Lastwagen
static func _containerwagen(n: RefCounted, x: float, z: float, farbe: Color, ladung: Color) -> void:
	_lkw(n, x, z, farbe)
	S.container(n, Vector3(x, 1.2, z + 0.3), 10.6, ladung)
	Fluss._fest(n, x - 1.21, x + 1.21, 1.2, 3.8, z - 5.5, z + 5.6)
