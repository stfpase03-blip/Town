extends RefCounted
## Die Haeuser im Reichenviertel. Jedes in eigenen Koordinaten: Ursprung = Mitte des Hauses am Boden,
## +z = Aussicht (zur Stadt, Pool), -z = Vorfahrt mit der Haustuer.

const Netz := preload("res://bau/netz.gd")
const Schrift := preload("res://bau/schrift.gd")
const Kram := preload("res://stadt/siedlung_kram.gd")
const Innen := preload("res://stadt/innen.gd")
const Wohnblock := preload("res://stadt/wohnblock.gd")
const Garten := preload("res://stadt/wohngarten.gd")
const VI := preload("res://stadt/villa_innen.gd")

const WEISS := Color(0.93, 0.92, 0.89)
const CREME := Color(0.9, 0.83, 0.7)
const DUNKEL := Color(0.17, 0.17, 0.18)
const HOLZ := Color(0.56, 0.38, 0.23)
const STEIN := Color(0.72, 0.67, 0.58)
const GOLD := Color(0.85, 0.66, 0.26)
const LICHT := Color(1.0, 0.86, 0.6)
const ZIEGEL := Color(0.72, 0.36, 0.22)


static func _k(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	Kram._k(n, x0, x1, y0, y1, z0, z1, farbe, schicht, art)


## Wand i (0 = Aussicht, 1 = +x, 2 = Vorfahrt, 3 = -x) in Wand-Koordinaten, y ab y0. Zurueck: Laenge
static func _wand(n: RefCounted, T: Transform3D, x0: float, z0: float, x1: float, z1: float, y0: float, i: int) -> float:
	var ecken := [Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y0, z0), Vector3(x0, y0, z0)]
	var a: Vector3 = ecken[i]
	var d: Vector3 = ecken[(i + 1) % 4] - a
	var x := d.normalized()
	Kram.setze(n, T * Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), a))
	return d.length()


static func _platte(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z: float, f: Color, schicht: int, art := Netz.MATT) -> void:
	if x1 - x0 > 0.01 and y1 - y0 > 0.01:
		n.platte(Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z), f, schicht, art)


## Ein Geschoss als Kiste. glas = je Wand eine Liste von Fensterfronten [Anfang, Ende] (0..1) oder [].
static func geschoss(n: RefCounted, x0: float, x1: float, z0: float, z1: float, y: float, hoch: float, farbe: Color, glas: Array, rng: RandomNumberGenerator, schicht := Netz.PUTZ, rahmen := DUNKEL, unten := 0.1) -> void:
	var T: Transform3D = n.basis
	for i in 4:
		var L := _wand(n, T, x0, z0, x1, z1, y, i)
		var von := 0.0
		for g: Array in glas[i]:
			var a: float = g[0] * L
			var b: float = g[1] * L
			_platte(n, von, a, 0.0, hoch, 0.0, farbe, schicht)
			_front(n, a, b, unten, hoch - 0.3, rahmen, rng)
			_platte(n, a, b, 0.0, unten, 0.0, farbe, schicht)
			_platte(n, a, b, hoch - 0.3, hoch, 0.0, farbe, schicht)
			von = b
		_platte(n, von, L, 0.0, hoch, 0.0, farbe, schicht)
	Kram.setze(n, T)
	n.fest_kiste(Vector3((x0 + x1) * 0.5, y + hoch * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, hoch, z1 - z0))


## Begehbares Geschoss e eines Hauses aus villa_innen.gd (PLAN): Waende mit Loechern, fester Mantel, innen leer
static func hohl(n: RefCounted, plan: String, e: int, s: float, farbe: Color, rng: RandomNumberGenerator, schicht := Netz.PUTZ, rahmen := DUNKEL) -> void:
	var T: Transform3D = n.basis
	var g: Dictionary = VI.PLAN[plan].etagen[e]
	var bogen: bool = VI.PLAN[plan].has("bogen")
	var x0: float = g.x0 if s > 0.0 else -g.x1
	var x1: float = g.x1 if s > 0.0 else -g.x0
	var hoch: float = g.hoch
	if not Innen.BEGEHBAR:
		_geschlossen(n, plan, e, s, farbe, rng, schicht, rahmen)
		return
	for i in 4:
		var L := _wand(n, T, x0, g.z0, x1, g.z1, g.y, i)
		var liste := VI.loecher(plan, e, i, s)
		for t: Array in Innen.stuecke(0.0, L, 0.0, hoch, liste.map(func(l): return [l[0], l[1], l[3], l[4]])):
			_platte(n, t[0], t[1], t[2], t[3], 0.0, farbe, schicht)
		for l: Array in liste:
			var tuer_: bool = l[2] in [VI.SCHIEBE, VI.TUER]
			if not tuer_ and not bogen:
				_front(n, l[0], l[1], l[3], l[4], rahmen, rng)
			_laibung(n, l[0], l[1], l[3], l[4], 0.0 if tuer_ or bogen else -0.2, farbe if bogen and not tuer_ else rahmen)
			if l[2] == VI.TUER:
				# Anschlag vor dem Blatt: kein heller Spalt ringsum
				for q: Array in [[l[0], l[0] + 0.05, l[3], l[4]], [l[1] - 0.05, l[1], l[3], l[4]], [l[0] + 0.05, l[1] - 0.05, l[4] - 0.05, l[4]]]:
					_k(n, q[0], q[1], q[2], q[3], -0.028, -0.006, rahmen, Netz.GLATT)
		for t: Array in Innen.stuecke(0.0, L, 0.0, hoch, liste.filter(func(l): return l[2] in [VI.SCHIEBE, VI.TUER]).map(func(l): return [l[0], l[1], 0.0, l[4]])):
			if t[1] - t[0] > 0.01:
				n.fest_kiste(Vector3((t[0] + t[1]) * 0.5, (t[2] + t[3]) * 0.5, -VI.DICK * 0.5), Vector3(t[1] - t[0], t[3] - t[2], VI.DICK))
	Kram.setze(n, T)
	var boden: float = g.boden
	for r: Rect2 in VI.ohne(Rect2(x0, g.z0, x1 - x0, g.z1 - g.z0), VI.boden_loch(plan, e, s)):
		n.fest_kiste(Vector3(r.get_center().x, g.y + (boden - 0.3) * 0.5, r.get_center().y), Vector3(r.size.x, boden + 0.3, r.size.y))
		if e > 0:
			n.platte(Vector3(r.position.x, g.y, r.position.y), Vector3(r.end.x, g.y, r.position.y), Vector3(r.end.x, g.y, r.end.y), Vector3(r.position.x, g.y, r.end.y), farbe, Netz.PUTZ)


## Dasselbe Geschoss von aussen gleich, aber fest: alle Glasfronten und Schiebetueren zeigen gerechnete Raeume
static func _geschlossen(n: RefCounted, plan: String, e: int, s: float, farbe: Color, rng: RandomNumberGenerator, schicht: int, rahmen: Color) -> void:
	var T: Transform3D = n.basis
	var g: Dictionary = VI.PLAN[plan].etagen[e]
	var bogen: bool = VI.PLAN[plan].has("bogen")
	var x0: float = g.x0 if s > 0.0 else -g.x1
	var x1: float = g.x1 if s > 0.0 else -g.x0
	var hoch: float = g.hoch
	var y: float = g.y
	for i in 4:
		var L := _wand(n, T, x0, g.z0, x1, g.z1, y, i)
		# die Haustuer sitzt vor der Wand (_tueren), Bogenfenster malt spanisch() darauf
		var liste := VI.loecher(plan, e, i, s).filter(func(l): return l[2] == VI.SCHIEBE or l[2] != VI.TUER and not bogen)
		for t: Array in Innen.stuecke(0.0, L, 0.0, hoch, liste.map(func(l): return [l[0], l[1], l[3], l[4]])):
			_platte(n, t[0], t[1], t[2], t[3], 0.0, farbe, schicht)
		for l: Array in liste:
			var stand := rng.state
			_front(n, l[0], l[1], l[3], l[4], rahmen, rng)
			if l[2] == VI.SCHIEBE:
				rng.state = stand           # der Rest der Stadt bleibt gleich
	Kram.setze(n, T)
	n.fest_kiste(Vector3((x0 + x1) * 0.5, y + hoch * 0.5, (g.z0 + g.z1) * 0.5), Vector3(x1 - x0, hoch, g.z1 - g.z0))
	if e > 0:
		n.platte(Vector3(x0, y, g.z0), Vector3(x1, y, g.z0), Vector3(x1, y, g.z1), Vector3(x0, y, g.z1), farbe, Netz.PUTZ)


## Was hinter die Tueren gehoert: begehbar fuer kern/haeuser.gd merken, sonst die Haustuer geschlossen davor
static func _tueren(n: RefCounted, innen: String, s: float) -> void:
	if Innen.BEGEHBAR:
		n.tueren.append([n.basis, innen, s])
		return
	for t: Array in VI.tueren(innen, s):
		if t[3] == VI.TUER:
			Innen.zu(n, t[0] * Transform3D(Basis(), Vector3(0, 0, 0.13)), func(): VI.blatt(innen, t[1], t[2], VI.TUER, n))


## Seiten einer Oeffnung von der Tiefe t bis zur Innenwand
static func _laibung(n: RefCounted, a: float, b: float, y0: float, y1: float, t: float, f: Color) -> void:
	var u := -VI.DICK
	n.platte(Vector3(a, y0, t), Vector3(b, y0, t), Vector3(b, y0, u), Vector3(a, y0, u), f, Netz.GLATT)
	n.platte(Vector3(a, y1, u), Vector3(b, y1, u), Vector3(b, y1, t), Vector3(a, y1, t), f, Netz.GLATT)
	n.platte(Vector3(a, y0, t), Vector3(a, y0, u), Vector3(a, y1, u), Vector3(a, y1, t), f, Netz.GLATT)
	n.platte(Vector3(b, y0, u), Vector3(b, y0, t), Vector3(b, y1, t), Vector3(b, y1, u), f, Netz.GLATT)


## Vor einer echten Haustuer: Podest und Lichtstreifen; die Tuer selbst haengt kern/haeuser.gd ein
static func eingang(n: RefCounted, x: float, z: float, podest := STEIN) -> void:
	var alt := Kram.ein(n, Vector3(x, 0, z), PI)
	_k(n, -1.08, -0.9, 0.12, 3.0, 0.0, 0.1, LICHT, Netz.GLATT, Netz.LEUCHT)
	_k(n, -2.2, 2.2, 0.0, 0.12, 0.0, 2.2, podest, Netz.BETON)
	n.fest_kiste(Vector3(0, 0.06, 1.1), Vector3(4.4, 0.12, 2.2))
	Kram.setze(n, alt)
	n.platz("handy", Vector3(x - 1.6, 0.12, z - 1.5), PI)


## Glasfront von a bis b, etwas zurueckgesetzt, mit schmalen Pfosten (der Raum dahinter kommt vom Shader)
static func _front(n: RefCounted, a: float, b: float, y0: float, y1: float, rahmen: Color, rng: RandomNumberGenerator) -> void:
	var t := -0.2
	var alt: Transform3D = n.basis
	n.basis = alt * Transform3D(Basis(), Vector3(a, 0, 0))
	n.scheibe(0.0, b - a, y0, y1, t, rng.randf())
	n.basis = alt
	n.platte(Vector3(a, y0, 0), Vector3(b, y0, 0), Vector3(b, y0, t), Vector3(a, y0, t), rahmen, Netz.GLATT)
	n.platte(Vector3(a, y1, t), Vector3(b, y1, t), Vector3(b, y1, 0), Vector3(a, y1, 0), rahmen, Netz.GLATT)
	n.platte(Vector3(a, y0, 0), Vector3(a, y0, t), Vector3(a, y1, t), Vector3(a, y1, 0), rahmen, Netz.GLATT)
	n.platte(Vector3(b, y0, t), Vector3(b, y0, 0), Vector3(b, y1, 0), Vector3(b, y1, t), rahmen, Netz.GLATT)
	var zahl := maxi(1, int(floorf((b - a) / 3.5 + 0.5)))
	var o: RefCounted = n.fuer_mittel()
	for i in range(0, zahl + 1):
		var x := lerpf(a + 0.04, b - 0.04, float(i) / zahl)
		_k(o, x - 0.04, x + 0.04, y0, y1, t - 0.02, t + 0.09, rahmen)


## Flachdach mit Ueberstand; ueber = [vorn, rechts, hinten, links]
static func dach(n: RefCounted, x0: float, x1: float, z0: float, z1: float, y: float, farbe: Color, ueber: Array, dick := 0.36, loch := []) -> void:
	if not Innen.BEGEHBAR:
		loch = []
	var a := x0 - float(ueber[3])
	var b := x1 + float(ueber[1])
	var c := z0 - float(ueber[2])
	var d := z1 + float(ueber[0])
	if loch.is_empty():
		_k(n, a, b, y, y + dick, c, d, farbe, Netz.GLATT)
		n.fest_kiste(Vector3((a + b) * 0.5, y + dick * 0.5, (c + d) * 0.5), Vector3(b - a, dick, d - c))
	else:
		# Treppe geht hindurch: Raender, Ober- und Unterseite in Stuecken
		var o := y + dick
		n.platte(Vector3(a, y, d), Vector3(b, y, d), Vector3(b, o, d), Vector3(a, o, d), farbe)
		n.platte(Vector3(b, y, c), Vector3(a, y, c), Vector3(a, o, c), Vector3(b, o, c), farbe)
		n.platte(Vector3(a, y, c), Vector3(a, y, d), Vector3(a, o, d), Vector3(a, o, c), farbe)
		n.platte(Vector3(b, y, d), Vector3(b, y, c), Vector3(b, o, c), Vector3(b, o, d), farbe)
		for r: Rect2 in VI.ohne(Rect2(a, c, b - a, d - c), loch):
			var p := r.position
			var q := r.end
			n.platte(Vector3(p.x, o, q.y), Vector3(q.x, o, q.y), Vector3(q.x, o, p.y), Vector3(p.x, o, p.y), farbe)
			n.platte(Vector3(p.x, y, p.y), Vector3(q.x, y, p.y), Vector3(q.x, y, q.y), Vector3(p.x, y, q.y), farbe)
			n.fest_kiste(Vector3(r.get_center().x, y + dick * 0.5, r.get_center().y), Vector3(r.size.x, dick, r.size.y))
	n.fest_huelle(Vector3((a + b) * 0.5, y + dick * 0.5, (c + d) * 0.5), Vector3(b - a, dick, d - c))
	# Kies in der Mitte
	for r: Rect2 in VI.ohne(Rect2(a + 0.5, c + 0.5, b - a - 1.0, d - c - 1.0), loch):
		var k := y + dick + 0.05
		n.platte(Vector3(r.position.x, k, r.end.y), Vector3(r.end.x, k, r.end.y), Vector3(r.end.x, k, r.position.y), Vector3(r.position.x, k, r.position.y), Color(0.6, 0.58, 0.54), Netz.KIES)


## Lichtband unter einer Kante, entlang x
static func band(n: RefCounted, x0: float, x1: float, y: float, z: float, farbe := LICHT) -> void:
	n.kiste(Vector3((x0 + x1) * 0.5, y, z), Vector3(x1 - x0, 0.05, 0.05), farbe, Netz.GLATT, Netz.LEUCHT, 0.0)


## Gelaender aus duennem Stahl von a nach b (Fusspunkte)
static func gelaender(n: RefCounted, a: Vector3, b: Vector3, hoch := 1.05, farbe := Color(0.75, 0.76, 0.78)) -> void:
	var d := b - a
	var L := d.length()
	var x := d / L
	var alt := Kram.ein(n, a, atan2(-x.z, x.x))
	var o: RefCounted = n.fuer_mittel()
	_k(o, 0.0, L, hoch - 0.05, hoch, -0.03, 0.03, farbe, Netz.GLATT, Netz.METALL)
	for y in [0.3, 0.55, 0.8]:
		_k(n.fuer_klein(), 0.0, L, y * hoch - 0.01, y * hoch + 0.01, -0.01, 0.01, farbe, Netz.GLATT, Netz.METALL)
	var zahl := maxi(1, roundi(L / 2.0))
	for i in zahl + 1:
		var q := lerpf(0.03, L - 0.03, float(i) / zahl)
		_k(o, q - 0.02, q + 0.02, 0.0, hoch, -0.03, 0.03, farbe, Netz.GLATT, Netz.METALL)
	n.fest_duenn(Vector3(L * 0.5, hoch * 0.5, 0), Vector3(L, hoch, 0.1))
	Kram.setze(n, alt)


## Haustuer auf der Vorfahrt-Seite bei x, Wand bei z: hoch, Holz, Lichtstreifen, Podest
static func tuer(n: RefCounted, x: float, z: float, farbe := HOLZ, podest := STEIN) -> void:
	var alt := Kram.ein(n, Vector3(x, 0, z), PI)
	_k(n, -0.85, 0.85, 0.12, 3.0, 0.0, 0.08, farbe, Netz.BRETTER)
	_k(n, -1.05, -0.88, 0.12, 3.0, 0.0, 0.1, LICHT, Netz.GLATT, Netz.LEUCHT)
	_k(n.fuer_klein(), 0.6, 0.66, 0.7, 2.3, 0.08, 0.16, Color(0.8, 0.8, 0.82), Netz.GLATT, Netz.METALL)
	_k(n, -2.2, 2.2, 0.0, 0.12, 0.0, 2.2, podest, Netz.BETON)
	n.fest_kiste(Vector3(0, 0.06, 1.1), Vector3(4.4, 0.12, 2.2))
	Kram.setze(n, alt)
	n.platz("handy", Vector3(x - 1.6, 0.12, z - 1.5), PI)


## Holzlamellen vor einer Wand (0 = Aussicht, 2 = Vorfahrt) von x0 bis x1
static func lamellen(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z: float, farbe := HOLZ) -> void:
	_k(n, x0, x1, y0, y1, z - 0.05, z + 0.05, farbe.darkened(0.35), Netz.BRETTER)
	var x := x0 + 0.1
	var o: RefCounted = n.fuer_mittel()
	while x < x1 - 0.08:
		_k(o, x, x + 0.13, y0 + 0.02, y1 - 0.02, z - 0.1, z + 0.1, farbe.lightened(0.05 * (int(x * 7.0) % 3)), Netz.BRETTER)
		x += 0.26


# ---------------------------------------------------------------- 1: weisse Wuerfel, der obere schwebt vor

static func kubus(n: RefCounted, rng: RandomNumberGenerator, s := 1.0, unten := STEIN, oben := WEISS, innen := "villa_kubus") -> void:
	var T: Transform3D = n.basis
	var f := func(a: float, b: float) -> Array: return [a, b] if s > 0.0 else [-b, -a]
	var x: Array = f.call(-13.0, 8.0)
	hohl(n, "kubus", 0, s, unten, rng, Netz.STEINE)
	dach(n, x[0], x[1], -5.5, 5.0, 3.5, oben, [0.6, 0.6, 0.6, 0.6], 0.36, VI.boden_loch("kubus", 1, s))
	var u: Array = f.call(-4.0, 14.0)
	hohl(n, "kubus", 1, s, oben, rng)
	_k(n, u[0], u[1], 3.6, 3.88, 5.7, 8.5, oben, Netz.PUTZ)
	dach(n, u[0], u[1], -4.0, 8.5, 7.16, oben, [0.9, 0.5, 0.3, 0.5])
	band(n, u[0] + 0.3, u[1] - 0.3, 3.56, 8.2)
	# zwei schlanke Stuetzen unter dem schwebenden Teil
	for q in [[13.4, 7.9], [13.4, -3.4], [3.0, 7.9]]:
		n.rolle(Vector3(q[0] * s, 0, q[1]), 0.13, 0.13, 3.7, DUNKEL, Netz.GLATT, Netz.METALL, 8)
		n.fest_duenn(Vector3(q[0] * s, 1.85, q[1]), Vector3(0.26, 3.7, 0.26))
	# Dachterrasse
	var t: Array = f.call(-13.4, -4.2)
	gelaender(n, Vector3(t[0], 3.9, 5.4), Vector3(t[1], 3.9, 5.4))
	gelaender(n, Vector3(-13.4 * s, 3.9, -5.9), Vector3(-13.4 * s, 3.9, 5.4))
	Garten._schirm(n, Vector3(-9.0 * s, 3.9, 0.5), 1.7, Color(0.9, 0.86, 0.78))
	for q in [-10.6, -7.4]:
		Garten.sitz(n, Vector3(q * s, 3.92, 0.5), PI * 0.5 if q * s < -9.0 * s else -PI * 0.5, 0.8, HOLZ)
	var l: Array = f.call(-12.0, -6.0)
	lamellen(n, l[0], l[1], 0.0, 3.5, -5.6)
	eingang(n, 0.0, -5.5)
	_tueren(n, innen, s)
	Kram.setze(n, T)


# ---------------------------------------------------------------- 2: langer Glaspavillon mit Kamin

static func pavillon(n: RefCounted, rng: RandomNumberGenerator, s := 1.0, innen := "villa_glas") -> void:
	var T: Transform3D = n.basis
	hohl(n, "pavillon", 0, s, HOLZ, rng, Netz.BRETTER)
	dach(n, -14.0, 14.0, -5.0, 5.0, 3.5, WEISS, [2.6, 1.8, 1.2, 1.8], 0.42, VI.boden_loch("pavillon", 1, s))
	band(n, -15.0, 15.0, 3.46, 7.2)
	for i in 5:
		var x := -14.6 + i * 7.3
		_k(n, x - 0.09, x + 0.09, 0.0, 3.5, 6.9, 7.08, DUNKEL, Netz.GLATT, Netz.METALL)
		n.fest_duenn(Vector3(x, 1.75, 7.0), Vector3(0.18, 3.5, 0.18))
	# Kamin aus Naturstein, quer durch das Dach
	_k(n, 5.0 * s - 1.1, 5.0 * s + 1.1, 0.0, 6.4, -6.2, -4.8, Color(0.62, 0.55, 0.46), Netz.STEINE)
	n.fest_kiste(Vector3(5.0 * s, 3.2, -5.5), Vector3(2.2, 6.4, 1.4))
	# aufgesetztes Schlafzimmer
	var a := -11.0 if s > 0.0 else 1.0
	hohl(n, "pavillon", 1, s, DUNKEL, rng, Netz.BLECH)
	dach(n, a, a + 10.0, -4.2, 3.4, 7.0, DUNKEL, [1.4, 0.5, 0.4, 0.5], 0.3)
	gelaender(n, Vector3(a - 0.4, 3.98, 6.6), Vector3(a + 10.4, 3.98, 6.6))
	eingang(n, -1.6 * s, -5.0)
	_tueren(n, innen, s)
	Kram.setze(n, T)


# ---------------------------------------------------------------- 3: dunkler Beton, drei verschobene Riegel

static func riegel(n: RefCounted, rng: RandomNumberGenerator, s := 1.0, ton := DUNKEL) -> void:
	var T: Transform3D = n.basis
	var f := func(a: float, b: float) -> Array: return [a, b] if s > 0.0 else [-b, -a]
	var x: Array = f.call(-12.0, 12.0)
	geschoss(n, x[0], x[1], -5.0, 4.0, 0.0, 3.4, Color(0.55, 0.54, 0.52), [[[0.04, 0.96]], [[0.2, 0.9]], [[0.1, 0.28]], [[0.1, 0.8]]], rng, Netz.BETON)
	dach(n, x[0], x[1], -5.0, 4.0, 3.4, ton, [0.5, 0.5, 0.5, 0.5])
	x = f.call(-14.0, 5.0)
	geschoss(n, x[0], x[1], -4.0, 7.0, 3.76, 3.2, ton, [[[0.03, 0.97]], [[0.5, 0.95]], [[0.08, 0.2], [0.3, 0.42]], [[0.4, 0.95]]], rng, Netz.BETON)
	_k(n, x[0], x[1], 3.5, 3.78, 4.6, 7.0, ton, Netz.BETON)
	band(n, x[0] + 0.3, x[1] - 0.3, 3.46, 6.7, Color(1.0, 0.75, 0.45))
	dach(n, x[0], x[1], -4.0, 7.0, 6.96, Color(0.55, 0.54, 0.52), [0.5, 0.5, 0.4, 0.5])
	x = f.call(-3.0, 13.0)
	geschoss(n, x[0], x[1], -4.5, 4.6, 7.32, 3.2, WEISS, [[[0.04, 0.96]], [[0.1, 0.9]], [[0.2, 0.5]], [[0.3, 0.95]]], rng)
	_k(n, 5.6 if s > 0.0 else -13.0, 13.0 if s > 0.0 else -5.6, 6.98, 7.34, -4.5, 4.6, WEISS, Netz.PUTZ)
	n.fest_kiste(Vector3(9.3 * s, 7.16, 0), Vector3(7.4, 0.34, 9.0))
	dach(n, x[0], x[1], -4.5, 4.6, 10.52, WEISS, [1.2, 0.4, 0.3, 0.4], 0.32)
	for z in [-3.6, 3.7]:
		_k(n, 12.3 * s - 0.15, 12.3 * s + 0.15, 3.7, 7.0, z - 0.15, z + 0.15, ton, Netz.BETON)
		n.fest_duenn(Vector3(12.3 * s, 5.4, z), Vector3(0.3, 3.3, 0.3))
	gelaender(n, Vector3(-14.0 * s if s > 0.0 else 3.2, 7.38, 6.9), Vector3(-3.2 if s > 0.0 else 14.0, 7.38, 6.9))
	tuer(n, 4.0 * s, -5.0, Color(0.1, 0.1, 0.11))
	Kram.setze(n, T)


# ---------------------------------------------------------------- 4: spanische Villa mit Turm und Bogengang

## Walmdach auf dem Rechteck
static func walm(n: RefCounted, x0: float, x1: float, z0: float, z1: float, y: float, hoch: float, farbe: Color, ueber := 0.6) -> void:
	x0 -= ueber
	x1 += ueber
	z0 -= ueber
	z1 += ueber
	var a := Vector3(x0, y, z1)
	var b := Vector3(x1, y, z1)
	var c := Vector3(x1, y, z0)
	var d := Vector3(x0, y, z0)
	var mx := (x0 + x1) * 0.5
	var mz := (z0 + z1) * 0.5
	var e := Vector3(mx, y + hoch, mz)
	var g := e
	var lang := (x1 - x0) - (z1 - z0)
	if lang > 0.0:
		e.x -= lang * 0.5
		g.x += lang * 0.5
	else:
		e.z -= lang * 0.5
		g.z += lang * 0.5
	if lang >= 0.0:
		n.platte(a, b, g, e, farbe, Netz.DACH)
		n.platte(c, d, e, g, farbe, Netz.DACH)
		n.platte(b, c, g, g, farbe, Netz.DACH)
		n.platte(d, a, e, e, farbe, Netz.DACH)
	else:
		n.platte(b, c, g, e, farbe, Netz.DACH)
		n.platte(d, a, e, g, farbe, Netz.DACH)
		n.platte(a, b, e, e, farbe, Netz.DACH)
		n.platte(c, d, g, g, farbe, Netz.DACH)
	n.platte(d, c, b, a, farbe.darkened(0.3), Netz.BRETTER)
	_k(n, x0, x1, y - 0.16, y - 0.02, z0, z1, farbe.darkened(0.45), Netz.BRETTER)
	n.fest_dach([a, b, c, d, e, g, a + Vector3(0, -0.16, 0), b + Vector3(0, -0.16, 0), c + Vector3(0, -0.16, 0), d + Vector3(0, -0.16, 0)])
	n.fest_huelle(Vector3(mx, y - 0.05, mz), Vector3(x1 - x0, 0.3, z1 - z0))


static func _mauer(n: RefCounted, x0: float, x1: float, z0: float, z1: float, hoch: float, farbe: Color, schicht := Netz.PUTZ) -> void:
	_k(n, x0, x1, 0.0, hoch, z0, z1, farbe, schicht)
	n.fest_kiste(Vector3((x0 + x1) * 0.5, hoch * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, hoch, z1 - z0))


## Fenster mit rundem Bogen, Ebene z der Wand (Wand-Koordinaten)
static func bogenfenster(n: RefCounted, x: float, y: float, w: float, h: float, rng: RandomNumberGenerator, rahmen := WEISS) -> void:
	var r := w * 0.5
	var glas := Color(0.14, 0.22, 0.3).lerp(Color(0.75, 0.6, 0.38), 0.5 if rng.randf() < 0.35 else 0.0)
	for t in [[0.13, 0.03, rahmen, Netz.MATT], [0.0, 0.055, glas, Netz.METALL]]:
		var d: float = t[0]
		n.platte(Vector3(x - r - d, y - d, t[1]), Vector3(x + r + d, y - d, t[1]), Vector3(x + r + d, y + h, t[1]), Vector3(x - r - d, y + h, t[1]), t[2], Netz.GLATT, t[3])
		for i in 6:
			var a := PI * i / 6.0
			var b := PI * (i + 1) / 6.0
			var c := Vector3(x, y + h, t[1])
			n.platte(c, c + Vector3(cos(a), sin(a), 0) * (r + d), c + Vector3(cos(b), sin(b), 0) * (r + d), c + Vector3(cos(b), sin(b), 0) * (r + d), t[2], Netz.GLATT, t[3])
	n.merke_scheibe(x - r, x + r, y, y + h + r * 0.7, 0.055)
	var k: RefCounted = n.fuer_klein()
	_k(k, x - 0.025, x + 0.025, y, y + h + r, 0.05, 0.085, rahmen)
	_k(k, x - r, x + r, y + h - 0.03, y + h + 0.03, 0.05, 0.09, rahmen)
	_k(k, x - r - 0.2, x + r + 0.2, y - 0.2, y - 0.1, 0.0, 0.2, rahmen)


## Bogengang entlang x vor der Wand z0 bis z1, zahl Boegen, begehbar darunter
static func arkade(n: RefCounted, x0: float, x1: float, z0: float, z1: float, zahl: int, farbe: Color, dachfarbe := ZIEGEL) -> void:
	var b := (x1 - x0) / zahl
	for i in zahl + 1:
		var x := x0 + i * b
		_k(n, x - 0.24, x + 0.24, 0.0, 2.3, z1 - 0.48, z1, farbe, Netz.PUTZ)
		_k(n.fuer_mittel(), x - 0.31, x + 0.31, 2.2, 2.36, z1 - 0.55, z1 + 0.07, WEISS)
		n.fest_duenn(Vector3(x, 1.7, z1 - 0.24), Vector3(0.48, 3.4, 0.48))
	for i in zahl:
		var m := x0 + (i + 0.5) * b
		var r := b * 0.5 - 0.24
		# Bogen: Wand darueber in Streifen, unten rund
		for k in 6:
			var w0 := PI * k / 6.0
			var w1 := PI * (k + 1) / 6.0
			var p := Vector3(m + cos(w0) * r, 2.36 + sin(w0) * r * 0.8, 0)
			var q := Vector3(m + cos(w1) * r, 2.36 + sin(w1) * r * 0.8, 0)
			for z in [z1, z1 - 0.48]:
				var o := [Vector3(q.x, q.y, z), Vector3(p.x, p.y, z), Vector3(p.x, 3.9, z), Vector3(q.x, 3.9, z)]
				if z == z1:
					n.platte(o[0], o[1], o[2], o[3], farbe, Netz.PUTZ)
				else:
					n.platte(o[1], o[0], o[3], o[2], farbe, Netz.PUTZ)
			n.platte(p + Vector3(0, 0, z1), q + Vector3(0, 0, z1), q + Vector3(0, 0, z1 - 0.48), p + Vector3(0, 0, z1 - 0.48), farbe.darkened(0.15), Netz.PUTZ)
		_k(n, m - b * 0.5 - 0.24, m - b * 0.5 + 0.24, 2.36, 3.9, z1 - 0.47, z1 - 0.01, farbe, Netz.PUTZ)
	_k(n, x1 - 0.24, x1 + 0.24, 2.36, 3.9, z1 - 0.47, z1 - 0.01, farbe, Netz.PUTZ)
	n.fest_kiste(Vector3((x0 + x1) * 0.5, 3.6, z1 - 0.24), Vector3(x1 - x0 + 0.48, 0.6, 0.48))
	# Dach als Pult
	var a := Vector3(x0 - 0.5, 3.9, z1 + 0.4)
	var e := Vector3(x1 + 0.5, 3.9, z1 + 0.4)
	var c := Vector3(x1 + 0.5, 4.9, z0)
	var d := Vector3(x0 - 0.5, 4.9, z0)
	n.platte(a, e, c, d, dachfarbe, Netz.DACH)
	n.platte(Vector3(d.x, 3.88, z0), Vector3(c.x, 3.88, z0), e - Vector3(0, 0.02, 0), a - Vector3(0, 0.02, 0), HOLZ.darkened(0.2), Netz.BRETTER)
	var h := Vector3(x0 - 0.5, 3.9, z0)
	var g := Vector3(x1 + 0.5, 3.9, z0)
	n.platte(h, a, d, d, farbe, Netz.PUTZ)
	n.platte(e, g, c, c, farbe, Netz.PUTZ)
	n.fest_dach([a, e, c, d, Vector3(x0 - 0.5, 3.8, z0), Vector3(x1 + 0.5, 3.8, z0), a - Vector3(0, 0.1, 0), e - Vector3(0, 0.1, 0)])
	n.fest_huelle(Vector3((x0 + x1) * 0.5, 4.1, (z0 + z1 + 0.4) * 0.5), Vector3(x1 - x0 + 1.0, 0.7, z1 - z0 + 0.4))


static func spanisch(n: RefCounted, rng: RandomNumberGenerator, s := 1.0, farbe := CREME, innen := "villa_casa") -> void:
	var T: Transform3D = n.basis
	hohl(n, "spanisch", 0, s, farbe, rng)
	hohl(n, "spanisch", 1, s, farbe, rng)
	walm(n, -8.0, 8.0, -5.5, 4.5, 7.15, 2.4, ZIEGEL)
	# niedriger Fluegel und Turm
	var a := 8.0 * s
	var b := 14.5 * s
	_mauer(n, minf(a, b), maxf(a, b), -4.5, 3.2, 3.8, farbe.lightened(0.05))
	walm(n, minf(a, b) + 0.7, maxf(a, b), -4.5, 3.2, 3.8, 1.7, ZIEGEL)
	var t := -10.2 * s
	_mauer(n, t - 2.2, t + 2.2, -2.8, 1.6, 10.2, farbe.lightened(0.05))
	walm(n, t - 2.2, t + 2.2, -2.8, 1.6, 10.2, 1.9, ZIEGEL, 0.5)
	arkade(n, -7.6, 7.6, 4.5, 7.6, 5, farbe)
	for i in 4:
		var L := _wand(n, T, -8.0, -5.5, 8.0, 4.5, 0.0, i)
		if i % 2 == 0:
			for k in 5:
				var x := 1.7 + k * (L - 3.4) / 4.0
				bogenfenster(n, x, 5.0 if i == 0 else 4.3, 1.1, 1.0 if i == 0 else 1.3, rng)
				if k != 2:
					bogenfenster(n, x, 0.3 if i == 0 else 1.0, 1.4, 1.9 if i == 0 else 1.3, rng)
		else:
			for k in 2:
				bogenfenster(n, L * (0.3 + 0.4 * k), 4.6, 1.1, 1.1, rng)
	for i in 4:
		_wand(n, T, t - 2.2, -2.8, t + 2.2, 1.6, 0.0, i)
		bogenfenster(n, 2.2, 7.9, 1.5, 0.9, rng, HOLZ)
		if i != (1 if s > 0.0 else 3):
			bogenfenster(n, 2.2, 3.6, 0.8, 1.1, rng)
	for i in [0, 2, 1 if s > 0.0 else 3]:
		var L := _wand(n, T, minf(a, b), -4.5, maxf(a, b), 3.2, 0.0, i)
		for k in 2:
			bogenfenster(n, L * (0.27 + 0.46 * k), 0.9, 1.3, 1.2, rng)
	Kram.setze(n, T)
	eingang(n, 0.0, -5.5)
	_tueren(n, innen, s)
	Kram.setze(n, T)


# ---------------------------------------------------------------- 5: Schloss mit Saeulen und Kuppel

static func schloss(n: RefCounted, rng: RandomNumberGenerator) -> void:
	var T: Transform3D = n.basis
	var f := Color(0.94, 0.92, 0.87)
	_mauer(n, -11.0, 11.0, -6.0, 6.0, 9.0, f)
	for s in [-1.0, 1.0]:
		_mauer(n, minf(s * 11.0, s * 21.0), maxf(s * 11.0, s * 21.0), -4.6, 4.6, 7.4, f.darkened(0.02))
		_k(n, minf(s * 11.0, s * 21.4), maxf(s * 11.0, s * 21.4), 7.4, 7.75, -5.0, 5.0, WEISS)
		n.fest_kiste(Vector3(s * 16.2, 7.57, 0), Vector3(10.4, 0.35, 10.0))
		n.fest_huelle(Vector3(s * 16.2, 7.57, 0), Vector3(10.4, 0.35, 10.0))
		_balustrade(n, Vector3(s * 11.2, 7.75, 4.8), Vector3(s * 21.2, 7.75, 4.8))
		_balustrade(n, Vector3(s * 11.2, 7.75, -4.8), Vector3(s * 21.2, 7.75, -4.8))
		_balustrade(n, Vector3(s * 21.2, 7.75, -4.6), Vector3(s * 21.2, 7.75, 4.6))
	_k(n, -11.5, 11.5, 9.0, 9.4, -6.5, 6.5, WEISS)
	n.fest_kiste(Vector3(0, 9.2, 0), Vector3(23.0, 0.4, 13.0))
	n.fest_huelle(Vector3(0, 9.2, 0), Vector3(23.0, 0.4, 13.0))
	for z in [-6.2, 6.2]:
		_balustrade(n, Vector3(-11.2, 9.4, z), Vector3(11.2, 9.4, z))
	for x in [-11.2, 11.2]:
		_balustrade(n, Vector3(x, 9.4, -6.0), Vector3(x, 9.4, 6.0))
	# Kuppel
	n.rolle(Vector3(0, 9.4, 0), 4.0, 4.0, 2.2, f, Netz.PUTZ, Netz.MATT, 12, Basis(), false)
	n.kugel(Vector3(0, 11.6, 0), Vector3(4.1, 3.4, 4.1), Color(0.35, 0.52, 0.47), Netz.BLECH, Netz.MATT, 12, 6, 0.0)
	n.rolle(Vector3(0, 14.9, 0), 0.5, 0.35, 0.9, GOLD, Netz.GLATT, Netz.METALL, 8)
	n.rolle(Vector3(0, 15.8, 0), 0.18, 0.0, 1.6, GOLD, Netz.GLATT, Netz.METALL, 6)
	n.fest_kiste(Vector3(0, 11.4, 0), Vector3(5.9, 4.0, 5.9))
	n.fest_kiste(Vector3(0, 13.5, 0), Vector3(3.6, 1.9, 3.6))
	for i in 8:
		var w := TAU * i / 8.0
		n.kiste(Vector3(cos(w) * 3.98, 10.5, sin(w) * 3.98), Vector3(0.1, 1.4, 0.8), Color(0.2, 0.28, 0.36), Netz.GLATT, Netz.METALL, 0.0, -w)
	# Fenster in Reihen
	for i in [0, 2]:
		var L := _wand(n, T, -11.0, -6.0, 11.0, 6.0, 0.0, i)
		for k in 7:
			var x := 1.7 + k * (L - 3.4) / 6.0
			if absf(x - L * 0.5) > 0.5 or i == 0:
				bogenfenster(n, x, 0.9, 1.5, 2.2, rng)
			Wohnblock._fenster(n, x, 5.5, 0.0, 1.4, 2.0, rng)
		_zierband(n, L, 4.7)
		for s in [-1.0, 1.0]:
			L = _wand(n, T, minf(s * 11.0, s * 21.0), -4.6, maxf(s * 11.0, s * 21.0), 4.6, 0.0, i)
			for k in 3:
				var x := 1.9 + k * (L - 3.8) / 2.0
				bogenfenster(n, x, 0.9, 1.5, 1.9, rng)
				Wohnblock._fenster(n, x, 4.7, 0.0, 1.3, 1.7, rng)
			_zierband(n, L, 4.0)
	for i in [1, 3]:
		var L := _wand(n, T, -21.0, -4.6, 21.0, 4.6, 0.0, i)
		for k in 3:
			var x := 1.6 + k * (L - 3.2) / 2.0
			bogenfenster(n, x, 0.9, 1.4, 1.9, rng)
			Wohnblock._fenster(n, x, 4.7, 0.0, 1.3, 1.7, rng)
	# Saeulen mit Giebel auf beiden Seiten
	for seite in [0.0, PI]:
		Kram.setze(n, T * Transform3D(Basis(Vector3.UP, seite), Vector3.ZERO))
		for i in 6:
			var x := -6.25 + i * 2.5
			n.rolle(Vector3(x, 0.5, 9.0), 0.42, 0.36, 7.6, WEISS, Netz.GLATT, Netz.MATT, 10, Basis(), false)
			for y in [0.45, 7.95]:
				_k(n, x - 0.52, x + 0.52, y, y + 0.35, 8.48, 9.52, GOLD if y > 1.0 else WEISS, Netz.GLATT, Netz.METALL if y > 1.0 else Netz.MATT)
			n.fest_duenn(Vector3(x, 4.2, 9.0), Vector3(0.8, 7.8, 0.8))
		_k(n, -7.4, 7.4, 8.3, 9.1, 6.0, 9.8, WEISS)
		n.fest_kiste(Vector3(0, 8.7, 7.9), Vector3(14.8, 0.8, 3.8))
		n.fest_huelle(Vector3(0, 8.7, 7.9), Vector3(14.8, 0.8, 3.8))
		var a := Vector3(-7.4, 9.14, 9.8)
		var b := Vector3(7.4, 9.14, 9.8)
		var c := Vector3(0, 11.4, 9.8)
		var zu := Vector3(0, 0, -3.4)
		n.platte(a, b, c, c, f, Netz.PUTZ)
		n.platte(b + Vector3(0.3, 0, 0), b + zu + Vector3(0.3, 0, 0), c + zu, c, Color(0.45, 0.5, 0.52), Netz.DACH)
		n.platte(a + zu - Vector3(0.3, 0, 0), a - Vector3(0.3, 0, 0), c, c + zu, Color(0.45, 0.5, 0.52), Netz.DACH)
		n.fest_dach([a, b, c, a + zu, b + zu, c + zu])
		n.rolle(Vector3(0, 9.95, 9.82), 0.55, 0.55, 0.1, GOLD, Netz.GLATT, Netz.METALL, 10, Basis(Vector3.RIGHT, PI * 0.5))
		# breite Freitreppe
		for i in 3:
			_k(n, -8.2 - i * 0.4, 8.2 + i * 0.4, 0.0 - i * 0.001, 0.48 - i * 0.16, 6.0, 9.9 + i * 0.4, STEIN.lightened(0.15), Netz.BETON)
			n.fest_kiste(Vector3(0, 0.24 - i * 0.08, 7.95 + i * 0.2), Vector3(16.4 + i * 0.8, 0.48 - i * 0.16, 3.9 + i * 0.4))
		for s in [-1.0, 1.0]:
			loewe(n, Vector3(s * 9.8, 0, 9.6))
	Kram.setze(n, T)
	var alt := Kram.ein(n, Vector3(0, 0.36, 0))
	tuer(n, 0.0, -6.0, Color(0.3, 0.14, 0.08), WEISS)
	Kram.setze(n, alt)
	n.platz("sekt", Vector3(-3.0, 0.48, 7.6), 0.4)
	n.platz("sekt", Vector3(-2.2, 0.48, 8.4), PI + 0.4)


static func _zierband(n: RefCounted, L: float, y: float) -> void:
	_k(n, 0.0, L, y, y + 0.22, 0.0, 0.14, WEISS)


static func _balustrade(n: RefCounted, a: Vector3, b: Vector3) -> void:
	var L := a.distance_to(b)
	var x := (b - a) / L
	var alt := Kram.ein(n, a, atan2(-x.z, x.x))
	_k(n, 0.0, L, 0.8, 0.95, -0.14, 0.14, WEISS)
	_k(n, 0.0, L, 0.0, 0.12, -0.14, 0.14, WEISS)
	var o: RefCounted = n.fuer_mittel()
	var zahl := roundi(L / 0.7)
	for i in zahl:
		o.rolle(Vector3((i + 0.5) * L / zahl, 0.12, 0), 0.11, 0.06, 0.68, WEISS, Netz.GLATT, Netz.MATT, 5, Basis(), false)
	n.fest_duenn(Vector3(L * 0.5, 0.48, 0), Vector3(L, 0.95, 0.28))
	Kram.setze(n, alt)


## Sitzender Loewe aus Gold auf einem Sockel
static func loewe(n: RefCounted, p: Vector3) -> void:
	_k(n, p.x - 0.5, p.x + 0.5, p.y, p.y + 1.1, p.z - 0.75, p.z + 0.75, WEISS, Netz.BETON)
	n.fest_kiste(p + Vector3(0, 1.1, 0), Vector3(1.0, 2.2, 1.5))
	var o: RefCounted = n.fuer_mittel()
	var g := func(q: Vector3, r: Vector3) -> void:
		o.kugel(p + Vector3(0, 1.1, 0) + q, r, GOLD, Netz.GLATT, Netz.METALL, 8, 5)
	g.call(Vector3(0, 0.38, -0.25), Vector3(0.3, 0.38, 0.42))
	g.call(Vector3(0, 0.66, 0.08), Vector3(0.27, 0.45, 0.28))
	g.call(Vector3(0, 1.1, 0.16), Vector3(0.36, 0.36, 0.28))       # Maehne
	g.call(Vector3(0, 1.12, 0.36), Vector3(0.2, 0.22, 0.2))
	g.call(Vector3(0, 1.05, 0.54), Vector3(0.11, 0.09, 0.12))
	for s in [-1.0, 1.0]:
		o.rolle(p + Vector3(s * 0.17, 1.1, 0.34), 0.09, 0.08, 0.6, GOLD, Netz.GLATT, Netz.METALL, 6)
		g.call(Vector3(s * 0.17, 0.06, 0.45), Vector3(0.1, 0.07, 0.15))
		g.call(Vector3(s * 0.26, 0.15, -0.1), Vector3(0.14, 0.15, 0.34))


# ---------------------------------------------------------------- 6: runde Villa, drei Scheiben

## Runde Wand aus ebenen Stuecken: glas = von welchem bis zu welchem Stueck Fenster sind (0 = Aussicht)
static func rund(n: RefCounted, r: float, y: float, hoch: float, farbe: Color, glas: Vector2i, rng: RandomNumberGenerator, zahl := 20) -> void:
	var T: Transform3D = n.basis
	var ecken := []
	for i in zahl:
		var w := TAU * (i - 0.5) / zahl
		var a := Vector3(sin(w) * r, y, cos(w) * r)
		ecken.append(a)
		ecken.append(a + Vector3(0, hoch, 0))
	for i in zahl:
		var a: Vector3 = ecken[i * 2]
		var b: Vector3 = ecken[(i * 2 + 2) % ecken.size()]
		var x := (b - a).normalized()
		Kram.setze(n, T * Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), a))
		var L := a.distance_to(b)
		var k := i if i <= zahl / 2 else i - zahl
		if k >= glas.x and k <= glas.y:
			_platte(n, 0.0, L, 0.0, 0.1, 0.0, farbe, Netz.PUTZ)
			_platte(n, 0.0, L, hoch - 0.3, hoch, 0.0, farbe, Netz.PUTZ)
			n.scheibe(0.0, L, 0.1, hoch - 0.3, -0.02, 0.37 + 0.1 * float(int(y) % 5))
			_k(n.fuer_mittel(), -0.05, 0.05, 0.1, hoch - 0.3, -0.06, 0.06, DUNKEL)
		else:
			_platte(n, 0.0, L, 0.0, hoch, 0.0, farbe, Netz.PUTZ)
	Kram.setze(n, T)
	n.fest_dach(ecken)


## Runde Platte mit glattem Rand
static func scheibe(n: RefCounted, m: Vector3, r: float, dick: float, farbe: Color, oben := Color(0.6, 0.58, 0.54), zahl := 28) -> void:
	var fest := []
	var i0: int = n.v.size()
	for i in zahl + 1:
		var w := TAU * i / zahl
		var d := Vector3(sin(w), 0, cos(w))
		n._p(m + d * r, d, farbe, Netz.GLATT, Netz.MATT)
		n._p(m + d * r + Vector3(0, dick, 0), d, farbe, Netz.GLATT, Netz.MATT)
		if i < zahl:
			var e := Vector3(sin(TAU * (i + 1) / zahl), 0, cos(TAU * (i + 1) / zahl))
			if i % 2 == 0:
				fest.append(m + d * r)
				fest.append(m + d * r + Vector3(0, dick, 0))
	for i in zahl:
		n.viereck(i0 + i * 2, i0 + i * 2 + 2, i0 + i * 2 + 3, i0 + i * 2 + 1)
	for ende in 2:
		var y := Vector3(0, dick * ende, 0)
		var nor := Vector3.UP if ende else Vector3.DOWN
		var f := oben if ende else farbe.darkened(0.15)
		var c: int = n._p(m + y, nor, f, Netz.KIES if ende else Netz.GLATT, Netz.MATT)
		for i in zahl + 1:
			var w := TAU * i / zahl
			n._p(m + y + Vector3(sin(w), 0, cos(w)) * r, nor, f, Netz.KIES if ende else Netz.GLATT, Netz.MATT)
		for i in zahl:
			n.tri(c, c + 1 + i, c + 2 + i)
	n.fest_dach(fest)
	n.fest_huelle(m + Vector3(0, dick * 0.5, 0), Vector3(r * 1.6, dick, r * 1.6))


static func rundhaus(n: RefCounted, rng: RandomNumberGenerator) -> void:
	var T: Transform3D = n.basis
	rund(n, 8.0, 0.0, 3.4, WEISS, Vector2i(-6, 6), rng)
	scheibe(n, Vector3(0, 3.4, 0), 9.6, 0.4, WEISS, STEIN)
	var alt := Kram.ein(n, Vector3(0, 0, 1.2))
	rund(n, 6.6, 3.8, 3.2, WEISS, Vector2i(-6, 6), rng)
	scheibe(n, Vector3(0, 7.0, 0), 8.0, 0.4, WEISS, STEIN)
	Kram.setze(n, T)
	alt = Kram.ein(n, Vector3(0, 0, -1.0))
	rund(n, 4.0, 7.4, 3.0, HOLZ, Vector2i(-7, 7), rng, 16)
	scheibe(n, Vector3(0, 10.4, 0), 5.4, 0.35, WEISS)
	Kram.setze(n, T)
	# eckiger Anbau mit Treppenhaus zur Vorfahrt
	geschoss(n, -3.0, 3.0, -9.6, -6.8, 0.0, 7.0, STEIN, [[], [], [[0.4, 0.6]], []], rng, Netz.STEINE)
	dach(n, -3.0, 3.0, -9.6, -7.0, 7.02, WEISS, [0.0, 0.3, 0.6, 0.3], 0.3)
	tuer(n, 0.0, -9.6)
	for y in [3.36, 6.96]:
		for i in 12:
			var w := lerpf(-1.9, 1.9, i / 11.0)
			var r: float = 9.4 if y < 5.0 else 7.8
			n.kiste(Vector3(sin(w) * r, y, cos(w) * r + (0.0 if y < 5.0 else 1.2)), Vector3(1.2, 0.05, 0.08), LICHT, Netz.GLATT, Netz.LEUCHT, 0.0, w)
	Kram.setze(n, T)


# ---------------------------------------------------------------- 7: das Ufo-Haus auf einer Saeule

static func ufo(n: RefCounted, rng: RandomNumberGenerator) -> void:
	var T: Transform3D = n.basis
	n.rolle(Vector3.ZERO, 1.9, 1.3, 6.4, Color(0.75, 0.74, 0.71), Netz.BETON, Netz.MATT, 12, Basis(), false)
	n.fest_kiste(Vector3(0, 3.2, 0), Vector3(2.5, 6.4, 2.5))
	# Schuessel, Fensterband, Dach
	n.rolle(Vector3(0, 6.0, 0), 1.4, 7.4, 1.6, WEISS, Netz.GLATT, Netz.MATT, 12, Basis(), false)
	var unten := []
	for i in 12:
		var w := TAU * i / 12.0
		unten.append(Vector3(sin(w) * 7.2, 7.6, cos(w) * 7.2))
		unten.append(Vector3(sin(w) * 1.6, 6.0, cos(w) * 1.6))
	n.fest_dach(unten)
	n.fest_huelle(Vector3(0, 7.2, 0), Vector3(11.5, 0.9, 11.5))
	rund(n, 7.0, 7.6, 2.9, WEISS, Vector2i(-7, 7), rng, 16)
	scheibe(n, Vector3(0, 10.5, 0), 8.2, 0.35, Color(0.75, 0.3, 0.16), Color(0.55, 0.53, 0.5), 24)
	n.kugel(Vector3(0, 10.86, 0), Vector3(5.2, 1.5, 5.2), WEISS, Netz.GLATT, Netz.MATT, 12, 5, 0.0)
	n.fest_dach(range(12).map(func(i): return Vector3(sin(TAU * i / 12.0) * 5.0, 10.8, cos(TAU * i / 12.0) * 5.0)) + range(8).map(func(i): return Vector3(sin(TAU * i / 8.0) * 2.6, 12.1, cos(TAU * i / 8.0) * 2.6)))
	n.rolle(Vector3(0, 12.3, 0), 0.08, 0.03, 3.0, Color(0.7, 0.7, 0.72), Netz.GLATT, Netz.METALL, 5)
	for i in 16:
		var w := TAU * i / 16.0
		n.kiste(Vector3(sin(w) * 7.0, 7.45, cos(w) * 7.0), Vector3(0.6, 0.12, 0.1), LICHT, Netz.GLATT, Netz.LEUCHT, 0.0, w)
	# Bruecke nach hinten zum Hang
	_k(n, -1.1, 1.1, 7.35, 7.6, -13.5, -6.6, WEISS)
	n.fest_kiste(Vector3(0, 7.47, -10.0), Vector3(2.2, 0.25, 7.0))
	n.fest_huelle(Vector3(0, 7.47, -10.0), Vector3(2.2, 0.25, 7.0))
	for s in [-1.05, 1.05]:
		gelaender(n, Vector3(s, 7.6, -13.4), Vector3(s, 7.6, -7.0))
	# Aufzugturm am Ende der Bruecke
	geschoss(n, -1.6, 1.6, -16.4, -13.5, 0.0, 10.4, STEIN, [[], [[0.3, 0.7]], [], [[0.3, 0.7]]], rng, Netz.STEINE)
	dach(n, -1.6, 1.6, -16.4, -13.5, 10.4, WEISS, [0.4, 0.4, 0.4, 0.4], 0.3)
	tuer(n, 0.0, -16.4, Color(0.75, 0.3, 0.16))
	Kram.setze(n, T)


# ---------------------------------------------------------------- Garage

## Garage mit "zahl" Toren nach -z, Mitte = Ursprung, 6.4 m tief. offen: dieses Tor steht offen, ein Auto darin
static func garage(n: RefCounted, zahl: int, farbe: Color, torfarbe: Color, rng: RandomNumberGenerator) -> void:
	var b := zahl * 3.4 + 0.6
	var x0 := -b * 0.5
	_mauer(n, x0, -x0, -3.2, 3.2, 3.1, farbe)
	dach(n, x0, -x0, -3.2, 3.2, 3.1, farbe.lightened(0.1), [0.2, 0.2, 0.8, 0.2], 0.3)
	for i in zahl:
		var x := x0 + 0.3 + (i + 0.5) * 3.4
		_k(n, x - 1.5, x + 1.5, 0.02, 2.5, -3.27, -3.2, torfarbe, Netz.GLATT)
		for y in 4:
			_k(n.fuer_klein(), x - 1.44, x + 1.44, 0.1 + y * 0.61, 0.62 + y * 0.61, -3.31, -3.26, torfarbe.lightened(0.08))
	band(n, x0 + 0.3, -x0 - 0.3, 3.07, -3.8)


# ---------------------------------------------------------------- am Meer

## Drei Geschosse, jedes ein Stueck zurueckgesetzt, mit grossen Terrassen
static func stufen(n: RefCounted, rng: RandomNumberGenerator, s := 1.0) -> void:
	var sand := Color(0.88, 0.8, 0.68)
	for e in 3:
		var a := -13.0 + (e * 4.0 if s > 0.0 else 0.0)
		var b := 13.0 - (0.0 if s > 0.0 else e * 4.0)
		var y := e * 3.5
		geschoss(n, a, b, -5.5, 8.0 - e * 3.6, y, 3.2, WEISS if e % 2 == 0 else sand, [[[0.03, 0.97]], [[0.15, 0.85]], [[0.1, 0.3], [0.65, 0.9]], [[0.15, 0.85]]], rng)
		dach(n, a, b, -5.5, 8.0 - e * 3.6, y + 3.2, WEISS, [0.7, 0.4, 0.3, 0.4], 0.3)
		if e < 2:
			gelaender(n, Vector3(a - 0.2, y + 3.5, 8.5 - e * 3.6), Vector3(b + 0.2, y + 3.5, 8.5 - e * 3.6))
			for i in 4:
				Garten._kuebel(n, Vector3(lerpf(a + 5.0, b - 5.0, i / 3.0), y + 3.5, 7.5 - e * 3.6), 0.4, rng)
	lamellen(n, -9.0, -4.0, 0.0, 3.2, -5.6)
	tuer(n, 0.0, -5.5)


## Zwei dunkle Holzkuben, oben durch eine glaeserne Bruecke verbunden
static func zwilling(n: RefCounted, rng: RandomNumberGenerator) -> void:
	for s in [-1.0, 1.0]:
		var a := minf(s * 4.0, s * 14.0)
		var b := maxf(s * 4.0, s * 14.0)
		geschoss(n, a, b, -5.5, 7.0, 0.0, 3.4, DUNKEL if s < 0.0 else HOLZ, [[[0.05, 0.95]], [[0.3, 0.8]], [[0.2, 0.45]], [[0.3, 0.8]]], rng, Netz.BRETTER)
		dach(n, a, b, -5.5, 7.0, 3.4, WEISS, [0.5, 0.3, 0.3, 0.3], 0.3)
		geschoss(n, a, b, -5.5, 5.0, 3.7, 3.2, HOLZ if s < 0.0 else DUNKEL, [[[0.05, 0.95]], [[0.2, 0.9]], [[0.15, 0.85]], [[0.2, 0.9]]], rng, Netz.BRETTER)
		dach(n, a, b, -5.5, 5.0, 6.9, WEISS, [2.4, 0.4, 0.4, 0.4], 0.3)
		gelaender(n, Vector3(a, 3.7, 7.3), Vector3(b, 3.7, 7.3))
	geschoss(n, -4.0, 4.0, -2.5, 1.5, 3.7, 2.8, WEISS, [[[0.0, 1.0]], [], [[0.0, 1.0]], []], rng)
	dach(n, -4.0, 4.0, -2.5, 1.5, 6.5, WEISS, [0.2, 0.0, 0.2, 0.0], 0.25)
	n.platte(Vector3(-4, 3.68, -2.5), Vector3(4, 3.68, -2.5), Vector3(4, 3.68, 1.5), Vector3(-4, 3.68, 1.5), WEISS)
	geschoss(n, -4.0, 4.0, -4.6, -3.6, 0.0, 3.4, STEIN, [[], [], [], []], rng, Netz.STEINE)
	tuer(n, 0.0, -4.6)


## Weisses Hotel, acht Stockwerke, jeder Balkon mit Glas davor, Schrift auf dem Dach
static func hotel(n: RefCounted, rng: RandomNumberGenerator) -> void:
	var x0 := -23.0
	var x1 := 23.0
	geschoss(n, x0 - 1.0, x1 + 1.0, -8.0, 6.5, 0.0, 4.6, STEIN, [[[0.02, 0.98]], [[0.1, 0.9]], [[0.05, 0.4], [0.6, 0.95]], [[0.1, 0.9]]], rng, Netz.STEINE)
	dach(n, x0 - 1.0, x1 + 1.0, -8.0, 6.5, 4.6, WEISS, [1.6, 0.6, 0.6, 0.6], 0.4)
	for e in 7:
		var y := 5.0 + e * 3.2
		geschoss(n, x0, x1, -7.0, 4.0, y, 3.2, WEISS, [[[0.01, 0.33], [0.345, 0.655], [0.67, 0.99]], [[0.3, 0.7]], [[0.03, 0.22], [0.27, 0.46], [0.54, 0.73], [0.78, 0.97]], [[0.3, 0.7]]], rng, Netz.PUTZ, Color(0.75, 0.74, 0.7))
		_k(n, x0 - 0.2, x1 + 0.2, y - 0.12, y + 0.1, 4.0, 5.9, WEISS, Netz.PUTZ)
		_k(n, x0 - 0.2, x1 + 0.2, y + 0.1, y + 1.0, 5.84, 5.88, Color(0.55, 0.75, 0.8), Netz.GLATT, Netz.METALL)
		_k(n, x0 - 0.2, x1 + 0.2, y + 1.0, y + 1.07, 5.8, 5.92, WEISS)
		n.fest_huelle(Vector3(0, y + 0.45, 4.95), Vector3(x1 - x0 + 0.4, 1.15, 1.95))
		n.fest_kiste(Vector3(0, y, 4.95), Vector3(x1 - x0 + 0.4, 0.2, 1.9))
		n.fest_teil(x0 - 0.2, x1 + 0.2, y + 0.1, y + 1.07, 5.8, 5.9)
		for i in 10:
			var x := lerpf(x0, x1, i / 9.0)
			_k(n, x - 0.08, x + 0.08, y + 0.1, y + 3.1, 4.0, 5.8, WEISS.darkened(0.04), Netz.PUTZ)
			n.fest_teil(x - 0.08, x + 0.08, y + 0.1, y + 3.1, 4.0, 5.8)
	var o := 5.0 + 7 * 3.2
	dach(n, x0, x1, -7.0, 4.0, o, WEISS, [2.2, 0.6, 0.6, 0.6], 0.45)
	_k(n, -8.0, 8.0, o + 0.4, o + 3.2, -6.0, -1.0, WEISS, Netz.PUTZ)
	n.fest_kiste(Vector3(0, o + 1.8, -3.5), Vector3(16.0, 2.8, 5.0))
	for s in [[2.6, 0.0], [-6.2, PI]]:
		var alt := Kram.ein(n, Vector3(0, o + 0.9, s[0]), s[1])
		Schrift.schreibe(n, Vector3.ZERO, "HOTEL OCEAN", 2.6 if s[1] == 0.0 else 1.6, Color.html("#2f8fc0"), Netz.LEUCHT, 0.25)
		for i in 9:
			_k(n, -13.0 + i * 3.25, -12.88 + i * 3.25, -0.6, 0.1, -0.1, 0.0, DUNKEL)
		Kram.setze(n, alt)
		n.fest_duenn(Vector3(0, o + 2.0 if s[1] == 0.0 else o + 1.6, s[0] + 0.1), Vector3(26.0 if s[1] == 0.0 else 16.0, 2.8 if s[1] == 0.0 else 1.8, 0.3))
	# Vordach mit Saeulen an der Vorfahrt
	_k(n, -6.0, 6.0, 3.9, 4.3, -13.0, -8.0, WEISS)
	n.fest_kiste(Vector3(0, 4.1, -10.5), Vector3(12.0, 0.4, 5.0))
	n.fest_huelle(Vector3(0, 4.1, -10.5), Vector3(12.0, 0.4, 5.0))
	for x in [-5.4, 5.4]:
		n.rolle(Vector3(x, 0, -12.4), 0.3, 0.3, 3.9, WEISS, Netz.PUTZ, Netz.MATT, 12)
		n.fest_kiste(Vector3(x, 1.95, -12.4), Vector3(0.5, 3.9, 0.5))
	tuer(n, 0.0, -8.0, GOLD)


# ---------------------------------------------------------------- neben der Altstadt

## Sechs Geschosse, jedes schmaler und zurueckgesetzt: ueberall Terrassen mit Pflanzen
static func terrassenhaus(n: RefCounted, rng: RandomNumberGenerator) -> void:
	for e in 6:
		var x := 22.5 - e * 2.6
		var vorn := 9.0 - e * 2.3
		var y := e * 3.5
		var farbe := WEISS if e % 2 == 0 else CREME.lightened(0.25)
		geschoss(n, -x, x, -7.5, vorn, y, 3.14, farbe, [[[0.02, 0.32], [0.345, 0.655], [0.68, 0.98]], [[0.2, 0.85]], [[0.06, 0.22], [0.28, 0.42], [0.58, 0.72], [0.78, 0.94]], [[0.15, 0.8]]], rng)
		dach(n, -x, x, -7.5, vorn, y + 3.14, WEISS, [0.9, 0.5, 0.3, 0.5], 0.36)
		band(n, -x, x, y + 3.1, vorn + 0.8)
		if e == 5:
			break
		# Terrasse davor: Gelaender, Beete, Trennwaende, Schirme
		var o := y + 3.5
		var x1 := x + 0.4
		var z1 := vorn + 0.75
		gelaender(n, Vector3(-x1, o, z1), Vector3(x1, o, z1))
		for s in [-1.0, 1.0]:
			gelaender(n, Vector3(s * x1, o, -7.6), Vector3(s * x1, o, z1))
			_k(n, minf(s * (x1 - 0.9), s * (x1 - 0.2)), maxf(s * (x1 - 0.9), s * (x1 - 0.2)), o, o + 0.55, vorn - 1.4, vorn + 0.4, HOLZ, Netz.BRETTER)
			n.fest_duenn(Vector3(s * (x1 - 0.55), o + 0.28, vorn - 0.5), Vector3(0.7, 0.55, 1.8))
			n.kugel(Vector3(s * (x1 - 0.55), o + 0.85, vorn - 0.5), Vector3(0.55, 0.6, 1.0), Color(0.26, 0.46, 0.2), Netz.GRAS, Netz.MATT, 8, 5)
		for i in 5:
			var bx := lerpf(-x + 3.0, x - 3.0, i / 4.0)
			_k(n, bx - 1.1, bx + 1.1, o, o + 0.5, z1 - 0.65, z1 - 0.15, STEIN, Netz.BETON)
			n.fest_duenn(Vector3(bx, o + 0.25, z1 - 0.4), Vector3(2.2, 0.5, 0.5))
			n.kugel(Vector3(bx, o + 0.62, z1 - 0.38), Vector3(1.0, 0.36, 0.32), Color(0.3, 0.5, 0.22), Netz.GRAS, Netz.MATT, 8, 4)
			# haengende Pflanzen ueber der Kante
			n.fuer_mittel().kugel(Vector3(bx + 0.3, o - 0.1, z1 + 0.22), Vector3(0.7, 0.5, 0.1), Color(0.34, 0.52, 0.22), Netz.GRAS, Netz.MATT, 7, 4)
	var o := 6 * 3.5
	for i in 3:
		n.kiste(Vector3(-5.0 + i * 5.0, o + 1.1, -4.0), Vector3(3.4, 0.08, 2.2), Color(0.1, 0.14, 0.24), Netz.GLATT, Netz.METALL, 0.0, 0.0, false, Basis(Vector3.RIGHT, 0.5))
		for s in [-1.4, 1.4]:
			_k(n, -5.0 + i * 5.0 + s - 0.05, -5.0 + i * 5.0 + s + 0.05, o, o + 1.6, -4.85, -4.75, DUNKEL)
		n.fest_duenn(Vector3(-5.0 + i * 5.0, o + 0.9, -4.0), Vector3(3.4, 1.7, 2.0))
	tuer(n, 0.0, -7.5, Color(0.2, 0.26, 0.24))
	_k(n, -3.4, 3.4, 3.05, 3.3, -10.9, -7.5, DUNKEL)
	n.fest_kiste(Vector3(0, 3.17, -9.2), Vector3(6.8, 0.25, 3.4))
	n.fest_huelle(Vector3(0, 3.17, -9.2), Vector3(6.8, 0.25, 3.4))
	for s in [-3.1, 3.1]:
		_k(n, s - 0.08, s + 0.08, 0.0, 3.1, -10.7, -10.54, DUNKEL, Netz.GLATT, Netz.METALL)
		n.fest_duenn(Vector3(s, 1.55, -10.62), Vector3(0.2, 3.1, 0.2))


## Weisses Haus in U-Form um einen Hof mit Becken, vorn offen, zwei runde Tuerme
static func arkadia(n: RefCounted, rng: RandomNumberGenerator) -> void:
	var T: Transform3D = n.basis
	# hinten der lange Bau, seitlich die Fluegel
	geschoss(n, -21.0, 21.0, -7.0, -0.6, 0.0, 4.0, CREME, [[[0.24, 0.76]], [], [[0.05, 0.16], [0.2, 0.31], [0.69, 0.8], [0.84, 0.95]], []], rng)
	dach(n, -21.0, 21.0, -7.0, -0.6, 4.0, WEISS, [0.8, 0.4, 0.4, 0.4])
	geschoss(n, -12.0, 12.0, -6.4, -1.6, 4.36, 3.4, WEISS, [[[0.04, 0.34], [0.36, 0.64], [0.66, 0.96]], [[0.3, 0.7]], [[0.1, 0.25], [0.42, 0.58], [0.75, 0.9]], [[0.3, 0.7]]], rng)
	walm(n, -12.0, 12.0, -6.4, -1.6, 7.76, 1.9, ZIEGEL, 0.7)
	for s in [-1.0, 1.0]:
		var a: float = minf(s * 12.4, s * 21.0)
		var b: float = maxf(s * 12.4, s * 21.0)
		geschoss(n, a, b, -0.4, 10.4, 0.0, 4.0, CREME, [[[0.1, 0.9]], [[0.1, 0.45], [0.55, 0.9]], [], [[0.1, 0.45], [0.55, 0.9]]], rng)
		dach(n, a, b, -0.4, 10.4, 4.0, WEISS, [0.6, 0.4, 0.0, 0.4])
		gelaender(n, Vector3(a - 0.3, 4.4, 10.8), Vector3(b + 0.3, 4.4, 10.8))
		gelaender(n, Vector3(s * 21.3, 4.4, -0.2), Vector3(s * 21.3, 4.4, 10.8))
		gelaender(n, Vector3(s * 12.1, 4.4, 0.4), Vector3(s * 12.1, 4.4, 10.8))
		Garten._schirm(n, Vector3(s * 16.7, 4.4, 6.0), 1.7, Color(0.9, 0.86, 0.78))
		for e in [-1.0, 1.0]:
			Garten.sitz(n, Vector3(s * 16.7 + e * 1.4, 4.42, 6.0), -e * PI * 0.5, 0.8, HOLZ)
		# Rundturm an der Ecke
		var alt := Kram.ein(n, Vector3(s * 18.2, 0, -4.4))
		rund(n, 3.9, 4.36, 5.4, WEISS, Vector2i(-7, 7), rng, 14)
		n.rolle(Vector3(0, 9.7, 0), 4.7, 0.1, 3.4, ZIEGEL, Netz.DACH, Netz.MATT, 12)
		n.fest_dach(range(10).map(func(i): return Vector3(cos(TAU * i / 10.0) * 4.6, 9.75, sin(TAU * i / 10.0) * 4.6)) + [Vector3(0.2, 13.0, 0), Vector3(-0.2, 13.0, 0), Vector3(0, 13.0, 0.2)])
		n.kugel(Vector3(0, 13.2, 0), Vector3(0.25, 0.35, 0.25), GOLD, Netz.GLATT, Netz.METALL, 8, 5)
		Kram.setze(n, alt)
		# Saeulen im Hof
		for i in 4:
			var p := Vector3(s * 9.6, 0, 0.9 + i * 2.9)
			n.rolle(p, 0.26, 0.22, 3.2, WEISS, Netz.GLATT, Netz.MATT, 9, Basis(), false)
			n.fest_duenn(p + Vector3(0, 1.6, 0), Vector3(0.46, 3.2, 0.46))
		_k(n, s * 9.6 - 0.35, s * 9.6 + 0.35, 3.2, 3.6, 0.3, 10.2, WEISS)
		n.fest_kiste(Vector3(s * 9.6, 3.4, 5.25), Vector3(0.7, 0.4, 9.9))
		n.fest_huelle(Vector3(s * 9.6, 3.4, 5.25), Vector3(0.7, 0.4, 9.9))
		n.platz("sekt", Vector3(s * 7.4, 0.05, 6.0), -s * 1.2)
	tuer(n, 0.0, -7.0, Color(0.34, 0.18, 0.1))
	Kram.setze(n, T)
