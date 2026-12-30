extends RefCounted
## Wohnblock am Stadtrand: je Seite sieben Grundstuecke mit Haus, Veranda, Zaun, Garten und Garage.
## Grundstuecks-Koordinaten: x = entlang der Strasse, z = 0 an der Vordergrenze, negativ = nach hinten.

const Netz := preload("res://bau/netz.gd")
const Plan := preload("res://stadt/plan.gd")
const Baum := preload("res://stadt/baum.gd")

const Y := 0.15
const WEISS := Color(0.9, 0.89, 0.84)
const ZAUN_HOLZ := Color(0.5, 0.37, 0.24)
# Art, Schicht, vier Wandfarben, Dachfarbe
const STILE := [
	{"dach": "giebel", "stock": 1, "schicht": Netz.BRETTER, "farben": ["#8fb0c4", "#e6dcae", "#a9c49a", "#d99a86"], "dachfarbe": "#4a4f57"},
	{"dach": "flach", "stock": 2, "schicht": Netz.ZIEGEL, "farben": ["#9a5540", "#b98c6a", "#6e4238", "#a86b4f"], "dachfarbe": "#3c3a38"},
	{"dach": "giebel", "stock": 2, "schicht": Netz.BRETTER, "farben": ["#e8e4d8", "#7f99a8", "#c7a96b", "#93a68a"], "dachfarbe": "#7a3c32"},
	{"dach": "walm", "stock": 1, "schicht": Netz.ZIEGEL, "farben": ["#c2a27c", "#8d5a46", "#b9b0a0", "#7c6a5c"], "dachfarbe": "#5a3b33"},
	{"dach": "flach", "stock": 2, "schicht": Netz.PUTZ, "farben": ["#cfcac0", "#d9c3a5", "#b5c2c4", "#d8b9ae"], "dachfarbe": "#45484c"},
	{"dach": "walm", "stock": 2, "schicht": Netz.PUTZ, "farben": ["#e3d3b0", "#bccbb4", "#d7a98f", "#aebfd0"], "dachfarbe": "#3f4a44"},
]


static func _k(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	n.kiste(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0), farbe, schicht, art, 0.0)


static func baue(n: RefCounted, m: Vector3, zelle: Vector2i, rng: RandomNumberGenerator) -> void:
	var h := Plan.BLOCK * 0.5
	var ga := Plan.GASSE * 0.5
	var ton := posmod(zelle.x, 2) + 2 * posmod(zelle.y, 2)
	for seite in [-1.0, 1.0]:
		var x0: float = m.x - h if seite < 0 else m.x + ga
		var x1: float = m.x - ga if seite < 0 else m.x + h
		# Rasen, eine Stufe hoeher als die Strasse (ohne die Drehung vom letzten Haus)
		n.basis = Transform3D()
		n.klein.basis = Transform3D()
		n.platte(Vector3(x0, Y, m.z + h), Vector3(x1, Y, m.z + h), Vector3(x1, Y, m.z - h), Vector3(x0, Y, m.z - h), Color(0.42, 0.55, 0.27), Netz.GRAS)
		n.fest_kiste(Vector3((x0 + x1) * 0.5, Y * 0.5, m.z), Vector3(x1 - x0, Y, Plan.BLOCK))
		var breit := Plan.BLOCK / 7.0
		for i in 7:
			var t: Transform3D
			# Haeuser schauen zur Strasse (aussen)
			if seite < 0:
				t = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(m.x - h, 0, m.z - h + i * breit))
			else:
				t = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(m.x + h, 0, m.z - h + (i + 1) * breit))
			n.basis = t
			n.klein.basis = t
			var stil := posmod(i + (3 if seite > 0 else 0) + zelle.x + zelle.y * 2, STILE.size())
			# links bleibt die Grenze frei, wo das Nachbargrundstueck seinen Zaun hat
			_grundstueck(n, breit, h - ga, STILE[stil], ton, i == (6 if seite < 0 else 0), rng)
	n.basis = Transform3D()
	n.klein.basis = Transform3D()


static func _grundstueck(n: RefCounted, L: float, T: float, s: Dictionary, ton: int, letzter: bool, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	var farbe := Color.html(s.farben[ton])
	var w := rng.randf_range(8.0, 9.6)
	var tief := rng.randf_range(10.0, 13.0)
	var vorn := rng.randf_range(-7.5, -6.0)
	var a := (L - w) * 0.5 + rng.randf_range(-0.8, 0.8)
	_haus(n, a, a + w, vorn, vorn - tief, farbe, s, rng)
	var tuer_x := a + w * 0.3
	# Weg vom Tor zur Treppe
	n.platte(Vector3(tuer_x - 0.6, Y + 0.012, -0.15), Vector3(tuer_x + 0.6, Y + 0.012, -0.15), Vector3(tuer_x + 0.6, Y + 0.012, vorn + 2.4), Vector3(tuer_x - 0.6, Y + 0.012, vorn + 2.4), Color(0.68, 0.66, 0.62), Netz.BETON)
	# Vorgartenzaun mit offenem Tor
	var zaun := WEISS if rng.randf() < 0.55 else ZAUN_HOLZ
	for st in [[0.1, tuer_x - 0.75], [tuer_x + 0.75, L - 0.1]]:
		var x0: float = st[0]
		var x1: float = st[1]
		for y in [0.35, 0.8]:
			_k(n, x0, x1, Y + y, Y + y + 0.07, -0.3, -0.26, zaun, Netz.BRETTER)
		var x := x0
		while x < x1:
			k.platte(Vector3(x, Y + 0.05, -0.205), Vector3(x + 0.09, Y + 0.05, -0.205), Vector3(x + 0.09, Y + 1.0, -0.205), Vector3(x, Y + 1.0, -0.205), zaun, Netz.BRETTER)
			x += 0.24
		for px in [x0, x1 - 0.1]:
			_k(n, px, px + 0.1, Y, Y + 1.12, -0.33, -0.23, zaun, Netz.BRETTER)
		n.fest_duenn(Vector3((x0 + x1) * 0.5, Y + 0.55, -0.28), Vector3(x1 - x0, 1.1, 0.12))
	# Zaeune zur Seite: nur rechts (links gehoert dem Nachbarn), am Rand beide
	var seiten := [L - 0.05]
	if letzter:
		seiten.append(0.05)
	for x in seiten:
		_k(n, x - 0.04, x + 0.04, Y, Y + 1.0, vorn, -0.35, zaun.darkened(0.1), Netz.BRETTER)
		_k(n, x - 0.04, x + 0.04, Y, Y + 1.65, -T + 0.2, vorn - 0.05, ZAUN_HOLZ, Netz.BRETTER)
		n.fest_duenn(Vector3(x, Y + 0.8, (-T - 0.2) * 0.5), Vector3(0.14, 1.6, T - 0.5))
	# Vorgarten: Buesche, Blumen, manchmal ein Baum
	for i in rng.randi_range(3, 6):
		var x := rng.randf_range(0.8, L - 0.8)
		if absf(x - tuer_x) > 1.3:
			Baum.busch(n, Vector3(x, Y, vorn + rng.randf_range(0.5, 1.2) if x < a or x > a + w else rng.randf_range(-1.4, -0.9)), rng.randf_range(0.35, 0.65), rng)
	for i in 22:
		var x := a + w * 0.56 + (w * 0.43) * float(i / 2) / 10.0
		var p := Vector3(x, Y + 0.12 + rng.randf_range(-0.03, 0.03), vorn + 0.45 + 0.4 * (i % 2) + rng.randf_range(-0.08, 0.08))
		_k(k, p.x - 0.06, p.x + 0.06, p.y, p.y + 0.12, p.z - 0.06, p.z + 0.06, Color.from_hsv(rng.randf(), 0.6, 0.95))
		_k(k, p.x - 0.015, p.x + 0.015, Y, p.y, p.z - 0.015, p.z + 0.015, Color(0.2, 0.4, 0.15))
	if rng.randf() < 0.55:
		Baum.pflanze(n, Vector3(tuer_x + (4.5 if tuer_x < L * 0.5 else -4.5), Y, -2.4), rng.randf_range(4.0, 6.5), rng)
	_garten(n, L, T, vorn - tief, rng)


static func _fenster(n: RefCounted, x: float, y: float, z: float, w: float, h: float, rng: RandomNumberGenerator) -> void:
	n.platte(Vector3(x - w * 0.5 - 0.1, y - 0.1, z + 0.03), Vector3(x + w * 0.5 + 0.1, y - 0.1, z + 0.03), Vector3(x + w * 0.5 + 0.1, y + h + 0.1, z + 0.03), Vector3(x - w * 0.5 - 0.1, y + h + 0.1, z + 0.03), WEISS)
	var glas := Color(0.14, 0.22, 0.3).lerp(Color(0.55, 0.5, 0.4), 0.5 if rng.randf() < 0.25 else 0.0)
	n.platte(Vector3(x - w * 0.5, y, z + 0.055), Vector3(x + w * 0.5, y, z + 0.055), Vector3(x + w * 0.5, y + h, z + 0.055), Vector3(x - w * 0.5, y + h, z + 0.055), glas, Netz.GLATT, Netz.METALL)
	var k: RefCounted = n.fuer_klein()
	_k(k, x - 0.025, x + 0.025, y, y + h, z + 0.05, z + 0.085, WEISS)
	_k(k, x - w * 0.5, x + w * 0.5, y + h * 0.5 - 0.025, y + h * 0.5 + 0.025, z + 0.05, z + 0.09, WEISS)
	_k(k, x - w * 0.5 - 0.14, x + w * 0.5 + 0.14, y - 0.17, y - 0.08, z, z + 0.16, WEISS)


## Haus zwischen x0..x1, Vorderseite bei z = v, Rueckseite bei z = h.
static func _haus(n: RefCounted, x0: float, x1: float, v: float, h: float, farbe: Color, s: Dictionary, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	var boden := Y + 0.7
	var traufe: float = boden + 3.0 * float(s.stock)
	var dach := Color.html(s.dachfarbe)
	var ecken := [Vector3(x0, 0, v), Vector3(x1, 0, v), Vector3(x1, 0, h), Vector3(x0, 0, h)]
	for i in 4:
		var a: Vector3 = ecken[i]
		var b: Vector3 = ecken[(i + 1) % 4]
		n.platte(Vector3(a.x, boden, a.z), Vector3(b.x, boden, b.z), Vector3(b.x, traufe, b.z), Vector3(a.x, traufe, a.z), farbe, s.schicht)
		n.platte(Vector3(a.x, Y, a.z), Vector3(b.x, Y, b.z), Vector3(b.x, boden, b.z), Vector3(a.x, boden, a.z), Color(0.45, 0.43, 0.4), Netz.BETON)
	n.fest_kiste(Vector3((x0 + x1) * 0.5, (Y + traufe) * 0.5, (v + h) * 0.5), Vector3(x1 - x0, traufe - Y, v - h))
	var mx := (x0 + x1) * 0.5
	var mz := (v + h) * 0.5
	var u := 0.45    # Dachueberstand
	match s.dach:
		"flach":
			n.platte(Vector3(x0, traufe, v), Vector3(x1, traufe, v), Vector3(x1, traufe, h), Vector3(x0, traufe, h), dach, Netz.DACH)
			_k(n, x0 - 0.2, x1 + 0.2, traufe - 0.15, traufe + 0.45, v - 0.15, v + 0.2, farbe.lightened(0.25), Netz.BETON)
			for x in [x0, x1 - 0.2]:
				_k(n, x, x + 0.2, traufe, traufe + 0.4, h, v - 0.2, farbe.darkened(0.1), s.schicht)
		"giebel":
			var first := traufe + (x1 - x0) * 0.32
			var lv := Vector3(x0 - u, traufe - 0.15, v + u)
			var lh := Vector3(x0 - u, traufe - 0.15, h - u)
			var rv := Vector3(x1 + u, traufe - 0.15, v + u)
			var rh := Vector3(x1 + u, traufe - 0.15, h - u)
			var fv := Vector3(mx, first, v + u)
			var fh := Vector3(mx, first, h - u)
			n.platte(lh, lv, fv, fh, dach, Netz.DACH)
			n.platte(rv, rh, fh, fv, dach, Netz.DACH)
			n.fest_dach([lv, lh, rv, rh, fv, fh])
			# Giebeldreiecke
			n.platte(Vector3(x0, traufe, v), Vector3(x1, traufe, v), Vector3(mx, first - 0.15, v), Vector3(mx, first - 0.15, v), farbe, s.schicht)
			n.platte(Vector3(x1, traufe, h), Vector3(x0, traufe, h), Vector3(mx, first - 0.15, h), Vector3(mx, first - 0.15, h), farbe, s.schicht)
			for p in [[lv, fv], [fv, rv]]:
				k.schlauch([p[0], p[1]], 0.09, WEISS)
		"walm":
			var first := traufe + (x1 - x0) * 0.26
			var ein := minf((x1 - x0) * 0.5, (v - h) * 0.45)
			var lv := Vector3(x0 - u, traufe - 0.1, v + u)
			var rv := Vector3(x1 + u, traufe - 0.1, v + u)
			var rh := Vector3(x1 + u, traufe - 0.1, h - u)
			var lh := Vector3(x0 - u, traufe - 0.1, h - u)
			var fv := Vector3(mx, first, v - ein)
			var fh := Vector3(mx, first, h + ein)
			n.fest_dach([lv, lh, rv, rh, fv, fh])
			n.platte(lv, rv, fv, fv, dach, Netz.DACH)
			n.platte(rh, lh, fh, fh, dach, Netz.DACH)
			n.platte(rv, rh, fh, fv, dach, Netz.DACH)
			n.platte(lh, lv, fv, fh, dach, Netz.DACH)
	# Schornstein
	_k(n, x1 - 1.6, x1 - 1.0, traufe, traufe + 2.6, mz - 1.5, mz - 0.9, Color(0.5, 0.25, 0.2), Netz.ZIEGEL)
	n.fest_kiste(Vector3(x1 - 1.3, traufe + 1.3, mz - 1.2), Vector3(0.6, 2.6, 0.6))
	# Tuer
	var tx := x0 + (x1 - x0) * 0.3
	# Rahmen aus drei Leisten, die Tuer sitzt dahinter: hinter ihr liegt nur die Hauswand (nichts flimmert)
	for x in [tx - 0.65, tx + 0.5]:
		_k(n, x, x + 0.15, boden, boden + 2.4, v - 0.05, v + 0.1, WEISS)
	_k(n, tx - 0.5, tx + 0.5, boden + 2.25, boden + 2.4, v - 0.05, v + 0.09, WEISS)
	var tuer := Color.from_hsv(rng.randf(), 0.55, 0.4)
	n.platte(Vector3(tx - 0.52, boden, v + 0.05), Vector3(tx + 0.52, boden, v + 0.05), Vector3(tx + 0.52, boden + 2.27, v + 0.05), Vector3(tx - 0.52, boden + 2.27, v + 0.05), tuer, Netz.BRETTER)
	_k(k, tx + 0.32, tx + 0.4, boden + 1.05, boden + 1.13, v + 0.03, v + 0.12, Color(0.8, 0.7, 0.4), Netz.GLATT, Netz.METALL)
	# Fenster vorn, seitlich und hinten
	for e in int(s.stock):
		var y := boden + 0.8 + e * 3.0
		_fenster(n, x0 + (x1 - x0) * 0.72, y, v, 1.8, 1.35, rng)
		if e > 0:
			_fenster(n, tx, y, v, 1.1, 1.35, rng)
		# Seiten und Rueckseite: Netz drehen, damit dieselben Fenster passen
		var alt: Transform3D = n.basis
		var alt_k: Transform3D = k.basis
		for w in [[Vector3(x1, 0, mz), PI * 0.5], [Vector3(x0, 0, mz), -PI * 0.5], [Vector3(mx, 0, h), PI]]:
			var t := Transform3D(Basis(Vector3.UP, w[1]), w[0])
			n.basis = alt * t
			k.basis = alt_k * t
			for dx in [-2.2, 2.2]:
				_fenster(n, dx, y, 0.0, 1.0, 1.25, rng)
		n.basis = alt
		k.basis = alt_k
	# Veranda mit Treppe
	_k(n, tx - 1.5, tx + 1.5, Y, boden, v, v + 1.6, Color(0.55, 0.45, 0.33), Netz.BRETTER)
	n.fest_kiste(Vector3(tx, (Y + boden) * 0.5, v + 0.8), Vector3(3.0, boden - Y, 1.6))
	for i in 3:
		var y1 := boden - (i + 1) * 0.175
		_k(n, tx - 0.8, tx + 0.8, Y, y1, v + 1.6 + i * 0.28, v + 1.6 + (i + 1) * 0.28, Color(0.6, 0.58, 0.54), Netz.BETON)
		n.fest_kiste(Vector3(tx, (Y + y1) * 0.5, v + 1.74 + i * 0.28), Vector3(1.6, y1 - Y, 0.28))
	for x in [tx - 1.4, tx + 1.4]:
		_k(n, x - 0.07, x + 0.07, boden, boden + 2.55, v + 1.4, v + 1.54, WEISS)
		n.fest_duenn(Vector3(x, boden + 1.27, v + 1.47), Vector3(0.14, 2.55, 0.14))
		_k(k, x - 0.03, x + 0.03, boden + 0.85, boden + 0.92, v + 0.05, v + 1.45, WEISS)
	_k(n, tx - 1.7, tx + 1.7, boden + 2.55, boden + 2.72, v, v + 1.75, dach, Netz.DACH)


## Hinterer Garten: Garage zur Gasse, Baum, Tisch, Waescheleine, Beete, Tonnen.
static func _garten(n: RefCounted, L: float, T: float, haus_ende: float, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	var links := rng.randf() < 0.5
	var gx := 0.6 if links else L - 5.6
	var wand: Color = [Color(0.75, 0.72, 0.66), Color(0.55, 0.32, 0.25), Color(0.45, 0.52, 0.55)][rng.randi() % 3]
	_k(n, gx, gx + 5.0, Y, Y + 2.7, -T + 0.3, -T + 6.0, wand, Netz.BRETTER)
	_k(n, gx - 0.25, gx + 5.25, Y + 2.7, Y + 2.95, -T + 0.15, -T + 6.2, Color(0.25, 0.26, 0.28), Netz.DACH)
	n.platte(Vector3(gx + 4.5, Y, -T + 0.24), Vector3(gx + 0.5, Y, -T + 0.24), Vector3(gx + 0.5, Y + 2.3, -T + 0.24), Vector3(gx + 4.5, Y + 2.3, -T + 0.24), WEISS, Netz.BLECH)
	n.fest_kiste(Vector3(gx + 2.5, Y + 1.35, -T + 3.15), Vector3(5.0, 2.7, 5.7))
	var frei_x := L - 3.5 if links else 3.5
	# Muelltonnen an der Gasse
	for i in 2:
		var x := frei_x - 0.5 + i * 0.9
		n.ding("haustonne", Vector3(x, Y + 0.525, -T + 0.8), 0.0, [Color(0.15, 0.3, 0.2), Color(0.2, 0.22, 0.25)][i])
	var mitte := (haus_ende - T + 7.0) * 0.5
	if rng.randf() < 0.7:
		Baum.pflanze(n, Vector3(rng.randf_range(2.0, L - 2.0), Y, mitte - rng.randf_range(1.0, 4.0)), rng.randf_range(4.5, 7.5), rng)
	# Tisch mit zwei Stuehlen
	var t := Vector3(rng.randf_range(3.0, L - 3.0), Y, haus_ende - 3.0)
	n.rolle(t + Vector3(0, 0.72, 0), 0.65, 0.65, 0.06, WEISS, Netz.GLATT, Netz.LACK, 10)
	n.rolle(t, 0.05, 0.05, 0.72, WEISS, Netz.GLATT, Netz.LACK, 6)
	n.fest_duenn(t + Vector3(0, 0.4, 0), Vector3(1.0, 0.8, 1.0))
	for d in [-1.05, 1.05]:
		_k(k, t.x + d - 0.25, t.x + d + 0.25, Y + 0.42, Y + 0.48, t.z - 0.25, t.z + 0.25, ZAUN_HOLZ, Netz.BRETTER)
		_k(k, t.x + d + signf(d) * 0.2, t.x + d + signf(d) * 0.26, Y + 0.48, Y + 1.0, t.z - 0.25, t.z + 0.25, ZAUN_HOLZ, Netz.BRETTER)
		_k(k, t.x + d - 0.2, t.x + d + 0.2, Y, Y + 0.42, t.z - 0.03, t.z + 0.03, ZAUN_HOLZ)
		n.fest_duenn(Vector3(t.x + d, Y + 0.24, t.z), Vector3(0.5, 0.48, 0.5))
		n.fest_duenn(Vector3(t.x + d + signf(d) * 0.23, Y + 0.5, t.z), Vector3(0.08, 1.0, 0.5))
	if rng.randf() < 0.6:
		# Waescheleine
		var z := mitte + 1.5
		for x in [1.5, L - 1.5]:
			_k(n, x - 0.04, x + 0.04, Y, Y + 1.9, z - 0.04, z + 0.04, Color(0.6, 0.62, 0.65))
		k.schlauch([Vector3(1.5, Y + 1.85, z), Vector3(L - 1.5, Y + 1.85, z)], 0.012, Color(0.2, 0.2, 0.2))
		var x := 2.3
		while x < L - 2.8:
			var b := rng.randf_range(0.4, 0.9)
			var f := Color.from_hsv(rng.randf(), 0.4, 0.85)
			var tuch := [Vector3(x, Y + 1.0, z), Vector3(x + b, Y + 1.0, z), Vector3(x + b, Y + 1.82, z), Vector3(x, Y + 1.82, z)]
			k.platte(tuch[0], tuch[1], tuch[2], tuch[3], f, Netz.STOFF)
			k.platte(tuch[1], tuch[0], tuch[3], tuch[2], f, Netz.STOFF)
			x += b + rng.randf_range(0.15, 0.7)
	else:
		# Gemuesebeete
		for i in 3:
			var z := mitte - 0.8 + i * 1.3
			_k(n, 2.0, L - 2.0, Y, Y + 0.14, z, z + 0.8, Color(0.3, 0.2, 0.13), Netz.BRETTER)
			var x := 2.4
			while x < L - 2.3:
				_k(k, x, x + 0.22, Y + 0.14, Y + 0.38, z + 0.3, z + 0.52, Color(0.25, rng.randf_range(0.4, 0.6), 0.18))
				x += 0.55
	for i in rng.randi_range(2, 5):
		Baum.busch(n, Vector3(rng.randf_range(0.8, L - 0.8), Y, rng.randf_range(-T + 7.0, haus_ende - 1.0)), rng.randf_range(0.4, 0.8), rng)
