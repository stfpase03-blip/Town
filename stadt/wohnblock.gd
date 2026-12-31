extends RefCounted
## Wohnblock am Stadtrand: je Seite sieben Grundstuecke mit Haus, Veranda, Zaun, Garten und Garage.
## Grundstuecks-Koordinaten: x = entlang der Strasse, z = 0 an der Vordergrenze, negativ = nach hinten.

const Netz := preload("res://bau/netz.gd")
const Plan := preload("res://stadt/plan.gd")
const Baum := preload("res://stadt/baum.gd")
const Haus := preload("res://stadt/althaus.gd")
const Hof := preload("res://stadt/althof.gd")
const Garten := preload("res://stadt/wohngarten.gd")

const Y := 0.15
const WEISS := Color(0.9, 0.89, 0.84)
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
			var nr := posmod(i + (9 if seite > 0 else 0) + zelle.x * 5 + zelle.y * 3, 56)
			# links bleibt die Grenze frei, wo das Nachbargrundstueck seinen Zaun hat
			_grundstueck(n, breit, h - ga, STILE[stil], ton, nr, zaun_art(nr - 1), i == (6 if seite < 0 else 0), rng)
	n.nimm_mittel()
	n.basis = Transform3D()
	n.klein.basis = Transform3D()


static func _grundstueck(n: RefCounted, L: float, T: float, s: Dictionary, ton: int, nr: int, zaun_links: int, letzter: bool, rng: RandomNumberGenerator) -> void:
	var farbe := Color.html(s.farben[ton])
	var w := rng.randf_range(8.0, 9.6)
	var tief := rng.randf_range(10.0, 13.0)
	var vorn := rng.randf_range(-7.5, -6.0)
	var a := (L - w) * 0.5 + rng.randf_range(-0.8, 0.8)
	_haus(n, a, a + w, vorn, vorn - tief, farbe, s, nr, rng)
	var tuer_x := a + w * 0.3
	# Weg vom Tor zur Treppe
	var weg: Array = [[Color(0.68, 0.66, 0.62), Netz.BETON], [Color(0.66, 0.6, 0.52), Netz.STEINE], [Color(0.62, 0.36, 0.28), Netz.ZIEGEL]][nr % 3]
	n.platte(Vector3(tuer_x - 0.6, Y + 0.025, -0.15), Vector3(tuer_x + 0.6, Y + 0.025, -0.15), Vector3(tuer_x + 0.6, Y + 0.025, vorn + 2.4), Vector3(tuer_x - 0.6, Y + 0.025, vorn + 2.4), weg[0], weg[1])
	var art := zaun_art(nr)
	var g: RefCounted = n.fuer_mittel()      # in der Ferne unsichtbar
	Garten.vorgarten(g, L, tuer_x, a, a + w, vorn, nr, art, rng)
	# Zaeune zur Seite: nur rechts (links gehoert dem Nachbarn), am Rand beide
	var seiten := [L - 0.05]
	if letzter:
		seiten.append(0.05)
	for x: float in seiten:
		var alt := Garten._in(n, Vector3(x, Y, 0), PI * 0.5)
		# wo beide vorn offen sind, bleibt es offen
		Garten.zaun(n, art if art != 6 else zaun_links, 0.75, -vorn, 1.0 if art != 3 else 0.7, rng)
		Garten.zaun(n, [7, 2, 5, 3, 7, 2][(nr * 2 + nr / 3) % 6], -vorn + 0.1, T - 0.2, 1.65, rng)
		Garten._aus(n, alt)
	Garten.terrasse(g, a + w * 0.5, vorn - tief, w - 0.4, nr + nr / 4, rng)
	var links := rng.randf() < 0.5
	_garage(n, L, T, links, rng)
	Garten.garten(g, L, T, vorn - tief, links, nr, rng)


static func zaun_art(nr: int) -> int:
	return [0, 3, 2, 1, 4, 6, 5][posmod(nr, 7)]


static func _fenster(n: RefCounted, x: float, y: float, z: float, w: float, h: float, rng: RandomNumberGenerator, laden: Variant = null, blumen := false) -> void:
	n.platte(Vector3(x - w * 0.5 - 0.1, y - 0.1, z + 0.03), Vector3(x + w * 0.5 + 0.1, y - 0.1, z + 0.03), Vector3(x + w * 0.5 + 0.1, y + h + 0.1, z + 0.03), Vector3(x - w * 0.5 - 0.1, y + h + 0.1, z + 0.03), WEISS)
	var glas := Color(0.14, 0.22, 0.3).lerp(Color(0.55, 0.5, 0.4), 0.5 if rng.randf() < 0.25 else 0.0)
	n.platte(Vector3(x - w * 0.5, y, z + 0.055), Vector3(x + w * 0.5, y, z + 0.055), Vector3(x + w * 0.5, y + h, z + 0.055), Vector3(x - w * 0.5, y + h, z + 0.055), glas, Netz.GLATT, Netz.METALL)
	n.merke_scheibe(x - w * 0.5, x + w * 0.5, y, y + h, z + 0.055)
	var k: RefCounted = n.fuer_klein()
	_k(k, x - 0.025, x + 0.025, y, y + h, z + 0.05, z + 0.085, WEISS)
	_k(k, x - w * 0.5, x + w * 0.5, y + h * 0.5 - 0.025, y + h * 0.5 + 0.025, z + 0.05, z + 0.09, WEISS)
	if blumen:
		_k(k, x - w * 0.5 - 0.05, x + w * 0.5 + 0.05, y - 0.32, y - 0.1, z, z + 0.28, Color(0.42, 0.27, 0.16), Netz.BRETTER)
		for i in int(w / 0.4) + 1:
			Baum.busch(n, Vector3(x - w * 0.42 + i * 0.4, y - 0.2, z + 0.15), 0.22, rng)
			var f := Color.from_hsv([0.0, 0.93, 0.13][i % 3], 0.7, 0.95)
			_k(k, x - w * 0.42 + i * 0.4 - 0.05, x - w * 0.42 + i * 0.4 + 0.05, y + 0.04, y + 0.14, z + 0.2, z + 0.3, f)
	else:
		_k(k, x - w * 0.5 - 0.14, x + w * 0.5 + 0.14, y - 0.17, y - 0.08, z, z + 0.16, WEISS)
	if laden != null:
		for s in [-1.0, 1.0]:
			var m: float = x + s * (w * 0.5 + 0.36)
			_k(n, m - 0.21, m + 0.21, y - 0.08, y + h + 0.08, z + 0.005, z + 0.06, laden, Netz.BRETTER)


## Haus zwischen x0..x1, Vorderseite bei z = v, Rueckseite bei z = h.
static func _haus(n: RefCounted, x0: float, x1: float, v: float, h: float, farbe: Color, s: Dictionary, nr: int, rng: RandomNumberGenerator) -> void:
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
	_details(n, x0, x1, v, h, boden, traufe, tx, farbe, s, nr, rng)
	# Fenster vorn, seitlich und hinten
	var laden: Variant = [null, Color(0.16, 0.3, 0.25), Color(0.2, 0.27, 0.42), null, Color(0.42, 0.14, 0.13)][nr % 5]
	var kasten := nr % 3 == 1
	for e in int(s.stock):
		var y := boden + 0.8 + e * 3.0
		if e > 0 or nr % 4 != 2:         # sonst steht dort der Erker
			_fenster(n, x0 + (x1 - x0) * 0.72, y, v, 1.8, 1.35, rng, laden, kasten)
		if e > 0:
			_fenster(n, tx, y, v, 1.1, 1.35, rng, laden)
		# Seiten und Rueckseite: Netz drehen, damit dieselben Fenster passen
		var alt: Transform3D = n.basis
		var alt_k: Transform3D = k.basis
		for w in [[Vector3(x1, 0, mz), PI * 0.5], [Vector3(x0, 0, mz), -PI * 0.5], [Vector3(mx, 0, h), PI]]:
			var t := Transform3D(Basis(Vector3.UP, w[1]), w[0])
			n.basis = alt * t
			k.basis = alt_k * t
			for dx in [-2.2, 2.2]:
				_fenster(n, dx, y, 0.0, 1.0, 1.25, rng, laden if w[1] == PI else null, kasten and w[1] == PI and e == 1)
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
		n.fest_duenn(Vector3(x, boden + 0.46, v + 0.73), Vector3(0.1, 0.92, 1.4))
		_k(k, x - 0.03, x + 0.03, boden + 0.85, boden + 0.92, v + 0.05, v + 1.45, WEISS)
		for i in 5:
			_k(k, x - 0.02, x + 0.02, boden, boden + 0.86, v + 0.22 + i * 0.25, v + 0.26 + i * 0.25, WEISS)
	_k(n, tx - 1.7, tx + 1.7, boden + 2.55, boden + 2.72, v, v + 1.75, dach, Netz.DACH)


## Was ein Haus bewohnt aussehen laesst: Eckleisten, Regenrinne, Hintertuer, Erker, Gauben, Efeu, Technik.
static func _details(n: RefCounted, x0: float, x1: float, v: float, h: float, boden: float, traufe: float, tx: float, farbe: Color, s: Dictionary, nr: int, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	var mx := (x0 + x1) * 0.5
	var mz := (v + h) * 0.5
	var dach := Color.html(s.dachfarbe)
	# Eckleisten (Holz) oder Ecksteine
	for e in [[x0, v], [x1, v], [x1, h], [x0, h]]:
		if s.schicht == Netz.BRETTER:
			_k(n, e[0] - 0.09, e[0] + 0.09, boden, traufe - 0.16, e[1] - 0.09, e[1] + 0.09, WEISS)
		elif s.schicht == Netz.PUTZ:
			var y := boden
			var i := 0
			while y < traufe - 0.5 and e[1] == v:
				var g := 0.3 if i % 2 else 0.2
				_k(k, e[0] - g if e[0] == x1 else e[0] - 0.035, e[0] + 0.035 if e[0] == x1 else e[0] + g, y + 0.02, y + 0.42, e[1] - g if e[1] == v else e[1] - 0.035, e[1] + 0.035 if e[1] == v else e[1] + g, farbe.lerp(WEISS, 0.6), Netz.BETON)
				y += 0.5
				i += 1
	# Band zwischen den Stockwerken
	if int(s.stock) == 2 and s.schicht != Netz.BRETTER:
		_k(n, x0 - 0.05, x1 + 0.05, boden + 2.98, boden + 3.1, v - 0.1, v + 0.06, farbe.lerp(WEISS, 0.5), Netz.BETON)
	# Regenrinne mit Fallrohr
	if s.dach != "flach":
		for x in [x0 - 0.5, x1 + 0.5]:
			_k(n, x - 0.06, x + 0.06, traufe - 0.24, traufe - 0.13, h - 0.45, v + 0.45, Color(0.7, 0.72, 0.73), Netz.GLATT, Netz.METALL)
			var i: float = x0 - 0.13 if x < mx else x1 + 0.13
			k.schlauch([Vector3(x, traufe - 0.2, h + 0.25), Vector3(i, traufe - 0.55, h + 0.25), Vector3(i, Y + 0.05, h + 0.25)], 0.05, Color(0.7, 0.72, 0.73), Netz.METALL, 5)
	# Hintertuer (Stufen baut die Terrasse), Lampen an beiden Tueren
	var alt: Transform3D = n.basis
	n.basis = alt * Transform3D(Basis(Vector3.UP, PI), Vector3(mx, 0, h))
	k.basis = n.basis
	Haus._p(n, -0.62, 0.62, boden, boden + 2.3, 0.035, WEISS)
	Haus._p(n, -0.5, 0.5, boden + 0.02, boden + 2.18, 0.07, farbe.darkened(0.55), Netz.BRETTER)
	Haus._p(n, -0.32, 0.32, boden + 1.1, boden + 1.95, 0.105, Color(0.16, 0.24, 0.32), Netz.GLATT, Netz.METALL)
	_k(k, 0.36, 0.43, boden + 0.98, boden + 1.06, 0.06, 0.15, Color(0.8, 0.7, 0.4), Netz.GLATT, Netz.METALL)
	_k(k, 0.78, 0.94, boden + 1.75, boden + 2.0, 0.0, 0.16, Color(1.0, 0.86, 0.55), Netz.GLATT, Netz.LEUCHT)
	if nr % 4 == 3:
		# Klimakasten
		_k(n, 3.0, 3.8, Y, Y + 0.75, 0.15, 0.5, Color(0.78, 0.78, 0.75), Netz.BLECH)
		k.rolle(Vector3(3.4, Y + 0.38, 0.5), 0.27, 0.27, 0.03, Color(0.2, 0.2, 0.21), Netz.GLATT, Netz.MATT, 10, Basis(Vector3.RIGHT, PI * 0.5))
		n.fest_duenn(Vector3(3.4, Y + 0.38, 0.33), Vector3(0.8, 0.76, 0.36))
	if nr % 5 == 4:
		Hof._efeu(n, -(x1 - x0) * 0.5 + 0.5, minf(traufe - 0.6, 5.0), rng)
	n.basis = alt
	k.basis = alt
	_k(k, tx + 0.78, tx + 0.94, boden + 1.75, boden + 2.0, v, v + 0.16, Color(1.0, 0.86, 0.55), Netz.GLATT, Netz.LEUCHT)
	# Erker statt des unteren Fensters
	if nr % 4 == 2:
		var ex := x0 + (x1 - x0) * 0.72
		_k(n, ex - 1.2, ex + 1.2, Y, boden + 0.75, v - 0.1, v + 0.75, farbe.darkened(0.06), s.schicht)
		_k(n, ex - 1.1, ex + 1.1, boden + 0.75, boden + 2.3, v - 0.1, v + 0.65, Color(0.16, 0.24, 0.32), Netz.GLATT, Netz.METALL)
		for x in [ex - 1.15, ex - 0.4, ex + 0.4, ex + 1.15]:
			_k(n, x - 0.05, x + 0.05, boden + 0.75, boden + 2.3, v + 0.6, v + 0.7, WEISS)
		_k(k, ex - 1.2, ex + 1.2, boden + 0.74, boden + 0.82, v - 0.05, v + 0.8, WEISS)
		_k(n, ex - 1.3, ex + 1.3, boden + 2.3, boden + 2.45, v - 0.1, v + 0.85, dach, Netz.DACH)
		n.fest_kiste(Vector3(ex, (Y + boden + 2.45) * 0.5, v + 0.36), Vector3(2.4, boden + 2.45 - Y, 0.78))
	# Bank oder Kuerbisse auf der Veranda
	if nr % 3 == 2:
		k.kugel(Vector3(tx - 1.0, boden + 0.18, v + 1.15), Vector3(0.24, 0.19, 0.24), Color(0.9, 0.45, 0.1), Netz.GLATT, Netz.LACK, 9, 5)
		k.kugel(Vector3(tx - 1.05, boden + 0.13, v + 0.75), Vector3(0.17, 0.14, 0.17), Color(0.85, 0.5, 0.15), Netz.GLATT, Netz.LACK, 8, 5)
	elif nr % 3 == 0:
		k.rolle(Vector3(tx + 1.02, boden, v + 1.1), 0.14, 0.2, 0.32, Color(0.68, 0.37, 0.24), Netz.GLATT, Netz.MATT, 8)
		Baum.busch(n, Vector3(tx + 1.02, boden + 0.22, v + 1.1), 0.27, rng)
	# Dach: Giebelfenster, Gauben, Sonnenplatten, Schuessel
	match s.dach:
		"giebel":
			var first: float = traufe + (x1 - x0) * 0.32
			_fenster(n, mx, traufe + 0.75, v, 0.8, 0.9, rng)
			n.basis = alt * Transform3D(Basis(Vector3.UP, PI), Vector3(mx, 0, h))
			k.basis = n.basis
			_fenster(n, 0.0, traufe + 0.75, 0.0, 0.8, 0.9, rng)
			n.basis = alt
			k.basis = alt
			# Punkt auf der Dachflaeche: u = 0 Traufe, 1 First
			var halb := (x1 - x0) * 0.5 + 0.45
			var steig := (first - traufe + 0.15) / halb
			var seite := -1.0 if nr % 2 else 1.0
			var kipp := Basis(Vector3.BACK, -seite * atan(steig))
			if nr % 3 != 0:
				for i in 3:
					var x := halb * 0.45
					n.kiste(Vector3(mx + seite * x, first - x * steig + 0.09, mz + 1.5 - i * 1.75 + 0.6), Vector3(2.0, 0.06, 1.6), Color(0.1, 0.14, 0.26), Netz.GLATT, Netz.METALL, 0.0, 0.0, false, kipp)
			else:
				for i in 2:
					var x := halb * 0.5
					n.kiste(Vector3(mx + seite * x, first - x * steig + 0.05, mz + 2.0 - i * 3.0), Vector3(1.25, 0.12, 0.95), WEISS, Netz.GLATT, Netz.MATT, 0.0, 0.0, false, kipp)
					n.kiste(Vector3(mx + seite * x, first - x * steig + 0.1, mz + 2.0 - i * 3.0), Vector3(1.0, 0.12, 0.72), Color(0.2, 0.3, 0.4), Netz.GLATT, Netz.METALL, 0.0, 0.0, false, kipp)
		"walm":
			# Gaube nach vorn
			var ein := minf((x1 - x0) * 0.5, (v - h) * 0.45)
			var steig := ((x1 - x0) * 0.26 + 0.1) / (ein + 0.45)
			var zg := v - 0.9
			var yg: float = traufe - 0.1 + steig * 1.35
			_k(n, mx - 0.85, mx + 0.85, yg - 0.3, yg + 1.05, zg - 2.0, zg, farbe, s.schicht)
			_fenster(n, mx, yg + 0.1, zg, 1.0, 0.75, rng)
			var o := [Vector3(mx - 1.05, yg + 1.02, zg + 0.2), Vector3(mx + 1.05, yg + 1.02, zg + 0.2), Vector3(mx + 1.05, yg + 1.02, zg - 2.4), Vector3(mx - 1.05, yg + 1.02, zg - 2.4), Vector3(mx, yg + 1.6, zg + 0.2), Vector3(mx, yg + 1.6, zg - 2.4)]
			n.platte(o[1], o[2], o[5], o[4], dach, Netz.DACH)
			n.platte(o[3], o[0], o[4], o[5], dach, Netz.DACH)
			n.platte(o[0], o[1], o[4], o[4], farbe.lightened(0.1), s.schicht)
			n.fest_kiste(Vector3(mx, yg + 0.35, zg - 1.0), Vector3(1.7, 1.4, 2.0))
			n.fest_dach(o)
		"flach":
			# Dachausstieg, Sonnenplatten schraeg
			_k(n, x0 + 1.0, x0 + 2.2, traufe, traufe + 0.6, mz + 1.0, mz + 2.2, Color(0.6, 0.6, 0.58), Netz.BLECH)
			n.fest_kiste(Vector3(x0 + 1.6, traufe + 0.3, mz + 1.6), Vector3(1.2, 0.6, 1.2))
			if nr % 2 == 0:
				for i in 3:
					n.kiste(Vector3(x0 + 2.0 + i * 1.5, traufe + 0.42, mz - 2.6), Vector3(1.35, 0.06, 1.9), Color(0.1, 0.14, 0.26), Netz.GLATT, Netz.METALL, 0.0, 0.0, false, Basis(Vector3.RIGHT, 0.35))
					n.fest_dach([Vector3(x0 + 1.3 + i * 1.5, traufe, mz - 1.7), Vector3(x0 + 2.7 + i * 1.5, traufe, mz - 1.7), Vector3(x0 + 1.3 + i * 1.5, traufe + 0.78, mz - 3.5), Vector3(x0 + 2.7 + i * 1.5, traufe + 0.78, mz - 3.5), Vector3(x0 + 1.3 + i * 1.5, traufe, mz - 3.5), Vector3(x0 + 2.7 + i * 1.5, traufe, mz - 3.5)])
	if nr % 3 != 1:
		# Schuessel am Schornstein
		var c := Vector3(x1 - 1.3, traufe + 1.9, mz - 0.82)
		k.rolle(c, 0.02, 0.02, 0.2, Color(0.5, 0.5, 0.52), Netz.GLATT, Netz.METALL, 4, Basis(Vector3.RIGHT, PI * 0.5))
		k.rolle(c + Vector3(0, 0, 0.18), 0.12, 0.36, 0.1, Color(0.85, 0.85, 0.83), Netz.GLATT, Netz.MATT, 12, Basis(Vector3.RIGHT, PI * 0.5 - 0.3))


## Garage zur Gasse, zum Garten hin mit Tuer und Fenster, Tonnen daneben.
static func _garage(n: RefCounted, L: float, T: float, links: bool, rng: RandomNumberGenerator) -> void:
	var gx := 0.6 if links else L - 5.6
	var wand: Color = [Color(0.75, 0.72, 0.66), Color(0.55, 0.32, 0.25), Color(0.45, 0.52, 0.55)][rng.randi() % 3]
	_k(n, gx, gx + 5.0, Y, Y + 2.7, -T + 0.3, -T + 6.0, wand, Netz.BRETTER)
	_k(n, gx - 0.25, gx + 5.25, Y + 2.7, Y + 2.95, -T + 0.15, -T + 6.2, Color(0.25, 0.26, 0.28), Netz.DACH)
	n.platte(Vector3(gx + 4.5, Y, -T + 0.24), Vector3(gx + 0.5, Y, -T + 0.24), Vector3(gx + 0.5, Y + 2.3, -T + 0.24), Vector3(gx + 4.5, Y + 2.3, -T + 0.24), WEISS, Netz.BLECH)
	n.fest_kiste(Vector3(gx + 2.5, Y + 1.35, -T + 3.15), Vector3(5.0, 2.7, 5.7))
	var z := -T + 6.0
	var tx := gx + (0.9 if links else 4.1)
	Haus._p(n, tx - 0.55, tx + 0.55, Y, Y + 2.15, z + 0.045, WEISS)
	Haus._p(n, tx - 0.45, tx + 0.45, Y + 0.02, Y + 2.05, z + 0.08, wand.darkened(0.45), Netz.BRETTER)
	_fenster(n, gx + 2.5 + (0.9 if links else -0.9), Y + 1.0, z, 1.3, 0.9, rng)
	var frei_x := L - 1.7 if links else 1.7
	for i in 2:
		n.ding("haustonne", Vector3(frei_x - 0.5 + i * 0.9, Y + 0.525, -T + 0.8), 0.0, [Color(0.15, 0.3, 0.2), Color(0.2, 0.22, 0.25)][i])
