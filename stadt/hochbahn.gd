extends RefCounted
## Die Hochbahn ueber einer Strasse (laeuft in X-Richtung), dazu der Bahnhof mit Treppe und Zug.
## Koordinaten hier: x = Welt, z = 0 in der Strassenmitte, +z zum Block darunter.

const Netz := preload("res://bau/netz.gd")
const Plan := preload("res://stadt/plan.gd")
const Schrift := preload("res://bau/schrift.gd")

const STAHL := Color(0.2, 0.27, 0.25)
const HOCH := 7.1          # Oberkante Fahrbahndeck
const STEIG := 7.45        # Oberkante Bahnsteig


static func _k(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.BLECH, art := Netz.MATT) -> void:
	n.kiste(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0), farbe, schicht, art, 0.0)


## stuetzen: x-Stellen der Stuetzenpaare in diesem Stueck von x0 bis x1.
static func baue(n: RefCounted, x0: float, x1: float, z: float, stuetzen: Array, bahnhof: bool, mitte_x: float) -> void:
	var alt: Transform3D = n.basis
	var t := Transform3D(Basis(), Vector3(0, 0, z))
	n.basis = t
	n.klein.basis = t
	var k: RefCounted = n.fuer_klein()
	var q := Plan.FAHRBAHN * 0.5 - 0.35
	for x in stuetzen:
		for s in [-1.0, 1.0]:
			_k(n, x - 0.22, x + 0.22, 0.0, 6.2, s * q - 0.22, s * q + 0.22, STAHL)
			_k(k, x - 0.34, x + 0.34, 0.0, 0.5, s * q - 0.34, s * q + 0.34, STAHL.darkened(0.3))
			for dx in [-1.5, 1.5]:
				k.schlauch([Vector3(x, 4.9, s * q), Vector3(x + dx, 6.6, s * 3.5)], 0.07, STAHL, Netz.METALL)
			n.fest_duenn(Vector3(x, 3.1, s * q), Vector3(0.46, 6.2, 0.46))
		_k(n, x - 0.25, x + 0.25, 6.0, 6.55, -q - 0.2, q + 0.2, STAHL)
	# Laengstraeger (seitlich, mit Nieten-Rippen)
	for s in [-1.0, 1.0]:
		_k(n, x0, x1, 6.4, HOCH, s * 3.5 - 0.15, s * 3.5 + 0.15, STAHL)
		var x := x0 + 0.6
		while x < x1:
			_k(k, x, x + 0.1, 6.45, 7.05, s * 3.5 - 0.2, s * 3.5 + 0.2, STAHL.lightened(0.1))
			x += 2.4
		# Gelaender am Rand
		_k(n, x0, x1, 8.1, 8.18, s * 4.45 - 0.04, s * 4.45 + 0.04, STAHL)
		x = x0 + 0.3
		while x < x1:
			_k(k, x, x + 0.06, HOCH, 8.1, s * 4.45 - 0.03, s * 4.45 + 0.03, STAHL)
			x += 1.5
		_k(n, x0, x1, HOCH - 0.06, HOCH, s * 4.1 - 0.4, s * 4.1 + 0.4, Color(0.3, 0.3, 0.3))
	# Schwellen und zwei Gleise
	var sx := x0 + 0.3
	while sx < x1:
		_k(n, sx, sx + 0.25, HOCH - 0.18, HOCH - 0.04, -3.5, 3.5, Color(0.28, 0.2, 0.14), Netz.BRETTER)
		sx += 0.75
	for s in [-1.0, 1.0]:
		for r in [-0.72, 0.72]:
			_k(n, x0, x1, HOCH - 0.04, HOCH + 0.09, s * 2.0 + r - 0.05, s * 2.0 + r + 0.05, Color(0.45, 0.4, 0.36), Netz.GLATT, Netz.METALL)
	n.fest_kiste(Vector3((x0 + x1) * 0.5, HOCH - 0.2, 0), Vector3(x1 - x0, 0.4, 8.9))
	if bahnhof:
		_bahnhof(n, mitte_x)
	n.basis = alt
	n.klein.basis = alt


static func _bahnhof(n: RefCounted, m: float) -> void:
	var k: RefCounted = n.fuer_klein()
	var holz := Color(0.52, 0.4, 0.28)
	# Bahnsteig
	_k(n, m - 20.0, m + 20.0, STEIG - 0.2, STEIG, 3.6, 6.6, holz, Netz.BRETTER)
	n.fest_kiste(Vector3(m, STEIG - 0.1, 5.1), Vector3(40.0, 0.2, 3.0))
	_k(n, m - 20.0, m + 20.0, STEIG, STEIG + 0.012, 3.65, 3.95, Color(0.95, 0.75, 0.15), Netz.GLATT)
	# Dach auf Pfosten
	var x := m - 18.0
	while x <= m + 18.0:
		_k(n, x - 0.08, x + 0.08, STEIG, STEIG + 2.9, 6.25, 6.41, STAHL)
		x += 7.2
	_k(n, m - 19.0, m + 19.0, STEIG + 2.9, STEIG + 3.1, 3.7, 6.8, Color(0.42, 0.18, 0.14))
	# Gelaender hinten (an der Treppe offen) und an den Enden
	_k(n, m - 17.4, m + 20.0, STEIG + 1.0, STEIG + 1.08, 6.52, 6.6, STAHL)
	var g := m - 17.2
	while g < m + 20.0:
		_k(k, g, g + 0.05, STEIG, STEIG + 1.0, 6.54, 6.58, STAHL)
		g += 0.5
	n.fest_duenn(Vector3(m + 1.3, STEIG + 0.55, 6.6), Vector3(37.4, 1.1, 0.1))
	for e in [m - 20.0, m + 20.0]:
		_k(n, e - 0.04, e + 0.04, STEIG, STEIG + 1.08, 3.6, 6.6, STAHL)
		n.fest_duenn(Vector3(e, STEIG + 0.55, 5.1), Vector3(0.1, 1.1, 3.0))
	for bx in [m - 9.0, m + 9.0]:
		_k(n, bx - 1.0, bx + 1.0, STEIG + 0.42, STEIG + 0.5, 5.8, 6.25, holz, Netz.BRETTER)
		_k(k, bx - 1.0, bx + 1.0, STEIG + 0.6, STEIG + 0.95, 6.22, 6.28, holz, Netz.BRETTER)
		for d in [-0.9, 0.9]:
			_k(k, bx + d - 0.04, bx + d + 0.04, STEIG, STEIG + 0.42, 5.85, 6.2, STAHL)
	for sx in [m - 14.0, m + 2.0, m + 16.0]:
		_k(n, sx - 1.5, sx + 1.5, STEIG + 2.2, STEIG + 2.7, 6.2, 6.26, Color(0.06, 0.1, 0.16), Netz.GLATT)
		var a: Transform3D = k.basis
		k.basis = a * Transform3D(Basis(Vector3.UP, PI), Vector3(sx, STEIG + 2.45, 6.18))
		Schrift.schreibe(k, Vector3.ZERO, "HAUPTPLATZ", 0.3, Color.WHITE, Netz.MATT, 0.02)
		k.basis = a
	# Treppe vom Gehweg: unten bei m-35, oben bei m-21
	var unten := Vector3(m - 34.5, 0.15, 8.6)
	var oben := Vector3(m - 21.0, STEIG, 8.6)
	var stufen := 30
	for i in stufen:
		var a := unten.lerp(oben, float(i) / stufen)
		var b := unten.lerp(oben, float(i + 1) / stufen)
		_k(n, a.x, b.x + 0.05, b.y - 0.09, b.y, 7.7, 9.5, Color(0.36, 0.38, 0.4))
	for zz in [7.66, 9.54]:
		n.schlauch([Vector3(unten.x, unten.y - 0.1, zz), Vector3(oben.x, oben.y - 0.25, zz)], 0.11, STAHL, Netz.METALL)
		n.schlauch([Vector3(unten.x, unten.y + 1.0, zz), Vector3(oben.x, oben.y + 1.0, zz)], 0.04, STAHL, Netz.METALL)
		for i in 10:
			var a := unten.lerp(oben, i / 9.0)
			k.schlauch([a, a + Vector3(0, 1.0, 0)], 0.025, STAHL, Netz.METALL)
	var weg := oben - unten
	var kipp := atan2(weg.y, weg.x)
	var mitte := (unten + oben) * 0.5 - Vector3(-sin(kipp), cos(kipp), 0) * 0.15
	n.fest_rampe(mitte, Vector3(weg.length() + 0.1, 0.3, 1.8), kipp)
	# Absatz oben, zum Bahnsteig
	_k(n, m - 21.0, m - 17.4, STEIG - 0.2, STEIG, 6.55, 9.6, holz, Netz.BRETTER)
	n.fest_kiste(Vector3(m - 19.2, STEIG - 0.1, 8.05), Vector3(3.6, 0.2, 3.1))
	for r in [[m - 17.4, 6.6, m - 17.3, 9.6], [m - 21.0, 9.5, m - 17.3, 9.6]]:
		_k(n, r[0], r[2], STEIG + 1.0, STEIG + 1.08, r[1], r[3], STAHL)
		n.fest_duenn(Vector3((r[0] + r[2]) * 0.5, STEIG + 0.55, (r[1] + r[3]) * 0.5), Vector3(r[2] - r[0], 1.1, r[3] - r[1]))
	_k(n, m - 17.6, m - 17.4, 0.15, STEIG - 0.2, 9.35, 9.55, STAHL)
	n.fest_duenn(Vector3(m - 17.5, 3.6, 9.45), Vector3(0.2, 7.0, 0.2))
	_zug(n, m - 17.0)


## Drei silberne Wagen, die am Bahnsteig stehen.
static func _zug(n: RefCounted, x0: float) -> void:
	var k: RefCounted = n.fuer_klein()
	var silber := Color(0.72, 0.75, 0.78)
	for w in 3:
		var a := x0 + w * 11.6
		var b := a + 11.0
		_k(n, a, b, HOCH + 0.55, HOCH + 1.45, 0.65, 3.4, silber, Netz.BLECH, Netz.METALL)
		_k(n, a + 0.05, b - 0.05, HOCH + 1.45, HOCH + 2.45, 0.7, 3.35, Color(0.08, 0.13, 0.19), Netz.GLATT, Netz.METALL)
		_k(n, a, b, HOCH + 2.45, HOCH + 2.95, 0.65, 3.4, silber, Netz.BLECH, Netz.METALL)
		_k(n, a + 0.3, b - 0.3, HOCH + 2.95, HOCH + 3.15, 0.9, 3.15, silber.darkened(0.25))
		var x := a
		while x <= b - 0.1:
			_k(k, x, x + 0.14, HOCH + 1.45, HOCH + 2.45, 0.66, 3.39, silber)
			x += 1.55
		for tx in [a + 2.6, a + 7.4]:
			_k(k, tx, tx + 1.1, HOCH + 0.55, HOCH + 2.45, 3.3, 3.45, silber.darkened(0.3), Netz.BLECH)
		_k(k, a, b, HOCH + 1.2, HOCH + 1.35, 0.58, 3.49, Color(0.75, 0.15, 0.1))
		for rx in [a + 1.0, a + 8.6]:
			_k(n, rx, rx + 1.4, HOCH + 0.09, HOCH + 0.55, 1.1, 2.9, Color(0.1, 0.1, 0.11))
		n.fest_kiste(Vector3((a + b) * 0.5, HOCH + 1.85, 2.02), Vector3(11.0, 2.6, 2.75))
