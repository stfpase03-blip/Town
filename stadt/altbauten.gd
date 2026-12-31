extends RefCounted
## Besondere Bauten der Altstadt: Stadtmauer, Tuerme, Tor, Kirche, Rathaus, Markt, kleine Plaetze.
## Koordinaten wie bei den Haeusern: Schauseite bei z = 0, nach +z gerichtet.

const Netz := preload("res://bau/netz.gd")
const Baum := preload("res://stadt/baum.gd")
const Moebel := preload("res://stadt/moebel.gd")
const Haus := preload("res://stadt/althaus.gd")
const Schrift := preload("res://bau/schrift.gd")

const MAUER_HOCH := 6.5
const STEIN := Color(0.62, 0.57, 0.49)
const SAND := Color(0.76, 0.68, 0.54)
const SCHIEFER := Color(0.27, 0.31, 0.36)
const ZIEGELROT := Color(0.6, 0.28, 0.19)
const GLAS := Color(0.12, 0.17, 0.26)
const GOLD := Color(0.85, 0.65, 0.25)
const EISEN := Color(0.11, 0.12, 0.12)


static func _k(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	n.kiste(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0), farbe, schicht, art, 0.0)


static func _kf(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.STEINE) -> void:
	_k(n, x0, x1, y0, y1, z0, z1, farbe, schicht)
	n.fest_kiste(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0))


## Pyramide ueber einem Rechteck
static func _spitze(n: RefCounted, x0: float, x1: float, z0: float, z1: float, y: float, hoch: float, farbe: Color) -> void:
	var e := [Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y, z0), Vector3(x0, y, z0)]
	var s := Vector3((x0 + x1) * 0.5, y + hoch, (z0 + z1) * 0.5)
	for i in 4:
		n.platte(e[i], e[(i + 1) % 4], s, s, farbe, Netz.DACH)
	n.fest_dach(e + [s])


## Stadtmauer: x = 0..L, Aussenseite bei z = 0, 3 m dick, Wehrgang oben mit Zinnen.
static func mauer(n: RefCounted, L: float) -> void:
	_kf(n, 0, L, 0, MAUER_HOCH, 0.02, 3.0, STEIN)
	_k(n, 0, L, MAUER_HOCH - 0.35, MAUER_HOCH + 0.06, 2.8, 3.2, STEIN.lightened(0.12), Netz.BETON)
	_kf(n, 0, L, MAUER_HOCH - 0.1, MAUER_HOCH + 0.9, 0.0, 0.55, STEIN)
	var x := 0.5
	while x < L - 1.2:
		_k(n, x, x + 1.2, MAUER_HOCH + 0.85, MAUER_HOCH + 1.8, 0.06, 0.48, STEIN.lightened(0.05), Netz.STEINE)
		n.fest_duenn(Vector3(x + 0.6, MAUER_HOCH + 1.35, 0.28), Vector3(1.2, 0.9, 0.5))
		x += 2.3
	# Strebepfeiler innen, dazwischen Efeu
	x = 6.0
	while x < L - 3.0:
		_k(n, x, x + 1.0, 0, 4.6, 2.9, 3.7, STEIN.darkened(0.08), Netz.STEINE)
		n.fest_kiste(Vector3(x + 0.5, 2.3, 3.3), Vector3(1.0, 4.6, 0.8))
		x += 12.0


static func rundturm(n: RefCounted, p: Vector3) -> void:
	var r := 4.0
	var hoch := 11.5
	n.rolle(p, r + 0.25, r, hoch, STEIN, Netz.STEINE, Netz.MATT, 12, Basis(), false)
	n.rolle(p + Vector3(0, hoch - 0.3, 0), r + 0.1, r + 0.5, 0.6, STEIN.lightened(0.1), Netz.BETON, Netz.MATT, 12)
	n.rolle(p + Vector3(0, hoch + 0.28, 0), r + 0.75, 0.05, 6.5, ZIEGELROT, Netz.DACH, Netz.MATT, 12)
	n.rolle(p + Vector3(0, hoch + 6.6, 0), 0.05, 0.03, 1.5, EISEN, Netz.GLATT, Netz.METALL, 5)
	for w in [0.0, PI * 0.25]:
		n.fest_kiste(p + Vector3(0, hoch * 0.5, 0), Vector3(r * 1.8, hoch, r * 1.8), w)
	var punkte: Array = [p + Vector3(0, hoch + 6.6, 0)]
	for i in 8:
		var w := TAU * i / 8.0
		punkte.append(p + Vector3(cos(w) * (r + 0.7), hoch, sin(w) * (r + 0.7)))
		n.kiste(p + Vector3(cos(w) * (r + 0.02), 8.2, sin(w) * (r + 0.02)), Vector3(0.3, 1.5, 0.5), Color(0.1, 0.09, 0.09), Netz.GLATT, Netz.MATT, 0.0, -w)
	n.fest_dach(punkte)


## Bogen: Wandflaeche ueber einer Oeffnung (von u bis Hoehe oben), vorn und hinten, samt Leibung.
static func _bogen(n: RefCounted, m: float, halb: float, ys: float, stich: float, oben: float, zv: float, zh: float, farbe: Color, schicht := Netz.STEINE) -> void:
	var teile := 8
	for i in teile:
		var a0 := PI * i / teile
		var a1 := PI * (i + 1) / teile
		var x0 := m - cos(a0) * halb
		var x1 := m - cos(a1) * halb
		var y0 := ys + sin(a0) * stich
		var y1 := ys + sin(a1) * stich
		n.platte(Vector3(x0, y0, zv), Vector3(x1, y1, zv), Vector3(x1, oben, zv), Vector3(x0, oben, zv), farbe, schicht)
		n.platte(Vector3(x1, y1, zh), Vector3(x0, y0, zh), Vector3(x0, oben, zh), Vector3(x1, oben, zh), farbe, schicht)
		n.platte(Vector3(x0, y0, zh), Vector3(x1, y1, zh), Vector3(x1, y1, zv), Vector3(x0, y0, zv), farbe.darkened(0.25), schicht)


## Stadttor: man geht in z-Richtung hindurch. Vorderseite z = 0 (zur neuen Stadt).
static func tor(n: RefCounted) -> void:
	var T := 6.0
	for s in [-1.0, 1.0]:
		_kf(n, minf(s * 3.4, s * 5.2), maxf(s * 3.4, s * 5.2), 0, 7.0, -T, 0.0, STEIN)
		# Fackeln
		n.fuer_klein().rolle(Vector3(s * 4.3, 2.6, 0.18), 0.08, 0.14, 0.35, Color(1.0, 0.75, 0.35), Netz.GLATT, Netz.LEUCHT, 6)
	_bogen(n, 0.0, 3.4, 3.4, 2.2, 7.0, -0.02, -T + 0.02, STEIN)
	n.fest_kiste(Vector3(0, 6.3, -T * 0.5), Vector3(6.8, 1.4, T))
	_k(n, -5.4, 5.4, 6.95, 7.35, -T - 0.2, 0.2, STEIN.lightened(0.15), Netz.BETON)
	_kf(n, -5.0, 5.0, 7.3, 14.0, -T + 0.15, -0.15, Color(0.86, 0.76, 0.6), Netz.PUTZ)
	_k(n, -5.3, 5.3, 13.8, 14.2, -T - 0.15, 0.15, STEIN.lightened(0.15), Netz.BETON)
	_spitze(n, -5.5, 5.5, -T - 0.35, 0.35, 14.2, 6.5, ZIEGELROT)
	n.rolle(Vector3(0, 20.6, -T * 0.5), 0.05, 0.03, 1.8, GOLD, Netz.GLATT, Netz.METALL, 5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var alt: Transform3D = n.basis
	for seite in 2:
		var t := alt * (Transform3D() if seite == 0 else Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -T)))
		n.basis = t
		n.klein.basis = t
		_uhr(n, Vector3(0, 11.9, -0.13), 1.1)
		for x in [-3.4, 3.4]:
			Haus.fenster(n, x, 11.2, -0.15, 0.9, 1.5, Haus.WEISS, Color(0.5, 0.18, 0.15), rng, 0.0)
		for x in [-3.4, 0.0, 3.4]:
			Haus.fenster(n, x, 8.3, -0.15, 0.9, 1.5, Haus.WEISS, Color(0.5, 0.18, 0.15), rng, 0.8)
	n.basis = alt
	n.klein.basis = alt


static func _uhr(n: RefCounted, p: Vector3, r: float) -> void:
	var flach := Basis(Vector3.RIGHT, PI * 0.5)
	n.rolle(p, r + 0.14, r + 0.14, 0.1, GOLD, Netz.GLATT, Netz.METALL, 12, flach)
	n.rolle(p + Vector3(0, 0, 0.05), r, r, 0.12, Color(0.95, 0.93, 0.86), Netz.GLATT, Netz.MATT, 12, flach)
	var k: RefCounted = n.fuer_klein()
	for i in 12:
		var w := TAU * i / 12.0
		k.kiste(p + Vector3(sin(w) * r * 0.84, cos(w) * r * 0.84, 0.2), Vector3(0.07, r * 0.16, 0.03), EISEN, Netz.GLATT, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.BACK, -w))
	n.kiste(p + Vector3(r * 0.16, r * 0.22, 0.21), Vector3(0.1, r * 0.6, 0.04), EISEN, Netz.GLATT, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.BACK, -0.62))
	n.kiste(p + Vector3(-r * 0.3, r * 0.17, 0.25), Vector3(0.07, r * 0.78, 0.03), EISEN, Netz.GLATT, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.BACK, 1.05))


## Hohes Spitzbogenfenster
static func _spitzfenster(n: RefCounted, x: float, y: float, z: float, b: float, h: float, bunt: Color) -> void:
	for q in [[0.14, 0.07, SAND.lightened(0.15), Netz.MATT], [0.0, 0.11, bunt, Netz.METALL]]:
		var d: float = q[0]
		var w := b * 0.5 + d
		var zz: float = z + q[1]
		n.platte(Vector3(x - w, y - d, zz), Vector3(x + w, y - d, zz), Vector3(x + w, y + h, zz), Vector3(x - w, y + h, zz), q[2], Netz.GLATT, q[3])
		n.platte(Vector3(x - w, y + h, zz), Vector3(x + w, y + h, zz), Vector3(x + w * 0.62, y + h + b * 0.55, zz), Vector3(x - w * 0.62, y + h + b * 0.55, zz), q[2], Netz.GLATT, q[3])
		n.platte(Vector3(x - w * 0.62, y + h + b * 0.55, zz), Vector3(x + w * 0.62, y + h + b * 0.55, zz), Vector3(x, y + h + b * 0.95 + d, zz), Vector3(x, y + h + b * 0.95 + d, zz), q[2], Netz.GLATT, q[3])
	n.merke_scheibe(x - b * 0.5, x + b * 0.5, y, y + h, z + 0.11)
	var k: RefCounted = n.fuer_klein()
	k.platte(Vector3(x - 0.05, y, z + 0.15), Vector3(x + 0.05, y, z + 0.15), Vector3(x + 0.05, y + h + b * 0.7, z + 0.15), Vector3(x - 0.05, y + h + b * 0.7, z + 0.15), SAND)
	for i in int(h / 1.3):
		k.platte(Vector3(x - b * 0.5, y + (i + 1) * 1.3, z + 0.15), Vector3(x + b * 0.5, y + (i + 1) * 1.3, z + 0.15), Vector3(x + b * 0.5, y + (i + 1) * 1.3 + 0.07, z + 0.15), Vector3(x - b * 0.5, y + (i + 1) * 1.3 + 0.07, z + 0.15), SAND)


## Kirche: Turm vorn (z = 0, zum Markt), Langhaus dahinter, runder Chor am Ende.
static func kirche(n: RefCounted, rng: RandomNumberGenerator) -> void:
	var alt: Transform3D = n.basis
	var bunt := [Color(0.16, 0.24, 0.5), Color(0.45, 0.14, 0.18), Color(0.12, 0.36, 0.3)]
	# Turm 9 x 9
	_kf(n, -4.5, 4.5, 0, 31.0, -9.0, 0.0, SAND)
	for y in [9.0, 18.5, 30.6]:
		_k(n, -4.8, 4.8, y, y + 0.5, -9.3, 0.3, SAND.lightened(0.15), Netz.BETON)
	for x in [-4.5, 4.5]:
		for z in [0.0, -9.0]:
			_k(n, x - 0.7, x + 0.7, 0, 24.0, z - 0.7, z + 0.7, SAND.darkened(0.06), Netz.STEINE)
			n.fest_kiste(Vector3(x, 12.0, z), Vector3(1.4, 24.0, 1.4))
			_spitze(n, x - 0.75, x + 0.75, z - 0.75, z + 0.75, 24.0, 2.6, SCHIEFER)
			_spitze(n, x - 0.6, x + 0.6, z - 0.6, z + 0.6, 31.1, 4.0, SCHIEFER)
	_spitze(n, -4.6, 4.6, -9.1, 0.1, 31.1, 19.0, SCHIEFER)
	n.rolle(Vector3(0, 49.6, -4.5), 0.08, 0.05, 2.6, GOLD, Netz.GLATT, Netz.METALL, 6)
	_k(n, -0.65, 0.65, 51.1, 51.3, -4.6, -4.4, GOLD, Netz.GLATT, Netz.METALL)
	for w in 4:
		var t := alt * Transform3D(Basis(), Vector3(0, 0, -4.5)) * Transform3D(Basis(Vector3.UP, w * PI * 0.5), Vector3.ZERO)
		n.basis = t
		n.klein.basis = t
		if w != 2:
			_uhr(n, Vector3(0, 21.6, 4.5), 1.5)
		for x in [-1.7, 1.7]:
			_spitzfenster(n, x, 25.0, 4.5, 1.3, 3.2, Color(0.1, 0.09, 0.09))
	n.basis = alt
	n.klein.basis = alt
	# Portal mit Rosette
	for s in [-1.0, 1.0]:
		_k(n, s * 1.9 - 0.3, s * 1.9 + 0.3, 0, 3.6, -0.1, 0.6, SAND.lightened(0.1), Netz.BETON)
		_k(n, s * 0.8 - 0.78, s * 0.8 + 0.78, 0.2, 3.3, -0.05, 0.12, Color(0.34, 0.2, 0.13), Netz.BRETTER)
	n.platte(Vector3(-2.4, 3.6, 0.45), Vector3(2.4, 3.6, 0.45), Vector3(0, 6.6, 0.45), Vector3(0, 6.6, 0.45), SAND.lightened(0.1), Netz.BETON)
	_k(n, -2.3, 2.3, 3.4, 3.7, -0.1, 0.6, SAND.lightened(0.15), Netz.BETON)
	_kf(n, -3.0, 3.0, 0, 0.16, 0, 1.8, STEIN)
	n.rolle(Vector3(0, 13.6, 0.0), 2.3, 2.3, 0.18, SAND.lightened(0.15), Netz.GLATT, Netz.MATT, 12, Basis(Vector3.RIGHT, PI * 0.5))
	n.rolle(Vector3(0, 13.6, 0.1), 1.95, 1.95, 0.14, bunt[0], Netz.GLATT, Netz.METALL, 12, Basis(Vector3.RIGHT, PI * 0.5))
	for i in 6:
		var w := PI * i / 6.0
		n.kiste(Vector3(0, 13.6, 0.27), Vector3(3.9, 0.1, 0.06), SAND.lightened(0.15), Netz.GLATT, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.BACK, w))
	# Langhaus 14 breit
	var z0 := -9.0
	var z1 := -31.0
	var trauf := 11.0
	var first := 20.0
	_kf(n, -7.0, 7.0, 0, trauf, z1, z0 + 0.6, SAND)
	var lv := Vector3(-7.6, trauf - 0.3, z0 + 1.0)
	var lh := Vector3(-7.6, trauf - 0.3, z1 - 0.4)
	var rv := Vector3(7.6, trauf - 0.3, z0 + 1.0)
	var rh := Vector3(7.6, trauf - 0.3, z1 - 0.4)
	var fv := Vector3(0, first, z0 + 1.0)
	var fh := Vector3(0, first, z1 - 0.4)
	n.platte(lh, lv, fv, fh, SCHIEFER, Netz.DACH)
	n.platte(rv, rh, fh, fv, SCHIEFER, Netz.DACH)
	n.platte(Vector3(-7.0, trauf - 0.02, z0 + 0.6), Vector3(7.0, trauf - 0.02, z0 + 0.6), fv + Vector3(0, -0.3, -0.4), fv + Vector3(0, -0.3, -0.4), SAND, Netz.STEINE)
	n.platte(Vector3(7.0, trauf - 0.02, z1), Vector3(-7.0, trauf - 0.02, z1), fh + Vector3(0, -0.3, 0.4), fh + Vector3(0, -0.3, 0.4), SAND, Netz.STEINE)
	n.fest_dach([lv, lh, rv, rh, fv, fh])
	for s in 2:
		var t := alt * (Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(7.0, 0, z0)) if s == 0 else Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-7.0, 0, z1)))
		n.basis = t
		n.klein.basis = t
		var L := z0 - z1
		for i in 6:
			var x := 0.6 + (L - 1.2) / 5.0 * i
			_k(n, x - 0.45, x + 0.45, 0, 8.6, -0.1, 1.3, SAND.darkened(0.05), Netz.STEINE)
			n.fest_kiste(Vector3(x, 4.3, 0.6), Vector3(0.9, 8.6, 1.3))
			n.platte(Vector3(x - 0.55, 8.55, 1.4), Vector3(x + 0.55, 8.55, 1.4), Vector3(x + 0.55, 9.9, 0), Vector3(x - 0.55, 9.9, 0), SCHIEFER, Netz.DACH)
			if i < 5:
				_spitzfenster(n, x + (L - 1.2) / 10.0, 2.6, 0.0, 1.7, 4.4, bunt[i % 3])
	n.basis = alt
	n.klein.basis = alt
	# Chor
	var c := Vector3(0, 0, z1 - 0.5)
	n.rolle(c, 5.2, 5.2, 9.0, SAND, Netz.STEINE, Netz.MATT, 12, Basis(), false)
	n.rolle(c + Vector3(0, 9.0, 0), 5.7, 0.1, 6.0, SCHIEFER, Netz.DACH, Netz.MATT, 12)
	n.fest_kiste(c + Vector3(0, 4.5, 0), Vector3(9.4, 9.0, 9.4))
	n.fest_kiste(c + Vector3(0, 4.5, 0), Vector3(7.6, 9.0, 7.6), PI * 0.25)
	var ring: Array = [c + Vector3(0, 15.0, 0)]
	for i in 8:
		ring.append(c + Vector3(cos(TAU * i / 8.0) * 5.6, 9.0, sin(TAU * i / 8.0) * 5.6))
	n.fest_dach(ring)
	# Kirchhof: Wiese, Baeume, alte Steine
	for s in [-1.0, 1.0]:
		var a: float = s * 9.0
		var b: float = s * 34.0
		n.platte(Vector3(minf(a, b), 0.03, -4.0), Vector3(maxf(a, b), 0.03, -4.0), Vector3(maxf(a, b), 0.03, -34.0), Vector3(minf(a, b), 0.03, -34.0), Color(0.4, 0.52, 0.27), Netz.GRAS)
		_k(n, minf(a, b), maxf(a, b), 0, 0.75, -4.0, -3.55, STEIN, Netz.STEINE)
		n.fest_duenn(Vector3((a + b) * 0.5, 0.38, -3.78), Vector3(25.0, 0.75, 0.45))
		for i in 6:
			Baum.pflanze(n, Vector3(s * (13.0 + (i % 3) * 8.0), 0, -9.0 - (i / 3) * 14.0 + rng.randf_range(-1.5, 1.5)), rng.randf_range(6.5, 9.5), rng)
		for i in 10:
			var p := Vector3(s * (12.0 + (i % 5) * 4.6), 0, -15.0 - (i / 5) * 4.0)
			_k(n, p.x - 0.35, p.x + 0.35, 0, 0.95 + 0.25 * (i % 3), p.z - 0.1, p.z + 0.1, STEIN.darkened(0.12 * (i % 3)), Netz.BETON)
			n.fest_duenn(p + Vector3(0, 0.5, 0), Vector3(0.7, 1.0, 0.25))


## Rathaus: Laubengang unten, grosse Fenster, Treppengiebel, Uhrturm auf dem Dach.
static func rathaus(n: RefCounted, w: float) -> void:
	var T := 11.0
	var farbe := Color(0.78, 0.4, 0.28)
	var hell := Color(0.86, 0.8, 0.68)
	var y1 := 4.6
	var y2 := 12.6
	var alt: Transform3D = n.basis
	# Laubengang
	var boegen := 5
	var f := (w - 1.0) / boegen
	for i in boegen + 1:
		_kf(n, i * f, i * f + 1.0, 0, 2.9, -1.0, 0.0, hell, Netz.BETON)
	for i in boegen:
		_bogen(n, i * f + 1.0 + (f - 1.0) * 0.5, (f - 1.0) * 0.5, 2.7, 1.2, y1, -0.03, -0.97, hell, Netz.BETON)
	for i in boegen + 1:
		_k(n, i * f, i * f + 1.0, 2.85, y1, -0.98, -0.02, hell, Netz.BETON)
	n.platte(Vector3(0, y1 - 0.05, -3.5), Vector3(w, y1 - 0.05, -3.5), Vector3(w, y1 - 0.05, 0), Vector3(0, y1 - 0.05, 0), Color(0.4, 0.29, 0.2), Netz.BRETTER)
	_kf(n, 0, w, 0, y1, -T, -3.5, hell.darkened(0.12), Netz.PUTZ)
	for i in boegen:
		var x := i * f + 1.0 + (f - 1.0) * 0.5
		_k(n, x - 0.7, x + 0.7, 0.05, 2.6, -3.55, -3.38, Color(0.3, 0.2, 0.14), Netz.BRETTER)
	# Obergeschosse
	_kf(n, 0, w, y1, y2, -T, 0.0, farbe, Netz.ZIEGEL)
	for y in [y1, 8.6, y2 - 0.3]:
		_k(n, -0.05, w + 0.05, y - 0.15, y + 0.2, -0.2, 0.22, hell, Netz.BETON)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 8:
		var x := w / 8.0 * (i + 0.5)
		for y in [5.7, 9.6]:
			Haus.fenster(n, x, y, 0.0, 1.3, 2.0, hell, null, rng, 0.7 if y < 6.0 else 0.0)
	# Rueckseite zum Hof: Gesimse, Fenster, Hintertuer (das Stueck in der Ecke verdeckt das Nachbarhaus)
	var hinten := alt * Transform3D(Basis(Vector3.UP, PI), Vector3(w, 0, -T))
	n.basis = hinten
	n.fuer_klein().basis = hinten
	for y in [y1, 8.6]:
		_k(n, 0.02, w - 0.02, y - 0.12, y + 0.16, 0.0, 0.14, hell, Netz.BETON)
	_k(n, 0.02, w - 0.02, 0.0, 0.6, 0.0, 0.1, STEIN.darkened(0.15), Netz.STEINE)
	for i in 7:
		var x := w / 7.0 * (i + 0.5)
		for y in [5.7, 9.6]:
			if y > 9.0 or x < w - 8.5:
				Haus.fenster(n, x, y, 0.0, 1.2, 1.9, hell, null, rng, 0.4 if y < 6.0 else 0.0)
		if i == 1:
			_k(n, x - 0.95, x + 0.95, 0.0, 2.95, 0.0, 0.16, hell, Netz.BETON)
			_k(n, x - 0.75, x + 0.75, 0.05, 2.7, 0.1, 0.22, Color(0.3, 0.2, 0.14), Netz.BRETTER)
			_k(n, x - 1.1, x + 1.1, 0.0, 0.14, 0.0, 0.7, STEIN.darkened(0.1), Netz.STEINE)
		elif x < w - 9.5:
			Haus.fenster(n, x, 1.3, 0.0, 1.2, 1.7, hell, Color.html(Haus.LADEN[0]), rng, 0.5)
	n.basis = alt
	n.fuer_klein().basis = alt
	# Balkon mit Fahnen
	_k(n, w * 0.5 - 2.6, w * 0.5 + 2.6, y1 + 0.15, y1 + 0.4, 0.1, 1.5, hell, Netz.BETON)
	n.fest_huelle(Vector3(w * 0.5, y1 + 0.8, 0.8), Vector3(5.2, 1.3, 1.5))
	n.fest_teil(w * 0.5 - 2.6, w * 0.5 + 2.6, y1 + 0.15, y1 + 0.4, 0.0, 1.5)
	n.fest_teil(w * 0.5 - 2.6, w * 0.5 + 2.6, y1 + 0.4, y1 + 1.3, 1.38, 1.5)
	_k(n, w * 0.5 - 2.6, w * 0.5 + 2.6, y1 + 1.2, y1 + 1.3, 1.38, 1.5, hell, Netz.BETON)
	for i in 11:
		n.fuer_klein().rolle(Vector3(w * 0.5 - 2.5 + i * 0.5, y1 + 0.4, 1.44), 0.07, 0.07, 0.82, hell, Netz.BETON, Netz.MATT, 5)
	for s in [-1.0, 1.0]:
		var x: float = w * 0.5 + s * 5.0
		n.schlauch([Vector3(x, 8.2, 0.1), Vector3(x, 9.6, 1.8)], 0.05, GOLD, Netz.METALL)
		for q in [[-0.02, 1.0], [0.02, -1.0]]:
			var a := Vector3(x + q[0], 9.4, 1.6)
			var b := Vector3(x + q[0], 8.5, 0.5)
			var tief := Vector3(0, -2.6, 0)
			var rot := Color(0.7, 0.12, 0.14)
			if q[1] > 0.0:
				n.platte(b + tief, a + tief, a, b, rot, Netz.STOFF)
			else:
				n.platte(a + tief, b + tief, b, a, rot, Netz.STOFF)
	Schrift.schreibe(n.fuer_klein(), Vector3(w * 0.5, 8.0, 0.12), "RATHAUS", 0.55, GOLD, Netz.METALL)
	# Dach mit Treppengiebeln an den Seiten
	var fy := y2 + 7.0
	var a := Vector3(0, y2 - 0.05, 0.35)
	var b := Vector3(w, y2 - 0.05, 0.35)
	var c := Vector3(w, y2 - 0.05, -T - 0.35)
	var d := Vector3(0, y2 - 0.05, -T - 0.35)
	var fl := Vector3(0, fy, -T * 0.5)
	var fr := Vector3(w, fy, -T * 0.5)
	n.platte(a, b, fr, fl, ZIEGELROT, Netz.DACH)
	n.platte(c, d, fl, fr, ZIEGELROT, Netz.DACH)
	n.fest_dach([a, b, c, d, fl, fr])
	for x: float in [0.05, w - 0.55]:
		for i in 6:
			var h := T * 0.5 * (1.0 - i / 6.0) + 0.35
			_kf(n, x, x + 0.5, y2 + i * 1.25 - 0.1, y2 + (i + 1) * 1.25, -T * 0.5 - h, -T * 0.5 + h, farbe, Netz.ZIEGEL)
			_k(n, x - 0.06, x + 0.56, y2 + (i + 1) * 1.25, y2 + (i + 1) * 1.25 + 0.13, -T * 0.5 - h - 0.06, -T * 0.5 + h + 0.06, hell, Netz.BETON)
	# Uhrturm
	var m := w * 0.5
	_kf(n, m - 2.0, m + 2.0, y2 + 1.0, y2 + 11.5, -T * 0.5 - 2.0, -T * 0.5 + 2.0, hell, Netz.PUTZ)
	_k(n, m - 2.2, m + 2.2, y2 + 11.3, y2 + 11.7, -T * 0.5 - 2.2, -T * 0.5 + 2.2, hell.lightened(0.2), Netz.BETON)
	_spitze(n, m - 2.3, m + 2.3, -T * 0.5 - 2.3, -T * 0.5 + 2.3, y2 + 11.7, 6.0, Color(0.32, 0.5, 0.44))
	n.kugel(Vector3(m, y2 + 17.8, -T * 0.5), Vector3(0.3, 0.3, 0.3), GOLD, Netz.GLATT, Netz.METALL, 8, 5)
	for r in 4:
		var t := alt * Transform3D(Basis(), Vector3(m, 0, -T * 0.5)) * Transform3D(Basis(Vector3.UP, r * PI * 0.5), Vector3.ZERO)
		n.basis = t
		n.klein.basis = t
		_uhr(n, Vector3(0, y2 + 9.3, 2.0), 1.3)
	n.basis = alt
	n.klein.basis = alt


## Marktplatz um p: Brunnen in der Mitte, Staende, Laternen, Baenke, Baeume.
static func markt(n: RefCounted, p: Vector3, rng: RandomNumberGenerator) -> void:
	var t := Transform3D(Basis(), p)
	n.basis = t
	n.klein.basis = t
	# Muster im Pflaster
	for r in [[17.0, Color(0.7, 0.65, 0.56), 0.02], [15.6, Color(0.5, 0.46, 0.42), 0.045], [9.0, Color(0.72, 0.67, 0.58), 0.07]]:
		n.rolle(Vector3(0, r[2] - 0.02, 0), r[0], r[0], 0.02, r[1], Netz.STEINE, Netz.MATT, 12)
	brunnen(n)
	var stoff := ["#b23a2e", "#2f6b8a", "#4c7f3f", "#c98a22", "#7a3f77", "#a8443f"]
	for i in 10:
		var seite := -1.0 if i % 2 else 1.0
		var z := -33.0 + (i / 2) * 6.6 + (13.0 if i / 2 >= 3 else 0.0) + (seite * 1.2)
		if absf(z) < 6.0:
			continue
		var u := t * Transform3D(Basis(Vector3.UP, -seite * PI * 0.5 + rng.randf_range(-0.1, 0.1)), Vector3(seite * 10.5, 0, z))
		n.basis = u
		n.klein.basis = u
		_stand(n, Color.html(stoff[i % 6]), i, rng)
	for q in [Vector3(-15.5, 0, -12), Vector3(15.5, 0, -12), Vector3(-15.5, 0, 12), Vector3(15.5, 0, 12), Vector3(0, 0, -26), Vector3(0, 0, 26)]:
		n.basis = t * Transform3D(Basis(), q + Vector3(0, -0.15, 0.55))
		n.klein.basis = n.basis
		Moebel.laterne(n, 0.0)
	for i in 4:
		var w := PI * 0.5 * i + PI * 0.25
		n.basis = t * Transform3D(Basis(Vector3.UP, w), Vector3(sin(w), 0, cos(w)) * 7.4 + Vector3(0, -0.13, 0))
		n.klein.basis = n.basis
		Moebel.bank(n, 0.0, 0.0)
	n.basis = t
	n.klein.basis = t
	for q in [Vector3(-11, 0, 0), Vector3(11, 0, 0), Vector3(0, 0, -34), Vector3(0, 0, 34)]:
		n.rolle(q, 1.3, 1.3, 0.45, STEIN, Netz.STEINE, Netz.MATT, 10)
		n.fest_duenn(q + Vector3(0, 0.22, 0), Vector3(2.2, 0.45, 2.2))
		Baum.pflanze(n, q + Vector3(0, 0.4, 0), rng.randf_range(6.5, 8.0), rng)


static func brunnen(n: RefCounted) -> void:
	var hell := SAND.lightened(0.05)
	var wasser := Color(0.2, 0.42, 0.46)
	n.rolle(Vector3(0, 0, 0), 4.3, 4.3, 0.28, hell.darkened(0.12), Netz.STEINE, Netz.MATT, 12)
	# Beckenrand als Ring aus acht Steinen
	for i in 8:
		var w := TAU * (i + 0.5) / 8.0
		var o := Vector3(sin(w), 0, cos(w)) * 3.05
		n.kiste(o + Vector3(0, 0.62, 0), Vector3(2.55, 0.75, 0.4), hell, Netz.BETON, Netz.MATT, 0.0, w)
		n.kiste(o + Vector3(0, 1.03, 0), Vector3(2.7, 0.12, 0.58), hell.lightened(0.12), Netz.BETON, Netz.MATT, 0.0, w)
		n.fest_duenn(o + Vector3(0, 0.55, 0), Vector3(2.5, 1.1, 0.5), w)
	n.rolle(Vector3(0, 0.3, 0), 3.0, 3.0, 0.5, wasser, Netz.GLATT, Netz.METALL, 12)
	n.rolle(Vector3(0, 0.3, 0), 0.75, 0.5, 2.0, hell, Netz.BETON, Netz.MATT, 8)
	n.rolle(Vector3(0, 2.2, 0), 0.4, 1.7, 0.4, hell, Netz.BETON, Netz.MATT, 12)
	n.rolle(Vector3(0, 2.55, 0), 1.5, 1.5, 0.08, wasser, Netz.GLATT, Netz.METALL, 12)
	n.rolle(Vector3(0, 2.5, 0), 0.32, 0.25, 1.3, hell, Netz.BETON, Netz.MATT, 8)
	n.fest_kiste(Vector3(0, 1.9, 0), Vector3(1.0, 3.8, 1.0))
	# Figur obenauf: ein Waechter mit Speer
	var bronze := Color(0.3, 0.42, 0.36)
	n.rolle(Vector3(0, 3.8, 0), 0.3, 0.17, 0.95, bronze, Netz.GLATT, Netz.METALL, 8)
	n.rolle(Vector3(0, 4.7, 0), 0.19, 0.25, 0.5, bronze, Netz.GLATT, Netz.METALL, 8)
	n.kugel(Vector3(0, 5.42, 0), Vector3(0.15, 0.19, 0.15), bronze, Netz.GLATT, Netz.METALL, 8, 5)
	n.schlauch([Vector3(0.24, 5.12, 0), Vector3(0.48, 4.8, 0.12), Vector3(0.5, 4.95, 0.3)], 0.06, bronze, Netz.METALL)
	n.schlauch([Vector3(-0.24, 5.12, 0), Vector3(-0.4, 4.7, 0.05), Vector3(-0.25, 4.5, 0.2)], 0.06, bronze, Netz.METALL)
	n.schlauch([Vector3(0.5, 3.8, 0.3), Vector3(0.5, 6.3, 0.3)], 0.03, bronze, Netz.METALL)
	# Wasserstrahlen
	var k: RefCounted = n.fuer_klein()
	for i in 6:
		var w := TAU * i / 6.0
		var punkte: Array = []
		for j in 5:
			var r := 1.55 + j * 0.2
			punkte.append(Vector3(cos(w) * r, 2.6 - j * j * 0.115, sin(w) * r))
		k.schlauch(punkte, 0.035, Color(0.75, 0.88, 0.92), Netz.METALL, 4)


## Marktstand: Schauseite +z
static func _stand(n: RefCounted, stoff: Color, nr: int, rng: RandomNumberGenerator) -> void:
	var holz := Color(0.5, 0.35, 0.22)
	var k: RefCounted = n.fuer_klein()
	for x in [-1.6, 1.6]:
		for z in [-0.9, 0.9]:
			_k(k, x - 0.05, x + 0.05, 0, 2.3 if z > 0.0 else 2.75, z - 0.05, z + 0.05, holz, Netz.BRETTER)
	_k(n, -1.7, 1.7, 0.8, 0.9, -0.1, 0.95, holz, Netz.BRETTER)
	_k(n, -1.65, 1.65, 0.05, 0.8, 0.8, 0.88, holz.darkened(0.15), Netz.BRETTER)
	# gestreiftes Dach, von oben und unten zu sehen
	for i in 8:
		var x0 := -1.9 + i * 0.475
		var f := stoff if i % 2 else Color(0.93, 0.9, 0.82)
		var a := Vector3(x0, 2.3, 1.25)
		var b := Vector3(x0 + 0.475, 2.3, 1.25)
		var c := Vector3(x0 + 0.475, 2.85, -1.05)
		var d := Vector3(x0, 2.85, -1.05)
		n.platte(a, b, c, d, f, Netz.STOFF)
		var t := Vector3(0, -0.04, 0)
		n.platte(d + t, c + t, b + t, a + t, f.darkened(0.2), Netz.STOFF)
		k.platte(a + Vector3(0, -0.28, 0.01), b + Vector3(0, -0.28, 0.01), b + Vector3(0, 0, 0.01), a + Vector3(0, 0, 0.01), f, Netz.STOFF)
	# ringsum fest, auch fuer die Arme (Ebene 8); aufs Stoffdach kann man sich stellen
	n.fest_duenn(Vector3(0, 1.15, 0.0), Vector3(3.3, 2.3, 1.9))
	n.fest_dach([Vector3(-1.9, 2.3, 1.25), Vector3(1.9, 2.3, 1.25), Vector3(-1.9, 2.85, -1.05), Vector3(1.9, 2.85, -1.05),
			Vector3(-1.9, 2.2, 1.25), Vector3(1.9, 2.2, 1.25), Vector3(-1.9, 2.75, -1.05), Vector3(1.9, 2.75, -1.05)])
	n.platz("verkauf", Vector3(0.2, 0, -0.55))
	n.platz("kunde", Vector3(-0.8, 0, 1.75), PI)
	n.platz("kunde", Vector3(0.7, 0, 1.75), PI)
	# Ware in flachen Kisten
	for i in 4:
		var x := -1.2 + i * 0.8
		_k(k, x - 0.34, x + 0.34, 0.9, 1.05, 0.1, 0.85, holz.lightened(0.1), Netz.BRETTER)
		var ware := Color.from_hsv(fposmod([0.0, 0.08, 0.28, 0.14, 0.78, 0.05][(nr + i) % 6], 1.0), 0.7, 0.82)
		for j in 6:
			k.kugel(Vector3(x - 0.2 + (j % 3) * 0.2, 1.1, 0.3 + (j / 3) * 0.28), Vector3(0.1, 0.1, 0.1), ware, Netz.GLATT, Netz.LACK, 4, 3)
	n.ding("kiste", Vector3(2.3, 0.35, 0.2), rng.randf_range(-0.3, 0.3))
	if nr % 2 == 0:
		Haus.fass(n, Vector3(-2.3, 0, 0.1))


static func ziehbrunnen(n: RefCounted, p: Vector3) -> void:
	var holz := Color(0.4, 0.28, 0.18)
	n.rolle(p, 0.95, 0.9, 0.85, STEIN, Netz.STEINE, Netz.MATT, 10)
	n.rolle(p + Vector3(0, 0.85, 0), 0.72, 0.72, 0.03, Color(0.06, 0.08, 0.09), Netz.GLATT, Netz.MATT, 10)
	n.fest_duenn(p + Vector3(0, 1.1, 0), Vector3(1.75, 2.2, 1.6))
	n.fest_dach([p + Vector3(-1.2, 2.15, 0.85), p + Vector3(1.2, 2.15, 0.85), p + Vector3(-1.2, 2.15, -0.85), p + Vector3(1.2, 2.15, -0.85), p + Vector3(-1.2, 2.85, 0), p + Vector3(1.2, 2.85, 0)])
	for s in [-1.0, 1.0]:
		_k(n, p.x + s * 0.85 - 0.07, p.x + s * 0.85 + 0.07, 0.5, 2.3, p.z - 0.07, p.z + 0.07, holz, Netz.BRETTER)
	n.schlauch([p + Vector3(-0.9, 1.75, 0), p + Vector3(0.9, 1.75, 0)], 0.07, holz)
	n.fuer_klein().schlauch([p + Vector3(0, 1.75, 0), p + Vector3(0, 1.1, 0)], 0.015, Color(0.7, 0.6, 0.4), Netz.MATT, 3)
	n.fuer_klein().rolle(p + Vector3(0, 0.95, 0), 0.12, 0.16, 0.25, holz, Netz.BRETTER, Netz.MATT, 7)
	for s in [-1.0, 1.0]:
		var a := p + Vector3(-1.2, 2.15, s * 0.85)
		var b := p + Vector3(1.2, 2.15, s * 0.85)
		var c := p + Vector3(1.2, 2.85, 0)
		var d := p + Vector3(-1.2, 2.85, 0)
		if s > 0.0:
			n.platte(a, b, c, d, ZIEGELROT, Netz.DACH)
			n.platte(d - Vector3(0, 0.05, 0), c - Vector3(0, 0.05, 0), b - Vector3(0, 0.05, 0), a - Vector3(0, 0.05, 0), holz, Netz.BRETTER)
		else:
			n.platte(b, a, d, c, ZIEGELROT, Netz.DACH)
			n.platte(c - Vector3(0, 0.05, 0), d - Vector3(0, 0.05, 0), a - Vector3(0, 0.05, 0), b - Vector3(0, 0.05, 0), holz, Netz.BRETTER)


## Kleiner Platz mit alter Linde, Brunnen, Wirtshaustischen.
static func platz(n: RefCounted, e: Array[Vector2], rng: RandomNumberGenerator) -> void:
	var m := (e[0] + e[1] + e[2] + e[3]) * 0.25
	var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(m.x, 0, m.y))
	n.basis = t
	n.klein.basis = t
	n.rolle(Vector3(0, 0.0, 0), 13.0, 13.0, 0.03, Color(0.7, 0.65, 0.56), Netz.STEINE, Netz.MATT, 12)
	# die grosse Linde mit Rundbank
	n.rolle(Vector3.ZERO, 2.2, 2.2, 0.5, STEIN, Netz.STEINE, Netz.MATT, 12)
	n.rolle(Vector3(0, 0.5, 0), 2.35, 2.35, 0.09, Color(0.5, 0.36, 0.23), Netz.BRETTER, Netz.MATT, 12)
	n.fest_duenn(Vector3(0, 0.3, 0), Vector3(3.6, 0.6, 3.6))
	Baum.pflanze(n, Vector3(0, 0.5, 0), 11.0, rng)
	ziehbrunnen(n, Vector3(8.0, 0, 0))
	var k: RefCounted = n.fuer_klein()
	var holz := Color(0.5, 0.35, 0.22)
	for i in 4:
		var p := Vector3(-7.5 + (i % 2) * 4.0 - 1.0, 0, -5.0 + (i / 2) * 9.5)
		_k(k, p.x - 0.9, p.x + 0.9, 0.7, 0.78, p.z - 0.4, p.z + 0.4, holz, Netz.BRETTER)
		for s in [-1.0, 1.0]:
			_k(k, p.x - 0.9, p.x + 0.9, 0.42, 0.48, p.z + s * 0.8 - 0.16, p.z + s * 0.8 + 0.16, holz, Netz.BRETTER)
			_k(k, p.x + s * 0.7 - 0.05, p.x + s * 0.7 + 0.05, 0, 0.7, p.z - 0.35, p.z + 0.35, holz, Netz.BRETTER)
			for d in [-0.7, 0.7]:
				_k(k, p.x + d - 0.04, p.x + d + 0.04, 0, 0.42, p.z + s * 0.8 - 0.14, p.z + s * 0.8 + 0.14, holz, Netz.BRETTER)
		k.rolle(p + Vector3(0.2, 0.78, 0), 0.06, 0.06, 0.18, Color(0.8, 0.6, 0.3), Netz.GLATT, Netz.LACK, 6)
		n.fest_duenn(p + Vector3(0, 0.4, 0), Vector3(1.8, 0.8, 1.9))
	for i in 6:
		var w := TAU * i / 6.0 + 0.4
		if i % 3 == 0:
			n.basis = t * Transform3D(Basis(), Vector3(cos(w) * 11.5, -0.13, sin(w) * 11.5))
			n.klein.basis = n.basis
			Moebel.laterne(n, 0.0)
		else:
			n.basis = t
			n.klein.basis = t
			Baum.pflanze(n, Vector3(cos(w) * 12.0, 0, sin(w) * 12.0), rng.randf_range(5.0, 7.0), rng)
	n.basis = t
	n.klein.basis = t
	for i in 3:
		n.ding("kiste", Vector3(5.5 + i * 0.8, 0.35, 6.5), rng.randf_range(-0.2, 0.2))
	Haus.fass(n, Vector3(4.6, 0, 6.6))
