extends RefCounted
## Kram fuer das Armenviertel: Graffiti, Muell, Sofas, Feuertonnen, Schrottautos, Spielplatz, Rohre, Laternen.
## p = Punkt am Boden, in den Koordinaten des Netzes.

const Netz := preload("res://bau/netz.gd")
const Schrift := preload("res://bau/schrift.gd")
const Auto := preload("res://stadt/auto.gd")

const WORTE := ["KING", "OST", "REVIER", "KEIN PLAN", "BLOCK 7", "ZERO", "WUT", "NACHT", "RATTE", "LOST", "SÜD 13", "GHETTO", "TOXIC", "BETON", "KRAKE", "NO GO", "ENDE"]
const GRELL := ["#d8342a", "#e8c22c", "#2f9ad0", "#58b04a", "#d85a9a", "#e87a24", "#8a5ac8", "#e8e6e0"]
const EISEN := Color(0.2, 0.2, 0.21)
const ROST := Color(0.42, 0.24, 0.14)
const HOLZ := Color(0.42, 0.32, 0.22)

static var _autos := {}


static func _k(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	n.kiste(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0), farbe, schicht, art, 0.0)


## Eigene Koordinaten um p, gedreht. Zurueck: die alte Lage fuer _aus.
static func ein(n: RefCounted, p: Vector3, dreh := 0.0) -> Transform3D:
	var alt: Transform3D = n.basis
	setze(n, alt * Transform3D(Basis(Vector3.UP, dreh), p))
	return alt


static func setze(n: RefCounted, t: Transform3D) -> void:
	n.basis = t
	if n.klein != null:
		n.klein.basis = t


# ---------------------------------------------------------------- Graffiti (Wand-Koordinaten: z nach aussen)

## Gekritzel: ein Band entlang zufaelliger Schleifen
static func tag(n: RefCounted, x: float, y: float, h: float, farbe: Color, rng: RandomNumberGenerator) -> void:
	var p := Vector2(x, y)
	var d := h * 0.07
	# jeder Schriftzug eigene Tiefe, sonst flackern zwei uebereinander
	var t := 0.035 + 0.014 * fposmod(x * 5.13 + y * 3.71 + farbe.r * 2.3 + farbe.b * 1.7, 1.0)
	for i in rng.randi_range(6, 10):
		var q := Vector2(p.x + rng.randf_range(-0.12, 0.42) * h, y + (rng.randf_range(0.55, 1.0) if i % 2 else rng.randf_range(0.0, 0.4)) * h)
		var quer := (p - q).orthogonal().normalized() * d
		t += 0.0018          # jeder Strich eine Spur weiter vorn
		n.platte(Vector3(p.x - quer.x, p.y - quer.y, t), Vector3(q.x - quer.x, q.y - quer.y, t), Vector3(q.x + quer.x, q.y + quer.y, t), Vector3(p.x + quer.x, p.y + quer.y, t), farbe)
		p = q


## Grosses Bild: Farbwolke, Buchstaben mit Schatten
static func bild(n: RefCounted, x: float, y: float, h: float, rng: RandomNumberGenerator, wort := "") -> void:
	if wort == "":
		wort = WORTE[rng.randi() % WORTE.size()]
	var f := Color.html(GRELL[rng.randi() % GRELL.size()])
	var g := Color.html(GRELL[rng.randi() % GRELL.size()])
	var b := Schrift.breite(wort, h) * 0.5
	var ecken := []
	for i in 14:
		var w := TAU * i / 14.0
		ecken.append(Vector3(x + cos(w) * (b + h * 0.5) * rng.randf_range(0.9, 1.1), y + sin(w) * h * rng.randf_range(0.75, 0.95), 0.03))
	for i in range(1, 13):
		n.platte(ecken[0], ecken[i], ecken[i + 1], ecken[i + 1], g.darkened(0.25))
	Schrift.schreibe(n, Vector3(x + h * 0.06, y - h * 0.06, 0.05), wort, h, Color(0.06, 0.06, 0.08), Netz.MATT, 0.02)
	Schrift.schreibe(n, Vector3(x, y, 0.075), wort, h, f if not f.is_equal_approx(g) else Color.WHITE, Netz.MATT, 0.02)


## Eine Wand von 0 bis L vollschmieren
static func beschmiere(n: RefCounted, L: float, y: float, dicht: float, rng: RandomNumberGenerator) -> void:
	var x := rng.randf_range(0.8, 4.0)
	while x < L - 5.0:
		if rng.randf() < 0.22 * dicht:
			bild(n, x + 2.6, y + 1.35, rng.randf_range(0.8, 1.15), rng)
			x += 6.5
		elif rng.randf() < 0.75 * dicht:
			tag(n, x, y + rng.randf_range(0.5, 1.3), rng.randf_range(0.5, 1.0), [Color(0.07, 0.07, 0.09), Color(0.12, 0.2, 0.5), Color(0.55, 0.1, 0.1), Color(0.75, 0.76, 0.78)][rng.randi() % 4], rng)
		x += rng.randf_range(1.8, 4.5)


# ---------------------------------------------------------------- Muell

static func saecke(n: RefCounted, p: Vector3, zahl: int, rng: RandomNumberGenerator) -> void:
	for i in zahl:
		var w := rng.randf() * TAU
		var r := 0.32 * sqrt(float(i))
		var g := rng.randf_range(0.26, 0.42)
		var f: Color = [Color(0.07, 0.07, 0.08), Color(0.1, 0.12, 0.16), Color(0.16, 0.24, 0.42), Color(0.75, 0.74, 0.7), Color(0.62, 0.55, 0.14)][rng.randi() % 5]
		n.kugel(p + Vector3(cos(w) * r, g * 0.62, sin(w) * r), Vector3(g, g * 0.75, g * 0.9), f, Netz.GLATT, Netz.LACK, 7, 4)
	if zahl > 4:
		n.fest_duenn(p + Vector3(0, 0.3, 0), Vector3(1.1, 0.6, 1.1))


## Papier, Dosen, Flaschen, Pfuetzen auf dem Boden
static func streu(n: RefCounted, p: Vector3, weit: float, zahl: int, rng: RandomNumberGenerator, weit_z := -1.0) -> void:
	var k: RefCounted = n.fuer_klein()
	if weit_z < 0.0:
		weit_z = weit
	for i in int(zahl * 2.2):
		var q := p + Vector3(rng.randf_range(-weit, weit), 0.0, rng.randf_range(-weit_z, weit_z))
		match rng.randi() % 5:
			0, 1:
				var a := rng.randf() * TAU
				var x := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.12, 0.3)
				var z := Vector3(-x.z, 0, x.x) * 0.75
				# jedes Blatt auf eigener Hoehe, sonst flackert es, wo zwei uebereinander liegen
				q.y += 0.034 + 0.05 * (i + fposmod(q.x * 7.31 + q.z * 3.17, 1.0) * 0.4) / maxf(zahl * 2.2, 8.0)
				k.platte(q - x + z, q + x + z, q + x - z, q - x - z, [Color(0.85, 0.84, 0.78), Color(0.7, 0.66, 0.5), Color(0.75, 0.3, 0.25), Color(0.4, 0.55, 0.7)][rng.randi() % 4])
			2, 3:
				var quer := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.BACK, PI * 0.5)
				var gruen := rng.randf() < 0.5
				k.rolle(q + Vector3(0, 0.05, 0), 0.04, 0.04, 0.2 if gruen else 0.12, Color(0.12, 0.3, 0.14) if gruen else Color.html(GRELL[rng.randi() % 8]), Netz.GLATT, Netz.LACK, 5, quer)
			4:
				_k(k, q.x - 0.14, q.x + 0.14, q.y, q.y + 0.09, q.z - 0.1, q.z + 0.1, Color(0.62, 0.48, 0.32))


## Sperrmuell: Sofa, Matratze, Kuehlschrank, Fernseher, Bretter ...
static func sperrmuell(n: RefCounted, p: Vector3, dreh: float, rng: RandomNumberGenerator) -> void:
	var o: RefCounted = n.fuer_mittel()
	var alt := ein(o, p, dreh)
	saecke(o, Vector3(1.7, 0, 0.4), rng.randi_range(4, 7), rng)
	match rng.randi() % 4:
		0:
			sofa(o, Vector3.ZERO, 0.0, rng)
		1:
			# Matratze an der Wand
			o.kiste(Vector3(0, 0.62, -0.15), Vector3(1.0, 1.9, 0.22), Color(0.72, 0.67, 0.55), Netz.STOFF, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.RIGHT, -0.35) * Basis(Vector3.BACK, 1.45))
			o.fest_duenn(Vector3(0, 0.5, 0), Vector3(1.9, 1.0, 0.7))
		2:
			_k(o, -0.33, 0.33, 0.0, 1.55, -0.32, 0.3, Color(0.85, 0.85, 0.82), Netz.GLATT, Netz.LACK)
			_k(o, -0.3, 0.3, 0.1, 1.1, 0.3, 0.34, Color(0.75, 0.75, 0.73), Netz.GLATT, Netz.LACK)
			o.fest_duenn(Vector3(0, 0.78, 0), Vector3(0.7, 1.56, 0.66))
			o.kiste(Vector3(-0.8, 0.28, 0.1), Vector3(0.65, 0.5, 0.45), Color(0.1, 0.1, 0.11), Netz.GLATT, Netz.LACK, 0.0, 0.5)
		3:
			for i in 5:
				o.kiste(Vector3(-0.4 + i * 0.12, 0.35 + i * 0.05, 0), Vector3(1.7, 0.05, 0.28), HOLZ, Netz.BRETTER, Netz.MATT, 0.0, rng.randf_range(-0.4, 0.4), false, Basis(Vector3.BACK, 0.35))
			o.fest_duenn(Vector3(-0.2, 0.3, 0), Vector3(1.6, 0.6, 0.6))
	setze(o, alt)
	streu(n, p, 2.6, 8, rng)


## Altes Sofa, auf dem zwei sitzen koennen (Blick nach +z)
static func sofa(n: RefCounted, p: Vector3, dreh: float, rng: RandomNumberGenerator) -> void:
	var f: Color = [Color(0.42, 0.2, 0.16), Color(0.3, 0.33, 0.22), Color(0.36, 0.3, 0.24), Color(0.25, 0.28, 0.36)][rng.randi() % 4]
	var alt := ein(n, p, dreh)
	# vorn nicht tiefer als 0,22: sonst gehen die Unterschenkel durch das Sofa
	_k(n, -0.92, 0.92, 0.1, 0.42, -0.4, 0.2, f, Netz.STOFF)
	_k(n, -0.92, 0.92, 0.42, 0.86, -0.46, -0.16, f, Netz.STOFF)
	for s in [-1.0, 1.0]:
		_k(n, s * 1.05 - 0.13, s * 1.05 + 0.13, 0.05, 0.62, -0.46, 0.24, f.darkened(0.15), Netz.STOFF)
		n.platz("sitzen", Vector3(s * 0.45, 0, 0))
	n.fest_duenn(Vector3(0, 0.2, -0.1), Vector3(2.3, 0.4, 0.62))
	n.fest_duenn(Vector3(0, 0.45, -0.32), Vector3(2.3, 0.85, 0.28))
	setze(n, alt)


static func reifen(n: RefCounted, p: Vector3, hoch: int) -> void:
	for i in hoch:
		var q := p + Vector3(0.06 * (i % 3) - 0.06, i * 0.2, 0.05 * ((i * 2) % 3))
		n.rolle(q, 0.33, 0.33, 0.19, Color(0.06, 0.06, 0.065), Netz.GLATT, Netz.MATT, 9)
	n.rolle(p + Vector3(0, hoch * 0.2 - 0.01, 0), 0.17, 0.17, 0.012, Color(0.02, 0.02, 0.02), Netz.GLATT, Netz.MATT, 7)
	n.fest_duenn(p + Vector3(0, hoch * 0.1, 0), Vector3(0.66, hoch * 0.2, 0.66))


static func einkaufswagen(n: RefCounted, p: Vector3, dreh: float, liegt: bool, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	var alt := ein(n, p, dreh)
	if liegt:
		setze(n, n.basis * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.45, 0.28, 0)))
	var f := Color(0.6, 0.62, 0.64)
	for y in [0.45, 0.65, 0.85]:
		for s in [-1.0, 1.0]:
			k.kiste(Vector3(s * 0.27, y, 0), Vector3(0.02, 0.02, 0.85), f, Netz.GLATT, Netz.METALL, 0.0)
			k.kiste(Vector3(0, y, s * 0.42), Vector3(0.54, 0.02, 0.02), f, Netz.GLATT, Netz.METALL, 0.0)
	for i in 6:
		for s in [-1.0, 1.0]:
			k.kiste(Vector3(s * 0.27, 0.65, -0.4 + i * 0.16), Vector3(0.012, 0.42, 0.012), f, Netz.GLATT, Netz.METALL, 0.0)
	k.kiste(Vector3(0, 0.44, 0), Vector3(0.54, 0.02, 0.85), f, Netz.GLATT, Netz.METALL, 0.0)
	k.kiste(Vector3(0, 0.95, -0.52), Vector3(0.6, 0.04, 0.04), Color(0.75, 0.15, 0.12), Netz.GLATT, Netz.LACK, 0.0)
	for s in [-1.0, 1.0]:
		k.kiste(Vector3(s * 0.24, 0.12, 0), Vector3(0.03, 0.03, 0.9), f, Netz.GLATT, Netz.METALL, 0.0)
		k.kiste(Vector3(s * 0.25, 0.5, -0.46), Vector3(0.03, 0.8, 0.03), f, Netz.GLATT, Netz.METALL, 0.0)
	if not liegt:
		saecke(k, Vector3(0, 0.45, 0), 3, rng)
	setze(n, alt)
	n.fest_duenn(p + Vector3(0, 0.4, 0), Vector3(0.7, 0.8, 0.7))


## Brennendes Fass. Rauch und Flackern macht kern/feuer.gd, ringsum stehen Leute.
static func feuertonne(n: RefCounted, p: Vector3) -> void:
	n.rolle(p, 0.29, 0.29, 0.88, ROST, Netz.BLECH, Netz.MATT, 9, Basis(), false)
	for y in [0.0, 0.42, 0.84]:
		n.rolle(p + Vector3(0, y, 0), 0.31, 0.31, 0.05, ROST.darkened(0.3), Netz.GLATT, Netz.MATT, 9, Basis(), false)
	n.rolle(p + Vector3(0, 0.74, 0), 0.27, 0.27, 0.01, Color(1.0, 0.35, 0.05), Netz.GLATT, Netz.LEUCHT, 9)
	n.fest_duenn(p + Vector3(0, 0.44, 0), Vector3(0.6, 0.88, 0.6))
	n.platz("glut", p + Vector3(0, 0.88, 0))
	for i in 4:
		var w := 0.5 + i * TAU / 4.0
		n.platz("feuer", p + Vector3(sin(w), 0, cos(w)) * 0.95, w + PI)


# ---------------------------------------------------------------- Autos

## Schrottauto. art wie in stadt/auto.gd; raeder false = steht auf Steinen; platt = Hoehe zusammengedrueckt
static func auto(n: RefCounted, p: Vector3, dreh: float, art: String, farbe: Color, raeder := true, platt := 1.0) -> void:
	var g := Netz.new()
	g.klein = g
	Auto._forme(g, g, g, farbe, art)
	for i in g.v.size():
		# Rost, stumpfer Lack, tote Lampen
		if int(g.uv[i].y + 0.5) == Netz.LACK or int(g.uv[i].y + 0.5) == Netz.LEUCHT:
			g.uv[i].y = Netz.MATT
			var r := sin(g.v[i].x * 9.0 + g.v[i].z * 5.0) + cos(g.v[i].y * 13.0 + g.v[i].z * 3.0)
			if r > 0.7:
				g.c[i] = g.c[i].lerp(ROST, 0.8)
	if raeder and platt > 0.9:
		for i in 4:
			g.rolle(Vector3(0.68 if i % 2 else -0.68, 0.3, 1.32 if i < 2 else -1.32), 0.31, 0.31, 0.2, Color(0.07, 0.07, 0.08), Netz.GLATT, Netz.MATT, 9, Basis(Vector3.BACK, PI * 0.5 if i % 2 == 0 else -PI * 0.5))
	elif platt > 0.9:
		for i in 4:
			g.kiste(Vector3(0.62 if i % 2 else -0.62, 0.13, 1.2 if i < 2 else -1.2), Vector3(0.36, 0.26, 0.24), Color(0.55, 0.53, 0.5), Netz.BETON, Netz.MATT, 0.0)
	var o: RefCounted = n.fuer_mittel()
	o.dazu(g, Transform3D(Basis(Vector3.UP, dreh) * Basis.from_scale(Vector3(1, platt, 1)), p))
	var m: Dictionary = Auto.ARTEN[art]
	n.fest_kiste(p + Vector3(0, 0.5 * platt, 0), Vector3(1.8, 1.0 * platt, m.lang * 2.0), dreh)
	n.fest_kiste(p + Basis(Vector3.UP, dreh) * Vector3(0, (0.5 + m.hoch * 0.5) * platt, -0.4), Vector3(1.55, (m.hoch - 1.0) * platt, 1.9), dreh)


# ---------------------------------------------------------------- Strasse und Hof

## Peitschenlaterne aus Beton (kaputt: haengt, brennt nicht). Der Arm zeigt nach +z.
static func laterne(n: RefCounted, p: Vector3, dreh: float, kaputt: bool) -> void:
	var alt := ein(n, p, dreh)
	n.rolle(Vector3(0, -0.4, 0), 0.13, 0.08, 7.4, Color(0.58, 0.57, 0.54), Netz.BETON, Netz.MATT, 6)
	n.kiste(Vector3(0, 7.05, 0.75), Vector3(0.07, 0.07, 1.6), EISEN, Netz.GLATT, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.RIGHT, -0.12))
	if kaputt:
		n.kiste(Vector3(0, 6.75, 1.5), Vector3(0.24, 0.14, 0.6), Color(0.4, 0.4, 0.4), Netz.GLATT, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.RIGHT, 1.2))
	else:
		n.kiste(Vector3(0, 7.13, 1.6), Vector3(0.24, 0.12, 0.6), Color(0.4, 0.4, 0.4), Netz.GLATT, Netz.MATT, 0.0)
		n.kiste(Vector3(0, 7.05, 1.6), Vector3(0.18, 0.06, 0.46), Color(1.0, 0.85, 0.55), Netz.GLATT, Netz.LEUCHT, 0.0)
	n.fest_duenn(Vector3(0, 1.5, 0), Vector3(0.26, 3.0, 0.26))
	setze(n, alt)


static func bank(n: RefCounted, p: Vector3, dreh: float, kaputt: bool) -> void:
	var alt := ein(n, p, dreh)
	var f: Color = [Color(0.36, 0.42, 0.3), Color(0.5, 0.36, 0.24)][int(absf(p.x)) % 2]
	for s in [-0.7, 0.7]:
		_k(n, s - 0.12, s + 0.12, 0.0, 0.38, -0.22, 0.24, Color(0.6, 0.59, 0.56), Netz.BETON)
	for i in (2 if kaputt else 3):
		_k(n, -0.95, 0.95, 0.38, 0.43, -0.22 + i * 0.16, -0.09 + i * 0.16, f, Netz.BRETTER)
	if not kaputt:
		for s in [-0.7, 0.7]:
			_k(n, s - 0.03, s + 0.03, 0.4, 0.85, -0.32, -0.27, EISEN)
		for i in 2:
			_k(n, -0.95, 0.95, 0.55 + i * 0.18, 0.67 + i * 0.18, -0.27, -0.23, f, Netz.BRETTER)
		n.fest_duenn(Vector3(0, 0.5, -0.28), Vector3(1.9, 0.95, 0.1))
	n.fest_duenn(Vector3(0, 0.21, 0), Vector3(1.9, 0.42, 0.5))
	for s in [-0.45, 0.45]:
		n.platz("sitzen", Vector3(s, 0, 0))
	setze(n, alt)


## Mannshohe Betonplatten mit Rautenmuster, von (0) bis L entlang x, beschmiert auf der +z-Seite
static func betonzaun(n: RefCounted, p: Vector3, dreh: float, L: float, rng: RandomNumberGenerator, bunt := true) -> void:
	var alt := ein(n, p, dreh)
	var zahl := maxi(1, roundi(L / 2.6))
	var b := L / zahl
	var beton := Color(0.6, 0.59, 0.55)
	for i in zahl:
		if rng.randf() < 0.05 and i > 0 and i < zahl - 1:
			# umgekippte Platte
			n.kiste(Vector3((i + 0.5) * b, 0.25, 0.9), Vector3(b - 0.1, 0.12, 2.2), beton.darkened(0.1), Netz.BETON, Netz.MATT, 0.0, 0.1, false, Basis(Vector3.RIGHT, 0.12))
			n.fest_duenn(Vector3((i + 0.5) * b, 0.2, 0.9), Vector3(b - 0.1, 0.4, 2.1))
			continue
		var x0 := i * b
		_k(n, x0 + 0.05, x0 + b - 0.05, 0.0, 2.3, -0.05, 0.05, beton.darkened(rng.randf() * 0.12), Netz.BETON)
		n.fest_duenn(Vector3(x0 + b * 0.5, 1.15, 0), Vector3(b, 2.3, 0.14))
	for i in zahl + 1:
		_k(n, i * b - 0.08, i * b + 0.08, 0.0, 2.45, -0.1, 0.1, beton.darkened(0.15), Netz.BETON)
	if bunt:
		var hier: Transform3D = n.basis
		setze(n, hier * Transform3D(Basis(), Vector3(0, 0, 0.05)))
		beschmiere(n, L, 0.1, 0.8, rng)
	setze(n, alt)


## Treppe den Hang hinauf nach +z, von (z0, y0) bis (z1, y1), mit rostigem Gelaender
static func treppe(n: RefCounted, x: float, z0: float, y0: float, z1: float, y1: float) -> void:
	var zahl := roundi((y1 - y0) / 0.17)
	var b := 1.3
	var tritt := (z1 - z0) / zahl
	var beton := Color(0.62, 0.61, 0.57)
	for i in zahl:
		var y := y0 + (y1 - y0) * (i + 1) / zahl
		_k(n, x - b, x + b, y - 0.45, y, z0 + i * tritt, z0 + (i + 1) * tritt, beton.darkened(0.06 * (i % 3)), Netz.BETON)
	var h := (y1 - y0) / zahl
	n.fest_dach([Vector3(x - b, y0 + h, z0), Vector3(x + b, y0 + h, z0), Vector3(x - b, y1, z1 - tritt), Vector3(x + b, y1, z1 - tritt),
		Vector3(x - b, y1, z1), Vector3(x + b, y1, z1), Vector3(x - b, y0, z0 - tritt), Vector3(x + b, y0, z0 - tritt),
		Vector3(x - b, y0 - 1.5, z0), Vector3(x + b, y0 - 1.5, z0), Vector3(x - b, y1 - 1.5, z1), Vector3(x + b, y1 - 1.5, z1)])
	for s in [-1.0, 1.0]:
		var q: float = x + s * (b + 0.06)
		n.schlauch([Vector3(q, y0 + 0.95, z0), Vector3(q, y1 + 0.95, z1)], 0.035, ROST)
		for i in 8:
			var t := (i + 0.5) / 8.0
			n.fest_duenn(Vector3(q, lerpf(y0, y1, t) + 0.45, lerpf(z0, z1, t)), Vector3(0.1, 1.0, (z1 - z0) / 8.0))
		for i in 5:
			var t := i / 4.0
			_k(n, q - 0.03, q + 0.03, lerpf(y0, y1, t) - 0.4, lerpf(y0, y1, t) + 0.95, lerpf(z0, z1, t) - 0.03, lerpf(z0, z1, t) + 0.03, ROST)


static func waesche(n: RefCounted, p: Vector3, dreh: float, L: float, rng: RandomNumberGenerator) -> void:
	var o: RefCounted = n.fuer_mittel()
	var alt := ein(o, p, dreh)
	for s in [0.0, L]:
		_k(o, s - 0.05, s + 0.05, 0.0, 2.0, -0.05, 0.05, ROST)
		_k(o, s - 0.05, s + 0.05, 1.95, 2.05, -0.7, 0.7, ROST)
		o.fest_duenn(Vector3(s, 1.0, 0), Vector3(0.12, 2.0, 0.12))
	for z in [-0.6, 0.0, 0.6]:
		o.schlauch([Vector3(0, 2.02, z), Vector3(L * 0.5, 1.9, z), Vector3(L, 2.02, z)], 0.008, Color(0.8, 0.8, 0.8), Netz.MATT, 3)
		var x := 0.4 + rng.randf()
		while x < L - 1.0:
			var b := rng.randf_range(0.4, 0.95)
			var h := rng.randf_range(0.5, 1.1)
			if rng.randf() < 0.65:
				_k(o, x, x + b, 1.9 - h, 1.9, z - 0.012, z + 0.012, [Color(0.85, 0.84, 0.8), Color(0.5, 0.2, 0.2), Color(0.25, 0.35, 0.5), Color(0.6, 0.55, 0.4), Color(0.2, 0.2, 0.23)][rng.randi() % 5], Netz.STOFF)
			x += b + 0.15
	setze(o, alt)


static func spielplatz(n: RefCounted, p: Vector3, dreh: float, rng: RandomNumberGenerator) -> void:
	var o: RefCounted = n.fuer_mittel()
	var alt := ein(o, p, dreh)
	var rot := Color(0.55, 0.22, 0.16)
	var gelb := Color(0.65, 0.52, 0.2)
	# Rutsche
	o.kiste(Vector3(-3.0, 0.95, 0.7), Vector3(0.6, 0.05, 2.9), Color(0.55, 0.56, 0.57), Netz.BLECH, Netz.METALL, 0.0, 0.0, false, Basis(Vector3.RIGHT, 0.62))
	_k(o, -3.35, -2.65, 1.72, 1.8, -1.1, -0.4, rot)
	for s in [-3.3, -2.7]:
		_k(o, s - 0.03, s + 0.03, 0.0, 2.5, -1.1, -1.04, rot)
		_k(o, s - 0.03, s + 0.03, 0.0, 1.75, -0.45, -0.39, rot)
	for i in 6:
		_k(o, -3.3, -2.7, 0.25 + i * 0.27, 0.3 + i * 0.27, -1.1, -1.05, gelb)
	o.fest_duenn(Vector3(-3.0, 0.9, -0.7), Vector3(0.75, 1.8, 0.8))
	# Schaukelgestell: eine Schaukel fehlt, eine haengt schief
	for s in [0.0, 3.4]:
		for t in [-1.0, 1.0]:
			o.schlauch([Vector3(s, 2.3, 0), Vector3(s, 0, t * 0.8)], 0.04, rot)
		o.fest_duenn(Vector3(s, 1.1, 0), Vector3(0.14, 2.2, 1.0))
	o.schlauch([Vector3(0, 2.3, 0), Vector3(3.4, 2.3, 0)], 0.04, rot)
	for t in [[0.7, 0.55, 0.55], [1.15, 0.55, 0.55], [2.3, 1.4, 2.3]]:
		o.schlauch([Vector3(t[0], 2.3, 0), Vector3(t[0], t[1], 0)], 0.012, EISEN, Netz.MATT, 3)
	_k(o, 0.65, 1.2, 0.5, 0.55, -0.12, 0.12, gelb, Netz.BRETTER)
	# Klettergeruest
	for a in 4:
		for b in 3:
			_k(o, 5.4 + b * 0.8 - 0.025, 5.4 + b * 0.8 + 0.025, 0.0, 1.9, -1.2 + a * 0.8 - 0.025, -1.2 + a * 0.8 + 0.025, gelb)
	for y in [0.65, 1.25, 1.88]:
		for a in 4:
			_k(o, 5.4, 7.0, y - 0.02, y + 0.02, -1.22 + a * 0.8, -1.18 + a * 0.8, rot)
		for b in 3:
			_k(o, 5.38 + b * 0.8, 5.42 + b * 0.8, y - 0.02, y + 0.02, -1.2, 1.2, rot)
	o.fest_duenn(Vector3(6.2, 0.95, 0), Vector3(1.7, 1.9, 2.5))
	streu(o, Vector3(2, 0, 1), 4.0, 14, rng)
	setze(o, alt)


## Teppichstange, wie sie vor jedem Block steht
static func stange(n: RefCounted, p: Vector3, dreh: float) -> void:
	var alt := ein(n, p, dreh)
	for s in [-1.4, 1.4]:
		_k(n, s - 0.05, s + 0.05, 0.0, 2.0, -0.05, 0.05, ROST)
		n.fest_duenn(Vector3(s, 1.0, 0), Vector3(0.14, 2.0, 0.14))
	n.schlauch([Vector3(-1.4, 2.0, 0), Vector3(1.4, 2.0, 0)], 0.045, ROST)
	n.kiste(Vector3(0.3, 1.5, 0), Vector3(1.3, 1.1, 0.05), Color(0.45, 0.16, 0.14), Netz.STOFF, Netz.MATT, 0.0)
	setze(n, alt)


## Fernwaermerohre ueber der Erde, entlang x von 0 bis L; bei "tor" gehen sie als Bogen ueber den Weg
static func rohre(n: RefCounted, p: Vector3, dreh: float, L: float, tor: float) -> void:
	var alt := ein(n, p, dreh)
	var f := Color(0.62, 0.63, 0.62)
	for z in [-0.35, 0.35]:
		var weg := [Vector3(0, 0.75, z), Vector3(tor - 2.4, 0.75, z), Vector3(tor - 2.4, 3.9, z), Vector3(tor + 2.4, 3.9, z), Vector3(tor + 2.4, 0.75, z), Vector3(L, 0.75, z)] if tor > 0.0 else [Vector3(0, 0.75, z), Vector3(L, 0.75, z)]
		for i in weg.size() - 1:
			var d: Vector3 = weg[i + 1] - weg[i]
			var y := d.normalized()
			var x := y.cross(Vector3.BACK).normalized()
			n.rolle(weg[i], 0.24, 0.24, d.length(), f if z < 0.0 else f.darkened(0.12), Netz.BLECH, Netz.MATT, 8, Basis(x, y, x.cross(y)))
	# Isolierung haengt in Fetzen
	var x := 2.0
	while x < L - 1.0:
		if tor <= 0.0 or absf(x - tor) > 3.4:
			n.rolle(Vector3(x, 0.75, 0.35), 0.27, 0.27, 0.7, Color(0.62, 0.52, 0.28), Netz.STOFF, Netz.MATT, 7, Basis(Vector3.BACK, -PI * 0.5))
			_k(n, x - 0.15, x + 0.15, 0.0, 0.55, -0.6, 0.6, Color(0.6, 0.59, 0.56), Netz.BETON)
		x += 4.4
	for t in ([[0.0, tor - 2.15], [tor + 2.15, L]] if tor > 0.0 else [[0.0, L]]):
		n.fest_kiste(Vector3((t[0] + t[1]) * 0.5, 0.5, 0), Vector3(t[1] - t[0], 1.0, 1.2))
	if tor > 0.0:
		n.fest_kiste(Vector3(tor, 3.9, 0), Vector3(5.2, 0.5, 1.2))
		for s in [-2.4, 2.4]:
			n.fest_kiste(Vector3(tor + s, 2.3, 0), Vector3(0.5, 3.0, 1.2))
	setze(n, alt)


## Zelt aus Planen, davor liegt einer
static func zelt(n: RefCounted, p: Vector3, dreh: float, rng: RandomNumberGenerator) -> void:
	var o: RefCounted = n.fuer_mittel()
	var alt := ein(o, p, dreh)
	var f: Color = [Color(0.2, 0.36, 0.55), Color(0.25, 0.4, 0.28), Color(0.55, 0.5, 0.42), Color(0.6, 0.34, 0.16)][rng.randi() % 4]
	var h := 1.55
	for s in [-1.0, 1.0]:
		o.platte(Vector3(s * 1.15, 0, 1.3), Vector3(s * 1.15, 0, -1.3), Vector3(0, h, -1.1), Vector3(0, h, 1.1), f, Netz.STOFF)
		o.platte(Vector3(s * 1.1, 0, -1.3), Vector3(s * 1.1, 0, 1.3), Vector3(0, h - 0.05, 1.1), Vector3(0, h - 0.05, -1.1), f.darkened(0.5), Netz.STOFF)
	o.platte(Vector3(1.15, 0, -1.3), Vector3(-1.15, 0, -1.3), Vector3(0, h, -1.1), Vector3(0, h, -1.1), f.darkened(0.2), Netz.STOFF)
	o.platte(Vector3(-1.15, 0, 1.3), Vector3(-0.2, 0, 1.32), Vector3(0, h, 1.1), Vector3(0, h, 1.1), f.lightened(0.1), Netz.STOFF)
	_k(o, -0.8, 0.8, 0.01, 0.14, -1.1, 1.0, Color(0.5, 0.45, 0.4), Netz.STOFF)
	o.fest_kiste(Vector3(0, 0.55, 0), Vector3(1.6, 1.1, 2.4))
	saecke(o, Vector3(1.6, 0, 0.8), 4, rng)
	streu(o, Vector3(0, 0, 2.0), 1.6, 8, rng)
	o.platz("kauern", Vector3(-1.45, 0, 1.0), rng.randf_range(-0.4, 0.4))
	setze(o, alt)
