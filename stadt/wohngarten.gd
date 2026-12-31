extends RefCounted
## Zaeune, Vorgaerten, Terrassen und Gaerten der Wohnviertel. Jedes Grundstueck mischt anders (nr).
## Grundstuecks-Koordinaten wie in wohnblock.gd; die einzelnen Teile stehen in eigenen Lagen mit Boden y = 0.

const Netz := preload("res://bau/netz.gd")
const Baum := preload("res://stadt/baum.gd")
const Haus := preload("res://stadt/althaus.gd")
const Hof := preload("res://stadt/althof.gd")

const Y := 0.15
const WEISS := Color(0.9, 0.89, 0.84)
const HOLZ := Color(0.5, 0.37, 0.24)
const GRAU := Color(0.36, 0.37, 0.38)
const EISEN := Color(0.11, 0.12, 0.12)
const HECKE := Color(0.24, 0.42, 0.17)
const STEIN := Color(0.62, 0.59, 0.53)
const GROSS := ["pool", "spiel", "beete", "trampolin", "feuer", "teich", "waesche", "obst"]
const KLEIN := ["schuppen", "hund", "holz", "kompost", "wagen", "huehner"]


## Lage setzen: Ort p, x-Achse um dreh gedreht. Gibt die alte Lage zurueck.
static func _in(n: RefCounted, p: Vector3, dreh := 0.0) -> Transform3D:
	var alt: Transform3D = n.basis
	n.basis = alt * Transform3D(Basis(Vector3.UP, dreh), p)
	n.klein.basis = n.basis
	return alt


static func _aus(n: RefCounted, alt: Transform3D) -> void:
	n.basis = alt
	n.klein.basis = alt


static func _k(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	Haus._k(n, x0, x1, y0, y1, z0, z1, farbe, schicht, art)


# ---------------------------------------------------------------- Zaeune

## Zaun von x0 bis x1 auf der Linie z = 0.
## 0 weisse Latten, 1 Holzlatten mit Spitzen, 2 Hecke, 3 Mauer, 4 Eisen, 5 Querlatten, 6 offen, 7 Bretterwand
static func zaun(n: RefCounted, art: int, x0: float, x1: float, hoch: float, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	var lang := x1 - x0
	if lang < 0.3 or art == 6:
		return
	var m := (x0 + x1) * 0.5
	var dick := 0.14
	match art:
		0, 1:
			var f := WEISS if art == 0 else HOLZ
			for y in [0.35, hoch - 0.22]:
				_k(n, x0, x1, y, y + 0.07, -0.02, 0.02, f, Netz.BRETTER)
			var x := x0 + 0.12
			while x < x1 - 0.1:
				Hof._latte(k, Vector3(x, 0.05, 0.05), Vector3(x + 0.1, 0.05, 0.05), hoch - 0.08, f)
				if art == 1:
					var a := Vector3(x, hoch - 0.03, 0.05)
					k.platte(a, a + Vector3(0.1, 0, 0), a + Vector3(0.05, 0.1, 0), a + Vector3(0.05, 0.1, 0), f, Netz.BRETTER)
					k.platte(a + Vector3(0.1, 0, 0), a, a + Vector3(0.05, 0.1, 0), a + Vector3(0.05, 0.1, 0), f, Netz.BRETTER)
				x += 0.25
			for px in [x0, x1 - 0.1]:
				_k(n, px, px + 0.1, 0.0, hoch + 0.12, -0.05, 0.05, f, Netz.BRETTER)
		2:
			dick = 0.6
			_k(n, x0, x1, 0.0, hoch, -0.27, 0.27, HECKE, Netz.GRAS)
			var x := x0 + 0.4
			while x < x1:
				Baum.busch(n, Vector3(x, hoch - 0.36, rng.randf_range(-0.05, 0.05)), rng.randf_range(0.34, 0.41), rng)
				x += 1.15
		3:
			dick = 0.3
			var f := STEIN if hoch < 1.3 else Color(0.55, 0.32, 0.25)
			_k(n, x0, x1, 0.0, hoch - 0.1, -0.11, 0.11, f, Netz.STEINE if hoch < 1.3 else Netz.ZIEGEL)
			_k(n, x0, x1, hoch - 0.1, hoch, -0.16, 0.16, STEIN.lightened(0.2), Netz.BETON)
			for px in [x0 + 0.17, x1 - 0.17]:
				_k(n, px - 0.2, px + 0.2, 0.0, hoch + 0.15, -0.2, 0.2, f, Netz.STEINE if hoch < 1.3 else Netz.ZIEGEL)
				_k(n, px - 0.25, px + 0.25, hoch + 0.15, hoch + 0.25, -0.25, 0.25, STEIN.lightened(0.2), Netz.BETON)
		4:
			dick = 0.2
			_k(n, x0, x1, 0.0, 0.25, -0.1, 0.1, STEIN, Netz.STEINE)
			for y in [0.38, hoch - 0.12]:
				_k(n, x0, x1, y, y + 0.05, -0.02, 0.02, EISEN, Netz.GLATT, Netz.METALL)
			var x := x0 + 0.15
			while x < x1 - 0.05:
				Hof._latte(k, Vector3(x, 0.25, 0), Vector3(x + 0.03, 0.25, 0), hoch - 0.2, EISEN)
				x += 0.2
			var zahl := maxi(1, int(lang / 2.4))
			for i in zahl + 1:
				var px := lerpf(x0 + 0.05, x1 - 0.05, float(i) / zahl)
				_k(n, px - 0.05, px + 0.05, 0.0, hoch + 0.1, -0.05, 0.05, EISEN, Netz.GLATT, Netz.METALL)
				k.kugel(Vector3(px, hoch + 0.14, 0), Vector3(0.07, 0.07, 0.07), EISEN, Netz.GLATT, Netz.METALL, 6, 4)
		5:
			var f := Color(0.33, 0.27, 0.22)
			var reihen := int(hoch / 0.19)
			for i in reihen:
				_k(n, x0, x1, 0.08 + i * 0.19, 0.22 + i * 0.19, -0.02, 0.02, f, Netz.BRETTER)
			var zahl := maxi(1, int(lang / 2.2))
			for i in zahl + 1:
				var px := lerpf(x0 + 0.05, x1 - 0.05, float(i) / zahl)
				_k(n, px - 0.05, px + 0.05, 0.0, hoch + 0.05, -0.055, 0.055, GRAU, Netz.GLATT)
		7:
			_k(n, x0, x1, 0.04, hoch - 0.05, -0.02, 0.02, HOLZ, Netz.BRETTER)
			_k(n, x0, x1, hoch - 0.05, hoch + 0.02, -0.06, 0.06, HOLZ.darkened(0.25), Netz.BRETTER)
			var zahl := maxi(1, int(lang / 2.5))
			for i in zahl + 1:
				var px := lerpf(x0 + 0.06, x1 - 0.06, float(i) / zahl)
				_k(n, px - 0.06, px + 0.06, 0.0, hoch + 0.12, -0.075, 0.075, HOLZ.darkened(0.25), Netz.BRETTER)
	n.fest_duenn(Vector3(m, hoch * 0.5, 0), Vector3(lang, hoch, dick))


# ---------------------------------------------------------------- Vorgarten

## tor = Mitte des Wegs zur Tuer, a..b = Haus, v = Hausfront
static func vorgarten(n: RefCounted, L: float, tor: float, a: float, b: float, v: float, nr: int, zaun_art: int, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	var alt := _in(n, Vector3(0, Y, -0.3))
	var hoch := 1.0 if zaun_art != 3 else 0.7
	zaun(n, zaun_art, 0.1, tor - 0.8, hoch, rng)
	zaun(n, zaun_art, tor + 0.8, L - 0.1, hoch, rng)
	if zaun_art == 2 or nr % 5 == 3:
		# Rosenbogen ueber dem Tor
		for s in [-1.0, 1.0]:
			for z in [-0.25, 0.25]:
				_k(n, tor + s * 0.95 - 0.04, tor + s * 0.95 + 0.04, 0.0, 2.55, z - 0.04, z + 0.04, WEISS)
			n.fest_duenn(Vector3(tor + s * 0.95, 1.27, 0), Vector3(0.12, 2.55, 0.6))
			for y in [0.5, 1.15, 1.8]:
				Baum.busch(n, Vector3(tor + s * 0.95, y - 0.2, 0), 0.32, rng)
		_k(n, tor - 1.05, tor + 1.05, 2.5, 2.6, -0.3, 0.3, WEISS)
		n.fest_huelle(Vector3(tor, 2.55, 0), Vector3(2.1, 0.12, 0.6))
		for i in 5:
			Baum.busch(n, Vector3(tor - 0.8 + i * 0.4, 2.4, 0), 0.34, rng)
			k.kugel(Vector3(tor - 0.85 + i * 0.42, 2.72, 0.2 * (1 if i % 2 else -1)), Vector3(0.08, 0.08, 0.08), Color(0.9, 0.25, 0.35), Netz.GLATT, Netz.MATT, 5, 3)
	elif zaun_art == 6:
		# offen: zwei Findlinge und niedrige Buesche an der Grenze
		for x in [0.9, L - 0.9]:
			_stein(n, Vector3(x, 0, -0.35), 0.45, rng)
			for i in 3:
				Baum.busch(n, Vector3(x + (0.8 + i * 0.7) * (1.0 if x < 3.0 else -1.0), 0, -0.3), rng.randf_range(0.28, 0.4), rng)
	# Briefkasten neben dem Tor
	var bx := tor + 1.25
	var bf := Color.html(["#2f5d8a", "#8a2f2f", "#33513a", "#d6d2c6", "#202327"][nr % 5])
	_k(n, bx - 0.04, bx + 0.04, 0.0, 1.0, -0.79, -0.71, HOLZ.darkened(0.2), Netz.BRETTER)
	_k(n, bx - 0.12, bx + 0.12, 1.0, 1.26, -0.98, -0.52, bf, Netz.GLATT, Netz.LACK)
	_k(k, bx + 0.12, bx + 0.145, 1.1, 1.34, -0.85, -0.81, Color(0.85, 0.15, 0.1))
	n.fest_duenn(Vector3(bx, 0.65, -0.75), Vector3(0.24, 1.3, 0.46))
	_aus(n, alt)
	alt = _in(n, Vector3(0, Y, 0))

	# rechts vom Weg ist Platz fuer etwas Eigenes, links etwas Kleines
	var r0 := tor + 1.9
	var r1 := L - 0.7
	var mx := (r0 + r1) * 0.5
	var mz := (v + 0.9 - 0.9) * 0.5
	var lx := (tor - 1.0) * 0.5
	match nr % 7:
		0:
			# Baum mit rundem Beet
			Baum.pflanze(n, Vector3(mx, 0, mz), rng.randf_range(5.0, 6.5), rng)
			_rund(n, Vector3(mx, 0, mz), 1.1, rng)
			_blumenreihe(n, lx - 1.0, lx + 1.0, mz, rng)
		1:
			# Blumenbeete am Weg entlang, Vogeltraenke
			for s in [-1.0, 1.0]:
				var q := _in(n, Vector3(tor + s * 1.15, 0, -0.9), PI * 0.5)
				Hof._beet(n, 0.0, -v - 3.6, -0.3, 0.3, rng)
				_aus(n, q)
			_traenke(n, Vector3(mx + 0.6, 0, mz))
			_kugelbusch(n, Vector3(r1 - 0.6, 0, -1.2), 0.5)
		2:
			# geschnittene Kugeln und Kegel im Kies
			n.platte(Vector3(r0, 0.02, -0.7), Vector3(r1, 0.02, -0.7), Vector3(r1, 0.02, v + 1.2), Vector3(r0, 0.02, v + 1.2), Color(0.78, 0.75, 0.68), Netz.KIES)
			for i in 4:
				_kugelbusch(n, Vector3(lerpf(r0 + 0.6, r1 - 0.6, i / 3.0), 0, mz + (0.7 if i % 2 else -0.7)), [0.45, 0.6, 0.4, 0.55][i])
			_kegelbusch(n, Vector3(lx, 0, mz), 1.7)
		3:
			# Zwergenversammlung
			for i in 4:
				var w := TAU * i / 5.0 + 0.5
				n.ding("zwerg", Vector3(mx + cos(w) * 1.1, 0.36, mz + sin(w) * 0.9), rng.randf_range(-0.6, 0.6))
			_stein(n, Vector3(mx + 0.1, 0, mz), 0.35, rng)
			for i in 9:
				Hof._blume(k, Vector3(rng.randf_range(r0, r1), 0.0, rng.randf_range(v + 1.4, -0.9)), Color.from_hsv(wrapf(rng.randf_range(-0.3, 0.16), 0.0, 1.0), 0.6, 0.95), rng.randf_range(0.2, 0.4))
			_blumenreihe(n, lx - 1.0, lx + 1.0, mz, rng)
		4:
			# Bank unter dem Baum
			Baum.pflanze(n, Vector3(r1 - 0.8, 0, mz - 0.8), rng.randf_range(4.5, 6.0), rng)
			sitz(n, Vector3(mx - 0.5, 0, mz - 0.4), 0.0, 1.5, HOLZ)
			_kugelbusch(n, Vector3(lx, 0, mz), 0.55)
		5:
			# Steingarten
			for i in 6:
				_stein(n, Vector3(rng.randf_range(r0 + 0.4, r1 - 0.4), 0, rng.randf_range(v + 1.6, -1.1)), rng.randf_range(0.2, 0.5), rng)
			for i in 5:
				_gras(n, Vector3(rng.randf_range(r0, r1), 0, rng.randf_range(v + 1.5, -0.9)), rng)
			n.ding("zwerg", Vector3(lx, 0.36, mz), 0.3)
		6:
			# Kinder waren da: Ball, Roller, Kreidekreise auf dem Weg
			n.ding("ball", Vector3(mx, 0.18, mz), rng.randf())
			_roller(n, Vector3(mx + 1.3, 0, mz - 0.6), rng.randf_range(-0.6, 0.6), rng)
			for i in 3:
				Baum.busch(n, Vector3(lerpf(r0, r1, i * 0.5), 0, -0.85), rng.randf_range(0.35, 0.5), rng)
			_kegelbusch(n, Vector3(lx, 0, mz), 1.4)
	# Buesche an der Hauswand rechts von der Tuer
	for i in 3:
		var x := lerpf(a + (b - a) * 0.6, b - 0.4, i * 0.5)
		if nr % 3 != 1:
			Baum.busch(n, Vector3(x, 0, v + 0.5), rng.randf_range(0.36, 0.55), rng)
	_aus(n, alt)


static func _blumenreihe(n: RefCounted, x0: float, x1: float, z: float, rng: RandomNumberGenerator) -> void:
	Hof._beet(n, x0, x1, z - 0.4, z + 0.4, rng)


static func _rund(n: RefCounted, p: Vector3, r: float, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	n.rolle(p, r, r, 0.05, Hof.ERDE, Netz.KIES, Netz.MATT, 10)
	for i in 10:
		var w := TAU * i / 10.0
		var q := p + Vector3(cos(w), 0, sin(w)) * r
		k.kugel(q, Vector3(0.2, 0.15, 0.17), STEIN.darkened(rng.randf() * 0.2), Netz.BETON, Netz.MATT, 5, 3, 0.0)
		if i % 2 == 0:
			Hof._blume(k, p + Vector3(cos(w), 0.05 / r, sin(w)) * r * 0.65, Color.from_hsv([0.0, 0.14, 0.8][i % 3], 0.65, 0.95), rng.randf_range(0.2, 0.35))


static func _stein(n: RefCounted, p: Vector3, r: float, rng: RandomNumberGenerator) -> void:
	n.kugel(p, Vector3(r, r * rng.randf_range(0.6, 0.85), r * rng.randf_range(0.75, 1.0)), STEIN.darkened(rng.randf() * 0.25), Netz.BETON, Netz.MATT, 6, 3, 0.0)
	if r > 0.3:
		n.fest_duenn(p + Vector3(0, r * 0.32, 0), Vector3(r * 1.4, r * 0.64, r * 1.3))


static func _gras(n: RefCounted, p: Vector3, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	for i in 6:
		var w := TAU * i / 6.0 + rng.randf()
		var d := Vector3(cos(w), 0, sin(w))
		k.rolle(p + d * 0.05, 0.03, 0.0, rng.randf_range(0.45, 0.8), Color(0.45, 0.6, 0.28), Netz.GLATT, Netz.MATT, 3, Basis(Vector3(d.z, 0, -d.x), 0.35), false)


static func _kugelbusch(n: RefCounted, p: Vector3, r: float) -> void:
	n.kugel(p + Vector3(0, r * 0.85, 0), Vector3(r, r, r), HECKE.lightened(0.06), Netz.GRAS, Netz.MATT, 7, 4)
	n.fest_duenn(p + Vector3(0, r * 0.85, 0), Vector3(r * 1.4, r * 1.7, r * 1.4))


static func _kegelbusch(n: RefCounted, p: Vector3, h: float) -> void:
	n.rolle(p, 0.45, 0.06, h, HECKE, Netz.GRAS, Netz.MATT, 9)
	n.fest_duenn(p + Vector3(0, h * 0.4, 0), Vector3(0.55, h * 0.8, 0.55))


static func _traenke(n: RefCounted, p: Vector3) -> void:
	n.rolle(p, 0.24, 0.12, 0.2, STEIN, Netz.BETON, Netz.MATT, 8)
	n.rolle(p + Vector3(0, 0.2, 0), 0.1, 0.1, 0.55, STEIN, Netz.BETON, Netz.MATT, 8)
	n.rolle(p + Vector3(0, 0.75, 0), 0.2, 0.45, 0.16, STEIN, Netz.BETON, Netz.MATT, 10)
	n.fuer_klein().rolle(p + Vector3(0, 0.9, 0), 0.38, 0.38, 0.03, Color(0.45, 0.68, 0.78), Netz.GLATT, Netz.LACK, 10)
	n.fest_duenn(p + Vector3(0, 0.46, 0), Vector3(0.62, 0.92, 0.62))


static func _roller(n: RefCounted, p: Vector3, dreh: float, rng: RandomNumberGenerator) -> void:
	var alt := _in(n, p, dreh)
	var k: RefCounted = n.fuer_klein()
	var f := Color.from_hsv(rng.randf(), 0.75, 0.85)
	_k(k, -0.4, 0.3, 0.11, 0.15, -0.06, 0.06, f, Netz.GLATT, Netz.LACK)
	for x in [-0.45, 0.42]:
		k.rolle(Vector3(x, 0.09, -0.02), 0.09, 0.09, 0.04, EISEN, Netz.GLATT, Netz.MATT, 8, Basis(Vector3.RIGHT, PI * 0.5))
	k.schlauch([Vector3(0.42, 0.1, 0), Vector3(0.28, 0.85, 0)], 0.022, Color(0.7, 0.72, 0.74), Netz.METALL, 5)
	k.schlauch([Vector3(0.28, 0.85, -0.2), Vector3(0.28, 0.85, 0.2)], 0.022, EISEN, Netz.MATT, 5)
	n.fest_duenn(Vector3(0, 0.2, 0), Vector3(1.0, 0.4, 0.2))
	_aus(n, alt)


## Stuhl oder Bank (breit) mit Platz fuer Menschen, Blick nach +z. Masse wie moebel.gd bank.
static func sitz(n: RefCounted, p: Vector3, dreh: float, breit: float, farbe: Color) -> void:
	var alt := _in(n, p, dreh)
	var k: RefCounted = n.fuer_klein()
	var h := breit * 0.5
	_k(n, -h, h, 0.355, 0.405, -0.24, 0.21, farbe, Netz.BRETTER)
	for y in [0.55, 0.72]:
		_k(k, -h, h, y, y + 0.12, -0.33, -0.29, farbe, Netz.BRETTER)
	for s in [-1.0, 1.0]:
		var x: float = s * (h - 0.05)
		_k(k, x - 0.03, x + 0.03, 0.0, 0.84, -0.38, -0.33, farbe.darkened(0.2), Netz.BRETTER)
		_k(k, x - 0.03, x + 0.03, 0.0, 0.355, 0.12, 0.18, farbe.darkened(0.2), Netz.BRETTER)
	n.fest_duenn(Vector3(0, 0.21, 0), Vector3(breit, 0.42, 0.5))
	n.fest_duenn(Vector3(0, 0.45, -0.33), Vector3(breit, 0.9, 0.1))
	if breit < 1.0:
		n.platz("sitzen", Vector3.ZERO)
	else:
		for s in [-1.0, 1.0]:
			n.platz("sitzen", Vector3(s * breit * 0.25, 0, 0))
	_aus(n, alt)


static func _tisch(n: RefCounted, p: Vector3, r: float, farbe: Color) -> void:
	n.rolle(p + Vector3(0, 0.7, 0), r, r, 0.06, farbe, Netz.BRETTER, Netz.MATT, 10)
	n.rolle(p, 0.05, 0.05, 0.7, farbe.darkened(0.2), Netz.GLATT, Netz.MATT, 6, Basis(), false)
	n.fuer_klein().rolle(p, 0.28, 0.24, 0.05, farbe.darkened(0.2), Netz.GLATT, Netz.MATT, 8)
	n.fest_duenn(p + Vector3(0, 0.38, 0), Vector3(r * 1.5, 0.76, r * 1.5))


## Sonnenschirm: Dach so hoch, dass man auf dem Tisch darunter stehen kann
static func _schirm(n: RefCounted, p: Vector3, r: float, f: Color) -> void:
	n.rolle(p, 0.03, 0.03, 3.2, WEISS, Netz.GLATT, Netz.MATT, 5, Basis(), false)
	for i in 8:
		var a := p + Vector3(cos(TAU * i / 8.0) * r, 2.78, sin(TAU * i / 8.0) * r)
		var b := p + Vector3(cos(TAU * (i + 1) / 8.0) * r, 2.78, sin(TAU * (i + 1) / 8.0) * r)
		var c := p + Vector3(0, 3.25, 0)
		var g := f if i % 2 else WEISS
		n.platte(b, a, c, c, g, Netz.STOFF)
		n.platte(a, b, c - Vector3(0, 0.03, 0), c - Vector3(0, 0.03, 0), g.darkened(0.2), Netz.STOFF)
	n.fest_huelle(p + Vector3(0, 2.95, 0), Vector3(r * 1.5, 0.3, r * 1.5))
	n.fest_kiste(p + Vector3(0, 2.95, 0), Vector3(r * 1.5, 0.2, r * 1.5))


static func _kuebel(n: RefCounted, p: Vector3, r: float, rng: RandomNumberGenerator) -> void:
	n.fuer_klein().rolle(p, r * 0.72, r, r * 1.6, Color(0.68, 0.37, 0.24).lerp(STEIN, float(rng.randi() % 2)), Netz.GLATT, Netz.MATT, 8)
	Baum.busch(n, p + Vector3(0, r * 1.2, 0), r * 1.3, rng)
	n.fest_duenn(p + Vector3(0, r * 0.9, 0), Vector3(r * 1.7, r * 1.8, r * 1.7))


static func _grill(n: RefCounted, p: Vector3) -> void:
	var k: RefCounted = n.fuer_klein()
	k.kugel(p + Vector3(0, 0.78, 0), Vector3(0.33, 0.27, 0.33), Color(0.12, 0.12, 0.13), Netz.GLATT, Netz.LACK, 10, 6)
	k.rolle(p + Vector3(0, 0.79, 0), 0.345, 0.345, 0.03, Color(0.6, 0.6, 0.62), Netz.GLATT, Netz.METALL, 10)
	k.rolle(p + Vector3(0, 1.03, 0), 0.05, 0.05, 0.07, HOLZ, Netz.GLATT, Netz.MATT, 6)
	for i in 3:
		var w := TAU * i / 3.0
		k.schlauch([p + Vector3(cos(w) * 0.12, 0.6, sin(w) * 0.12), p + Vector3(cos(w) * 0.34, 0, sin(w) * 0.34)], 0.02, Color(0.6, 0.6, 0.62), Netz.METALL, 4)
	n.fest_duenn(p + Vector3(0, 0.55, 0), Vector3(0.6, 1.1, 0.6))


# ---------------------------------------------------------------- Terrasse hinter dem Haus

## m = Mitte der Rueckwand (Hintertuer), h = Rueckwand. Boden der Tuer 0.7 ueber dem Garten.
static func terrasse(n: RefCounted, m: float, h: float, breit: float, nr: int, rng: RandomNumberGenerator) -> void:
	# eigene Lage: z = 0 Rueckwand, +z in den Garten
	var alt := _in(n, Vector3(m, Y, h), PI)
	var k: RefCounted = n.fuer_klein()
	var tuch := Color.html(["#c8452f", "#2f6f9f", "#d8a032", "#3f8a5a"][rng.randi() % 4])
	if nr % 4 == 0:
		# Holzdeck auf Tuerhoehe mit Gelaender und Stufen
		var b := breit * 0.5 - 0.3
		var t := 3.0
		_k(n, -b, b, 0.0, 0.69, 0.0, t, HOLZ.lightened(0.1), Netz.BRETTER)
		n.fest_kiste(Vector3(0, 0.345, t * 0.5), Vector3(b * 2.0, 0.69, t))
		for i in 3:
			var y := 0.69 - (i + 1) * 0.172
			_k(n, -0.8, 0.8, 0.0, y, t + i * 0.29, t + (i + 1) * 0.29, HOLZ, Netz.BRETTER)
			n.fest_kiste(Vector3(0, y * 0.5, t + 0.145 + i * 0.29), Vector3(1.6, y, 0.29))
		for s in [-1.0, 1.0]:
			var x0: float = minf(s * 0.9, s * b)
			var x1: float = maxf(s * 0.9, s * b)
			_k(n, x0, x1, 1.52, 1.6, t - 0.1, t, WEISS, Netz.BRETTER)
			_k(n, s * b - 0.05, s * b + 0.05, 1.52, 1.6, 0.1, t - 0.05, WEISS, Netz.BRETTER)
			for x in [x0 + 0.05, x1 - 0.05]:
				_k(n, x - 0.05, x + 0.05, 0.69, 1.52, t - 0.1, t, WEISS, Netz.BRETTER)
			var zahl := int((x1 - x0) / 0.32)
			for i in zahl:
				var x := lerpf(x0, x1, (i + 0.5) / zahl)
				Hof._latte(k, Vector3(x, 0.69, t - 0.05), Vector3(x + 0.05, 0.69, t - 0.05), 0.83, WEISS)
			n.fest_duenn(Vector3((x0 + x1) * 0.5, 1.15, t - 0.05), Vector3(x1 - x0, 0.92, 0.1))
			n.fest_duenn(Vector3(s * b, 1.15, t * 0.5), Vector3(0.1, 0.92, t))
		var q := _in(n, Vector3(0, 0.69, 0))
		_tisch(n, Vector3(b - 1.3, 0, 1.5), 0.55, HOLZ)
		sitz(n, Vector3(b - 1.3, 0, 0.55), 0.0, 0.6, HOLZ)
		sitz(n, Vector3(-b + 1.3, 0, 0.6), 0.0, 1.4, HOLZ)
		_grill(n, Vector3(-b + 0.7, 0, 2.3))
		_aus(n, q)
	else:
		# Stufen von der Hintertuer
		for i in 4:
			var y := 0.68 - i * 0.17
			_k(n, -0.75, 0.75, 0.0, y, 0.0 if i == 0 else 0.55 + i * 0.29 - 0.29, 0.55 + i * 0.29, STEIN, Netz.BETON)
			n.fest_kiste(Vector3(0, y * 0.5, 0.275 if i == 0 else 0.405 + i * 0.29), Vector3(1.5, y, 0.55 if i == 0 else 0.29))
		var b := breit * 0.5
		if nr % 4 == 1:
			# Steinplatten, Tisch mit Schirm
			n.platte(Vector3(-b, 0.025, 5.0), Vector3(b, 0.025, 5.0), Vector3(b, 0.025, 0.05), Vector3(-b, 0.025, 0.05), Color(0.72, 0.68, 0.6), Netz.STEINE)
			var c := Vector3(b - 1.9, 0, 3.0)
			_tisch(n, c, 0.7, WEISS)
			_schirm(n, c, 1.5, tuch)
			for i in 4:
				var w := PI * 0.5 * i + 0.4
				sitz(n, c + Vector3(sin(w), 0, cos(w)) * 1.25, w + PI, 0.55, WEISS)
			_grill(n, Vector3(-b + 0.9, 0, 1.4))
			_kuebel(n, Vector3(-b + 0.5, 0, 4.5), 0.35, rng)
			_kuebel(n, Vector3(1.35, 0, 0.6), 0.3, rng)
		elif nr % 4 == 2:
			# Weinlaube
			n.platte(Vector3(-b, 0.025, 4.6), Vector3(b, 0.025, 4.6), Vector3(b, 0.025, 0.05), Vector3(-b, 0.025, 0.05), Color(0.6, 0.44, 0.3), Netz.DIELEN)
			for x in [-b + 0.2, b - 0.2]:
				_k(n, x - 0.07, x + 0.07, 0.0, 3.0, 4.2, 4.34, WEISS, Netz.BRETTER)
				n.fest_duenn(Vector3(x, 1.5, 4.27), Vector3(0.16, 3.0, 0.16))
			_k(n, -b, b, 2.97, 3.12, 4.18, 4.36, WEISS, Netz.BRETTER)
			for i in 8:
				var x := lerpf(-b + 0.2, b - 0.2, i / 7.0)
				_k(n, x - 0.035, x + 0.035, 3.09, 3.2, 0.03, 4.6, WEISS, Netz.BRETTER)
				Baum.busch(n, Vector3(x, 2.95, rng.randf_range(2.6, 4.3)), rng.randf_range(0.32, 0.41), rng)
			n.fest_kiste(Vector3(0, 3.12, 2.3), Vector3(b * 2.0, 0.18, 4.5))
			n.fest_huelle(Vector3(0, 3.12, 2.3), Vector3(b * 2.0, 0.3, 4.6))
			sitz(n, Vector3(b - 1.4, 0, 1.0), 0.0, 1.5, HOLZ)
			_tisch(n, Vector3(b - 1.4, 0, 2.1), 0.5, HOLZ)
			_kuebel(n, Vector3(-b + 0.6, 0, 0.7), 0.35, rng)
			_kuebel(n, Vector3(-b + 0.6, 0, 3.6), 0.3, rng)
		else:
			# Kiesplatz mit Grill und zwei Sesseln
			n.platte(Vector3(-b, 0.025, 4.4), Vector3(b, 0.025, 4.4), Vector3(b, 0.025, 0.05), Vector3(-b, 0.025, 0.05), Color(0.75, 0.7, 0.6), Netz.KIES)
			_grill(n, Vector3(-b + 1.2, 0, 2.0))
			sitz(n, Vector3(b - 2.4, 0, 1.2), 0.35, 0.7, tuch)
			sitz(n, Vector3(b - 1.0, 0, 1.6), -0.35, 0.7, tuch)
			_kuebel(n, Vector3(b - 0.5, 0, 3.9), 0.32, rng)
			_kuebel(n, Vector3(-b + 0.5, 0, 3.9), 0.32, rng)
			_kuebel(n, Vector3(-1.4, 0, 0.5), 0.28, rng)
	_aus(n, alt)


# ---------------------------------------------------------------- Garten

## Vom Ende der Terrasse (z0) bis zur Garage (z1). weg_links: der Plattenweg laeuft links, sonst rechts.
static func garten(n: RefCounted, L: float, T: float, haus_ende: float, garage_links: bool, nr: int, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	var alt := _in(n, Vector3(0, Y, 0))
	var z0 := haus_ende - 5.2
	var z1 := -T + 6.5
	# Trittplatten zur Garage
	var wx := 1.15 if garage_links else L - 1.15
	var z := haus_ende + 0.5
	while z > z1:
		n.rolle(Vector3(wx + rng.randf_range(-0.08, 0.08), 0.0, z), 0.36, 0.36, 0.035, STEIN.lightened(rng.randf() * 0.15), Netz.BETON, Netz.MATT, 7)
		z -= 0.95
	# zwei grosse Sachen hintereinander, eine kleine neben der Garage
	var mx := (2.0 + L - 0.5) * 0.5 if garage_links else (L - 2.0 + 0.5) * 0.5
	var halb := (z0 - z1) * 0.25
	for i in 2:
		var art: String = GROSS[(nr * 3 + i * 4) % GROSS.size()]
		var q := _in(n, Vector3(mx, 0, z0 - halb * (1.0 + 2.0 * i)), 0.0)
		_gross(n, art, 5.6, minf(halb, 4.2) - 0.35, rng)
		_aus(n, q)
	var kx := (6.4 + L - 0.4) * 0.5 if garage_links else (L - 6.4 + 0.4) * 0.5
	var p := _in(n, Vector3(kx, 0, -T + 4.0))
	_klein(n, KLEIN[(nr * 5 + nr / 7) % KLEIN.size()], (L - 6.8) * 0.5, rng)
	_aus(n, p)
	_aus(n, alt)


## Mitte = Ursprung, Platz -a..a und -b..b, das Haus steht bei +z
static func _gross(n: RefCounted, art: String, a: float, b: float, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	match art:
		"pool":
			var m := Vector3(-1.6, 0, 0)
			var blau := Color(0.75, 0.82, 0.86)
			n.rolle(m, 2.12, 2.12, 0.86, blau, Netz.BRETTER, Netz.MATT, 12, Basis(), false)
			n.rolle(m + Vector3(0, 0.66, 0), 2.05, 2.05, 0.02, Color(0.16, 0.58, 0.74), Netz.GLATT, Netz.LACK, 12)
			for i in 12:
				var w := TAU * (i + 0.5) / 12.0
				var c := m + Vector3(cos(w), 0, sin(w)) * 2.07
				var br := 2.0 * 2.14 * tan(PI / 12.0) + 0.06
				n.kiste(c + Vector3(0, 0.88, 0), Vector3(0.24, 0.06, br), WEISS, Netz.GLATT, Netz.MATT, 0.0, -w)
				n.fest_duenn(c + Vector3(0, 0.45, 0), Vector3(0.14, 0.9, br), -w)
			n.platz("becken", m + Vector3(0, 0.68, 0))
			# Leiter
			for s in [-0.22, 0.22]:
				k.schlauch([m + Vector3(s, 0, 2.6), m + Vector3(s, 1.4, 2.25), m + Vector3(s, 1.4, 1.95), m + Vector3(s, 0.7, 1.9)], 0.03, Color(0.8, 0.82, 0.84), Netz.METALL, 5)
			for y in [0.25, 0.55, 0.85]:
				_k(k, m.x - 0.22, m.x + 0.22, y, y + 0.04, 2.6 - y * 0.25 - 0.08, 2.6 - y * 0.25 + 0.04, Color(0.8, 0.82, 0.84), Netz.GLATT, Netz.METALL)
			# Schwimmring, Liegen
			for i in 10:
				var w := TAU * i / 10.0
				k.kugel(m + Vector3(0.6 + cos(w) * 0.32, 0.72, 0.5 + sin(w) * 0.32), Vector3(0.14, 0.1, 0.14), Color(0.95, 0.35, 0.3) if i % 2 else WEISS, Netz.GLATT, Netz.LACK, 6, 4)
			for i in 2:
				_liege(n, Vector3(2.3 + i * 1.5, 0, 0.2), 0.12 * (i * 2 - 1), rng)
			if b > 3.2:
				_schirm(n, Vector3(3.05, 0, 0.9), 1.2, Color(0.95, 0.75, 0.2))
		"spiel":
			# Schaukel
			var f := Color.html(["#b8392f", "#2f6fb0", "#3a8a48"][rng.randi() % 3])
			var sx := -2.9
			for x in [sx - 1.6, sx + 1.6]:
				for s in [-1.0, 1.0]:
					n.schlauch([Vector3(x, 0, s * 0.85), Vector3(x, 2.3, 0)], 0.05, f, Netz.MATT, 6)
					n.fest_duenn(Vector3(x, 0.6, s * 0.6), Vector3(0.14, 1.3, 0.3))
				n.fest_duenn(Vector3(x, 1.6, 0), Vector3(0.14, 1.4, 0.35))
			n.schlauch([Vector3(sx - 1.7, 2.3, 0), Vector3(sx + 1.7, 2.3, 0)], 0.055, f, Netz.MATT, 6)
			for i in 2:
				var x := sx - 0.65 + i * 1.3
				var u := rng.randf_range(-0.25, 0.25)
				for s in [-0.2, 0.2]:
					k.schlauch([Vector3(x + s, 2.28, 0), Vector3(x + s, 0.5 + absf(u) * 0.15, u)], 0.012, Color(0.5, 0.5, 0.52), Netz.METALL, 3)
				_k(k, x - 0.24, x + 0.24, 0.46 + absf(u) * 0.15, 0.5 + absf(u) * 0.15, u - 0.1, u + 0.1, HOLZ, Netz.BRETTER)
			# Rutsche: Leiter, Turm, Bahn
			var r := Vector3(1.4, 0, -b * 0.35)
			_k(n, r.x - 0.5, r.x + 0.5, 1.2, 1.3, r.z - 0.5, r.z + 0.5, HOLZ, Netz.BRETTER)
			for x in [-0.45, 0.45]:
				for q in [-0.45, 0.45]:
					_k(n, r.x + x - 0.05, r.x + x + 0.05, 0.0, 2.0, r.z + q - 0.05, r.z + q + 0.05, HOLZ, Netz.BRETTER)
			for i in 4:
				_k(k, r.x - 0.6, r.x - 0.5, 0.2 + i * 0.28, 0.26 + i * 0.28, r.z - 0.4, r.z + 0.4, HOLZ.lightened(0.15), Netz.BRETTER)
			n.fest_duenn(r + Vector3(0, 0.64, 0), Vector3(1.1, 1.28, 1.05))
			var o := r + Vector3(0.45, 1.33, 0)
			var e := r + Vector3(2.9, 0.22, 0)
			n.platte(e + Vector3(0, 0, 0.32), e + Vector3(0, 0, -0.32), o + Vector3(0, 0, -0.32), o + Vector3(0, 0, 0.32), f.lightened(0.25), Netz.GLATT, Netz.LACK)
			n.platte(o + Vector3(0, -0.05, 0.32), o + Vector3(0, -0.05, -0.32), e + Vector3(0, -0.05, -0.32), e + Vector3(0, -0.05, 0.32), f, Netz.GLATT)
			for s in [-0.34, 0.34]:
				n.schlauch([o + Vector3(0, 0.12, s), e + Vector3(0, 0.12, s)], 0.05, f, Netz.LACK, 5)
			n.fest_dach([o + Vector3(0, 0, 0.32), o + Vector3(0, 0, -0.32), e + Vector3(0, 0, 0.32), e + Vector3(0, 0, -0.32), o + Vector3(0, -0.15, 0), e + Vector3(0, -0.15, 0)])
			# Sandkasten mit Eimer und Burg
			var c := Vector3(3.6, 0, b * 0.45)
			for s in [-1.0, 1.0]:
				_k(n, c.x - 1.05, c.x + 1.05, 0.0, 0.24, c.z + s * 0.95 - 0.1, c.z + s * 0.95 + 0.1, HOLZ, Netz.BRETTER)
				_k(n, c.x + s * 0.95 - 0.1, c.x + s * 0.95 + 0.1, 0.0, 0.22, c.z - 0.85, c.z + 0.85, HOLZ, Netz.BRETTER)
			n.platte(c + Vector3(-0.9, 0.12, 0.9), c + Vector3(0.9, 0.12, 0.9), c + Vector3(0.9, 0.12, -0.9), c + Vector3(-0.9, 0.12, -0.9), Color(0.88, 0.78, 0.55), Netz.KIES)
			for q in [Vector3(-0.3, 0.12, 0), Vector3(0.05, 0.12, 0.25), Vector3(0.1, 0.12, -0.2)]:
				k.rolle(c + q, 0.17, 0.13, 0.28, Color(0.82, 0.7, 0.46), Netz.KIES, Netz.MATT, 7)
			k.rolle(c + Vector3(0.55, 0.12, 0.4), 0.09, 0.13, 0.22, Color(0.9, 0.3, 0.2), Netz.GLATT, Netz.LACK, 8)
			n.ding("ball", Vector3(0.2, 0.18, b * 0.6), rng.randf())
		"beete":
			# Hochbeete und Gewaechshaus
			for i in 3:
				var x := -a + 0.9 + i * 1.75
				_k(n, x - 0.6, x + 0.6, 0.0, 0.42, -b * 0.8, b * 0.8, HOLZ, Netz.BRETTER)
				_k(n, x - 0.5, x + 0.5, 0.4, 0.46, -b * 0.8 + 0.1, b * 0.8 - 0.1, Hof.ERDE, Netz.KIES)
				n.fest_duenn(Vector3(x, 0.23, 0), Vector3(1.2, 0.46, b * 1.6))
				var z := -b * 0.8 + 0.4
				while z < b * 0.8 - 0.2:
					for s in [-0.25, 0.25]:
						match i:
							0:
								k.kugel(Vector3(x + s, 0.53, z), Vector3(0.17, 0.14, 0.17), Color(0.4, rng.randf_range(0.6, 0.7), 0.35), Netz.GLATT, Netz.MATT, 5, 2)
							1:
								k.rolle(Vector3(x + s, 0.46, z), 0.018, 0.018, 0.95, HOLZ, Netz.GLATT, Netz.MATT, 3)
								if s > 0.0:
									Baum.busch(n, Vector3(x, 0.7, z), 0.33, rng)
								k.kugel(Vector3(x + s * 1.15, rng.randf_range(0.8, 1.15), z + 0.08), Vector3(0.05, 0.05, 0.05), Color(0.85, 0.15, 0.1), Netz.GLATT, Netz.LACK, 4, 2)
							2:
								k.rolle(Vector3(x + s, 0.46, z), 0.12, 0.0, 0.3, Color(0.35, 0.6, 0.25), Netz.GLATT, Netz.MATT, 5, Basis(), false)
					z += 0.52
			_gewaechshaus(n, Vector3(a - 1.9, 0, 0), minf(b, 2.0), rng)
		"trampolin":
			var m := Vector3(-2.2, 0, 0)
			n.rolle(m + Vector3(0, 0.62, 0), 1.9, 1.9, 0.06, Color(0.2, 0.42, 0.75), Netz.STOFF, Netz.MATT, 12)
			n.rolle(m + Vector3(0, 0.7, 0), 1.55, 1.55, 0.02, Color(0.09, 0.09, 0.1), Netz.STOFF, Netz.MATT, 12)
			for i in 6:
				var w := TAU * i / 6.0
				k.schlauch([m + Vector3(cos(w), 0, sin(w)) * 1.75, m + Vector3(cos(w) * 1.75, 0.64, sin(w) * 1.75)], 0.035, Color(0.7, 0.72, 0.74), Netz.METALL, 5)
			n.fest_duenn(m + Vector3(0, 0.36, 0), Vector3(2.75, 0.72, 2.75))
			n.fest_duenn(m + Vector3(0, 0.36, 0), Vector3(2.75, 0.72, 2.75), PI * 0.25)
			n.platz("trampolin", m + Vector3(0, 0.72, 0))
			# Fussballtor
			var t := Vector3(3.6, 0, -b + 0.9)
			for s in [-1.0, 1.0]:
				n.schlauch([t + Vector3(s, 0, 0), t + Vector3(s, 1.4, 0), t + Vector3(s, 0, -0.75)], 0.04, WEISS, Netz.MATT, 6)
				n.fest_duenn(t + Vector3(s, 0.7, -0.15), Vector3(0.1, 1.4, 0.35))
			n.schlauch([t + Vector3(-1, 1.4, 0), t + Vector3(1, 1.4, 0)], 0.04, WEISS, Netz.MATT, 6)
			for i in 7:
				var x := lerpf(-0.95, 0.95, i / 6.0)
				Hof._latte(k, t + Vector3(x - 0.008, 0.02, -0.72), t + Vector3(x + 0.008, 0.02, -0.72), 0.03, WEISS)
				k.schlauch([t + Vector3(x, 1.38, -0.02), t + Vector3(x, 0.02, -0.73)], 0.008, WEISS, Netz.MATT, 3)
			for i in 5:
				var u := (i + 0.5) / 5.0
				k.schlauch([t + Vector3(-0.97, 1.4 * (1.0 - u), -0.75 * u), t + Vector3(0.97, 1.4 * (1.0 - u), -0.75 * u)], 0.008, WEISS, Netz.MATT, 3)
			n.ding("ball", Vector3(3.3, 0.18, 0.3), rng.randf())
			Baum.busch(n, Vector3(a - 0.6, 0, b - 0.5), 0.6, rng)
		"feuer":
			# Feuerstelle mit drei Baenken und Lichterkette
			n.rolle(Vector3.ZERO, 2.6, 2.6, 0.025, Color(0.75, 0.7, 0.6), Netz.KIES, Netz.MATT, 12)
			for i in 9:
				var w := TAU * i / 9.0
				k.kugel(Vector3(cos(w) * 0.6, 0, sin(w) * 0.6), Vector3(0.2, 0.2, 0.17), STEIN.darkened(rng.randf() * 0.3), Netz.BETON, Netz.MATT, 6, 4, 0.0)
			n.fest_duenn(Vector3(0, 0.12, 0), Vector3(1.0, 0.24, 1.0))
			for i in 4:
				var w := TAU * i / 4.0 + 0.3
				k.schlauch([Vector3(cos(w) * 0.42, 0.06, sin(w) * 0.42), Vector3(-cos(w) * 0.04, 0.5, -sin(w) * 0.04)], 0.055, Color(0.25, 0.17, 0.12), Netz.MATT, 5)
			for w in [PI * 0.5, PI * 1.17, -PI * 0.17]:
				sitz(n, Vector3(cos(w) * 1.9, 0, sin(w) * 1.6), atan2(-cos(w), -sin(w)), 1.3, HOLZ)
			var e := [Vector3(-a + 0.8, 0, -b + 0.4), Vector3(a - 0.8, 0, -b + 0.4), Vector3(a - 0.8, 0, b - 0.4), Vector3(-a + 0.8, 0, b - 0.4)]
			for i in 4:
				_k(n, e[i].x - 0.05, e[i].x + 0.05, 0.0, 2.9, e[i].z - 0.05, e[i].z + 0.05, HOLZ, Netz.BRETTER)
				n.fest_duenn(e[i] + Vector3(0, 1.45, 0), Vector3(0.14, 2.9, 0.14))
				var g: Vector3 = e[(i + 1) % 4]
				var punkte: Array = []
				for j in 7:
					var u := j / 6.0
					var q: Vector3 = (e[i] as Vector3).lerp(g, u) + Vector3(0, 2.8 - sin(u * PI) * 0.35, 0)
					punkte.append(q)
					if j > 0 and j < 6:
						k.kugel(q - Vector3(0, 0.08, 0), Vector3(0.06, 0.08, 0.06), Color(1.0, 0.85, 0.5), Netz.GLATT, Netz.LEUCHT, 4, 3)
				k.schlauch(punkte, 0.012, EISEN, Netz.MATT, 3)
			var q := _in(n, Vector3(a - 1.6, 0, 0), PI * 0.5)
			Hof._stapel(n, Vector3.ZERO, 1.4, 3, rng)
			_aus(n, q)
		"teich":
			# Teich mit Steinen, Schilf, Seerosen und Steg
			var rx := 3.0
			var rz := minf(b, 2.6)
			var rand: Array = []
			for i in 14:
				var w := TAU * i / 14.0
				rand.append(Vector3(cos(w) * rx * rng.randf_range(0.88, 1.0), 0.03, sin(w) * rz * rng.randf_range(0.88, 1.0)))
			for i in 14:
				var u: Vector3 = rand[i]
				var v: Vector3 = rand[(i + 1) % 14]
				n.platte(v, u, Vector3(0, 0.03, 0), Vector3(0, 0.03, 0), Color(0.13, 0.33, 0.36), Netz.GLATT, Netz.LACK)
				_stein(n, u + Vector3(0, -0.05, 0), rng.randf_range(0.24, 0.4), rng)
			for i in 4:
				var w := rng.randf() * TAU
				var q := Vector3(cos(w) * rx * 0.55, 0.045, sin(w) * rz * 0.55)
				k.rolle(q, 0.24, 0.24, 0.015, Color(0.3, 0.55, 0.25), Netz.GLATT, Netz.MATT, 8)
				if i % 2 == 0:
					k.rolle(q + Vector3(0, 0.01, 0), 0.03, 0.11, 0.1, Color(0.95, 0.7, 0.8), Netz.GLATT, Netz.MATT, 6)
			for i in 9:
				var w := PI * 1.1 + i * 0.14
				var q := Vector3(cos(w) * rx * 0.8, 0.0, sin(w) * rz * 0.8)
				var h := rng.randf_range(1.0, 1.6)
				k.rolle(q, 0.02, 0.01, h, Color(0.4, 0.55, 0.25), Netz.GLATT, Netz.MATT, 3, Basis(), false)
				k.rolle(q + Vector3(0, h - 0.05, 0), 0.04, 0.04, 0.2, Color(0.35, 0.22, 0.13), Netz.GLATT, Netz.MATT, 5)
			_k(n, 0.7, 1.6, 0.2, 0.27, 0.2, rz + 0.5, HOLZ, Netz.BRETTER)
			n.fest_duenn(Vector3(1.15, 0.13, rz * 0.5 + 0.35), Vector3(0.9, 0.27, rz + 0.3))
			sitz(n, Vector3(a - 1.2, 0, 0), -PI * 0.5, 1.4, HOLZ)
			n.ding("zwerg", Vector3(-rx - 0.7, 0.36, 0.6), 1.2)
			Baum.busch(n, Vector3(-a + 0.7, 0, -b + 0.7), 0.7, rng)
		"waesche":
			for z in [-0.9, 0.9]:
				var x0 := -a + 0.8
				var x1 := a - 1.4
				for x in [x0, x1]:
					_k(n, x - 0.05, x + 0.05, 0.0, 2.0, z - 0.05, z + 0.05, Color(0.6, 0.62, 0.65))
					n.fest_duenn(Vector3(x, 1.0, z), Vector3(0.12, 2.0, 0.12))
				k.schlauch([Vector3(x0, 1.95, z), Vector3((x0 + x1) * 0.5, 1.84, z), Vector3(x1, 1.95, z)], 0.012, Color(0.25, 0.25, 0.25), Netz.MATT, 3)
				var x := x0 + 0.4
				while x < x1 - 1.0:
					var w := rng.randf_range(0.4, 1.0)
					var f := Color.from_hsv(rng.randf(), rng.randf_range(0.05, 0.5), 0.92)
					var y := 1.86 - rng.randf_range(0.6, 1.2)
					k.platte(Vector3(x, y, z + 0.01), Vector3(x + w, y, z + 0.01), Vector3(x + w, 1.84, z + 0.01), Vector3(x, 1.84, z + 0.01), f, Netz.STOFF)
					k.platte(Vector3(x + w, y, z - 0.01), Vector3(x, y, z - 0.01), Vector3(x, 1.84, z - 0.01), Vector3(x + w, 1.84, z - 0.01), f, Netz.STOFF)
					x += w + rng.randf_range(0.1, 0.6)
			k.rolle(Vector3(0.4, 0, 0), 0.26, 0.34, 0.32, Color(0.75, 0.62, 0.4), Netz.STOFF, Netz.MATT, 9)
			k.kugel(Vector3(0.4, 0.3, 0), Vector3(0.28, 0.14, 0.28), Color(0.85, 0.88, 0.95), Netz.STOFF, Netz.MATT, 7, 4)
			n.fest_duenn(Vector3(0.4, 0.2, 0), Vector3(0.55, 0.4, 0.55))
			Baum.pflanze(n, Vector3(a - 0.7, 0, -b + 0.8), rng.randf_range(4.5, 6.0), rng)
		"obst":
			# Apfelbaeume, Haengematte, Leiter, Kisten
			var p := [Vector3(-3.4, 0, -0.4), Vector3(0.2, 0, 0.3), Vector3(3.6, 0, -0.5)]
			for q: Vector3 in p:
				var h := rng.randf_range(4.4, 5.4)
				Baum.pflanze(n, q, h, rng)
				var r := h * 0.34
				for i in 6:
					var w := TAU * i / 6.0
					k.kugel(q + Vector3(cos(w) * r * 0.85, h - r * (0.8 + 0.35 * sin(i * 2.3)), sin(w) * r * 0.85), Vector3(0.07, 0.07, 0.07), Color(0.82, 0.16, 0.12), Netz.GLATT, Netz.LACK, 5, 3)
				for i in 3:
					k.kugel(q + Vector3(rng.randf_range(-1.2, 1.2), 0.06, rng.randf_range(-1.2, 1.2)), Vector3(0.07, 0.07, 0.07), Color(0.75, 0.2, 0.12), Netz.GLATT, Netz.LACK, 5, 3)
			var u: Vector3 = p[0] + Vector3(0.1, 1.25, 0)
			var v: Vector3 = p[1] + Vector3(-0.1, 1.25, 0)
			var quer := Vector3(-(v - u).z, 0, (v - u).x).normalized()
			for i in 6:
				var t0 := 0.15 + 0.7 * i / 6.0
				var t1 := 0.15 + 0.7 * (i + 1) / 6.0
				var a0 := u.lerp(v, t0) - Vector3(0, sin(t0 * PI) * 0.62, 0)
				var a1 := u.lerp(v, t1) - Vector3(0, sin(t1 * PI) * 0.62, 0)
				var b0 := 0.42 * sin(t0 * PI) + 0.05
				var b1 := 0.42 * sin(t1 * PI) + 0.05
				var f := Color(0.85, 0.35, 0.25) if i % 2 else Color(0.93, 0.88, 0.75)
				n.platte(a0 + quer * b0, a1 + quer * b1, a1 - quer * b1, a0 - quer * b0, f, Netz.STOFF)
				n.platte(a0 - quer * b0, a1 - quer * b1, a1 + quer * b1, a0 + quer * b0, f.darkened(0.15), Netz.STOFF)
			k.schlauch([u, u.lerp(v, 0.15) - Vector3(0, 0.28, 0)], 0.015, WEISS, Netz.MATT, 3)
			k.schlauch([v, v.lerp(u, 0.15) - Vector3(0, 0.28, 0)], 0.015, WEISS, Netz.MATT, 3)
			var d := v - u
			n.fest_duenn(u.lerp(v, 0.5) - Vector3(0, 0.62, 0), Vector3(d.length() * 0.62, 0.16, 0.7), atan2(-d.z, d.x))
			for s in [-0.2, 0.2]:
				k.schlauch([p[2] + Vector3(-1.0, 0, 0.3 + s), p[2] + Vector3(-0.2, 2.6, 0.1 + s * 0.7)], 0.03, HOLZ, Netz.MATT, 4)
			for i in 6:
				var t := (i + 0.7) / 7.0
				k.schlauch([p[2] + Vector3(-1.0 + 0.8 * t, 2.6 * t, 0.1), p[2] + Vector3(-1.0 + 0.8 * t, 2.6 * t, 0.48)], 0.02, HOLZ, Netz.MATT, 4)
			n.ding("kiste", p[2] + Vector3(0.9, 0.35, 0.9), rng.randf())


static func _liege(n: RefCounted, p: Vector3, dreh: float, rng: RandomNumberGenerator) -> void:
	var alt := _in(n, p, dreh)
	var k: RefCounted = n.fuer_klein()
	var f := Color.html(["#f0ede4", "#3f86b0", "#e08a3a"][rng.randi() % 3])
	_k(n, -0.32, 0.32, 0.28, 0.35, -0.5, 1.0, f, Netz.STOFF)
	n.kiste(Vector3(0, 0.55, -0.75), Vector3(0.64, 0.07, 0.72), f, Netz.STOFF, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.RIGHT, 0.75))
	for x in [-0.28, 0.28]:
		for z in [-0.4, 0.9]:
			_k(k, x - 0.025, x + 0.025, 0.0, 0.28, z - 0.025, z + 0.025, WEISS)
	n.fest_duenn(Vector3(0, 0.18, 0.1), Vector3(0.64, 0.36, 1.8))
	_aus(n, alt)


## Glashaus: Rahmen weiss, Scheiben hell spiegelnd
static func _gewaechshaus(n: RefCounted, m: Vector3, b: float, rng: RandomNumberGenerator) -> void:
	var a := 1.3
	var glas := Color(0.62, 0.78, 0.76)
	_k(n, m.x - a, m.x + a, 0.0, 0.5, m.z - b, m.z + b, Color(0.6, 0.36, 0.28), Netz.ZIEGEL)
	_k(n, m.x - a + 0.03, m.x + a - 0.03, 0.5, 1.9, m.z - b + 0.03, m.z + b - 0.03, glas, Netz.GLATT, Netz.METALL)
	for x in [m.x - a, m.x, m.x + a]:
		for s in [-1.0, 1.0]:
			_k(n, x - 0.04, x + 0.04, 0.5, 1.9 if x != m.x else 2.6, m.z + s * b - 0.04, m.z + s * b + 0.04, WEISS)
	var zahl := maxi(2, int(b * 2.0 / 0.9))
	for s in [-1.0, 1.0]:
		for i in zahl + 1:
			var z := lerpf(m.z - b, m.z + b, float(i) / zahl)
			_k(k_(n), m.x + s * a - 0.03, m.x + s * a + 0.03, 0.5, 1.9, z - 0.03, z + 0.03, WEISS)
			k_(n).schlauch([Vector3(m.x + s * a, 1.92, z), Vector3(m.x, 2.66, z)], 0.025, WEISS, Netz.MATT, 4)
		_k(n, m.x + s * a - 0.05, m.x + s * a + 0.05, 1.86, 1.94, m.z - b, m.z + b, WEISS)
	var o := [Vector3(m.x - a, 1.9, m.z + b), Vector3(m.x + a, 1.9, m.z + b), Vector3(m.x + a, 1.9, m.z - b), Vector3(m.x - a, 1.9, m.z - b), Vector3(m.x, 2.64, m.z + b), Vector3(m.x, 2.64, m.z - b)]
	n.platte(o[1], o[2], o[5], o[4], glas, Netz.GLATT, Netz.METALL)
	n.platte(o[3], o[0], o[4], o[5], glas, Netz.GLATT, Netz.METALL)
	n.platte(o[0], o[1], o[4], o[4], glas, Netz.GLATT, Netz.METALL)
	n.platte(o[2], o[3], o[5], o[5], glas, Netz.GLATT, Netz.METALL)
	n.fest_kiste(m + Vector3(0, 0.95, 0), Vector3(a * 2.0, 1.9, b * 2.0))
	n.fest_dach(o)
	for i in 3:
		_kuebel(n, Vector3(m.x - a - 0.35, 0, m.z - b + 0.5 + i * 0.7), 0.18, rng)


static func k_(n: RefCounted) -> RefCounted:
	return n.fuer_klein()


## Kleines neben der Garage: Mitte = Ursprung, Platz -a..a und -2.8..2.4
static func _klein(n: RefCounted, art: String, a: float, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	match art:
		"schuppen":
			var alt := _in(n, Vector3(0, 0, -2.4))
			Hof._schuppen(n, 0.0, 2.6, rng)
			_aus(n, alt)
			# Schubkarre
			var p := Vector3(-a + 1.0, 0, 0.6)
			k.rolle(p + Vector3(0.75, 0.2, -0.04), 0.2, 0.2, 0.08, EISEN, Netz.GLATT, Netz.MATT, 9, Basis(Vector3.RIGHT, PI * 0.5))
			_k(n, p.x - 0.35, p.x + 0.45, 0.35, 0.62, -0.3 + p.z, 0.3 + p.z, Color(0.25, 0.5, 0.32), Netz.GLATT, Netz.LACK)
			k.kugel(p + Vector3(0.05, 0.6, 0), Vector3(0.36, 0.18, 0.26), Hof.ERDE, Netz.KIES, Netz.MATT, 7, 4, 0.0)
			for s in [-0.25, 0.25]:
				k.schlauch([p + Vector3(0.75, 0.2, s * 0.3), p + Vector3(-0.3, 0.42, s), p + Vector3(-0.95, 0.6, s)], 0.022, HOLZ, Netz.MATT, 4)
				k.schlauch([p + Vector3(-0.25, 0.4, s), p + Vector3(-0.3, 0, s)], 0.022, EISEN, Netz.MATT, 4)
			n.fest_duenn(p + Vector3(0, 0.35, 0), Vector3(1.5, 0.7, 0.6))
		"hund":
			var f := Color.html(["#b0392f", "#3a6a9a", "#7a5a3a"][rng.randi() % 3])
			_k(n, -0.6, 0.6, 0.0, 0.8, -1.9, -0.6, f, Netz.BRETTER)
			_k(k, -0.27, 0.27, 0.03, 0.6, -0.62, -0.575, Color(0.06, 0.05, 0.05))
			var o := [Vector3(-0.8, 0.76, -0.45), Vector3(0.8, 0.76, -0.45), Vector3(0.8, 0.76, -2.05), Vector3(-0.8, 0.76, -2.05), Vector3(0, 1.3, -0.45), Vector3(0, 1.3, -2.05)]
			n.platte(o[1], o[2], o[5], o[4], GRAU, Netz.DACH)
			n.platte(o[3], o[0], o[4], o[5], GRAU, Netz.DACH)
			for z in [-0.6, -1.9]:
				var u := Vector3(-0.6, 0.8, z)
				var v := Vector3(0.6, 0.8, z)
				var w := Vector3(0, 1.22, z)
				if z > -1.0:
					n.platte(u, v, w, w, f, Netz.BRETTER)
				else:
					n.platte(v, u, w, w, f, Netz.BRETTER)
			n.fest_duenn(Vector3(0, 0.55, -1.25), Vector3(1.3, 1.1, 1.4))
			for i in 2:
				k.rolle(Vector3(0.9 + i * 0.4, 0, -0.3), 0.17, 0.14, 0.1, Color(0.7, 0.72, 0.75), Netz.GLATT, Netz.METALL, 8)
			k.schlauch([Vector3(-0.7, 0.05, 0.4), Vector3(-0.45, 0.05, 0.5)], 0.03, WEISS, Netz.MATT, 5)
			for i in 5:
				var w := rng.randf() * TAU
				k.kugel(Vector3(-1.6 + cos(w) * 0.5, 0, 0.9 + sin(w) * 0.5), Vector3(0.24, 0.12, 0.2), Hof.ERDE.lightened(0.1), Netz.KIES, Netz.MATT, 6, 3, 0.0)
			n.ding("ball", Vector3(1.4, 0.18, 1.2), 0.0)
		"holz":
			Hof._stapel(n, Vector3(0, 0, -2.2), minf(a * 1.6, 4.2), 5, rng)
			var p := Vector3(0.6, 0, 0.3)
			k.rolle(p, 0.27, 0.25, 0.5, Color(0.5, 0.38, 0.25), Netz.BRETTER, Netz.MATT, 8)
			k.schlauch([p + Vector3(0.02, 0.56, 0), p + Vector3(0.45, 0.95, 0.05)], 0.022, HOLZ, Netz.MATT, 4)
			k.kiste(p + Vector3(0, 0.55, 0), Vector3(0.18, 0.16, 0.04), Color(0.6, 0.62, 0.65), Netz.GLATT, Netz.METALL, 0.0)
			n.fest_duenn(p + Vector3(0, 0.25, 0), Vector3(0.45, 0.5, 0.45))
			for i in 7:
				var w := rng.randf() * TAU
				k.kiste(p + Vector3(cos(w), 0, sin(w)) * rng.randf_range(0.45, 0.9) + Vector3(0, 0.06, 0), Vector3(0.36, 0.11, 0.1), Color(0.7, 0.54, 0.35), Netz.BRETTER, Netz.MATT, 0.0, rng.randf() * PI)
			n.ding("kiste", Vector3(-a + 0.8, 0.35, 0.8), rng.randf())
		"kompost":
			for i in 2:
				var x := -1.4 + i * 1.5
				for y in 4:
					for s in [-1.0, 1.0]:
						_k(n, x - 0.65, x + 0.65, 0.05 + y * 0.22, 0.2 + y * 0.22, -1.6 + s * 0.62 - 0.025, -1.6 + s * 0.62 + 0.025, HOLZ, Netz.BRETTER)
						_k(k, x + s * 0.62 - 0.025, x + s * 0.62 + 0.025, 0.05 + y * 0.22, 0.2 + y * 0.22, -2.17, -1.03, HOLZ, Netz.BRETTER)
				k.kugel(Vector3(x, 0.45, -1.6), Vector3(0.58, 0.45, 0.55), Hof.ERDE if i == 0 else Color(0.4, 0.5, 0.22), Netz.KIES if i == 0 else Netz.GRAS, Netz.MATT, 8, 4, 0.0)
				n.fest_duenn(Vector3(x, 0.45, -1.6), Vector3(1.3, 0.9, 1.3))
			Hof._beet(n, -a + 0.4, a - 0.6, 0.6, 1.5, rng)
			Haus.fass(n, Vector3(1.9, 0, -1.4))
		"wagen":
			var alt := _in(n, Vector3(0, 0, -0.6), 0.5)
			Hof._wagen(n, Vector3.ZERO, rng)
			_aus(n, alt)
			for i in 3:
				_kuebel(n, Vector3(-a + 0.7 + i * 0.8, 0, -2.3), 0.28, rng)
			n.ding("kiste", Vector3(a - 0.8, 0.35, -2.1), 0.2)
		"huehner":
			var alt := _in(n, Vector3(0, 0, -1.4), PI)
			Hof._stall(n, Vector3(0, 0, 0), rng)
			_aus(n, alt)
			var q := _in(n, Vector3(0, 0, 1.4))
			zaun(n, 5, -a + 0.4, a - 1.6, 0.6, rng)
			_aus(n, q)
			for i in 3:
				Baum.busch(n, Vector3(-a + 0.8 + i * 0.3, 0, -2.3 + i * 0.8), 0.45, rng)
