extends RefCounted
## Der Fluss schneidet die beiden Huegel: Schlucht mit Felswand (Norden) oder altem Beton (Sueden), unterer Kai,
## hohe Bruecke von Huegel zu Huegel, oben an der Ostkante eine Aussichtsstrasse. Alles in Weltkoordinaten.
## Oben stehen auch die Werkzeuge fuer schraege Flaechen, die strand.gd und schrottstrand.gd mitbenutzen.

const Plan := preload("res://stadt/plan.gd")
const Netz := preload("res://bau/netz.gd")
const Fluss := preload("res://stadt/fluss.gd")
const Kram := preload("res://stadt/siedlung_kram.gd")
const Luxus := preload("res://stadt/villen_kram.gd")
const Villa := preload("res://stadt/villa.gd")
const Garten := preload("res://stadt/wohngarten.gd")
const Baum := preload("res://stadt/baum.gd")
const Auto := preload("res://stadt/auto.gd")

const W0 := Plan.SCHLUCHT_W
const O1 := Plan.SCHLUCHT_O
const FELS := Color(0.68, 0.58, 0.45)
const BETON := Color(0.55, 0.54, 0.51)
const WEISS := Color(0.94, 0.93, 0.89)
const HELL := Color(0.8, 0.75, 0.66)


# ---------------------------------------------------------------- Werkzeuge

static func _k(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	Kram._k(n, x0, x1, y0, y1, z0, z1, farbe, schicht, art)


static func _kf(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	Kram._k(n, x0, x1, y0, y1, z0, z1, farbe, schicht, art)
	n.fest_kiste(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0))


## Hoehe der Strasse bei z
static func H(z: float) -> float:
	return Plan.hang_roh(0.0, z)


## Gerade Stuecke der Zelle in z: ebene Querstrasse, steigendes Stueck (die unterste Querstrasse gehoert zur flachen Stadt)
static func abschnitte(zelle: Vector2i) -> Array:
	var z := zelle.y * Plan.RASTER
	var aus := [[z - 50.0, z + 50.0]]
	if zelle.y != Plan.HUEGEL_REIHE:
		aus.push_front([z - 74.0, z - 50.0])
	if zelle.y == Plan.HUEGEL_REIHE + 1:
		aus.append([z + 50.0, z + 74.0])
	return aus


## z-Werte der Zelle in Schritten von hoechstens s
static func schritte(zelle: Vector2i, s: float) -> Array:
	var aus := []
	for a in abschnitte(zelle):
		var zahl := ceili((a[1] - a[0]) / s)
		for i in zahl:
			aus.append(lerpf(a[0], a[1], float(i) / zahl))
	aus.append(abschnitte(zelle)[-1][1])
	return aus


## Gelaende (Plan.hang_roh) als sichtbare und feste Flaeche. farbe: (x, z) -> Color
## rauh: innere Ecken stehen bis zu so viele Meter vor oder zurueck (Fels)
static func gelaende(n: RefCounted, xs: Array, zs: Array, farbe: Callable, schicht: int, hoch := 0.0, dick := 6.0, rauh := 0.0) -> void:
	for i in xs.size() - 1:
		for j in zs.size() - 1:
			var e := []
			for q in [[i, j + 1], [i + 1, j + 1], [i + 1, j], [i, j]]:
				var p := Vector3(xs[q[0]], Plan.hang_roh(xs[q[0]], zs[q[1]]) + hoch, zs[q[1]])
				if rauh > 0.0 and q[0] > 0 and q[0] < xs.size() - 1 and absf(p.z) < 569.9 and p.y > 1.0:
					var w := sin(p.x * 12.9898 + p.z * 78.233) * 43758.5453
					var ab := (w - floorf(w) - 0.5) * 2.0 * rauh
					if q[0] == 1 or q[0] == xs.size() - 2:
						ab = -absf(ab)               # neben der Kante nie ueber die Strasse hinaus
					p.y = maxf(p.y + ab, 0.1)
				e.append(p)
			var f: Color = farbe.call((xs[i] + xs[i + 1]) * 0.5, (zs[j] + zs[j + 1]) * 0.5)
			var eben: bool = absf((e[0].y + e[2].y) - (e[1].y + e[3].y)) < 0.02
			if eben:
				n.platte(e[0], e[1], e[2], e[3], f, schicht)
				koerper(n, e, dick)
			else:
				for d in [[e[0], e[1], e[2]], [e[0], e[2], e[3]]]:
					n.platte(d[0], d[1], d[2], d[2], f, schicht)
					koerper(n, d, dick)


static func koerper(n: RefCounted, oben: Array, dick: float) -> void:
	var alle := oben.duplicate()
	for q: Vector3 in oben:
		alle.append(q + Vector3.DOWN * dick)
	n.fest_dach(alle)


## Balken laengs der Strasse, der mit ihr steigt: x0..x1, z0..z1, u..o ueber der Strasse
static func balken(n: RefCounted, x0: float, x1: float, z0: float, z1: float, u: float, o: float, farbe: Color, schicht := Netz.GLATT, fest := false, art := Netz.MATT) -> void:
	var ya := H(z0)
	var yb := H(z1)
	var p := []
	for y in [u, o]:
		p += [Vector3(x0, yb + y, z1), Vector3(x1, yb + y, z1), Vector3(x1, ya + y, z0), Vector3(x0, ya + y, z0)]
	if farbe.a > 0.0:
		n.platte(p[4], p[5], p[6], p[7], farbe, schicht, art)
		n.platte(p[3], p[2], p[1], p[0], farbe, schicht, art)
		for i in 4:
			n.platte(p[i], p[(i + 1) % 4], p[(i + 1) % 4 + 4], p[i + 4], farbe, schicht, art)
	if fest:
		n.fest_dach(p)


## Stuecke von z0 bis z1 ohne die Luecken [[a, b], ...]
static func ohne(z0: float, z1: float, luecken: Array) -> Array:
	var aus := [[z0, z1]]
	for l in luecken:
		var neu := []
		for s in aus:
			if l[1] <= s[0] or l[0] >= s[1]:
				neu.append(s)
				continue
			if l[0] > s[0]:
				neu.append([s[0], l[0]])
			if l[1] < s[1]:
				neu.append([l[1], s[1]])
		aus = neu
	return aus


## Bruestung an der Kante: im Norden weisse Balustrade, im Sueden beschmierte Betonwand
static func bruestung(n: RefCounted, zelle: Vector2i, x: float, luecken: Array, rng: RandomNumberGenerator) -> void:
	for a in abschnitte(zelle):
		for s in ohne(a[0], a[1], luecken):
			if zelle.y < 0:
				balken(n, x - 0.18, x + 0.18, s[0], s[1], 0.0, 0.3, WEISS.darkened(0.05), Netz.BETON)
				balken(n, x - 0.2, x + 0.2, s[0], s[1], 0.98, 1.12, WEISS, Netz.BETON)
				balken(n, x - 0.16, x + 0.16, s[0], s[1], 0.0, 1.12, Color(0, 0, 0, 0), 0, true)
				var zahl := int((s[1] - s[0]) / 0.9)
				for i in zahl:
					var z := lerpf(s[0], s[1], (i + 0.5) / zahl)
					if i % 9 == 4:
						_k(n, x - 0.26, x + 0.26, H(z) - 0.1, H(z) + 1.3, z - 0.26, z + 0.26, WEISS, Netz.BETON)
					else:
						_k(n.fuer_mittel(), x - 0.07, x + 0.07, H(z) + 0.25, H(z) + 1.0, z - 0.07, z + 0.07, WEISS)
			else:
				var z: float = s[0]
				while z < s[1] - 0.5:
					var bis := minf(z + 6.0, s[1])
					var o := 1.0
					if rng.randf() < 0.13:
						o = 0.45               # abgebrochen, der Stahl schaut heraus
						for i in 4:
							var q := lerpf(z + 0.4, bis - 0.4, i / 3.0)
							n.fuer_mittel().schlauch([Vector3(x, H(q) + 0.4, q), Vector3(x + rng.randf_range(-0.2, 0.2), H(q) + rng.randf_range(0.7, 1.05), q + 0.1)], 0.02, Kram.ROST)
					balken(n, x - 0.17, x + 0.17, z, bis - 0.05, -0.05, o, BETON.darkened(rng.randf() * 0.12), Netz.BETON, true)
					z = bis


## Koerper und Formen aus o schief uebernehmen: Kisten werden zu gekippten Koerpern
static func schief(n: RefCounted, o: RefCounted, t: Transform3D, farbe := Callable()) -> void:
	for q: RefCounted in [o, o.klein]:
		var ziel: RefCounted = n if q == o else n.fuer_klein()
		if farbe.is_valid():
			for i in q.c.size():
				q.c[i] = farbe.call(q.c[i], int(q.uv[i].y))
		var zahl: int = ziel.kisten.size()
		ziel.dazu(q, t)
		ziel.kisten.resize(zahl)
		for k: Array in q.kisten + q.duenn:
			brocken_fest(n, t * Transform3D(Basis(Vector3.UP, k[2]) * Basis(Vector3.BACK, k[3] if k.size() > 3 else 0.0), k[0]), k[1])
		for d: PackedVector3Array in q.daecher:
			n.daecher.append(t * d)


static func brocken_fest(n: RefCounted, t: Transform3D, gr: Vector3) -> void:
	var e := []
	for i in 8:
		e.append(t * (Vector3(1.0 if i & 1 else -1.0, 1.0 if i & 2 else -1.0, 1.0 if i & 4 else -1.0) * gr * 0.5))
	n.fest_dach(e)


## Gekippte Platte, sichtbar und fest
static func brocken(n: RefCounted, ort: Vector3, gr: Vector3, dreh: Basis, farbe: Color, schicht := Netz.BETON) -> void:
	n.kiste(ort, gr, farbe, schicht, Netz.MATT, 0.0, 0.0, false, dreh)
	brocken_fest(n, Transform3D(dreh, ort), gr)


## Felsbrocken: sechseckig, schief
static func fels(n: RefCounted, p: Vector3, r: float, farbe: Color, rng: RandomNumberGenerator, fest := true) -> void:
	var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.4, 0.4))
	n.kugel(p, Vector3(r, r * 0.7, r * 0.85), farbe.darkened(rng.randf() * 0.2), Netz.FELS, Netz.MATT, 6, 4)
	if fest:
		brocken_fest(n, Transform3D(b, p), Vector3(r * 1.3, r * 1.15, r * 1.2))


## Treppe von oben (Kante) quer zum Hang hinunter nach +x, mit Laufplatte, Stuetzen und Gelaender
static func treppe(n: RefCounted, oben: Vector3, unten: Vector3, farbe: Color, stahl: Color, breit := 2.6) -> void:
	var zahl := roundi((oben.y - unten.y) / 0.175)
	var d := (unten.x - oben.x) / zahl
	var h := (oben.y - unten.y) / zahl
	var z0 := oben.z - breit * 0.5
	var z1 := oben.z + breit * 0.5
	for i in zahl - 1:
		var y := oben.y - (i + 1) * h
		_k(n, oben.x + i * d, oben.x + (i + 1) * d, y - 0.3, y, z0, z1, farbe.darkened(0.06 * (i % 2)), Netz.BETON)
	var weg := unten - oben
	n.kiste((oben + unten) * 0.5 + Vector3(0, -0.42, 0), Vector3(weg.length(), 0.34, breit - 0.1), farbe.darkened(0.14), Netz.BETON, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.BACK, atan2(weg.y, weg.x)))
	n.fest_dach([Vector3(oben.x, oben.y, z0), Vector3(oben.x, oben.y, z1), Vector3(unten.x, unten.y, z0), Vector3(unten.x, unten.y, z1),
		Vector3(oben.x, oben.y - 0.8, z0), Vector3(oben.x, oben.y - 0.8, z1), Vector3(unten.x, unten.y - 0.8, z0), Vector3(unten.x, unten.y - 0.8, z1)])
	# Stuetzen bis in den Fels
	var x := oben.x + 3.0
	while x < unten.x - 1.0:
		var y := lerpf(oben.y, unten.y, (x - oben.x) / (unten.x - oben.x)) - 0.4
		var g := Plan.hang_roh(x, oben.z) - 1.0
		if y - g > 1.2:
			for z in [z0 + 0.3, z1 - 0.3]:
				_kf(n, x - 0.2, x + 0.2, g, y, z - 0.2, z + 0.2, farbe.darkened(0.1), Netz.BETON)
		x += 4.0
	for z in [z0 + 0.06, z1 - 0.06]:
		n.schlauch([oben + Vector3(0, 0.98, z - oben.z), unten + Vector3(0, 0.98, z - unten.z)], 0.04, stahl, Netz.METALL)
		n.fest_dach([Vector3(oben.x, oben.y, z - 0.05), Vector3(oben.x, oben.y, z + 0.05), Vector3(unten.x, unten.y, z - 0.05), Vector3(unten.x, unten.y, z + 0.05),
			Vector3(oben.x, oben.y + 1.0, z - 0.05), Vector3(oben.x, oben.y + 1.0, z + 0.05), Vector3(unten.x, unten.y + 1.0, z - 0.05), Vector3(unten.x, unten.y + 1.0, z + 0.05)])
		for i in 13:
			var p := oben.lerp(unten, i / 12.0)
			_k(n.fuer_mittel(), p.x - 0.03, p.x + 0.03, p.y - 0.1, p.y + 0.98, z - 0.03, z + 0.03, stahl, Netz.GLATT, Netz.METALL)


# ---------------------------------------------------------------- die Schlucht

static func baue(n: RefCounted, zelle: Vector2i, m: Vector3, rng: RandomNumberGenerator) -> void:
	var nord := zelle.y < 0
	# unten: Ufermauern und Kai laufen aus der Stadt weiter
	Fluss._setze(n, Transform3D(Basis(), Vector3(m.x, 0, 0)))
	if zelle.y == Plan.HUEGEL_REIHE:
		Fluss._uferplatz(n, m.z - 74.0, m.z - 50.0)
	Fluss._mauern(n, abschnitte(zelle)[0][0], abschnitte(zelle)[-1][1])
	Kram.setze(n, Transform3D())
	var zs := schritte(zelle, 12.5)
	var ton := FELS if nord else BETON
	var schicht := Netz.FELS if nord else Netz.BETON
	var farbe := func(_x: float, _z: float) -> Color: return ton.darkened(rng.randf() * 0.16)
	if nord:
		zs = schritte(zelle, 5.0)
	gelaende(n, [W0, W0 + 0.5, 325.0, 327.5, 330.0], zs, farbe, schicht, 0.02, 6.0, 0.9 if nord else 0.0)
	gelaende(n, [390.0, 392.3, 394.6, O1], zs, farbe, schicht, 0.02, 6.0, 0.9 if nord else 0.0)
	_wandschmuck(n, zelle, rng)
	# Kanten oben
	var bruecke := []
	for j in [-3, 4]:
		var z0: float = (j - 0.5) * Plan.RASTER - 12.0
		bruecke.append([z0, z0 + 24.0])
	bruestung(n, zelle, W0 + 0.25, bruecke, rng)
	bruestung(n, zelle, O1 + 0.4, bruecke, rng)
	# Streifen oben im Osten, steigt mit der Strasse
	for a in abschnitte(zelle):
		if absf(absf(a[0] + a[1]) * 0.5 - 434.0) < 1.0:
			continue             # dort laeuft die Strasse auf die Bruecke
		var y := Plan.KANTE
		var f := HELL if nord else BETON.lightened(0.06)
		n.platte(Vector3(O1, H(a[1]) + y, a[1]), Vector3(422, H(a[1]) + y, a[1]), Vector3(422, H(a[0]) + y, a[0]), Vector3(O1, H(a[0]) + y, a[0]), f, Netz.STEINE if nord else Netz.BETON)
		koerper(n, [Vector3(O1, H(a[1]) + y, a[1]), Vector3(422, H(a[1]) + y, a[1]), Vector3(422, H(a[0]) + y, a[0]), Vector3(O1, H(a[0]) + y, a[0])], 4.0)
	if nord:
		_terrassen(n, zelle, m, rng)
		_kai_nord(n, zelle, m, rng)
		if zelle.y == -3:
			_weisse_bruecke(n, m.z - 62.0)
		else:
			_aussicht(n, m.z - 62.0, rng)
	else:
		_garagen(n, zelle, m, rng)
		_kai_sued(n, zelle, m, rng)
		if zelle.y == 4:
			_alte_bruecke(n, m.z - 62.0, rng)
	for i in [1, 3]:
		_strasse(n, zelle, m, i, rng)
	Kram.setze(n, Transform3D())
	n.nimm_mittel()


## Laternen, Palmen oder Muell an der Strasse: wie im Viertel daneben
static func _strasse(n: RefCounted, zelle: Vector2i, m: Vector3, i: int, rng: RandomNumberGenerator) -> void:
	var T := Transform3D(Basis(), Vector3(m.x, Plan.STEIGUNG * Plan.stufe(zelle), m.z))
	Kram.setze(n, T)
	if zelle.y < 0:
		load("res://stadt/villen.gd")._strassenrand(n, zelle, T, i, rng)
	else:
		load("res://stadt/siedlung.gd")._strassenrand(n, zelle, T, i, rng)


## Pfeiler, haengende Pflanzen, Rohre an den Waenden
static func _wandschmuck(n: RefCounted, zelle: Vector2i, rng: RandomNumberGenerator) -> void:
	var nord := zelle.y < 0
	var z0: float = abschnitte(zelle)[0][0]
	var z1: float = abschnitte(zelle)[-1][1]
	var z := z0 + 4.0
	while z < z1 - 2.0:
		var h := H(z)
		if h > 2.0:
			for s in [[W0 + 0.5, 330.0], [O1, 390.0]]:
				if nord:
					continue             # im Norden ist es nackter Fels
				# Strebe, sie steht 60 cm vor der Wand
				var v := 0.6 if s[1] > s[0] else -0.6
				var a := Vector3(s[0], h, z)
				var b := Vector3(s[1], 0.0, z)
				var f := (FELS if nord else BETON).lightened(0.08)
				for q in [-0.6, 0.6]:
					var d := Vector3(0, 0, q)
					var w := Vector3(v, 0, 0)
					if (q < 0.0) == (v > 0.0):
						n.platte(b + d, b + d + w, a + d + w, a + d, f, Netz.BETON)
					else:
						n.platte(b + d + w, b + d, a + d, a + d + w, f, Netz.BETON)
				var r := Vector3(0, 0, 0.6 if v > 0.0 else -0.6)
				n.platte(b + r + Vector3(v, 0, 0), b - r + Vector3(v, 0, 0), a - r + Vector3(v, 0, 0), a + r + Vector3(v, 0, 0), f, Netz.BETON)
		z += 12.5
	for i in 46 if nord else 14:
		var q := rng.randf_range(z0 + 2.0, z1 - 2.0)
		var west := rng.randf() < 0.5
		var t := rng.randf_range(0.02, 0.75) if nord else rng.randf_range(0.3, 0.95)
		var x := lerpf(W0 + 0.6, 330.0, t) if west else lerpf(O1 - 0.1, 390.0, t)
		var p := Vector3(x, Plan.hang_roh(x, q), q)
		if absf(absf(q) - 434.0) < 14.0:
			continue
		Baum.busch(n, p, rng.randf_range(0.7, 1.5) if nord else rng.randf_range(0.4, 0.8), rng)
		if nord and i % 2 == 0:
			Luxus.blueten(n, p + Vector3(0.3 if west else -0.3, 0.2, 0), 1.0, rng)
	if not nord:
		# rostige Rohre, aus denen es laeuft, und grosse Bilder unter der Bruecke
		for i in 4:
			var q := lerpf(z0, z1, (i + 0.7) / 4.4)
			var y := 1.6
			var x := 390.0 + 1.2
			n.rolle(Vector3(x + 1.0, y, q), 0.55, 0.55, 2.6, Kram.ROST, Netz.BLECH, Netz.MATT, 10, Basis(Vector3.BACK, PI * 0.5))
			n.rolle(Vector3(x - 1.62, y, q), 0.45, 0.45, 0.05, Color(0.06, 0.06, 0.06), Netz.GLATT, Netz.MATT, 10, Basis(Vector3.BACK, PI * 0.5))
			_k(n, 389.93, 390.02, Plan.WASSER_Y, 0.4, q - 0.35, q + 0.35, Color(0.24, 0.22, 0.16), Netz.STEINE)
		for w in [[W0 + 0.5, 330.0, -1.0], [O1, 390.0, 1.0]]:
			var l := Vector2(w[1] - w[0], 15.0)
			var s := signf(l.x)
			var oben := Vector3(-l.x, 15.0, 0).normalized()
			var vor := Vector3(15.0 * s, absf(l.x), 0).normalized()
			var seit := oben.cross(vor)
			for k in 2:
				var zz := 434.0 + (-6.0 if k == 0 else 6.0)
				if zz < z0 or zz > z1:
					continue
				Kram.setze(n, Transform3D(Basis(seit, oben, vor), Vector3(w[1], 0.0, zz) + vor * 0.05))
				Kram.bild(n, 0.0, 3.0, 2.6, rng)
				Kram.setze(n, Transform3D())


# ---------------------------------------------------------------- Bruecken

static func _weisse_bruecke(n: RefCounted, zm: float) -> void:
	var y := Plan.STEIGUNG
	var x0 := W0 - 0.5
	var x1 := O1 + 1.0
	_k(n, x0, x1, y - 1.1, y - 0.02, zm - 12.3, zm + 12.3, WEISS.darkened(0.08), Netz.BETON)
	n.fest_kiste(Vector3((x0 + 422.0) * 0.5, y - 0.6, zm), Vector3(422.0 - x0, 1.2, 24.6))
	n.fest_kiste(Vector3((W0 + 422.0) * 0.5, y - 0.4, zm), Vector3(422.0 - W0, 0.8, 24.0))
	# zwei Rippenboegen vom Fuss der Felsen, darauf Stuetzen
	var a := 331.0
	var b := 389.0
	var bogen := func(x: float) -> float:
		var u := (x - (a + b) * 0.5) / ((b - a) * 0.5)
		return -3.6 + 16.0 * (1.0 - u * u)
	for s in [-1.0, 1.0]:
		var z: float = zm + s * 8.4
		for i in 18:
			var u := lerpf(a, b, i / 18.0)
			var v := lerpf(a, b, (i + 1) / 18.0)
			var p := Vector3(u, bogen.call(u), z)
			var q := Vector3(v, bogen.call(v), z)
			var w := q - p
			var kipp := atan2(w.y, w.x)
			n.kiste((p + q) * 0.5, Vector3(w.length() + 0.5, 1.5, 2.2), WEISS, Netz.BETON, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.BACK, kipp))
			n.fest_rampe((p + q) * 0.5, Vector3(w.length() + 0.2, 1.5, 2.2), kipp)
			if i % 2 == 0 and i > 0 and y - 1.1 - p.y > 1.6:
				_kf(n, u - 0.45, u + 0.45, p.y - 0.4, y - 1.0, z - 0.7, z + 0.7, WEISS, Netz.BETON)
		for x in [327.5, 392.6]:
			_kf(n, x - 0.6, x + 0.6, Plan.hang_roh(x, zm) - 4.0, y - 1.0, z - 0.7, z + 0.7, WEISS, Netz.BETON)
		# Gesims, Gelaender mit Pfosten
		z = zm + s * 12.0
		_k(n, x0, x1, y - 0.2, y + 0.32, z - 0.35, z + 0.35, WEISS, Netz.BETON)
		_k(n, W0 - 0.2, x1, y + 1.05, y + 1.22, z - 0.24, z + 0.24, WEISS, Netz.BETON)
		n.fest_duenn(Vector3((W0 + x1) * 0.5, y + 0.65, z), Vector3(x1 - W0, 1.2, 0.35))
		for i in 84:
			var x := W0 + 0.4 + i * 0.9
			if i % 10 == 0:
				_k(n, x - 0.3, x + 0.3, y, y + 1.4, z - 0.32, z + 0.32, WEISS, Netz.BETON)
				if i % 20 == 0:
					n.kugel(Vector3(x, y + 1.72, z), Vector3(0.3, 0.3, 0.3), Villa.LICHT, Netz.GLATT, Netz.LEUCHT, 9, 6)
			else:
				_k(n.fuer_mittel(), x - 0.07, x + 0.07, y + 0.3, y + 1.06, z - 0.07, z + 0.07, WEISS)
	for x in [345.0, 360.0, 375.0]:
		_k(n, x - 0.4, x + 0.4, bogen.call(x) - 0.4, bogen.call(x) + 0.4, zm - 7.5, zm + 7.5, WEISS, Netz.BETON)


static func _alte_bruecke(n: RefCounted, zm: float, rng: RandomNumberGenerator) -> void:
	var y := Plan.STEIGUNG
	var x0 := W0 - 0.5
	var x1 := O1 + 1.0
	_k(n, x0, x1, y - 0.8, y - 0.02, zm - 12.2, zm + 12.2, BETON, Netz.BETON)
	n.fest_kiste(Vector3((W0 + 422.0) * 0.5, y - 0.4, zm), Vector3(422.0 - W0, 0.8, 24.0))
	for i in 4:
		var z := zm - 9.0 + i * 6.0
		_kf(n, x0, x1, y - 2.4, y - 0.7, z - 0.6, z + 0.6, BETON.darkened(0.12), Netz.BETON)
	# Pfeiler im Wasser und am Kai, beschmiert
	for x in [334.0, 352.0, 371.0, 387.0]:
		for s in [-1.0, 1.0]:
			_kf(n, x - 1.3, x + 1.3, Plan.GRUND, y - 3.2, zm + s * 8.0 - 1.3, zm + s * 8.0 + 1.3, BETON.lightened(0.04), Netz.BETON)
			_k(n, x - 1.36, x + 1.36, Plan.GRUND, Plan.WASSER_Y + 0.7, zm + s * 8.0 - 1.36, zm + s * 8.0 + 1.36, Color(0.27, 0.3, 0.22), Netz.STEINE)
			if x < 340.0:
				Kram.setze(n, Transform3D(Basis(Vector3.UP, PI if s < 0.0 else 0.0), Vector3(x, Plan.KAI_Y, zm + s * 9.33)))
				Kram.bild(n, 0.0, 0.8, 1.3, rng)
				Kram.setze(n, Transform3D())
		_kf(n, x - 1.6, x + 1.6, y - 3.4, y - 2.3, zm - 11.0, zm + 11.0, BETON.darkened(0.05), Netz.BETON)
	# Leitplanke mit rostigem Gelaender
	for s in [-1.0, 1.0]:
		var z: float = zm + s * 12.0
		_k(n, W0, x1, y - 0.3, y + 0.55, z - 0.2, z + 0.2, BETON.lightened(0.05), Netz.BETON)
		n.fest_duenn(Vector3((W0 + x1) * 0.5, y + 0.65, z), Vector3(x1 - W0, 1.2, 0.3))
		for q in [0.85, 1.15]:
			_k(n, W0, x1, y + q - 0.03, y + q + 0.03, z - 0.03, z + 0.03, Kram.ROST)
		for i in 39:
			_k(n.fuer_mittel(), W0 + 0.5 + i * 2.0, W0 + 0.57 + i * 2.0, y + 0.5, y + 1.17, z - 0.035, z + 0.035, Kram.ROST)
		Kram.setze(n, Transform3D(Basis(Vector3.UP, 0.0 if s < 0.0 else PI), Vector3(360.0, y, zm + s * (12.0 - 0.21))))
		for i in 5:
			Kram.tag(n, -30.0 + i * 13.0, 0.06, 0.42, Color.html(Kram.GRELL[rng.randi() % 8]), rng)
		Kram.setze(n, Transform3D())
	n.platz("rauchen", Vector3(350.0, y + 0.15, zm + 10.9), PI)
	n.platz("trinken", Vector3(368.0, y + 0.15, zm - 10.9), 0.0)


# ---------------------------------------------------------------- Norden: Aussichtsstrasse und Promenade

## Ebene Holzdecks an der steigenden Kante: Cafe, Bar, Liegen mit Blick ueber den Fluss
static func _terrassen(n: RefCounted, zelle: Vector2i, m: Vector3, rng: RandomNumberGenerator) -> void:
	for i in 4:
		var z := m.z + [-38.0, -13.0, 12.0, 37.0][i] as float
		var y := maxf(H(z - 7.0), H(z + 7.0)) + 0.3
		var x0 := O1 + 1.0
		_kf(n, x0, 415.0, y - 3.2, y, z - 7.0, z + 7.0, HELL.lightened(0.06), Netz.STEINE)
		_k(n, x0 + 0.15, 414.85, y - 0.03, y + 0.05, z - 6.85, z + 6.85, Color(0.62, 0.45, 0.3), Netz.BRETTER)
		n.fest_kiste(Vector3((x0 + 415.0) * 0.5, y + 0.02, z), Vector3(415.0 - x0, 0.06, 14.0))
		# Gelaender, oben am Hang offen
		var u := z + 7.0
		Villa.gelaender(n, Vector3(x0 + 0.1, y, z - 7.0), Vector3(x0 + 0.1, y, z + 7.0))
		Villa.gelaender(n, Vector3(x0, y, u), Vector3(415.0, y, u))
		Villa.gelaender(n, Vector3(414.9, y, z - 3.0), Vector3(414.9, y, u))
		y += 0.05
		match i:
			0:
				Luxus.lounge(n, Vector3(403.0, y, z + 1.0), rng)
				Luxus.bar(n, Vector3(410.5, y, z - 2.0), rng)
			1, 3:
				for k in 4:
					var o := Vector3(401.5 + (k % 2) * 6.5, y, z - 3.0 + (k / 2) * 6.0)
					Garten._tisch(n, o, 0.55, Villa.WEISS)
					Garten._schirm(n, o, 1.7, Color.html(["#c8463a", "#f2efe6", "#2f7f9a", "#f0b429"][(k + i) % 4]))
					for s in [-1.0, 1.0]:
						Garten.sitz(n, o + Vector3(s * 1.05, 0, 0), -s * PI * 0.5, 0.7, Villa.HOLZ)
				n.platz("sekt", Vector3(405.0, y, z), 1.2)
			2:
				for k in 5:
					Luxus.liege(n, Vector3(402.0, y, z - 5.0 + k * 2.4), -PI * 0.5, rng, k % 2 == 0)
				Luxus.skulptur(n, Vector3(410.0, y, z + 2.0), rng)
		n.platz("handy", Vector3(x0 + 1.0, y, z + 5.6), -PI * 0.5)
	for i in 8:
		var z := m.z - 46.0 + i * 12.5
		Baum.palme(n, Vector3(418.5, H(z) + 0.1, z), rng.randf_range(8.0, 11.0), rng)
		Garten._kuebel(n, Vector3(416.8, H(z + 5.0) + 0.15, z + 5.0), 0.5, rng)


## Rundes Aussichtsdeck ganz oben: Fernrohr, Baenke, Brunnen
static func _aussicht(n: RefCounted, zm: float, rng: RandomNumberGenerator) -> void:
	var y := H(zm) + Plan.KANTE
	Luxus.brunnen(n, Vector3(410.0, y, zm), 2.2)
	for s in [-1.0, 1.0]:
		Baum.palme(n, Vector3(416.0, y, zm + s * 8.0), 10.0, rng)
		var alt := Kram.ein(n, Vector3(400.0, y - 0.15, zm + s * 5.0), -PI * 0.5)
		load("res://stadt/moebel.gd").bank(n, 0.0, 0.0)
		Kram.setze(n, alt)
		n.rolle(Vector3(398.6, y, zm + s * 1.8), 0.09, 0.06, 1.35, Luxus.STAHL, Netz.GLATT, Netz.METALL, 7)
		n.rolle(Vector3(398.9, y + 1.4, zm + s * 1.8), 0.1, 0.14, 0.7, Color(0.2, 0.3, 0.45), Netz.GLATT, Netz.LACK, 9, Basis(Vector3.BACK, PI * 0.5 + 0.1))
		n.fest_duenn(Vector3(398.6, y + 0.7, zm + s * 1.8), Vector3(0.3, 1.4, 0.3))


## Unterer Kai: Baenke, Laternen, Pflanztroege
static func _kai_nord(n: RefCounted, zelle: Vector2i, _m: Vector3, rng: RandomNumberGenerator) -> void:
	var y := Plan.KAI_Y
	var a := abschnitte(zelle)
	var z: float = a[0][0] + 6.0
	var i := 0
	while z < a[-1][1] - 4.0:
		match i % 3:
			0:
				Luxus.laterne(n, Vector3(337.0, y, z))
			1:
				var alt := Kram.ein(n, Vector3(331.6, y - 0.15, z), PI * 0.5)
				load("res://stadt/moebel.gd").bank(n, 0.0, 0.0)
				Kram.setze(n, alt)
			2:
				_kf(n, 330.3, 332.3, y, y + 0.6, z - 2.0, z + 2.0, HELL, Netz.STEINE)
				for k in 3:
					Baum.busch(n, Vector3(331.3, y + 0.6, z - 1.3 + k * 1.3), 0.7, rng)
					Luxus.blueten(n, Vector3(331.3, y + 0.9, z - 1.3 + k * 1.3), 0.6, rng)
		z += 8.0
		i += 1
	n.platz("handy", Vector3(337.0, y, a[0][0] + 26.0), PI * 0.5)


# ---------------------------------------------------------------- Sueden: Garagen an der Kante, Lager unter der Bruecke

static func _garagen(n: RefCounted, zelle: Vector2i, m: Vector3, rng: RandomNumberGenerator) -> void:
	var farben := ["#5a6a58", "#7a4a38", "#4a5a6a", "#8a8274", "#6a5a4a", "#3f4a50"]
	for i in 22:
		var z := m.z - 41.0 + i * 3.8
		if i in [6, 7, 14, 15]:
			continue             # Durchgang zur Kante
		var y := maxf(H(z), H(z + 3.7)) + Plan.KANTE
		var f := Color.html(farben[rng.randi() % 6])
		_kf(n, 408.5, 414.5, y - 1.6, y + 2.5, z, z + 3.7, Color(0.55, 0.5, 0.45).darkened(rng.randf() * 0.2), Netz.ZIEGEL)
		_k(n, 408.2, 414.8, y + 2.5, y + 2.63, z - 0.03, z + 3.73, Color(0.27, 0.27, 0.28), Netz.DACH)
		_k(n, 414.5, 414.56, y - 0.1, y + 2.1, z + 0.35, z + 3.35, f, Netz.BLECH)
		for w in [[414.58, PI * 0.5, 0.4, z + 3.5], [408.47, -PI * 0.5, 0.3, z + 0.2]]:
			if rng.randf() < 0.6:
				Kram.setze(n, Transform3D(Basis(Vector3.UP, w[1]), Vector3(w[0], y, w[3])))
				Kram.tag(n, w[2], 0.5, 1.0, Color.html(Kram.GRELL[rng.randi() % 8]), rng)
				Kram.setze(n, Transform3D())
	# an der Kante: Sofas, Tonnen, Muell, Blick aufs Meer
	for i in 7:
		var z := m.z - 44.0 + i * 14.0
		var o := Vector3(402.5, H(z) + Plan.KANTE, z)
		match i % 4:
			0:
				Kram.sperrmuell(n, o + Vector3(1.5, 0, 0), 1.4, rng)
			1:
				Kram.saecke(n, o + Vector3(3.6, 0, 0), 8, rng)
				n.platz("trinken", o + Vector3(-3.6, 0, 0), -PI * 0.5)
			2:
				Kram.reifen(n, o, 3)
				n.platz("kauern", o + Vector3(5.6, 0, 1.0), -PI * 0.5)
			3:
				Kram.einkaufswagen(n, o, 0.4, i == 3, rng)
				n.platz("rauchen", o + Vector3(-3.4, 0, 1.0), -PI * 0.5)
		for k in 6:
			var q := z + rng.randf_range(-6.0, 6.0)
			Kram.streu(n, Vector3(rng.randf_range(399.0, 407.0), H(q) + Plan.KANTE + 0.02, q), 0.3, 2, rng)
	if zelle.y == 4:
		# ganz oben: Feuertonne auf dem ebenen Stueck
		var q := m.z + 62.0
		var y := H(q) + Plan.KANTE
		Kram.feuertonne(n, Vector3(405.0, y, q))
		Kram.sofa(n, Vector3(401.0, y, q), PI * 0.5, rng)
		Kram.sofa(n, Vector3(405.5, y, q + 4.0), PI, rng)
		Kram.auto(n, Vector3(414.0, y, q + 4.0), 0.2, "limousine", Color(0.1, 0.09, 0.09), false)


static func _kai_sued(n: RefCounted, zelle: Vector2i, _m: Vector3, rng: RandomNumberGenerator) -> void:
	var y := Plan.KAI_Y
	var a := abschnitte(zelle)
	var z0: float = a[0][0]
	var z1: float = a[-1][1]
	var z := z0 + 5.0
	while z < z1 - 4.0:
		if absf(z - 434.0) > 13.0:
			match rng.randi() % 4:
				0: Kram.saecke(n, Vector3(331.2, y, z), 7, rng)
				1: Kram.sperrmuell(n, Vector3(331.5, y, z), PI * 0.5, rng)
				2: Kram.reifen(n, Vector3(332.0, y, z), rng.randi_range(1, 4))
				3: Kram.einkaufswagen(n, Vector3(333.5, y, z), rng.randf() * 3.0, rng.randf() < 0.5, rng)
			Kram.streu(n, Vector3(334.0, y + 0.02, z), 3.2, 10, rng)
		z += 11.0
	if zelle.y == 4:
		# Lager unter der Bruecke
		Kram.feuertonne(n, Vector3(334.0, y, 434.0))
		Kram.zelt(n, Vector3(332.4, y, 429.0), 1.4, rng)
		Kram.zelt(n, Vector3(332.4, y, 438.6), 1.7, rng)
		Kram.sofa(n, Vector3(331.2, y, 434.0), PI * 0.5, rng)
		n.platz("liegen", Vector3(336.2, y, 429.0), 0.0)
		n.platz("gebeugt", Vector3(336.4, y, 437.6), 2.0)
		Kram.streu(n, Vector3(334.0, y + 0.02, 434.0), 3.4, 26, rng, 10.0)
