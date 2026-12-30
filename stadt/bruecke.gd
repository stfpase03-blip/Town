extends RefCounted
## Bruecken ueber den Fluss, drei Bauarten. Die Fahrbahn selbst kommt aus block.gd (_strasse).
## Koordinaten: x ab Mitte der Flusszelle, z = 0 an der Oberkante der Strasse, 24 m breit.

const Netz := preload("res://bau/netz.gd")
const Plan := preload("res://stadt/plan.gd")
const Moebel := preload("res://stadt/moebel.gd")

const A := Plan.MAUER_W
const B := Plan.WASSER_O
const S := Plan.STRASSE
const STEIN := Color(0.68, 0.62, 0.53)
const BETON := Color(0.6, 0.59, 0.56)


static func _k(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	n.kiste(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0), farbe, schicht, art, 0.0)


static func _kf(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	_k(n, x0, x1, y0, y1, z0, z1, farbe, schicht, art)
	n.fest_kiste(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0))


static func baue(n: RefCounted, art: String) -> void:
	n.fest_kiste(Vector3((A + B) * 0.5, -0.35, S * 0.5), Vector3(B - A, 0.7, S))
	match art:
		"stein": _stein(n)
		"haenge": _haenge(n)
		"bogen": _bogen(n)


## Laternen auf beiden Gehwegen
static func _lampen(n: RefCounted, stellen: Array, rand: float) -> void:
	var alt: Transform3D = n.basis
	for x in stellen:
		n.basis = alt * Transform3D(Basis(), Vector3(x, 0, S - rand + 0.55))
		n.klein.basis = n.basis
		Moebel.laterne(n, 0.0)
		n.basis = alt * Transform3D(Basis(), Vector3(x, 0, rand + 0.55))
		n.klein.basis = n.basis
		Moebel.laterne(n, 0.0)
	n.basis = alt
	n.klein.basis = alt


## Steinbruecke: drei flache Boegen im Wasser, einer ueber dem unteren Kai.
static func _stein(n: RefCounted) -> void:
	var felder := [[A, Plan.KAI_W, -1.9]]
	var w := (B - Plan.KAI_W) / 3.0
	for i in 3:
		felder.append([Plan.KAI_W + i * w, Plan.KAI_W + (i + 1) * w, -4.1])
	for f in felder:
		var a: float = f[0] + (0.0 if f[0] == A else 1.0)
		var b: float = f[1] - (0.0 if f[1] > B - 0.1 else 1.0)
		var ys: float = f[2]
		# Pfeilerstreifen neben dem Bogen
		for r in [[f[0], a], [b, f[1]]]:
			if r[1] - r[0] > 0.01:
				_seiten(n, r[0], ys, r[1], ys)
		var teile := 12
		for i in teile:
			var u0 := float(i) / teile * 2.0 - 1.0
			var u1 := float(i + 1) / teile * 2.0 - 1.0
			var x0 := lerpf(a, b, float(i) / teile)
			var x1 := lerpf(a, b, float(i + 1) / teile)
			var y0 := ys + (-0.75 - ys) * sqrt(maxf(0.0, 1.0 - u0 * u0))
			var y1 := ys + (-0.75 - ys) * sqrt(maxf(0.0, 1.0 - u1 * u1))
			_seiten(n, x0, y0, x1, y1)
			# Gewoelbe von unten (fest, damit nichts hineinragt)
			var unten := (y0 + y1) * 0.5
			if unten < -0.8:
				n.fest_kiste(Vector3((x0 + x1) * 0.5, (unten - 0.7) * 0.5, S * 0.5), Vector3(x1 - x0, -0.7 - unten, S))
			n.platte(Vector3(x0, y0, 0), Vector3(x1, y1, 0), Vector3(x1, y1, S), Vector3(x0, y0, S), STEIN.darkened(0.35), Netz.STEINE)
	for i in 3:
		var x: float = Plan.KAI_W + i * w
		if i == 0:
			_kf(n, x - 1.0, x + 1.0, Plan.GRUND, -1.85, 0.1, S - 0.1, STEIN.darkened(0.15), Netz.STEINE)
			continue
		_kf(n, x - 1.0, x + 1.0, Plan.GRUND, -4.05, 0.1, S - 0.1, STEIN.darkened(0.15), Netz.STEINE)
		for z in [-0.1, S + 0.1]:
			# runde Pfeilernasen mit Haube, darauf eine kleine Kanzel
			n.rolle(Vector3(x, Plan.GRUND, z), 1.25, 1.2, 3.6, STEIN.darkened(0.1), Netz.STEINE, Netz.MATT, 12)
			n.rolle(Vector3(x, Plan.GRUND + 3.6, z), 1.3, 0.2, 0.9, STEIN, Netz.STEINE, Netz.MATT, 12)
	# Gesims und Bruestung
	for s in [0, 1]:
		var z0: float = -0.18 if s == 0 else S - 0.36
		_k(n, A, B, -0.12, 0.24, z0, z0 + 0.54, STEIN.lightened(0.1), Netz.BETON)
		_k(n, A, B, 0.2, 0.95, z0 + 0.12, z0 + 0.42, STEIN, Netz.STEINE)
		_k(n, A, B, 0.95, 1.1, z0 + 0.03, z0 + 0.51, STEIN.lightened(0.12), Netz.BETON)
		n.fest_duenn(Vector3((A + B) * 0.5, 0.63, z0 + 0.27), Vector3(B - A, 0.96, 0.48))
		for x in [A + 0.4, Plan.KAI_W, Plan.KAI_W + w, Plan.KAI_W + 2.0 * w, B - 0.4]:
			_k(n, x - 0.4, x + 0.4, 0.15, 1.45, z0 - 0.05, z0 + 0.6, STEIN.lightened(0.05), Netz.BETON)
			n.fest_duenn(Vector3(x, 0.8, z0 + 0.27), Vector3(0.8, 1.3, 0.65))
	_lampen(n, [Plan.KAI_W + 3.0, -8.0, 11.0], 1.0)


static func _seiten(n: RefCounted, x0: float, y0: float, x1: float, y1: float) -> void:
	n.platte(Vector3(x0, y0, S), Vector3(x1, y1, S), Vector3(x1, 0.14, S), Vector3(x0, 0.14, S), STEIN, Netz.STEINE)
	n.platte(Vector3(x1, y1, 0), Vector3(x0, y0, 0), Vector3(x0, 0.14, 0), Vector3(x1, 0.14, 0), STEIN, Netz.STEINE)


## Stahltraeger seitlich, Untersicht mit Quertraegern, Gelaender.
static func _stahldeck(n: RefCounted, farbe: Color, pfeiler: Array) -> void:
	var k: RefCounted = n.fuer_klein()
	n.platte(Vector3(A, -0.6, 0), Vector3(B, -0.6, 0), Vector3(B, -0.6, S), Vector3(A, -0.6, S), Color(0.25, 0.26, 0.27), Netz.BETON)
	n.fest_kiste(Vector3((A + B) * 0.5, -0.9, S * 0.5), Vector3(B - A, 0.4, S + 0.4))
	var x := A + 3.0
	while x < B - 1.0:
		_k(n, x - 0.15, x + 0.15, -1.05, -0.55, 0.3, S - 0.3, farbe.darkened(0.4), Netz.GLATT)
		x += 6.0
	for z in [0.0, S]:
		_k(n, A, B, -1.2, 0.22, z - 0.2, z + 0.2, farbe, Netz.BLECH)
		var innen := 0.3 if z == 0.0 else -0.3
		_k(n, A, B, 1.12, 1.2, z + innen - 0.05, z + innen + 0.05, farbe)
		_k(n, A, B, 0.62, 0.67, z + innen - 0.03, z + innen + 0.03, farbe)
		x = A + 0.1
		while x < B:
			_k(k, x, x + 0.07, 0.15, 1.12, z + innen - 0.035, z + innen + 0.035, farbe)
			x += 1.2
		n.fest_duenn(Vector3((A + B) * 0.5, 0.68, z + innen), Vector3(B - A, 1.06, 0.12))
	for p in pfeiler:
		_kf(n, p - 1.6, p + 1.6, Plan.GRUND, -1.1, -1.4, S + 1.4, BETON, Netz.BETON)
		_k(n, p - 1.9, p + 1.9, Plan.GRUND, Plan.WASSER_Y + 0.5, -1.7, S + 1.7, BETON.darkened(0.25), Netz.BETON)


## Haengebruecke: zwei rote Tuerme, Tragseile, Haenger.
static func _haenge(n: RefCounted) -> void:
	var rot := Color("#a63b2a")
	var t0 := -29.0
	var t1 := 13.0
	_stahldeck(n, rot, [t0, t1])
	var k: RefCounted = n.fuer_klein()
	for t in [t0, t1]:
		for z in [0.95, S - 0.95]:
			_kf(n, t - 0.8, t + 0.8, 0.1, 27.0, z - 0.65, z + 0.65, rot, Netz.BLECH)
			_k(n, t - 1.0, t + 1.0, 0.1, 1.4, z - 0.85, z + 0.85, BETON, Netz.BETON)
			_k(n, t - 1.0, t + 1.0, 27.0, 27.7, z - 0.85, z + 0.85, rot.darkened(0.2))
			n.kugel(Vector3(t, 28.0, z), Vector3(0.35, 0.35, 0.35), Color(1.0, 0.3, 0.2), Netz.GLATT, Netz.LEUCHT, 8, 4)
		for q in [[8.6, 10.0], [16.8, 18.0], [25.0, 26.6]]:
			_kf(n, t - 0.5, t + 0.5, q[0], q[1], 1.6, S - 1.6, rot, Netz.BLECH)
		# Kreuzstreben zwischen den Querbalken
		for q in [[10.0, 16.8], [18.0, 25.0]]:
			n.schlauch([Vector3(t, q[0], 1.6), Vector3(t, q[1], S - 1.6)], 0.16, rot)
			n.schlauch([Vector3(t, q[0], S - 1.6), Vector3(t, q[1], 1.6)], 0.16, rot)
	for z in [0.95, S - 0.95]:
		var seil := func(x: float) -> float:
			if x < t0:
				return lerpf(0.6, 26.8, (x + 49.0) / (t0 + 49.0))
			if x > t1:
				return lerpf(26.8, 0.6, (x - t1) / (33.0 - t1))
			var u := (x - (t0 + t1) * 0.5) / ((t1 - t0) * 0.5)
			return 4.2 + 22.6 * u * u
		var punkte: Array = []
		var x := -49.0
		while x <= 33.01:
			punkte.append(Vector3(x, seil.call(x), z))
			x += 20.0 if x < t0 or x >= t1 else 3.0
		n.schlauch(punkte, 0.17, rot.darkened(0.15), Netz.MATT, 6)
		x = -40.0
		while x < 26.0:
			if absf(x - t0) > 1.5 and absf(x - t1) > 1.5:
				(k if absf(x - (t0 + t1) * 0.5) < 9.0 else n).schlauch([Vector3(x, 0.2, z), Vector3(x, seil.call(x), z)], 0.045, rot.darkened(0.3), Netz.MATT, 4)
			x += 3.0
		for e in [-49.0, 33.0]:
			_k(n, e - 0.9, e + 0.9, 0.1, 1.15, z - 0.55, z + 0.55, BETON, Netz.BETON)
			n.fest_duenn(Vector3(e, 0.65, z), Vector3(1.8, 1.1, 1.1))
	_lampen(n, [-37.0, -18.0, -8.0, 2.0], 4.0)


## Stahlbogen: die Fahrbahn haengt an zwei grossen Boegen, die Hochbahn faehrt mitten hindurch.
static func _bogen(n: RefCounted) -> void:
	var blau := Color("#3d6f78")
	_stahldeck(n, blau, [Plan.KAI_W + 1.8, B - 1.8])
	var a := Plan.KAI_W + 1.8
	var b := B - 1.8
	var teile := 14
	var hoch := 14.5
	var y := func(x: float) -> float:
		var u := (x - (a + b) * 0.5) / ((b - a) * 0.5)
		return 0.2 + hoch * (1.0 - u * u)
	for z in [0.9, S - 0.9]:
		for i in teile:
			var x0 := lerpf(a, b, float(i) / teile)
			var x1 := lerpf(a, b, float(i + 1) / teile)
			var p := Vector3(x0, y.call(x0), z)
			var q := Vector3(x1, y.call(x1), z)
			var w := q - p
			var kipp := atan2(w.y, w.x)
			n.kiste((p + q) * 0.5, Vector3(w.length() + 0.25, 0.95, 0.75), blau, Netz.BLECH, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.BACK, kipp))
			n.fest_rampe((p + q) * 0.5, Vector3(w.length() + 0.1, 0.95, 0.75), kipp)
			if i > 0:
				_k(n, x0 - 0.11, x0 + 0.11, 0.1, p.y, z - 0.11, z + 0.11, blau.lightened(0.08))
				n.fest_duenn(Vector3(x0, 1.6, z), Vector3(0.25, 3.0, 0.25))
	# Querstreben oben, hoch genug fuer den Zug
	for i in [4, 5, 6, 7, 8, 9, 10]:
		var x := lerpf(a, b, float(i) / teile)
		_k(n, x - 0.2, x + 0.2, y.call(x) - 0.3, y.call(x) + 0.2, 1.2, S - 1.2, blau.darkened(0.1), Netz.BLECH)
	_lampen(n, [-26.0, -8.0, 10.0], 3.9)
