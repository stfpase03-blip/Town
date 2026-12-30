extends RefCounted
## Grosse und kleine Schiffe. Die Netz-Lage (n.basis) liegt in der Schiffsmitte, Bug nach -z, y = Welt.

const Netz := preload("res://bau/netz.gd")
const Plan := preload("res://stadt/plan.gd")
const Fluss := preload("res://stadt/fluss.gd")
const Schrift := preload("res://bau/schrift.gd")

const WASSER := Plan.WASSER_Y
const EISEN := Color(0.11, 0.13, 0.12)
const WEISS := Color(0.88, 0.88, 0.85)
const GLAS := Color(0.1, 0.16, 0.22)
const ROT := Color(0.5, 0.16, 0.12)       # Unterwasserfarbe
const BUNT := ["#a8402c", "#2f6488", "#3c7a5a", "#c08a2c", "#8d9296", "#7a2f33", "#28475f", "#b8653a", "#d8d4c8"]


static func _k(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	Fluss._k(n, x0, x1, y0, y1, z0, z1, farbe, schicht, art)


static func _kf(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	Fluss._k(n, x0, x1, y0, y1, z0, z1, farbe, schicht, art)
	Fluss._fest(n, x0, x1, y0, y1, z0, z1)


## Runder Koerper mit vielen Seiten (Tanks, Schornsteine): glatt schattiert, fest.
static func rund(n: RefCounted, fuss: Vector3, r0: float, r1: float, hoch: float, farbe: Color, schicht: int, seiten: int, fest := true) -> void:
	var m := fuss + Vector3(0, hoch, 0)
	var start: int = n.v.size()
	for i in seiten + 1:
		var a := TAU * i / seiten
		var d := Vector3(cos(a), 0, sin(a))
		n._p(fuss + d * r0, d, farbe, schicht, Netz.MATT)
		n._p(m + d * r1, d, farbe, schicht, Netz.MATT)
	for i in seiten:
		var k := start + i * 2
		n.viereck(k, k + 2, k + 3, k + 1)
	var c: int = n._p(m, Vector3.UP, farbe.darkened(0.12), schicht, Netz.MATT)
	for i in seiten + 1:
		var a := TAU * i / seiten
		n._p(m + Vector3(cos(a) * r1, 0, sin(a) * r1), Vector3.UP, farbe.darkened(0.12), schicht, Netz.MATT)
	for i in seiten:
		n.tri(c, c + 1 + i, c + 2 + i)
	if fest:
		var ecken := []
		var s := mini(seiten, 16)
		for i in s:
			var a := TAU * i / s
			ecken.append(fuss + Vector3(cos(a) * r0, 0, sin(a) * r0))
			ecken.append(m + Vector3(cos(a) * r1, 0, sin(a) * r1))
		n.fest_dach(ecken)


## Rumpf in Ringen. lang/breit in Metern, deck = Hoehe des Decks, kiel = unterste Kante,
## steg = z der Luecke in der Bordwand fuer die Gangway (auf der Seite -x), INF = keine.
static func rumpf(n: RefCounted, breit: float, lang: float, deck: float, farbe: Color, kiel := Plan.GRUND, wasserlinie := WASSER + 0.9, boden := Color(0.36, 0.2, 0.16), steg := INF) -> void:
	var w := breit * 0.5
	var l := lang * 0.5
	var halb := [Vector2(0, -1), Vector2(0.34, -0.93), Vector2(0.66, -0.82), Vector2(0.9, -0.66), Vector2(1, -0.46), Vector2(1, 0.93), Vector2(0.86, 1)]
	var umriss: Array = halb.duplicate()
	for i in range(halb.size() - 1, 0, -1):
		umriss.append(Vector2(-halb[i].x, halb[i].y))
	# Ringe: [Hoehe, Breite, Bug, Heck, Farbe bis hierher]
	var ringe := [[kiel, 0.84, 0.86, 0.92, ROT], [wasserlinie, 0.97, 0.93, 0.97, ROT], [deck, 1.0, 1.0, 1.0, farbe]]
	var ort := func(r: Array, p: Vector2) -> Vector3:
		return Vector3(p.x * w * r[1], r[0], p.y * l * (r[2] if p.y < 0.0 else r[3]))
	var fest := []
	for i in umriss.size():
		var a: Vector2 = umriss[i]
		var b: Vector2 = umriss[(i + 1) % umriss.size()]
		for k in 2:
			n.platte(ort.call(ringe[k], b), ort.call(ringe[k], a), ort.call(ringe[k + 1], a), ort.call(ringe[k + 1], b), ringe[k + 1][4], Netz.BLECH)
		for r in ringe:
			fest.append(ort.call(r, a))
		var ad: Vector3 = ort.call(ringe[2], a)
		var bd: Vector3 = ort.call(ringe[2], b)
		n.platte(Vector3(0, deck, 0), bd, ad, ad, boden, Netz.BLECH)
		if steg != INF and a.x == -1.0 and b.x == -1.0:
			_bord(n, ad, Vector3(ad.x, deck, steg + 1.4), farbe)
			_bord(n, Vector3(ad.x, deck, steg - 1.4), bd, farbe)
		else:
			_bord(n, ad, bd, farbe)
	n.fest_dach(fest)


## Bordwand auf dem Deck, 1 m hoch
static func _bord(n: RefCounted, a: Vector3, b: Vector3, farbe: Color) -> void:
	var d := b - a
	var dreh := atan2(-d.z, d.x)
	var m := (a + b) * 0.5
	n.kiste(m + Vector3(0, 0.45, 0), Vector3(d.length() + 0.1, 1.0, 0.12), farbe, Netz.GLATT, Netz.MATT, 0.0, dreh)
	n.kiste(m + Vector3(0, 0.98, 0), Vector3(d.length() + 0.18, 0.1, 0.28), WEISS, Netz.GLATT, Netz.MATT, 0.0, dreh)
	n.fest_duenn(m + Vector3(0, 0.5, 0), Vector3(d.length(), 1.02, 0.2), dreh)


## Weisses Deckshaus: stufen Stockwerke zwischen z0 und z1, oben die Bruecke. Gibt die Dachhoehe zurueck.
static func aufbau(n: RefCounted, breit: float, z0: float, z1: float, deck: float, stufen: int, schiffsbreite: float) -> float:
	var w := breit * 0.5
	var y := deck
	var k: RefCounted = n.fuer_klein()
	for e in stufen:
		var ein := 0.12 * (e % 2)
		_kf(n, -w + ein, w - ein, y, y + 2.75, z0 + ein, z1 - ein, WEISS)
		_k(n, -w - 0.45, w + 0.45, y + 2.62, y + 2.8, z0 - 0.45, z1 + 0.9, WEISS.darkened(0.1))
		n.fest_huelle(Vector3(0, y + 2.71, (z0 + z1) * 0.5 + 0.2), Vector3(breit + 0.9, 0.18, z1 - z0 + 1.35))
		var x := -w + 1.1
		while x < w - 0.6:
			for z in [z0, z1]:
				_k(n, x - 0.32, x + 0.32, y + 1.2, y + 1.95, z - 0.05, z + 0.05, GLAS, Netz.GLATT, Netz.METALL)
			x += 1.9
		var z := z0 + 1.2
		while z < z1 - 0.6:
			for s in [-1.0, 1.0]:
				_k(n, s * w - 0.05, s * w + 0.05, y + 1.2, y + 1.95, z - 0.32, z + 0.32, GLAS, Netz.GLATT, Netz.METALL)
			z += 1.9
		# Gelaender auf jedem Umgang
		if e > 0:
			for s in [-1.0, 1.0]:
				k.schlauch([Vector3(s * (w + 0.4), y + 1.0, z0 - 0.4), Vector3(s * (w + 0.4), y + 1.0, z1 + 0.85)], 0.03, WEISS)
			k.schlauch([Vector3(-w - 0.4, y + 1.0, z1 + 0.85), Vector3(w + 0.4, y + 1.0, z1 + 0.85)], 0.03, WEISS)
		y += 2.8
	# Bruecke ueber die ganze Schiffsbreite
	var q := schiffsbreite * 0.5
	_kf(n, -q, q, y, y + 2.7, z0 - 0.5, z0 + 3.6, WEISS)
	_k(n, -q - 0.06, q + 0.06, y + 1.15, y + 2.15, z0 - 0.58, z0 + 3.0, GLAS, Netz.GLATT, Netz.METALL)
	var x := -q
	while x <= q + 0.01:
		_k(k, x - 0.05, x + 0.05, y + 1.1, y + 2.2, z0 - 0.64, z0 - 0.5, WEISS)
		x += 1.5
	_k(n, -q - 0.25, q + 0.25, y + 2.65, y + 2.85, z0 - 0.8, z0 + 3.8, WEISS.darkened(0.12))
	y += 2.85
	# Mast mit Radar
	n.rolle(Vector3(0, y, z0 + 1.8), 0.22, 0.12, 6.0, WEISS, Netz.GLATT, Netz.MATT, 6)
	n.fest_duenn(Vector3(0, y + 3.0, z0 + 1.8), Vector3(0.4, 6.0, 0.4))
	_k(n, -1.5, 1.5, y + 3.4, y + 3.65, z0 + 1.6, z0 + 1.8, WEISS)
	_k(n, -2.0, 2.0, y + 5.0, y + 5.08, z0 + 1.76, z0 + 1.84, EISEN)
	k.kugel(Vector3(1.6, y + 0.8, z0 + 2.4), Vector3(0.6, 0.6, 0.6), WEISS, Netz.GLATT, Netz.LACK, 8, 5)
	k.kugel(Vector3(0, y + 6.05, z0 + 1.8), Vector3(0.12, 0.12, 0.12), Color(1.0, 0.25, 0.15), Netz.GLATT, Netz.LEUCHT, 5, 3)
	return y


static func schornstein(n: RefCounted, x: float, z: float, y: float, hoch: float, farbe: Color) -> void:
	_kf(n, x - 1.4, x + 1.4, y, y + hoch, z - 1.9, z + 1.9, farbe)
	_k(n, x - 1.45, x + 1.45, y + hoch * 0.45, y + hoch * 0.7, z - 1.95, z + 1.95, WEISS)
	_k(n, x - 1.43, x + 1.43, y + hoch * 0.88, y + hoch + 0.05, z - 1.93, z + 1.93, EISEN)
	for d in [-0.8, 0.2, 1.1]:
		n.rolle(Vector3(x, y + hoch, z + d), 0.3, 0.3, 0.7, EISEN, Netz.GLATT, Netz.METALL, 7)


static func rettungsboot(n: RefCounted, x: float, y: float, z: float) -> void:
	var o := Color(0.9, 0.38, 0.1)
	n.kugel(Vector3(x, y + 0.9, z), Vector3(1.0, 0.95, 2.8), o, Netz.GLATT, Netz.LACK, 10, 6)
	_k(n, x - 0.6, x + 0.6, y + 1.5, y + 2.1, z + 0.4, z + 1.8, o)
	for d in [-1.7, 1.7]:
		n.schlauch([Vector3(x, y - 0.6, z + d), Vector3(x, y + 0.1, z + d)], 0.08, WEISS)
	n.fest_duenn(Vector3(x, y + 0.9, z), Vector3(1.8, 1.9, 5.0))


## Ein Seecontainer (Mitte unten bei p, laengs in z).
static func container(n: RefCounted, p: Vector3, lang: float, farbe: Color, dreh := 0.0) -> void:
	n.kiste(p + Vector3(0, 1.3, 0), Vector3(2.42, 2.56, lang - 0.04), farbe, Netz.BLECH, Netz.MATT, 0.0, dreh)


## Tueren, Eckpfosten und Schrift an der Stirnseite bei z (richtung +1/-1), nur nah zu sehen.
static func container_tuer(n: RefCounted, p: Vector3, z: float, richtung: float, farbe: Color) -> void:
	var k: RefCounted = n.fuer_klein()
	for x in [-1.1, 0.0, 1.1]:
		_k(k, p.x + x - 0.05, p.x + x + 0.05, p.y + 0.06, p.y + 2.56, z - 0.06, z + 0.06, farbe.darkened(0.3))
	for x in [-0.75, -0.35, 0.35, 0.75]:
		_k(k, p.x + x - 0.025, p.x + x + 0.025, p.y + 0.15, p.y + 2.45, z + richtung * 0.06 - 0.03, z + richtung * 0.06 + 0.03, Color(0.7, 0.72, 0.72), Netz.GLATT, Netz.METALL)
	_k(k, p.x - 1.12, p.x + 1.12, p.y + 0.02, p.y + 0.16, z - 0.07, z + 0.07, farbe.darkened(0.3))


## Taue vom Deck zum Poller an Land
static func tau(n: RefCounted, a: Vector3, b: Vector3) -> void:
	var m := (a + b) * 0.5 - Vector3(0, a.distance_to(b) * 0.09, 0)
	n.schlauch([a, a.lerp(m, 0.55), m, b.lerp(m, 0.55), b], 0.06, Color(0.66, 0.58, 0.42), Netz.MATT, 4)


## Containerschiff, 104 m
static func containerschiff(n: RefCounted, rng: RandomNumberGenerator) -> void:
	var d := 2.6
	rumpf(n, 18.0, 104.0, d, Color("#21425e"), Plan.GRUND, WASSER + 1.2, Color(0.4, 0.22, 0.17), 47.5)
	var z := -34.0
	for bucht in 5:
		if bucht == 3:
			z += 1.0
		_kf(n, -8.0, 8.0, d, d + 1.1, z - 6.2, z + 6.2, Color(0.42, 0.24, 0.2), Netz.BLECH)
		for x in 6:
			var hoch := clampi(rng.randi_range(1, 4) - (1 if bucht == 0 else 0) - (1 if bucht == 2 else 0), 0, 4)
			for y in hoch:
				var f := Color.html(BUNT[rng.randi() % BUNT.size()])
				container(n, Vector3(-6.25 + x * 2.5, d + 1.1 + y * 2.6, z), 12.2, f)
				container_tuer(n, Vector3(-6.25 + x * 2.5, d + 1.1 + y * 2.6, 0), z + 6.1, 1.0, f)
			if hoch > 0:
				Fluss._fest(n, -7.5 + x * 2.5, -5.0 + x * 2.5, d + 1.1, d + 1.1 + hoch * 2.6, z - 6.1, z + 6.1)
		# Haltegeruest zwischen den Buchten
		for x in [-8.3, 8.3]:
			_k(n, x - 0.15, x + 0.15, d, d + 6.6, z + 6.6, z + 6.9, WEISS)
			n.fest_duenn(Vector3(x, d + 3.3, z + 6.75), Vector3(0.3, 6.6, 0.3))
		_k(n, -8.4, 8.4, d + 6.4, d + 6.7, z + 6.6, z + 6.9, WEISS)
		z += 14.4
	aufbau(n, 14.0, 33.5, 43.0, d, 6, 18.4)
	schornstein(n, 0.0, 44.9, d, 15.0, Color("#b8452c"))
	rettungsboot(n, -8.2, d + 5.6, 38.0)
	rettungsboot(n, 8.2, d + 5.6, 38.0)
	_bug(n, 18.0, 104.0, d, "NORDSTERN")


## Name an beiden Bugseiten, Anker, Winden auf dem Vorschiff
static func _bug(n: RefCounted, breit: float, lang: float, deck: float, name: String) -> void:
	var w := breit * 0.5
	var l := lang * 0.5
	var alt: Transform3D = n.basis
	var hoch := minf((deck - WASSER) * 0.2, 1.3)
	for s in [-1.0, 1.0]:
		# auf der geraden Seite gleich hinter dem Bug
		var t := Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * (w + 0.02), deck - hoch * 1.2, -l * 0.46 + Schrift.breite(name, hoch) * 0.5 + 1.0))
		n.basis = alt * t
		Schrift.schreibe(n, Vector3.ZERO, name, hoch, WEISS, Netz.MATT, 0.06)
		n.basis = alt
		n.rolle(Vector3(s * w * 0.45, deck, -l * 0.8), 0.5, 0.5, 0.9, Color(0.3, 0.42, 0.36), Netz.GLATT, Netz.MATT, 8)
		n.fest_duenn(Vector3(s * w * 0.45, deck + 0.45, -l * 0.8), Vector3(0.9, 0.9, 0.9))
	n.rolle(Vector3(0, deck, -l * 0.88), 0.18, 0.1, 6.5, WEISS, Netz.GLATT, Netz.MATT, 6)
	n.fest_duenn(Vector3(0, deck + 3.2, -l * 0.88), Vector3(0.35, 6.4, 0.35))


## Alter Stueckgutfrachter, 78 m, mit Ladebaeumen
static func frachter(n: RefCounted, rng: RandomNumberGenerator) -> void:
	var d := 1.6
	var gelb := Color("#c79a3e")
	rumpf(n, 13.0, 78.0, d, Color("#3a3f3d"), Plan.GRUND, WASSER + 1.5, Color(0.4, 0.27, 0.2), 14.5)
	for z in [-19.0, 0.0]:
		_kf(n, -4.2, 4.2, d, d + 1.3, z - 6.0, z + 6.0, Color(0.33, 0.42, 0.36), Netz.BLECH)
		for i in 4:
			_k(n, -4.3, 4.3, d + 1.28, d + 1.42, z - 5.8 + i * 3.0, z - 3.1 + i * 3.0, Color(0.4, 0.5, 0.43), Netz.BRETTER)
	for z in [-27.5, -9.5, 8.6]:
		n.rolle(Vector3(0, d, z), 0.55, 0.35, 15.0, gelb, Netz.GLATT, Netz.MATT, 9)
		n.fest_duenn(Vector3(0, d + 7.5, z), Vector3(0.9, 15.0, 0.9))
		_kf(n, -1.6, 1.6, d, d + 2.2, z - 1.1, z + 1.1, WEISS)
		_k(n, -2.6, 2.6, d + 11.8, d + 12.1, z - 0.2, z + 0.2, gelb)
		for s in [-1.0, 1.0]:
			var nach := 1.0 if z < 0.0 else -1.0
			var spitze := Vector3(s * 3.4, d + 9.0, z + nach * 10.0)
			n.schlauch([Vector3(s * 0.8, d + 2.6, z), spitze], 0.17, gelb)
			n.schlauch([spitze, Vector3(s * 2.4, d + 12.0, z)], 0.035, EISEN)
			n.schlauch([spitze, spitze - Vector3(0, 5.0, 0)], 0.03, EISEN)
	for i in 6:
		n.ding("kiste", Vector3(-1.8 + (i % 3) * 1.0, d + 1.42 + 0.35, -3.6 + (i / 3) * 1.1), rng.randf_range(-0.1, 0.1))
	var oben := aufbau(n, 10.0, 17.5, 27.0, d, 3, 13.2)
	schornstein(n, 0.0, 24.6, oben - 2.85, 5.2, Color("#26303a"))
	rettungsboot(n, 5.9, d + 3.0, 22.0)
	_bug(n, 13.0, 78.0, d, "ALBATROS")
	_kf(n, -3.0, 3.0, d, d + 2.4, 30.0, 35.0, WEISS)


## Tanker, 100 m
static func tanker(n: RefCounted, _rng: RandomNumberGenerator) -> void:
	var d := 1.8
	var rost := Color(0.45, 0.2, 0.15)
	rumpf(n, 17.0, 100.0, d, Color("#8c2f26"), Plan.GRUND, WASSER + 1.0, Color(0.24, 0.36, 0.3), 24.5)
	# Laufsteg und Rohre laengs ueber das Deck
	_kf(n, -0.7, 0.7, d + 1.9, d + 2.05, -36.0, 26.0, Color(0.55, 0.56, 0.54), Netz.BLECH)
	var z := -35.0
	while z < 26.0:
		_k(n, -0.6, 0.6, d, d + 1.9, z - 0.12, z + 0.12, rost)
		z += 7.5
	for x in [-2.6, -1.9, 1.7, 2.5]:
		n.schlauch([Vector3(x, d + 0.55, -34.0), Vector3(x, d + 0.55, 25.0)], 0.2, rost if x < 0.0 else Color(0.62, 0.6, 0.55), Netz.MATT, 7)
		n.fest_duenn(Vector3(x, d + 0.4, -4.5), Vector3(0.42, 0.8, 59.0))
	for i in 5:
		for s in [-1.0, 1.0]:
			var p := Vector3(s * 5.4, d, -30.0 + i * 12.0)
			n.rolle(p, 0.8, 0.8, 0.9, Color(0.6, 0.58, 0.5), Netz.GLATT, Netz.MATT, 10)
			n.rolle(p + Vector3(0, 0.88, 0), 0.9, 0.9, 0.12, rost, Netz.GLATT, Netz.MATT, 10)
			n.fest_duenn(p + Vector3(0, 0.5, 0), Vector3(1.5, 1.0, 1.5))
	# Anschluesse in der Mitte
	for s in [-1.0, 1.0]:
		for i in 4:
			n.schlauch([Vector3(s * 2.0, d + 0.55, -5.0 + i * 1.5), Vector3(s * 5.0, d + 1.1, -5.0 + i * 1.5), Vector3(s * 7.4, d + 1.1, -5.0 + i * 1.5)], 0.2, rost, Netz.MATT, 7)
			n.rolle(Vector3(s * 7.4, d + 1.1, -5.0 + i * 1.5), 0.34, 0.34, 0.12, WEISS, Netz.GLATT, Netz.METALL, 8, Basis(Vector3.BACK, PI * 0.5))
		n.fest_duenn(Vector3(s * 5.0, d + 0.6, -2.75), Vector3(4.8, 1.2, 5.2))
	aufbau(n, 13.0, 28.0, 37.0, d, 4, 17.2)
	schornstein(n, 0.0, 40.5, d, 13.0, Color("#23324a"))
	rettungsboot(n, 7.6, d + 5.6, 32.0)
	_bug(n, 17.0, 100.0, d, "POLARIS")


## Fischkutter, 15 m
static func kutter(n: RefCounted, farbe: Color, name: String) -> void:
	var d := WASSER + 1.7
	var k: RefCounted = n.fuer_klein()
	rumpf(n, 5.0, 15.0, d, farbe, Plan.GRUND, WASSER + 0.35, Color(0.52, 0.4, 0.28))
	_kf(n, -1.3, 1.3, d, d + 2.4, -3.6, 0.2, WEISS)
	_k(n, -1.36, 1.36, d + 1.2, d + 2.0, -3.66, -1.0, GLAS, Netz.GLATT, Netz.METALL)
	_k(n, -1.55, 1.55, d + 2.4, d + 2.55, -4.0, 0.5, farbe.lightened(0.1))
	n.rolle(Vector3(0, d + 2.5, -1.4), 0.12, 0.07, 4.5, Color(0.8, 0.7, 0.5), Netz.GLATT, Netz.MATT, 6)
	# Netzgalgen am Heck
	for s in [-1.0, 1.0]:
		n.schlauch([Vector3(s * 1.9, d, 5.2), Vector3(s * 1.7, d + 3.6, 5.6)], 0.1, Color(0.8, 0.62, 0.2))
		n.fest_duenn(Vector3(s * 1.8, d + 1.8, 5.4), Vector3(0.25, 3.6, 0.3))
		n.schlauch([Vector3(0, d + 6.6, -1.4), Vector3(s * 1.7, d + 3.6, 5.6)], 0.025, EISEN)
	n.schlauch([Vector3(-1.8, d + 3.6, 5.6), Vector3(1.8, d + 3.6, 5.6)], 0.1, Color(0.8, 0.62, 0.2))
	n.rolle(Vector3(-1.1, d + 0.7, 3.2), 0.6, 0.6, 2.2, Color(0.16, 0.4, 0.42), Netz.STOFF, Netz.MATT, 10, Basis(Vector3.BACK, -PI * 0.5))
	n.fest_duenn(Vector3(0, d + 0.6, 3.2), Vector3(2.2, 1.2, 1.2))
	n.schlauch([Vector3(0, d + 6.8, -1.4), Vector3(0, d + 1.0, -7.2)], 0.025, EISEN)
	for i in 4:
		k.kugel(Vector3(-1.9, d + 0.35, 0.8 + i * 0.6), Vector3(0.26, 0.26, 0.26), Color(0.95, 0.45, 0.1), Netz.GLATT, Netz.LACK, 7, 4)
	var alt: Transform3D = n.basis
	Fluss._setze(n, alt * Transform3D(Basis(), Vector3(0, 0, 7.55)))
	Schrift.schreibe(n.fuer_klein(), Vector3(0, d - 0.3, 0.06), name, 0.42, WEISS, Netz.MATT)
	Fluss._setze(n, alt)


## Segelboot, 9 m, Segel eingerollt
static func segler(n: RefCounted, farbe: Color) -> void:
	var d := WASSER + 0.85
	Fluss._rumpf(n, 0, 0, 2.7, 9.0, d, farbe)
	_kf(n, -0.85, 0.85, d, d + 0.6, -1.8, 1.4, WEISS)
	_k(n, -0.9, 0.9, d + 0.2, d + 0.45, -1.5, 0.9, GLAS, Netz.GLATT, Netz.METALL)
	n.rolle(Vector3(0, d + 0.5, -0.9), 0.09, 0.05, 11.0, Color(0.8, 0.81, 0.82), Netz.GLATT, Netz.METALL, 6)
	n.fest_duenn(Vector3(0, d + 6.0, -0.9), Vector3(0.18, 11.0, 0.18))
	n.schlauch([Vector3(0, d + 1.5, -0.9), Vector3(0, d + 1.4, 3.3)], 0.06, Color(0.75, 0.76, 0.78), Netz.METALL)
	n.schlauch([Vector3(0, d + 1.64, -0.7), Vector3(0, d + 1.54, 3.2)], 0.15, farbe.lightened(0.25), Netz.MATT, 6)
	for p in [Vector3(0, d + 0.3, -4.3), Vector3(0, d + 0.3, 4.2), Vector3(-1.2, d + 0.3, -0.7), Vector3(1.2, d + 0.3, -0.7)]:
		n.schlauch([Vector3(0, d + 11.3, -0.9), p], 0.018, Color(0.6, 0.62, 0.64), Netz.METALL, 3)
