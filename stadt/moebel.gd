extends RefCounted
## Alles, was auf Gehwegen und in Gassen steht. Gebaut in Seiten-Koordinaten:
## x = entlang, y = hoch (0 = Strasse), z = 0 an der Bordsteinkante, negativ = Richtung Haus.

const Netz := preload("res://bau/netz.gd")
const Plan := preload("res://stadt/plan.gd")
const Baum := preload("res://stadt/baum.gd")
const Schrift := preload("res://bau/schrift.gd")

const Y := 0.15                 # Gehweghoehe
const EISEN := Color(0.11, 0.13, 0.12)
const STRASSEN_X := ["SEESTRASSE", "PARKWEG", "MARKTGASSE", "LINDENALLEE", "HAFENSTRASSE", "ULMENWEG", "RINGSTRASSE"]
const STRASSEN_Z := ["1. ALLEE", "2. ALLEE", "3. ALLEE", "4. ALLEE", "5. ALLEE", "6. ALLEE", "7. ALLEE"]


static func _k(n: RefCounted, mitte: Vector3, gr: Vector3, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	n.kiste(mitte, gr, farbe, schicht, art, 0.0)


static func laterne(n: RefCounted, x: float) -> void:
	var p := Vector3(x, Y, -0.55)
	n.rolle(p, 0.19, 0.13, 0.5, EISEN, Netz.GLATT, Netz.METALL, 8)
	n.rolle(p + Vector3(0, 0.5, 0), 0.08, 0.055, 4.2, EISEN, Netz.GLATT, Netz.METALL, 6)
	var k: RefCounted = n.fuer_klein()
	k.rolle(p + Vector3(0, 4.7, 0), 0.13, 0.24, 0.08, EISEN, Netz.GLATT, Netz.METALL, 6)
	n.rolle(p + Vector3(0, 4.78, 0), 0.2, 0.24, 0.45, Color(0.95, 0.9, 0.7), Netz.GLATT, Netz.LEUCHT, 6)
	n.rolle(p + Vector3(0, 5.23, 0), 0.32, 0.04, 0.22, EISEN, Netz.GLATT, Netz.METALL, 6)
	n.fest_duenn(p + Vector3(0, 1.5, 0), Vector3(0.28, 3.0, 0.28))


static func muelleimer(n: RefCounted, x: float) -> void:
	n.ding("muelleimer", Vector3(x, Y + 0.55, -0.6))


static func bank(n: RefCounted, x: float, z := -1.3) -> void:
	var holz := Color(0.55, 0.37, 0.22)
	var k: RefCounted = n.fuer_klein()
	for i in 3:
		_k(n, Vector3(x, Y + 0.38, z + 0.15 - i * 0.16), Vector3(1.8, 0.05, 0.13), holz, Netz.BRETTER)
		_k(k, Vector3(x, Y + 0.57 + i * 0.15, z - 0.3), Vector3(1.8, 0.11, 0.04), holz, Netz.BRETTER)
	for dx in [-0.8, 0.8]:
		_k(k, Vector3(x + dx, Y + 0.18, z), Vector3(0.07, 0.36, 0.5), EISEN, Netz.GLATT, Netz.METALL)
		_k(k, Vector3(x + dx, Y + 0.65, z - 0.35), Vector3(0.06, 0.55, 0.05), EISEN, Netz.GLATT, Netz.METALL)
	n.fest_duenn(Vector3(x, Y + 0.21, z), Vector3(1.85, 0.42, 0.56))
	n.platz("sitzen", Vector3(x - 0.45, Y, z))
	n.platz("sitzen", Vector3(x + 0.45, Y, z))
	n.fest_duenn(Vector3(x, Y + 0.5, z - 0.3), Vector3(1.85, 1.0, 0.1))


static func haltestelle(n: RefCounted, x: float, name: String) -> void:
	var k: RefCounted = n.fuer_klein()
	var stahl := Color(0.35, 0.38, 0.42)
	for dx in [-1.9, 1.9]:
		for z in [-2.1, -0.85]:
			n.rolle(Vector3(x + dx, Y, z), 0.05, 0.05, 2.5, stahl, Netz.GLATT, Netz.METALL, 6)
			n.fest_duenn(Vector3(x + dx, Y + 1.25, z), Vector3(0.1, 2.5, 0.1))
	_k(n, Vector3(x, Y + 2.56, -1.45), Vector3(4.2, 0.12, 1.7), Color(0.2, 0.34, 0.5), Netz.BLECH)
	# Rueckwand aus Glas
	_k(n, Vector3(x, Y + 1.35, -2.12), Vector3(3.7, 1.7, 0.03), Color(0.16, 0.26, 0.34), Netz.GLATT, Netz.METALL)
	for dx in [-1.85, 0.0, 1.85]:
		_k(k, Vector3(x + dx, Y + 1.35, -2.09), Vector3(0.05, 1.75, 0.05), stahl, Netz.GLATT, Netz.METALL)
	n.fest_duenn(Vector3(x, Y + 1.3, -2.12), Vector3(3.8, 1.9, 0.08))
	bank(n, x - 0.5, -1.65)
	# Plakat und Haltestellenschild
	_k(n, Vector3(x + 1.35, Y + 1.35, -2.07), Vector3(0.8, 1.2, 0.03), Color(0.9, 0.72, 0.25))
	n.rolle(Vector3(x + 2.6, Y, -0.45), 0.045, 0.045, 3.0, stahl, Netz.GLATT, Netz.METALL, 6)
	_k(n, Vector3(x + 2.6, Y + 2.85, -0.45), Vector3(0.95, 0.62, 0.05), Color(0.12, 0.35, 0.65))
	Schrift.schreibe(k, Vector3(x + 2.6, Y + 2.97, -0.41), "BUS", 0.24, Color.WHITE, Netz.MATT)
	Schrift.schreibe(k, Vector3(x + 2.6, Y + 2.68, -0.41), name, 0.1, Color.WHITE, Netz.MATT)


static func hydrant(n: RefCounted, x: float) -> void:
	var p := Vector3(x, Y, -0.45)
	var rot := Color(0.72, 0.14, 0.1)
	n.rolle(p, 0.15, 0.13, 0.6, rot, Netz.GLATT, Netz.LACK, 8)
	n.kugel(p + Vector3(0, 0.6, 0), Vector3(0.15, 0.14, 0.15), rot, Netz.GLATT, Netz.LACK, 8, 4, 0.0)
	_k(n.fuer_klein(), p + Vector3(0, 0.38, 0), Vector3(0.44, 0.12, 0.12), rot.darkened(0.15))
	n.fest_duenn(p + Vector3(0, 0.38, 0), Vector3(0.34, 0.76, 0.34))


static func briefkasten(n: RefCounted, x: float) -> void:
	var p := Vector3(x, Y, -0.65)
	var gelb := Color(0.93, 0.72, 0.1)
	_k(n, p + Vector3(0, 0.75, 0), Vector3(0.55, 0.75, 0.42), gelb, Netz.BLECH)
	_k(n.fuer_klein(), p + Vector3(0, 1.0, 0.22), Vector3(0.34, 0.04, 0.02), EISEN)
	n.rolle(p, 0.07, 0.07, 0.4, EISEN, Netz.GLATT, Netz.METALL, 6)
	n.fest_duenn(p + Vector3(0, 0.6, 0), Vector3(0.55, 1.15, 0.42))


## Zeitungskaesten in Reihe
static func zeitungen(n: RefCounted, x: float, rng: RandomNumberGenerator) -> void:
	for i in rng.randi_range(2, 4):
		var f := Color.from_hsv(rng.randf(), 0.65, 0.6)
		n.ding("zeitung", Vector3(x + i * 0.55, Y + 0.51, -0.7), 0.0, f)


static func radstaender(n: RefCounted, x: float, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	var stahl := Color(0.6, 0.62, 0.65)
	for i in 4:
		var a := x + i * 0.7
		k.schlauch([Vector3(a, Y, -0.5), Vector3(a, Y + 0.8, -0.6), Vector3(a, Y + 0.8, -1.3), Vector3(a, Y, -1.4)], 0.03, stahl, Netz.METALL)
	n.fest_duenn(Vector3(x + 1.05, Y + 0.4, -0.95), Vector3(2.2, 0.8, 0.9))
	# zwei abgestellte Raeder
	for i in [0, 2]:
		if rng.randf() < 0.3:
			continue
		var a: float = x + i * 0.7 + 0.12
		var f := Color.from_hsv(rng.randf(), 0.7, 0.55)
		for z in [-0.55, -1.45]:
			var rad: Array = []
			for w in 11:
				rad.append(Vector3(a, Y + 0.33 + sin(TAU * w / 10.0) * 0.33, z + cos(TAU * w / 10.0) * 0.33))
			k.schlauch(rad, 0.025, EISEN, Netz.MATT, 3)
		k.schlauch([Vector3(a, Y + 0.33, -0.55), Vector3(a, Y + 0.75, -0.75), Vector3(a, Y + 0.33, -1.0), Vector3(a, Y + 0.33, -0.55)], 0.025, f, Netz.LACK, 3)
		k.schlauch([Vector3(a, Y + 0.75, -0.75), Vector3(a, Y + 0.72, -1.25), Vector3(a, Y + 0.33, -1.0)], 0.025, f, Netz.LACK, 3)
		k.schlauch([Vector3(a, Y + 0.33, -1.45), Vector3(a, Y + 0.95, -1.22)], 0.025, f, Netz.LACK, 3)


static func blumenkasten(n: RefCounted, x: float, rng: RandomNumberGenerator) -> void:
	_k(n, Vector3(x, Y + 0.25, -0.8), Vector3(2.2, 0.5, 0.8), Color(0.55, 0.53, 0.5), Netz.BETON)
	for i in 3:
		Baum.busch(n, Vector3(x - 0.65 + i * 0.65, Y + 0.45, -0.8), 0.38, rng)
	n.fest_duenn(Vector3(x, Y + 0.4, -0.8), Vector3(2.2, 0.8, 0.8))


## Baum in Scheibe mit Eisenrost
static func strassenbaum(n: RefCounted, x: float, rng: RandomNumberGenerator) -> void:
	_k(n, Vector3(x, Y + 0.012, -0.9), Vector3(1.3, 0.02, 1.3), Color(0.2, 0.19, 0.18), Netz.BLECH)
	Baum.pflanze(n, Vector3(x, Y, -0.9), rng.randf_range(5.0, 6.5), rng)


static func ampel(n: RefCounted, x: float, nach: float) -> void:
	var p := Vector3(x, Y, -0.6)
	n.rolle(p, 0.11, 0.09, 5.6, EISEN, Netz.GLATT, Netz.METALL, 8)
	n.schlauch([p + Vector3(0, 5.4, 0), p + Vector3(0, 5.6, 3.6)], 0.07, EISEN, Netz.METALL)
	var k: RefCounted = n.fuer_klein()
	for o in [p + Vector3(0, 5.25, 3.6), p + Vector3(nach * 0.22, 3.4, 0)]:
		_k(n, o, Vector3(0.34, 0.95, 0.34), Color(0.9, 0.7, 0.1), Netz.BLECH)
		# dunkle Glaeser; die leuchtende Lampe setzt kern/verkehr.gd davor
		var farben := [Color(0.28, 0.06, 0.05), Color(0.28, 0.2, 0.05), Color(0.05, 0.2, 0.09)]
		for i in 3:
			_k(k, o + Vector3(nach * 0.18, 0.28 - i * 0.28, 0), Vector3(0.03, 0.18, 0.18), farben[i])
		n.ampeln.append([n.basis * (o + Vector3(nach * 0.215, 0, 0)), (n.basis.basis * Vector3(nach, 0, 0)).normalized()])
	n.fest_duenn(p + Vector3(0, 1.5, 0), Vector3(0.24, 3.0, 0.24))


static func _platte_mit_text(k: RefCounted, mitte: Vector3, quer: bool, text: String) -> void:
	var breit := Schrift.breite(text, 0.17) + 0.2
	var gr := Vector3(0.04, 0.28, breit) if quer else Vector3(breit, 0.28, 0.04)
	k.kiste(mitte, gr, Color(0.05, 0.38, 0.22), Netz.GLATT, Netz.MATT, 0.0)
	var alt: Transform3D = k.basis
	for s in [1.0, -1.0]:
		var dreh: float = (PI * 0.5 if quer else 0.0) + (0.0 if s > 0 else PI)
		k.basis = alt * Transform3D(Basis(Vector3.UP, dreh), mitte)
		Schrift.schreibe(k, Vector3(0, 0, 0.045), text, 0.17, Color.WHITE, Netz.MATT, 0.012)
	k.basis = alt


## Eckpfosten mit den Namen beider Strassen (entlang = Name der Strasse an dieser Seite).
static func strassenschild(n: RefCounted, x: float, entlang: String, quer: String) -> void:
	var p := Vector3(x, Y, -0.35)
	n.rolle(p, 0.05, 0.05, 3.2, Color(0.55, 0.57, 0.6), Netz.GLATT, Netz.METALL, 6)
	var k: RefCounted = n.fuer_klein()
	_platte_mit_text(k, p + Vector3(0, 3.02, 0), false, entlang)
	_platte_mit_text(k, p + Vector3(0, 3.33, 0), true, quer)
	n.fest_duenn(p + Vector3(0, 1.5, 0), Vector3(0.12, 3.0, 0.12))


static func stoppschild(n: RefCounted, x: float) -> void:
	var p := Vector3(x, Y, -0.4)
	n.rolle(p, 0.04, 0.04, 2.3, Color(0.55, 0.57, 0.6), Netz.GLATT, Netz.METALL, 6)
	n.rolle(p + Vector3(-0.03, 2.55, 0), 0.42, 0.42, 0.06, Color(0.75, 0.1, 0.08), Netz.GLATT, Netz.MATT, 8, Basis(Vector3.BACK, -PI * 0.5))
	var k: RefCounted = n.fuer_klein()
	var alt: Transform3D = k.basis
	k.basis = alt * Transform3D(Basis(Vector3.UP, PI * 0.5), p + Vector3(0.05, 2.55, 0))
	Schrift.schreibe(k, Vector3.ZERO, "STOP", 0.2, Color.WHITE, Netz.MATT, 0.012)
	k.basis = alt
	n.fest_duenn(p + Vector3(0, 1.4, 0), Vector3(0.1, 2.8, 0.1))


## Gehweg einer Seite der Innenstadt bestuecken. L = Laenge von Ecke zu Ecke.
## gasse: in der Mitte muendet die Hintergasse. frei: Bereich ohne Moebel (Bahnhofstreppe).
static func stadt_seite(n: RefCounted, L: float, gasse: bool, frei: Vector2, entlang: String, quer: String, rng: RandomNumberGenerator) -> void:
	ampel(n, 1.1, 1.0)
	strassenschild(n, L - 1.0, entlang, quer)
	var mitte := L * 0.5
	var halt_seite := rng.randf() < 0.3
	var plan := {
		5.0: "muell", 9.0: "laterne", 13.0: "baum", 18.0: "baum", 22.5: "hydrant", 27.0: "laterne", 31.0: "baum", 35.5: "bank", 39.5: "baum",
		45.0: "laterne", 49.0: "rad", 60.0: "zeitung", 65.0: "laterne", 70.0: "baum", 75.0: "blumen", 80.0: "baum", 84.0: "laterne",
		88.5: "bank", 93.0: "baum", 97.0: "post", 101.0: "laterne", 105.0: "muell",
	}
	if not gasse:
		plan[54.5] = "baum"
	for x in plan:
		if x > frei.x and x < frei.y:
			continue
		if halt_seite and x >= 68.0 and x <= 77.0:
			continue
		match plan[x]:
			"muell": muelleimer(n, x)
			"laterne": laterne(n, x)
			"baum": strassenbaum(n, x, rng)
			"hydrant": hydrant(n, x)
			"bank": bank(n, x)
			"rad": radstaender(n, x - 1.0, rng)
			"zeitung": zeitungen(n, x, rng)
			"blumen": blumenkasten(n, x, rng)
			"post": briefkasten(n, x)
	if halt_seite and not (frei.x < 72.0 and frei.y > 72.0):
		haltestelle(n, 72.0, entlang)
	# Kanaldeckel und Gully auf der Fahrbahn
	for x in [20.0, 57.0, 91.0]:
		n.rolle(Vector3(x + rng.randf_range(-6.0, 6.0), 0.0, 3.0), 0.42, 0.42, 0.012, Color(0.22, 0.2, 0.19), Netz.BLECH, Netz.METALL, 10)
		_k(n, Vector3(x, 0.008, 0.3), Vector3(0.8, 0.012, 0.35), Color(0.12, 0.12, 0.13), Netz.BLECH)


## Wohnstrasse: ruhiger, mehr Baeume.
static func wohn_seite(n: RefCounted, L: float, gasse: bool, frei: Vector2, entlang: String, quer: String, rng: RandomNumberGenerator) -> void:
	if Plan.hat_ampel(Plan.kreuzung_bei(n.basis.origin)):
		ampel(n, 1.1, 1.0)
	else:
		stoppschild(n, 1.2)
	strassenschild(n, L - 1.0, entlang, quer)
	var x := 7.0
	var nr := 0
	while x < L - 5.0:
		if not (x > frei.x and x < frei.y) and not (gasse and absf(x - L * 0.5) < 4.0):
			match nr % 4:
				0: laterne(n, x)
				1, 3: strassenbaum(n, x, rng)
				2:
					if nr == 2:
						hydrant(n, x)
					elif nr == 6 and rng.randf() < 0.5:
						briefkasten(n, x)
					else:
						strassenbaum(n, x, rng)
		x += 7.0
		nr += 1


## Hafenstrasse: Laternen, Poller, Kisten, kaum Gruen.
static func hafen_seite(n: RefCounted, L: float, entlang: String, quer: String, rng: RandomNumberGenerator) -> void:
	if Plan.hat_ampel(Plan.kreuzung_bei(n.basis.origin)):
		ampel(n, 1.1, 1.0)
	else:
		stoppschild(n, 1.2)
	strassenschild(n, L - 1.0, entlang, quer)
	var x := 8.0
	var nr := 0
	while x < L - 6.0:
		match nr % 4:
			0, 2: laterne(n, x)
			1:
				for i in 3:
					n.rolle(Vector3(x + i * 1.4, Y, -0.5), 0.13, 0.12, 0.85, Color(0.85, 0.68, 0.14), Netz.GLATT, Netz.MATT, 8)
					n.fest_duenn(Vector3(x + i * 1.4, Y + 0.42, -0.5), Vector3(0.24, 0.85, 0.24))
			3:
				if rng.randf() < 0.5:
					hydrant(n, x)
				else:
					muelleimer(n, x)
		x += 9.0
		nr += 1


## Hintergasse (laeuft in Z-Richtung): Container, Saecke, Kisten an beiden Waenden.
static func gasse(n: RefCounted, m: Vector3, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	for seite in [-1.0, 1.0]:
		var z: float = m.z - 44.0 + rng.randf_range(0.0, 8.0)
		while z < m.z + 44.0:
			var x: float = m.x + seite * (Plan.GASSE * 0.5 - 0.65)
			var wurf := rng.randf()
			if wurf < 0.5:
				var f: Color = [Color(0.15, 0.3, 0.22), Color(0.16, 0.24, 0.42), Color(0.42, 0.18, 0.12)][rng.randi() % 3]
				n.ding("container", Vector3(x, 0.725, z), 0.0 if seite > 0 else PI, f)
			elif wurf < 0.72:
				for i in rng.randi_range(3, 6):
					var p := Vector3(x + rng.randf_range(-0.2, 0.3) * seite, 0.24, z + rng.randf_range(-0.8, 0.8))
					n.kugel(p, Vector3(0.34, 0.3, 0.34), Color(0.09, 0.09, 0.11) if i % 3 else Color(0.55, 0.57, 0.6), Netz.GLATT, Netz.LACK, 7, 4)
				n.fest_duenn(Vector3(x, 0.3, z), Vector3(0.9, 0.6, 1.8))
			else:
				for i in rng.randi_range(2, 4):
					# die vierte steht oben auf den ersten beiden
					n.ding("kiste", Vector3(x, 0.35 + (0.7 if i == 3 else 0.0), z - 0.8 + i * 0.75 - (1.9 if i == 3 else 0.0)), rng.randf_range(-0.06, 0.06))
			z += rng.randf_range(9.0, 17.0)
