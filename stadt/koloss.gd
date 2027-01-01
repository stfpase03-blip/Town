extends RefCounted
## Der Koloss: riesiger Blockbau neben der Altstadt, eine Stadt in einem Block (Vorbilder: Chorweiler, Tours Nuages).
## Vier Zellen, ein Stueck. Koordinaten: u (x) und v (z) ab Plan.KOLOSS, y = Welthoehe.
## Norden: Grenzstreifen und hohe Mauer zur Altstadt (y = 0), Garagen in der Stuetzwand, Freitreppe hinauf zur Platte (y = P).
## Oben: Riegel an der Kante, im Sueden ein Halbkreis aus elf Haeusern mit Treppentuermen, in der Mitte Bolzplatz,
## Ladenzeile, vier Wolkentuerme und ein Hochweg, der alles verbindet. Osttor auf Hoehe der Querstrasse.

const Plan := preload("res://stadt/plan.gd")
const Netz := preload("res://bau/netz.gd")
const Schrift := preload("res://bau/schrift.gd")
const Kram := preload("res://stadt/siedlung_kram.gd")
const S := preload("res://stadt/siedlung.gd")

const P := Plan.PLATTE
const HALB := Plan.KOLOSS_HALB
const VORN := Plan.PLATTE_V
const SUED := Plan.KOLOSS_SUED
const MAUER := -111.0             # v der Grenzmauer
const TOR := 12.0                 # u: Tor, Freitreppe und Altstadttor liegen hintereinander
const LOCH := -72.0               # u: hier ist die Mauer aufgebrochen
const BETON := Color(0.62, 0.61, 0.57)
const PLATTEN := Color(0.52, 0.51, 0.49)
const EISEN := Color(0.2, 0.2, 0.21)
const GLAS := Color(0.1, 0.14, 0.17)
# der Halbkreis: Mitte, Radius (Mitte der Haeuser), Tiefe, erster Winkel, Stockwerke
const BOGEN := Vector2(0.0, 10.0)
const R := 92.0
const TIEF := 12.0
const AB := 15.0
const SCHRITT := 16.8
const HOCH := [8, 11, 14, 17, 20, 23, 21, 17, 14, 10, 7]
const TORE := [2, 5, 8]           # durch diese Haeuser geht es nach hinten
# Farben der Hausreihe, von einem Ende zum anderen
const BUNT := ["#945a44", "#a4764b", "#b09358", "#9b9661", "#668468", "#517d79", "#517187", "#586284", "#6c6460", "#7c5a50", "#925462"]
const WAND := ["#b9b3a6", "#a8a49a", "#c2b59b", "#a3a6a6", "#b3a592"]
# Wolkentuerme: Ort, Stockwerke, Farben
const WOLKEN := [
	[Vector2(-52, -30), 20, ["#7fa8bd", "#d8d4c8", "#5d87a0", "#a9c2c6"]],
	[Vector2(56, -36), 24, ["#b98a5a", "#d9cdb0", "#8f6a48", "#c9b187"]],
	[Vector2(-56, 38), 15, ["#7d9a6a", "#cfd0ae", "#5c7a55", "#a4b88a"]],
	[Vector2(58, 42), 12, ["#b5736a", "#e0cfc2", "#955550", "#cfa49a"]],
]
const BILD_AB := 5.35              # hier beginnt das Riesenbild ueber den Garagen
const STEG := 6.0                 # Hoehe des Hochwegs ueber der Platte
const INSEL := 12.5               # Radius der Plattform um einen Wolkenturm
const EKZ := Rect2(-24, 58, 48, 15)


static func baue(n: RefCounted, zelle: Vector2i, _rng: RandomNumberGenerator) -> void:
	var T := Transform3D(Basis(), Vector3(Plan.KOLOSS.x, 0, Plan.KOLOSS.y))
	Kram.setze(n, T)
	var west := zelle.x == -4
	var nord := zelle.y == 3
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(zelle) + 91
	_grund(n, T, west, nord, rng)
	if nord:
		_grenze(n, T, west, rng)
		_garagen(n, T, west, rng)
	_umfassung(n, T, west, nord, rng)
	# alles, was einen Ort hat: gebaut in der Zelle, in der seine Mitte liegt
	var hier := func(u: float, v: float) -> bool: return (u < 0.0) == west and (v < 0.0) == nord
	if not west and nord:
		_freitreppe(n, T, rng)
		_osttor(n, T, rng)
		_markt(n, T, rng)
	_nordriegel(n, T, west, nord, rng)
	_halbkreis(n, T, hier, rng)
	for w: Array in WOLKEN:
		if hier.call(w[0].x, w[0].y):
			_wolke(n, T, w, rng)
	_hochweg(n, T, hier, rng)
	if hier.call(-1.0, 1.0):
		_bolzplatz(n, T, rng)
	if hier.call(1.0, 60.0):
		_laeden(n, T, rng)
	for e: Array in [[-94.0, 94.0, PI * 0.25, 18, 3, "TURM W"], [94.0, 94.0, -PI * 0.25, 15, 7, "TURM O"]]:
		if hier.call(e[0], e[1]):
			_riegel(n, T * Transform3D(Basis(Vector3.UP, float(e[2])), Vector3(e[0], P, e[1])), 26.0, 13.0, e[3], Color.html(WAND[e[4] % 5]), Color.html(BUNT[e[4]]), 2, 0, false, true, e[5], rng)
	if west and not nord:
		_heizwerk(n, T, rng)
	if not west and not nord:
		_boxclub(n, T, rng)
	_leben(n, T, west, nord, rng)
	Kram.setze(n, Transform3D())
	n.nimm_mittel()


static func _k(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	n.kiste(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0), farbe, schicht, art, 0.0)


static func _kf(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	_k(n, x0, x1, y0, y1, z0, z1, farbe, schicht, art)
	n.fest_kiste(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0))


static func _fest(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	n.fest_kiste(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0))


static func _flach(n: RefCounted, x0: float, x1: float, z0: float, z1: float, y: float, farbe: Color, schicht := Netz.BETON) -> void:
	n.platte(Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y, z0), Vector3(x0, y, z0), farbe, schicht)


## Vieleck flach auf dem Boden (Ecken im Kreis)
static func _scheibe(n: RefCounted, m: Vector3, r: float, seiten: int, farbe: Color, schicht: int) -> void:
	for i in seiten:
		var a := TAU * i / seiten
		var b := TAU * (i + 1) / seiten
		var q := m + Vector3(cos(b), 0, -sin(b)) * r
		n.platte(m, m + Vector3(cos(a), 0, -sin(a)) * r, q, q, farbe, schicht)


## Stehendes Vieleck als Koerper (rund, auch zum Hochklettern)
static func _rund(n: RefCounted, m: Vector3, r: float, y0: float, y1: float, seiten := 12) -> void:
	var e := []
	for i in seiten:
		var w := TAU * i / seiten
		for y: float in [y0, y1]:
			e.append(Vector3(m.x + cos(w) * r, y, m.z + sin(w) * r))
	n.fest_dach(e)


## kurze Woerter: lange Bilder liefen ineinander und flimmerten
static func _wort(rng: RandomNumberGenerator) -> String:
	return ["KING", "ZERO", "WUT", "RATTE", "LOST", "NO GO", "KRAKE", "OST", "ENDE", "CREW"][rng.randi() % 10]


# ---------------------------------------------------------------- Boden

static func _grund(n: RefCounted, _T: Transform3D, west: bool, nord: bool, rng: RandomNumberGenerator) -> void:
	var u0 := -HALB if west else 0.0
	var u1 := 0.0 if west else HALB
	var t := Plan.FREITREPPE
	if nord:
		# Grenzstreifen: Kies, dahinter Asphalt
		_flach(n, u0, u1, -HALB, MAUER, 0.0, Color(0.47, 0.44, 0.38), Netz.KIES)
		_flach(n, u0, u1, MAUER, VORN + 5.0, 0.0, Color(0.33, 0.33, 0.34), Netz.ASPHALT)
		_flach(n, u0, u1, -74.0, 0.0, P, PLATTEN)
		if west:
			_flach(n, u0, u1, VORN, -74.0, P, PLATTEN)
			_fest(n, u0, u1, -1.0, P, VORN + 5.0, 0.0)
			_fest(n, u0, u1, 5.0, P, VORN, VORN + 5.0)
		else:
			_flach(n, t.end.x, u1, VORN, -74.0, P, PLATTEN)
			_fest(n, t.end.x, u1, -1.0, P, VORN + 5.0, -74.0)
			_fest(n, t.end.x, u1, 5.0, P, VORN, VORN + 5.0)
			_fest(n, u0, u1, -1.0, P, -74.0, 0.0)
			# Zufahrt vom Osttor zur Mitte
			_flach(n, 34.0, HALB, -17.0, -7.0, P + 0.03, Color(0.36, 0.36, 0.37), Netz.ASPHALT)
			for i in 9:
				_flach(n, 40.0 + i * 9.0, 43.0 + i * 9.0, -12.08, -11.92, P + 0.045, Color(0.75, 0.74, 0.68), Netz.GLATT)
	else:
		_flach(n, u0, u1, 0.0, SUED, P, PLATTEN)
		_fest(n, u0, u1, -1.0, P, 0.0, SUED)
	# Muster aus dunklen Bahnen auf der Platte
	for i in 10:
		var u := u0 + 6.0 + i * 12.4
		if nord:
			_flach(n, u, u + 0.5, -72.0, -0.5, P + 0.012, PLATTEN.darkened(0.25))
		else:
			_flach(n, u, u + 0.5, 0.5, SUED - 1.0, P + 0.012, PLATTEN.darkened(0.25))
	# zertrampelte Rasenflecken
	var gras: Array = {Vector2i(1, 1): [[-88, -40, 8], [-20, -52, 9], [-20, -14, 6]], Vector2i(0, 1): [[88, -52, 9], [34, -56, 7], [84, -28, 6]],
		Vector2i(1, 0): [[-64, 12, 8], [-34, 34, 7], [-108, 22, 9], [-66, 100, 9]], Vector2i(0, 0): [[66, 14, 9], [34, 34, 6], [110, 22, 8], [66, 100, 8]]}[Vector2i(int(west), int(nord))]
	var baeume := []
	for g: Array in gras:
		var m := Vector3(g[0], P + 0.03, g[1])
		var ecken := []
		for k in 14:
			var w := TAU * k / 14.0
			ecken.append(m + Vector3(cos(w), 0, -sin(w)) * float(g[2]) * rng.randf_range(0.82, 1.12))
		for k in 14:
			n.platte(m, ecken[k], ecken[(k + 1) % 14], ecken[(k + 1) % 14], Color(0.42, 0.43, 0.25), Netz.GRAS)
		for k in 9:
			var w := rng.randf() * TAU
			Kram.streu(n, m + Vector3(cos(w), 0.01, sin(w)) * float(g[2]) * 0.6, 1.2, 1, rng)
		for k in 2 + int(float(g[2]) > 7.5):
			var w := rng.randf_range(0.0, 0.8) + k * 2.3
			baeume.append(Vector3(m.x, P, m.z) + Vector3(cos(w), 0, sin(w)) * float(g[2]) * 0.62)
	S._baeume(n, baeume, rng)


# ---------------------------------------------------------------- Grenze zur Altstadt

## Die hohe Mauer: Betonteile mit dickem Rohr obendrauf, Stacheldraht, zwei Wachtuerme, ein Tor und ein Loch.
static func _grenze(n: RefCounted, T: Transform3D, west: bool, rng: RandomNumberGenerator) -> void:
	var stuecke := [[-HALB + 1.3, LOCH - 1.7], [LOCH + 1.7, 0.0]] if west else [[0.0, TOR - 5.6], [TOR + 5.6, HALB - 1.3]]
	var H := 7.5
	for s: Array in stuecke:
		var L: float = s[1] - s[0]
		var zahl := roundi(L / 3.1)
		for i in zahl:
			var a := lerpf(s[0], s[1], float(i) / zahl)
			var b := lerpf(s[0], s[1], float(i + 1) / zahl)
			_k(n, a + 0.02, b - 0.02, 0.0, H, MAUER - 0.16, MAUER + 0.16, BETON.darkened(rng.randf() * 0.14).lerp(Color(0.6, 0.56, 0.46), rng.randf() * 0.3), Netz.BETON)
			S._q(n, a + 0.02, b - 0.02, 0.0, 0.5, MAUER - 0.9, MAUER - 0.16, BETON.darkened(0.2), Netz.BETON, "hlro")
		_fest(n, s[0], s[1], 0.0, H + 0.4, MAUER - 0.2, MAUER + 0.2)
		_fest(n, s[0], s[1], 0.0, 0.5, MAUER - 0.9, MAUER)
		n.rolle(Vector3(s[0], H + 0.12, MAUER), 0.34, 0.34, L, BETON.darkened(0.08), Netz.BETON, Netz.MATT, 8, Basis(Vector3.BACK, -PI * 0.5))
		# Stacheldraht: schraege Halter und Schlingen
		var m: RefCounted = n.fuer_mittel()
		var u: float = s[0] + 0.6
		while u < float(s[1]):
			m.kiste(Vector3(u, H + 0.8, MAUER + 0.24), Vector3(0.05, 1.1, 0.05), EISEN, Netz.GLATT, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.RIGHT, 0.5))
			u += 3.1
		var punkte := []
		for i in int(L * 1.5):
			var w := i * 1.9
			punkte.append(Vector3(s[0] + i / 1.5, H + 1.1 + sin(w) * 0.42, MAUER + 0.3 + cos(w) * 0.42))
		m.schlauch(punkte, 0.02, Color(0.5, 0.5, 0.5), Netz.METALL, 3)
		# beide Seiten beschmiert
		for seite in 2:
			Kram.setze(n, T * (Transform3D(Basis(), Vector3(s[0], 0, MAUER + 0.17)) if seite else Transform3D(Basis(Vector3.UP, PI), Vector3(s[1], 0, MAUER - 0.17))))
			Kram.beschmiere(n, L, 0.6, 0.95 if seite else 0.5, rng)
		Kram.setze(n, T)
	if west:
		_turm(n, -38.0, rng)
		# das Loch: herausgebrochene Brocken, verbogener Stahl
		for i in 8:
			var r := rng.randf_range(0.25, 0.6)
			n.kiste(Vector3(LOCH + rng.randf_range(-2.4, 2.4), r * 0.4, MAUER + rng.randf_range(1.2, 3.4) * (1.0 if i % 2 else -1.0)), Vector3(r * 2.0, r, r * 1.4), BETON.darkened(rng.randf() * 0.2), Netz.BETON, Netz.MATT, 0.0, rng.randf() * TAU, false, Basis(Vector3.RIGHT, rng.randf() * 0.5))
		_kf(n, LOCH - 1.8, LOCH + 1.8, 3.2, H, MAUER - 0.15, MAUER + 0.15, BETON.darkened(0.1), Netz.BETON)
		for i in 7:
			var a := LOCH - 1.5 + i * 0.5
			n.fuer_mittel().schlauch([Vector3(a, 3.25, MAUER), Vector3(a + rng.randf_range(-0.15, 0.15), 2.9 - rng.randf() * 0.3, MAUER + rng.randf_range(-0.2, 0.2))], 0.02, Kram.ROST)
	else:
		_turm(n, 62.0, rng)
		# Tor: Rahmen, Schrift, ein Fluegel offen
		for s in [-1.0, 1.0]:
			_kf(n, TOR + s * 5.6 - 0.6, TOR + s * 5.6 + 0.6, 0.0, 9.2, MAUER - 0.7, MAUER + 0.7, BETON.darkened(0.15), Netz.BETON)
		_kf(n, TOR - 6.6, TOR + 6.6, 7.2, 9.6, MAUER - 0.55, MAUER + 0.55, BETON.darkened(0.25), Netz.BETON)
		Schrift.schreibe(n, Vector3(TOR, 8.4, MAUER + 0.6), "ALTSTADT", 1.2, Color(0.85, 0.82, 0.72), Netz.MATT, 0.06)
		Kram.setze(n, T * Transform3D(Basis(Vector3.UP, PI), Vector3(TOR, 0, MAUER)))
		Schrift.schreibe(n, Vector3(0, 8.4, 0.6), "KOLOSS", 1.5, Color(0.8, 0.16, 0.1), Netz.NEON, 0.08)
		Kram.setze(n, T)
		var blech := Color(0.3, 0.34, 0.33)
		_kf(n, TOR + 1.6, TOR + 5.0, 0.15, 6.6, MAUER - 0.09, MAUER + 0.09, blech, Netz.BLECH)
		for i in 5:
			_k(n, TOR + 1.6, TOR + 5.0, 0.5 + i * 1.4, 0.62 + i * 1.4, MAUER - 0.15, MAUER + 0.15, blech.darkened(0.3))
		# der andere Fluegel steht offen im Hof
		var alt := Kram.ein(n, Vector3(TOR - 5.0, 0, MAUER + 0.4), -PI * 0.5 + 0.25)
		_kf(n, 0.0, 3.6, 0.15, 6.6, -0.09, 0.09, blech, Netz.BLECH)
		Kram.setze(n, alt)
		# Wachhaus, Schranke, Betonkloetze
		_kf(n, TOR + 7.6, TOR + 11.0, 0.0, 2.9, MAUER - 4.4, MAUER - 1.4, Color(0.72, 0.7, 0.62), Netz.PUTZ)
		_k(n, TOR + 7.3, TOR + 11.3, 2.9, 3.1, MAUER - 4.7, MAUER - 1.1, EISEN, Netz.DACH)
		_k(n, TOR + 7.55, TOR + 7.61, 1.1, 2.3, MAUER - 4.0, MAUER - 1.8, GLAS, Netz.GLATT, Netz.METALL)
		_kf(n, TOR + 6.7, TOR + 7.0, 0.0, 1.1, MAUER - 3.2, MAUER - 2.9, Color(0.75, 0.2, 0.15))
		n.kiste(Vector3(TOR + 5.4, 3.4, MAUER - 3.05), Vector3(0.12, 5.2, 0.12), Color(0.9, 0.88, 0.84), Netz.GLATT, Netz.LACK, 0.0, 0.0, false, Basis(Vector3.BACK, 0.55))
		for i in 3:
			_kf(n, TOR - 4.6 + i * 2.9, TOR - 2.9 + i * 2.9, 0.0, 0.8, MAUER - 7.6 + (i % 2) * 1.6, MAUER - 6.8 + (i % 2) * 1.6, BETON, Netz.BETON)
		# von der Strasse im Osten eine schraege Flaeche hinunter in den Streifen
		var e := [Vector3(HALB - 13.0, 0.02, MAUER - 0.5), Vector3(HALB, 1.85, MAUER - 0.5), Vector3(HALB, 0.15, -HALB), Vector3(HALB - 13.0, 0.02, -HALB)]
		for d: Array in [[e[0], e[1], e[2]], [e[0], e[2], e[3]]]:
			n.platte(d[0], d[1], d[2], d[2], Color(0.5, 0.47, 0.42), Netz.KIES)
			S._keil(n, d)
	# im Streifen: Schilder, Panzersperren, Muell
	for i in 6:
		var u := (-112.0 if west else 34.0) + i * (19.0 if west else 13.0)
		if absf(u - LOCH) < 5.0:
			continue
		var alt := Kram.ein(n, Vector3(u, 0, -117.0 + (i % 2) * 2.0), i * 0.7)
		for b in [Basis(Vector3.BACK, 0.78), Basis(Vector3.BACK, -0.78), Basis(Vector3.RIGHT, 0.95)]:
			n.kiste(Vector3(0, 0.62, 0), Vector3(0.14, 1.9, 0.14), Kram.ROST, Netz.BLECH, Netz.MATT, 0.0, 0.0, false, b)
		n.fest_duenn(Vector3(0, 0.55, 0), Vector3(1.0, 1.1, 1.0))
		Kram.setze(n, alt)
		Kram.streu(n, Vector3(u + 5.0, 0.02, -115.0), 3.0, 7, rng)


static func _turm(n: RefCounted, u: float, _rng: RandomNumberGenerator) -> void:
	var v := MAUER + 3.4
	for a in [-1.3, 1.3]:
		for b in [-1.3, 1.3]:
			_k(n, u + a - 0.12, u + a + 0.12, 0.0, 9.0, v + b - 0.12, v + b + 0.12, EISEN, Netz.BLECH)
			n.fest_duenn(Vector3(u + a, 4.5, v + b), Vector3(0.26, 9.0, 0.26))
	for i in 3:
		for s in [-1.0, 1.0]:
			n.fuer_mittel().kiste(Vector3(u + s * 1.3, 1.6 + i * 2.9, v), Vector3(0.07, 0.07, 3.7), EISEN, Netz.GLATT, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.RIGHT, 0.8 if i % 2 else -0.8))
	_kf(n, u - 1.9, u + 1.9, 9.0, 9.25, v - 1.9, v + 1.9, BETON, Netz.BETON)
	_kf(n, u - 1.7, u + 1.7, 9.25, 10.4, v - 1.7, v + 1.7, Color(0.36, 0.42, 0.36), Netz.BLECH)
	_kf(n, u - 1.6, u + 1.6, 10.4, 11.6, v - 1.6, v + 1.6, GLAS, Netz.GLATT, Netz.METALL)
	_kf(n, u - 2.1, u + 2.1, 11.6, 11.85, v - 2.1, v + 2.1, EISEN, Netz.DACH)
	n.rolle(Vector3(u + 1.2, 12.3, v + 1.6), 0.2, 0.34, 0.5, EISEN, Netz.GLATT, Netz.MATT, 8, Basis(Vector3.RIGHT, 1.9))
	n.rolle(Vector3(u + 1.2, 12.14, v + 2.06), 0.3, 0.3, 0.03, Color(1.0, 0.95, 0.78), Netz.GLATT, Netz.LEUCHT, 8, Basis(Vector3.RIGHT, 1.9))


# ---------------------------------------------------------------- Stuetzwaende rundum

## Garagen in der vorderen Stuetzwand, darueber glatter Beton mit Rissen, Wasserspuren und riesigen Bildern.
static func _garagen(n: RefCounted, T: Transform3D, west: bool, rng: RandomNumberGenerator) -> void:
	var a: float = -HALB if west else Plan.FREITREPPE.end.x
	var b: float = 0.0 if west else HALB
	var zahl := roundi((b - a) / 8.0)
	var breit := (b - a) / zahl
	var h := VORN + 5.0
	# die glatte Wand darueber (BILD_AB bis P) mit dem Riesenbild haengt kern/wandbild.gd davor
	S._q(n, a, b, 5.0, P, VORN, h, BETON.darkened(0.55), Netz.BETON, "u")
	S._q(n, a, b, 0.0, 5.0, h, h + 0.2, BETON.darkened(0.45), Netz.BETON, "h")
	_k(n, a, b, 5.0, BILD_AB, VORN - 0.2, VORN + 0.1, BETON.darkened(0.25), Netz.BETON)
	# Seitenwaende an beiden Enden: sonst sieht man dort unter die Karte
	for q: Array in [[a, a + 0.3], [b - 0.3, b]]:
		_kf(n, q[0], q[1], -0.1, 5.0, VORN - 0.02, h + 0.1, BETON.darkened(0.45), Netz.BETON)
	for i in zahl + 1:
		var u := a + i * breit
		_k(n, u - 0.45, u + 0.45, 0.0, 5.0, VORN - 0.3, VORN + 0.2, BETON.darkened(0.2), Netz.BETON)
		_fest(n, u - 0.45, u + 0.45, 0.0, 5.0, VORN - 0.3, VORN + 0.2)
		if i > 0 and i < zahl:
			_k(n, u - 0.12, u + 0.12, 0.0, 5.0, VORN + 0.2, h, BETON.darkened(0.4), Netz.BETON)
			_fest(n, u - 0.12, u + 0.12, 0.0, 5.0, VORN + 0.2, h)
	for i in zahl:
		var u := a + (i + 0.5) * breit
		Kram.setze(n, T * Transform3D(Basis(Vector3.UP, PI), Vector3(u, 0, VORN)))
		var art := rng.randi() % 5
		if art < 2:
			# zu: Blechtor
			var f := Color.html(["#5a6a58", "#7a4a38", "#4a5a6c", "#86806c"][rng.randi() % 4])
			_kf(n, -breit * 0.5 + 0.4, breit * 0.5 - 0.4, 0.0, 5.0, -0.3, -0.12, f, Netz.BLECH)
			for k in 6:
				_k(n, -breit * 0.5 + 0.45, breit * 0.5 - 0.45, 0.4 + k * 0.8, 0.46 + k * 0.8, -0.12, -0.08, f.darkened(0.35))
			Kram.setze(n, T * Transform3D(Basis(Vector3.UP, PI), Vector3(u, 0, VORN + 0.09)))
			Kram.bild(n, 0.0, 1.9, rng.randf_range(1.0, 1.4), rng, _wort(rng))
		elif art == 2:
			Kram.auto(n, Vector3(-1.6, 0, -2.6), rng.randf_range(-0.06, 0.06), ["kombi", "limousine"][rng.randi() % 2], Color.html(["#6a2a24", "#3a4a58", "#77736a"][rng.randi() % 3]), rng.randf() < 0.6)
			Kram.reifen(n, Vector3(2.4, 0, -3.8), 4)
			Kram.reifen(n, Vector3(1.6, 0, -4.1), 2)
		elif art == 3:
			Kram.sperrmuell(n, Vector3(-1.4, 0, -3.9), 0.0, rng)
			Kram.saecke(n, Vector3(1.8, 0, -3.6), 9, rng)
			n.platz("kauern", Vector3(0.4, 0, -4.3), 0.0)
		else:
			Kram.feuertonne(n, Vector3(0.0, 0, -1.9))
			Kram.sofa(n, Vector3(-2.2, 0, -4.2), 0.0, rng)
	Kram.setze(n, T)
	# Gelaender oben an der Kante
	_bruestung(n, Vector3(a + 0.2, P, VORN + 0.35), Vector3(b - (1.4 if not west else 0.2), P, VORN + 0.35), rng)


## Betonbruestung von a nach b, in Stuecken, manche abgebrochen
static func _bruestung(n: RefCounted, a: Vector3, b: Vector3, rng: RandomNumberGenerator, hoch := 1.1) -> void:
	var L := a.distance_to(b)
	var zahl := maxi(1, roundi(L / 5.0))
	var d := (b - a) / zahl
	var dreh := atan2(-d.z, d.x)
	for i in zahl:
		var h := hoch if rng.randf() > 0.07 else hoch * 0.45
		var m := a + d * (i + 0.5)
		n.kiste(m + Vector3(0, h * 0.5 - 0.05, 0), Vector3(d.length() - 0.05, h + 0.1, 0.22), BETON.darkened(rng.randf() * 0.12), Netz.BETON, Netz.MATT, 0.0, dreh)
		n.fest_duenn(m + Vector3(0, h * 0.5, 0), Vector3(d.length(), h, 0.24), dreh)


## Waende im Osten (zur steigenden Strasse), Westen und Sueden (zum Berg)
static func _umfassung(n: RefCounted, T: Transform3D, west: bool, nord: bool, rng: RandomNumberGenerator) -> void:
	var v := -HALB if nord else 0.0
	if nord:
		v = MAUER - 0.3
	var ende := 0.0 if nord else HALB
	var aussen := func(z: float) -> float:
		return Plan.hang_roh(Plan.KUESTE_X - 0.5, Plan.KOLOSS.y + z) if west else Plan.hang(-Plan.HUEGEL_X + 1.0, Plan.KOLOSS.y + z)
	var u0 := -HALB if west else HALB - 1.2
	while v < ende - 0.1:
		var bis := minf(v + 8.0, ende)
		if v < VORN and bis > VORN:
			bis = VORN
		elif not west and nord:
			# Luecke fuer das Osttor
			if v < -19.0 and bis > -19.0:
				bis = -19.0
			elif v >= -19.0 and v < -5.0:
				v = -5.0
				continue
		var innen := Plan.koloss_boden(40.0, (v + bis) * 0.5)
		var ab: float = maxf(aussen.call(v), aussen.call(bis))
		var zu := bis > SUED
		var o := maxf(innen, ab) + (2.6 if west or innen > ab - 0.5 else 1.15)
		if zu:
			o = maxf(innen, ab) + 0.03
		_kf(n, u0, u0 + 1.2, minf(innen, minf(aussen.call(v), aussen.call(bis))) - 1.2, o, v, bis, BETON.darkened(0.05 + rng.randf() * 0.12), Netz.BETON)
		# Pfeiler nach innen
		var p0 := HALB - 1.5 if not west else -HALB + 1.2
		if not zu:
			_k(n, p0, p0 + 0.3, innen, o + 0.1, v - 0.35, v + 0.35, BETON.darkened(0.25), Netz.BETON)
		var sicht := o - innen
		if sicht > 2.0:
			Kram.setze(n, T * (Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-HALB + 1.21, innen, bis)) if west else Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(HALB - 1.21, innen, v))))
			if rng.randf() < 0.35 and sicht > 5.0 and bis - v > 7.0:
				Kram.bild(n, 4.0, 2.4, 1.5, rng, _wort(rng))
			else:
				Kram.beschmiere(n, bis - v, 0.1, 0.9, rng)
			Kram.setze(n, T)
		v = bis
	if nord:
		return
	# Sueden: Stuetzwand mit Rippen, oben Erde
	var a := -HALB if west else 0.0
	var b := 0.0 if west else HALB
	var oben := Plan.STEIGUNG * Plan.HUEGEL_REIHEN
	_kf(n, a + 1.2 if west else a, b if west else b - 1.2, P - 0.5, oben + 0.02, SUED, SUED + 1.2, BETON.darkened(0.18), Netz.BETON)
	_flach(n, a, b, SUED + 1.2, HALB, oben + 0.02, Color(0.38, 0.45, 0.25), Netz.GRAS)
	_fest(n, a, b, P - 1.0, oben, SUED + 1.2, HALB)
	_bruestung(n, Vector3(a + 1.0, oben, SUED + 0.5), Vector3(b - 1.0, oben, SUED + 0.5), rng)
	for i in 15:
		var u := a + 4.0 + i * 8.2
		n.kiste(Vector3(u, (P + oben) * 0.5, SUED - 0.1), Vector3(0.7, oben - P + 0.6, 1.1), BETON.darkened(0.3), Netz.BETON, Netz.MATT, 0.0)
		n.fest_kiste(Vector3(u, (P + oben) * 0.5, SUED - 0.1), Vector3(0.7, oben - P + 0.6, 1.1))
		if i % 2:
			# Rohr, aus dem es tropft
			n.rolle(Vector3(u + 4.1, P + 4.6, SUED + 0.2), 0.3, 0.3, 0.7, Kram.ROST, Netz.BLECH, Netz.MATT, 8, Basis(Vector3.RIGHT, -PI * 0.5))
			S._q(n, u + 3.8, u + 4.4, P + 0.05, P + 4.4, SUED - 0.07, SUED, Color(0.24, 0.22, 0.18), Netz.BETON, "h")
		elif i < 14:
			Kram.setze(n, T * Transform3D(Basis(Vector3.UP, PI), Vector3(u + 4.1, P, SUED - 0.01)))
			Kram.bild(n, 0.0, 2.2, 1.5, rng, _wort(rng))
			Kram.setze(n, T)


# ---------------------------------------------------------------- Aufgaenge

## Die breite Treppe vom Unterdeck auf die Platte
static func _freitreppe(n: RefCounted, _T: Transform3D, rng: RandomNumberGenerator) -> void:
	var t := Plan.FREITREPPE
	var a := t.position.x
	var b := t.end.x
	var v0 := t.position.y
	var v1 := t.end.y
	var zahl := 88
	for i in zahl:
		var y0 := P * i / zahl
		var v := lerpf(v0, v1, float(i) / zahl)
		var hell := BETON if i % 22 else BETON.darkened(0.3)
		S._q(n, a, b, y0, P * (i + 1) / zahl, v, lerpf(v0, v1, float(i + 1) / zahl), hell.darkened(0.05 * (i % 2)), Netz.BETON, "ho")
	var h := P / zahl
	n.fest_dach([Vector3(a, h, v0), Vector3(b, h, v0), Vector3(a, P, v1), Vector3(b, P, v1), Vector3(a, -1.0, v0), Vector3(b, -1.0, v0), Vector3(a, -1.0, v1), Vector3(b, -1.0, v1)])
	# Wangen: Mauern, die mitsteigen, innen und aussen
	for s: float in [a - 0.9, b]:
		var stueck := 7
		for i in stueck:
			var va := lerpf(v0 - 0.6, VORN + 0.1, float(i) / stueck)
			var vb := lerpf(v0 - 0.6, VORN + 0.1, float(i + 1) / stueck)
			var o := maxf(P * (vb - v0) / (v1 - v0), 0.0) + 1.15
			_kf(n, s, s + 0.9, 0.0, o, va, vb, BETON.darkened(0.1 + 0.04 * (i % 2)), Netz.BETON)
			if i % 2 == 0:
				n.fuer_klein().rolle(Vector3(s + 0.45, o, (va + vb) * 0.5), 0.3, 0.36, 0.5, BETON.darkened(0.3), Netz.BETON, Netz.MATT, 8)
				n.fest_duenn(Vector3(s + 0.45, o + 0.25, (va + vb) * 0.5), Vector3(0.6, 0.5, 0.6))
		# im Einschnitt der Platte: glatte Wand bis oben, darauf eine Bruestung
		if s < a:
			n.platte(Vector3(a, 0, v1), Vector3(a, 0, VORN), Vector3(a, P, VORN), Vector3(a, P, v1), BETON.darkened(0.15), Netz.BETON)
		else:
			n.platte(Vector3(b, 0, VORN), Vector3(b, 0, v1), Vector3(b, P, v1), Vector3(b, P, VORN), BETON.darkened(0.15), Netz.BETON)
		_bruestung(n, Vector3(s + 0.45, P, VORN + 0.6), Vector3(s + 0.45, P, v1), rng)
	# zwei Gelaender in der Mitte
	for u: float in [8.0, 16.0]:
		n.schlauch([Vector3(u, h + 1.0, v0 + 0.3), Vector3(u, P + 1.0, v1)], 0.045, Kram.ROST)
		for i in 10:
			var q := (i + 0.5) / 10.0
			_k(n, u - 0.035, u + 0.035, P * q, P * q + 1.05, lerpf(v0, v1, q) - 0.035, lerpf(v0, v1, q) + 0.035, Kram.ROST)
			n.fest_duenn(Vector3(u, P * q + 0.5, lerpf(v0, v1, q)), Vector3(0.12, 1.1, (v1 - v0) / 10.0))
	Kram.streu(n, Vector3(12, 0.03, -104.0), 9.0, 18, rng, 1.6)


## Osttor zur Querstrasse des Armenviertels: Bogen mit Leuchtschrift, kaputte Schranke
static func _osttor(n: RefCounted, T: Transform3D, _rng: RandomNumberGenerator) -> void:
	for s: float in [-19.0, -5.0]:
		_kf(n, HALB - 2.4, HALB, P, P + 8.0, s - 0.9, s + 0.9, BETON.darkened(0.15), Netz.BETON)
	_kf(n, HALB - 2.2, HALB - 0.2, P + 6.0, P + 8.6, -19.5, -4.5, BETON.darkened(0.28), Netz.BETON)
	_flach(n, HALB - 1.4, HALB, -18.0, -6.0, P + 0.045, Color(0.36, 0.36, 0.37), Netz.ASPHALT)
	Kram.setze(n, T * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(HALB - 0.15, P + 7.3, -12.0)))
	Schrift.schreibe(n, Vector3.ZERO, "KOLOSS", 1.7, Color(0.85, 0.2, 0.12), Netz.NEON, 0.08)
	Kram.setze(n, T)
	_kf(n, HALB - 4.0, HALB - 3.6, P, P + 1.1, -17.6, -17.2, Color(0.75, 0.2, 0.15))
	n.kiste(Vector3(HALB - 3.8, P + 3.0, -16.1), Vector3(0.12, 0.12, 5.0), Color(0.9, 0.88, 0.84), Netz.GLATT, Netz.LACK, 0.0, 0.0, false, Basis(Vector3.RIGHT, -0.9))


# ---------------------------------------------------------------- Haeuser

## Wohnriegel, Mitte bei T, +z = vorn. gang / balkon = Wand (0 vorn, 2 hinten, -1 keine). tor: Durchgang in der Mitte.
static func _riegel(n: RefCounted, T: Transform3D, L: float, D: float, stock: int, farbe: Color, akzent: Color, gang: int, balkon: int, tor: bool, giebel: bool, name: String, rng: RandomNumberGenerator) -> float:
	var erd := 3.0
	var top := erd + stock * 3.0 + 0.5
	var x0 := -L * 0.5
	var z0 := -D * 0.5
	var halb := 4.6            # halbe Breite des Durchgangs
	var th := 9.0
	for i in 4:
		var l := S._wand(n, T, x0, z0, -x0, -z0, i)
		if i % 2 == 1:
			if giebel:
				_giebel(n, l, erd, top, farbe, akzent, rng, i == 1)
			else:
				# nur Beton hinter dem Treppenturm: sonst scheint die Sonne durch das hohle Haus bis in den Hof (flackert)
				S._q(n, 0.0, l, -0.5, top, -0.2, 0.0, farbe.darkened(0.3), Netz.BETON, "v")
			continue
		if tor:
			for s: Array in [[0.0, l * 0.5 - halb], [l * 0.5 + halb, l]]:
				S._q(n, s[0], s[1], -0.5, erd, -0.2, 0.0, farbe.darkened(0.35), Netz.BETON, "v")
				S._q(n, s[0], s[1], erd, th, -0.2, 0.0, farbe, Netz.BETON, "v")
			n.fassade(Vector3.ZERO, Vector3(l, 0, 0), th, top, farbe, Netz.BETON, S.PLATTE, 0.0, 3.0)
			_k(n, l * 0.5 - halb - 0.5, l * 0.5 + halb + 0.5, th - 0.1, th + 0.7, 0.0, 0.25, akzent, Netz.BETON)
			for s in [-1.0, 1.0]:
				_k(n, l * 0.5 + s * (halb + 0.25) - 0.25, l * 0.5 + s * (halb + 0.25) + 0.25, 0.0, th, 0.0, 0.25, akzent, Netz.BETON)
			if i == 0:
				Schrift.schreibe(n, Vector3(l * 0.5, th + 1.25, 0.12), name, 0.9, Color(0.9, 0.88, 0.8), Netz.MATT, 0.05)
		else:
			S._front(n, l, 0.0, erd, top, farbe, _offen(l) if i == 0 and S.Innen.BEGEHBAR else [])
		_k(n, -0.05, l + 0.05, top - 0.35, top + 0.6, -0.3, 0.12, farbe.darkened(0.25), Netz.BETON)
		n.fest_kiste(Vector3(l * 0.5, top + 0.25, -0.09), Vector3(l, 0.75, 0.42))
		var ab := 3 if tor else 0             # ueber dem Durchgang faengt es hoeher an
		var zahl := int(floorf((l - 1.2) / 3.0))
		var rand := (l - zahl * 3.0) * 0.5
		if i == gang:
			_laubengang(n, l, erd, stock, farbe, akzent, 2 if tor else 0, rng)
		elif i == balkon:
			for a in zahl:
				if a % 4 in [0, 3]:
					for e in range(ab, stock):
						S._balkon(n, rand + a * 3.0, erd + e * 3.0, farbe, akzent, e, rng)
		if i == 0 and not tor or i == 2 and giebel:
			for u: float in ([l * 0.28, l * 0.74] if i == 2 and l > 20.0 else [_offen(l)[0][0]]):
				S._eingang(n, u, 0.0, erd if i != gang else 2.7, akzent, rng, name if u < l * 0.7 else "", i == 0)
		if tor:
			for s: Array in [[0.0, l * 0.5 - halb - 0.6], [l * 0.5 + halb + 0.6, l]]:
				var hier: Transform3D = n.basis
				Kram.setze(n, hier * Transform3D(Basis(), Vector3(s[0], 0, 0)))
				Kram.bild(n, (s[1] - s[0]) * 0.5, 2.4, 1.5, rng, _wort(rng))
				Kram.setze(n, hier)
		else:
			Kram.beschmiere(n, l, 0.0, 0.6, rng)
	Kram.setze(n, T)
	if tor:
		_flach(n, x0, -x0, z0, -z0, top, Color(0.3, 0.3, 0.31), Netz.DACH)
		for s in [-1.0, 1.0]:
			var a := minf(s * halb, s * L * 0.5)
			var b := maxf(s * halb, s * L * 0.5)
			_fest(n, a, b, -1.5, th, z0, -z0)
			S._q(n, a, b, 0.0, th, z0, -z0, farbe.darkened(0.3), Netz.BETON, "l" if s > 0.0 else "r")
			# Lampe und Leute im Durchgang
			_k(n, s * (halb - 0.12) - 0.06, s * (halb - 0.12) + 0.06, 4.2, 4.5, -1.0, 1.0, Color(1.0, 0.86, 0.6), Netz.GLATT, Netz.LEUCHT)
			n.platz("rauchen", Vector3(s * (halb - 0.5), 0, 1.5), -s * PI * 0.5)
		_fest(n, x0, -x0, th, top, z0, -z0)
		S._q(n, -halb, halb, th, th + 0.2, z0, -z0, farbe.darkened(0.45), Netz.BETON, "u")
		S._dach(n, x0, -x0, z0, -z0, top, rng)
	elif not S.Innen.BEGEHBAR:
		_flach(n, x0, -x0, z0, -z0, top, Color(0.3, 0.3, 0.31), Netz.DACH)
		_fest(n, x0, -x0, -1.5, top, z0, -z0)
		S._dach(n, x0, -x0, z0, -z0, top, rng)
	else:
		S._koerper(n, S._wand(n, T, x0, z0, -x0, -z0, 0), D, 0.0, erd, stock, top, _offen(L), rng)
		Kram.setze(n, T)
	return top


## Eine Haustuer je Haus, in der Mitte einer Fensterachse (Treppenhaus und Wohnungen: stadt/innen.gd)
static func _offen(l: float) -> Array:
	var zahl := int(floorf((l - 1.2) / 3.0))
	var u := (l - zahl * 3.0) * 0.5 + (zahl / 2 + 0.5) * 3.0
	return [[u, u > 7.75, l - u > 7.75]]


static func _giebel(n: RefCounted, l: float, erd: float, top: float, farbe: Color, akzent: Color, rng: RandomNumberGenerator, bunt: bool) -> void:
	S._q(n, 0.0, l, -0.5, erd, -0.2, 0.0, farbe.darkened(0.35), Netz.BETON, "v")
	n.fassade(Vector3.ZERO, Vector3(l, 0, 0), erd, top, farbe, Netz.BETON, S.PLATTE, 0.0, 3.0)
	n.flaechen.pop_back()
	_k(n, -0.05, l + 0.05, top - 0.35, top + 0.6, -0.3, 0.12, farbe.darkened(0.25), Netz.BETON)
	if bunt:
		# schraege Farbbahnen ueber die ganze Wand
		var zahl := int((top - erd) / 5.0)
		for i in zahl:
			var y := erd + i * 5.0
			var f := akzent.lerp(Color(0.92, 0.88, 0.76), 0.85 * i / zahl)
			n.platte(Vector3(0.6, y, 0.05), Vector3(l - 0.6, y + 2.2, 0.05), Vector3(l - 0.6, y + 4.6, 0.05), Vector3(0.6, y + 2.4, 0.05), f, Netz.BETON)
	else:
		_k(n, l * 0.5 - 1.4, l * 0.5 + 1.4, erd, top - 0.4, 0.0, 0.08, akzent, Netz.BETON)
	Kram.beschmiere(n, l, 0.0, 0.8, rng)


## Offene Gaenge vor jedem Stock, auf denen die Wohnungstueren liegen
static func _laubengang(n: RefCounted, l: float, erd: float, stock: int, farbe: Color, akzent: Color, ab: int, rng: RandomNumberGenerator) -> void:
	var t := 1.7
	for e in range(ab, stock):
		var y := erd + e * 3.0
		S._q(n, 0.0, l, y - 0.16, y + 0.06, 0.0, t, farbe.darkened(0.25), Netz.BETON, "vulro")
		var f := akzent.lerp(Color(0.86, 0.82, 0.7), float(e) / stock * 0.75).darkened(rng.randf() * 0.08)
		S._q(n, 0.0, l, y + 0.06, y + 1.1, t - 0.1, t, f, Netz.BETON, "vhlro")
		n.fest_huelle(Vector3(l * 0.5, y + 0.45, t * 0.5), Vector3(l, 1.3, t))
		n.fest_teil(0.0, l, y - 0.16, y + 0.06, 0.0, t)
		n.fest_teil(0.0, l, y + 0.06, y + 1.1, t - 0.1, t)
		for s: float in [0.0, l - 0.1]:
			# die Enden waren offen
			S._q(n, s, s + 0.1, y + 0.06, y + 1.1, 0.0, t - 0.1, f, Netz.BETON, "lro")
			n.fest_teil(s, s + 0.1, y + 0.06, y + 1.1, 0.0, t - 0.1)
		# Wohnungstueren zwischen den Fenstern
		var achsen := int(floorf((l - 1.2) / 3.0))
		for a in range(1, achsen, 2):
			var x := (l - achsen * 3.0) * 0.5 + a * 3.0
			S._q(n, x - 0.46, x + 0.46, y + 0.06, y + 2.12, 0.0, 0.04, [Color(0.36, 0.24, 0.17), Color(0.5, 0.47, 0.42), Color(0.24, 0.32, 0.3), Color(0.42, 0.2, 0.18)][rng.randi() % 4], Netz.GLATT, "v")
		# was so auf dem Gang steht
		var m: RefCounted = n.fuer_mittel()
		var u := rng.randf_range(1.0, 5.0)
		while u < l - 1.5:
			if rng.randf() < 0.5:
				S._tuch(m, u, u + rng.randf_range(0.7, 1.4), y + 1.1, t, 0.1, rng)
			else:
				S._schuessel(m, Vector3(u, y + 1.1, t))
			u += rng.randf_range(4.0, 9.0)
	var zahl := roundi(l / 6.5)
	for i in zahl + 1:
		var u := lerpf(0.25, l - 0.25, float(i) / zahl)
		var tuer: float = _offen(l)[0][0]
		if ab == 0 and absf(u - tuer) < 1.7:
			u = tuer + (1.75 if u > tuer else -1.75)       # nicht vor der Haustuer
		S._q(n, u - 0.2, u + 0.2, (0.0 if ab == 0 else erd + ab * 3.0), erd + stock * 3.0, t - 0.5, t - 0.12, farbe.darkened(0.1), Netz.BETON, "vhlr")
		n.fest_teil(u - 0.2, u + 0.2, erd + ab * 3.0, erd + stock * 3.0, t - 0.5, t - 0.12)
		if ab == 0:
			n.fest_duenn(Vector3(u, 1.5, t - 0.31), Vector3(0.42, 3.0, 0.4))


## Treppenhausturm zwischen zwei Riegeln
static func _treppenturm(n: RefCounted, T: Transform3D, b: float, d: float, top: float, farbe: Color, nr: String) -> void:
	for i in 4:
		var l := S._wand(n, T, -b * 0.5, -d * 0.5, b * 0.5, d * 0.5, i)
		S._q(n, 0.0, l, -0.5, top, -0.2, 0.0, farbe, Netz.BETON, "v")
		_k(n, -0.05, l + 0.05, top - 0.4, top + 0.5, -0.3, 0.1, farbe.darkened(0.3), Netz.BETON)
		if i % 2 == 0:
			# Glasbausteine ueber die ganze Hoehe, Podeste davor
			S._q(n, l * 0.5 - 0.8, l * 0.5 + 0.8, 3.6, top - 3.4, 0.0, 0.05, GLAS.lightened(0.12), Netz.GLATT, "v")
			var y := 4.8
			while y < top - 4.0:
				S._q(n, l * 0.5 - 1.0, l * 0.5 + 1.0, y, y + 0.3, 0.0, 0.14, farbe.darkened(0.3), Netz.BETON, "vou")
				y += 3.0
			Schrift.schreibe(n, Vector3(l * 0.5, top - 1.9, 0.05), nr, 1.9, Color(0.93, 0.9, 0.82), Netz.MATT, 0.05)
			_k(n, l * 0.5 - 0.6, l * 0.5 + 0.6, 0.0, 2.2, 0.0, 0.08, EISEN, Netz.BLECH)
			Kram.tag(n, l * 0.5 - 0.5, 0.6, 0.8, Color(0.8, 0.8, 0.78), RandomNumberGenerator.new())
	Kram.setze(n, T)
	_flach(n, -b * 0.5, b * 0.5, -d * 0.5, d * 0.5, top, Color(0.3, 0.3, 0.31), Netz.DACH)
	_fest(n, -b * 0.5, b * 0.5, -1.0, top + 0.4, -d * 0.5, d * 0.5)


## Riegel auf der vorderen Kante der Platte, dazu je einer im Osten und Westen
static func _nordriegel(n: RefCounted, T: Transform3D, west: bool, nord: bool, rng: RandomNumberGenerator) -> void:
	if not nord:
		return
	# [u0, u1, v der Mitte, Stockwerke, Farbe, Name]
	var teile := [[-115.0, -91.0, -77.5, 9, 6, ""], [-86.0, -62.0, -74.5, 13, 7, "HAUS 3"], [-57.0, -33.0, -77.5, 10, 8, "HAUS 2"], [-28.0, -7.0, -75.5, 6, 9, "HAUS 1"]] if west \
		else [[33.0, 54.0, -75.5, 7, 0, "HAUS 5"], [59.0, 83.0, -78.0, 14, 1, "HAUS 6"], [88.0, 112.0, -75.0, 11, 2, "HAUS 7"]]
	for i in teile.size():
		var t: Array = teile[i]
		_riegel(n, T * Transform3D(Basis(), Vector3((t[0] + t[1]) * 0.5, P, t[2])), t[1] - t[0], 11.0, t[3], Color.html(WAND[i % 5]), Color.html(BUNT[t[4]]), 2 if i % 2 else 0, 0 if i % 2 else 2, false, i == 0 or i == teile.size() - 1, t[5], rng)
		if i > 0:
			var v: Array = teile[i - 1]
			_treppenturm(n, T * Transform3D(Basis(), Vector3((t[0] + v[1]) * 0.5, P, -76.2)), 5.04, 15.4, maxi(t[3], v[3]) * 3.0 + 7.0, Color.html(BUNT[t[4]]).darkened(0.12), str(i + (4 if not west else 0)))
	# quer: schliesst den Hof
	var q: Array = [-108.0, -45.0, PI * 0.5, 11, 5] if west else [111.0, -46.0, -PI * 0.5, 8, 3]
	_riegel(n, T * Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], P, q[1])), 34.0, 12.0, q[3], Color.html(WAND[3]), Color.html(BUNT[q[4]]), 0, 2, false, true, "HAUS W" if west else "HAUS O", rng)


## Elf Haeuser im Halbkreis, die zur Mitte hin immer hoeher werden
static func _halbkreis(n: RefCounted, T: Transform3D, hier: Callable, rng: RandomNumberGenerator) -> void:
	var sehne := 2.0 * R * sin(deg_to_rad(SCHRITT * 0.5))
	for i in HOCH.size() + 1:
		var w := deg_to_rad(AB + i * SCHRITT)
		var p := BOGEN + Vector2(cos(w), sin(w)) * R
		if hier.call(p.x, p.y):
			var hoch := maxi(HOCH[i] if i < HOCH.size() else 0, HOCH[i - 1] if i > 0 else 0)
			_treppenturm(n, T * Transform3D(Basis(Vector3.UP, -PI * 0.5 - w), Vector3(p.x, P, p.y)), 5.6, TIEF + 3.6, hoch * 3.0 + 7.4, Color.html(BUNT[mini(i, 10)]).darkened(0.1), str(i + 1))
		if i == HOCH.size():
			break
		w += deg_to_rad(SCHRITT * 0.5)
		p = BOGEN + Vector2(cos(w), sin(w)) * R * cos(deg_to_rad(SCHRITT * 0.5))
		if not hier.call(p.x, p.y):
			continue
		var t := T * Transform3D(Basis(Vector3.UP, -PI * 0.5 - w), Vector3(p.x, P, p.y))
		var top := _riegel(n, t, sehne - 5.0, TIEF, HOCH[i], Color.html(WAND[i % 5]), Color.html(BUNT[i]), 0 if i % 2 else 2, 2 if i % 2 else 0, i in TORE, false,
			["", "", "NORD", "", "", "KOLOSS", "", "", "WEST"][i] if i in TORE else "BLOCK " + "ABCDEFGHIJK"[i], rng)
		if i == 5:
			# Leuchtschrift auf dem hoechsten Dach, von ueberall zu sehen
			Kram.setze(n, t)
			for s: float in [-7.5, -2.5, 2.5, 7.5]:
				_k(n, s - 0.1, s + 0.1, top, top + 4.6, 4.3, 4.5, EISEN)
				n.kiste(Vector3(s, top + 1.8, 3.4), Vector3(0.12, 4.6, 0.12), EISEN, Netz.GLATT, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.RIGHT, 0.55))
			_kf(n, -8.6, 8.6, top + 1.2, top + 1.4, 4.2, 4.6, EISEN)
			Schrift.schreibe(n, Vector3(0, top + 3.4, 4.7), "KOLOSS", 3.4, Color(0.9, 0.2, 0.12), Netz.NEON, 0.2)
	Kram.setze(n, T)


## Runder Turm aus verwachsenen Zylindern, bemalt wie Himmel und Wolken, mit Tropfenfenstern
static func _wolke(n: RefCounted, T: Transform3D, w: Array, rng: RandomNumberGenerator) -> void:
	var m := Vector3(w[0].x, 0, w[0].y)
	var stock: int = w[1]
	var farben: Array = w[2]
	var keulen := [[0.0, 0.0, 6.0]]
	var ab := rng.randf() * TAU
	for i in 4:
		keulen.append([ab + i * TAU / 4.0 + rng.randf_range(-0.12, 0.12), 4.5, rng.randf_range(3.7, 4.5)])
	for i in keulen.size():
		var q: Array = keulen[i]
		Kram.setze(n, T)
		var c := m + Vector3(cos(q[0]), 0, sin(q[0])) * float(q[1])
		var r: float = q[2]
		var top := P + stock * 3.0 + (3.5 if i == 0 else 0.6 - 3.0 * (i % 3))
		# bunte Flecken: Stuecke verschiedener Hoehe
		var y := P - 0.2
		var nr := i
		while y < top - 0.1:
			var bis := minf(y + rng.randf_range(5.0, 11.0), top)
			if top - bis < 3.0:
				bis = top
			if i > 0 or bis > top - 14.0:
				n.rolle(Vector3(c.x, y, c.z), r, r, bis - y, Color.html(farben[nr % farben.size()]).darkened(rng.randf() * 0.06), Netz.PUTZ, Netz.MATT, 12, Basis(), false)
			y = bis
			nr += 1 + rng.randi() % 2
		n.rolle(Vector3(c.x, top - 0.02, c.z), r + 0.18, r + 0.18, 0.55, Color.html(farben[1]).darkened(0.25), Netz.BETON, Netz.MATT, 12)
		_rund(n, c, r, P - 1.0, top + 0.5)
		if i == 0:
			n.rolle(Vector3(c.x, top + 0.5, c.z), 0.12, 0.05, 9.0, EISEN, Netz.GLATT, Netz.MATT, 5)
			n.kugel(Vector3(c.x, top + 9.5, c.z), Vector3(0.3, 0.3, 0.3), Color(1.0, 0.2, 0.12), Netz.GLATT, Netz.LEUCHT, 6, 4)
			continue
		# Fenster: Tropfen, die auf den Seiten des Zwoelfecks sitzen
		var e0 := roundi(float(q[0]) / (TAU / 12.0) - 0.5)
		for k in range(-2, 3):
			var a := (e0 + k + 0.5) * TAU / 12.0
			var innen := r * cos(PI / 12.0)
			Kram.setze(n, T * Transform3D(Basis(Vector3.UP, PI * 0.5 - a), Vector3(c.x + cos(a) * innen, P, c.z + sin(a) * innen)))
			var bb := r * sin(PI / 12.0) * 0.62
			for e in range(0, int((top - P) / 3.0) - (0 if k % 2 else 1)):
				if e == 0 and k == 0:
					continue
				var yy := e * 3.0 + 0.95
				var hh := 1.55
				var z := 0.035
				var dreh := (e + k + i) % 2 == 0
				var spitz := yy + hh if dreh else yy
				var rund := yy if dreh else yy + hh
				var mitte := lerpf(rund, spitz, 0.45)
				var glas := GLAS if rng.randf() > 0.12 else Color(0.35, 0.27, 0.17)
				for f in 2:
					var g := 0.13 if f == 0 else 0.0
					var fz := z + f * 0.02
					var farbe := Color(0.8, 0.78, 0.72) if f == 0 else glas
					var o := maxf(rund, spitz) + g
					var u := minf(rund, spitz) - g
					var bo := 0.14 if dreh else bb * 0.72
					var bu := bb * 0.72 if dreh else 0.14
					n.platte(Vector3(-bu - g, u, fz), Vector3(bu + g, u, fz), Vector3(bb + g, mitte, fz), Vector3(-bb - g, mitte, fz), farbe, Netz.GLATT, Netz.MATT if f == 0 else Netz.METALL)
					n.platte(Vector3(-bb - g, mitte, fz), Vector3(bb + g, mitte, fz), Vector3(bo + g, o, fz), Vector3(-bo - g, o, fz), farbe, Netz.GLATT, Netz.MATT if f == 0 else Netz.METALL)
				n.merke_scheibe(-bb * 0.8, bb * 0.8, yy + 0.2, yy + hh - 0.2, z + 0.03)
	Kram.setze(n, T)


# ---------------------------------------------------------------- Hochweg

## Punkte des Hochwegs: von der Ladenzeile ueber die vier Tuerme rundherum, dazu zwei Treppen
static func _hochweg(n: RefCounted, T: Transform3D, hier: Callable, rng: RandomNumberGenerator) -> void:
	var y := P + STEG
	var docks := [[], [], [], []]           # Winkel, an denen Stege ankommen
	var stege := []
	var paar := [[0, 1], [1, 3], [0, 2]]
	for p: Array in paar:
		stege.append([WOLKEN[p[0]][0], WOLKEN[p[1]][0], p[0], p[1]])
	stege.append([WOLKEN[2][0], Vector2(EKZ.position.x + 2.0, EKZ.position.y + 2.5), 2, -1])
	stege.append([WOLKEN[3][0], Vector2(EKZ.end.x - 2.0, EKZ.position.y + 2.5), 3, -1])
	# Treppen herunter: vom Turm weg
	var treppen := [[0, Vector2(1.0, 0.35).normalized()], [3, Vector2(-0.75, -0.66).normalized()]]
	for s: Array in stege:
		var d: Vector2 = (s[1] - s[0]).normalized()
		docks[s[2]].append(d.angle())
		if s[3] >= 0:
			docks[s[3]].append((-d).angle())
	for t: Array in treppen:
		docks[t[0]].append((t[1] as Vector2).angle())
	for i in 4:
		var c: Vector2 = WOLKEN[i][0]
		if not hier.call(c.x, c.y):
			continue
		n.rolle(Vector3(c.x, y - 0.4, c.y), INSEL, INSEL, 0.4, BETON, Netz.BETON, Netz.MATT, 12)
		_rund(n, Vector3(c.x, 0, c.y), INSEL, y - 0.4, y)
		var kante := 2.0 * INSEL * sin(PI / 12.0)
		var ap := INSEL * cos(PI / 12.0)
		for k in 12:
			var a := (k + 0.5) * TAU / 12.0
			var p := Vector3(c.x + cos(a) * ap, 0, c.y + sin(a) * ap)
			if k % 2 == 0:
				var f := Vector3(c.x + cos(a) * (ap - 1.2), P, c.y + sin(a) * (ap - 1.2))
				n.rolle(f, 0.32, 0.32, STEG - 0.4, BETON.darkened(0.12), Netz.BETON, Netz.MATT, 8, Basis(), false)
				n.fest_duenn(f + Vector3(0, STEG * 0.5, 0), Vector3(0.6, STEG, 0.6))
			var frei := true
			for d: float in docks[i]:
				frei = frei and absf(angle_difference(d, a)) > 0.27
			if frei:
				n.kiste(Vector3(p.x, y + 0.5, p.z), Vector3(kante, 1.1, 0.16), Color.html(WOLKEN[i][2][k % 2 + 1]), Netz.BETON, Netz.MATT, 0.0, PI * 0.5 - a)
				n.fest_duenn(Vector3(p.x, y + 0.5, p.z), Vector3(kante, 1.1, 0.18), PI * 0.5 - a)
	for s: Array in stege:
		var mi: Vector2 = (s[0] + s[1]) * 0.5
		if not hier.call(mi.x if absf(mi.x) > 2.0 else 2.0, mi.y):
			continue
		var d: Vector2 = (s[1] - s[0]).normalized()
		var a: Vector2 = s[0] + d * (INSEL * cos(PI / 12.0) - 0.25)
		var b: Vector2 = s[1] - d * ((INSEL * cos(PI / 12.0) - 0.25) if s[3] >= 0 else 0.0)
		_steg(n, a, b, y, rng)
	for t: Array in treppen:
		var c: Vector2 = WOLKEN[t[0]][0]
		if hier.call(c.x, c.y):
			var d: Vector2 = t[1]
			var o := c + d * (INSEL * cos(PI / 12.0) - 0.1)
			_wegtreppe(n, T, Vector3(o.x, P, o.y), d)
	Kram.setze(n, T)


static func _steg(n: RefCounted, a: Vector2, b: Vector2, y: float, rng: RandomNumberGenerator) -> void:
	var L := a.distance_to(b)
	var alt := Kram.ein(n, Vector3(a.x, y, a.y), -(b - a).angle())
	_k(n, 0.0, L, -0.42, 0.012, -1.7, 1.7, BETON.darkened(0.05), Netz.BETON)
	_fest(n, 0.0, L, -0.42, 0.012, -1.7, 1.7)
	for s in [-1.0, 1.0]:
		_k(n, 0.5, L - 0.5, 0.0, 1.05, s * 1.62 - 0.07, s * 1.62 + 0.07, Color(0.72, 0.46, 0.2).darkened(rng.randf() * 0.2), Netz.BETON)
		n.fest_duenn(Vector3(L * 0.5, 0.52, s * 1.62), Vector3(L - 1.0, 1.05, 0.16))
	var zahl := maxi(1, roundi(L / 13.0))
	for i in zahl:
		var u := L * (i + 0.5) / zahl
		_k(n, u - 0.35, u + 0.35, -STEG, -0.4, -0.7, 0.7, BETON.darkened(0.15), Netz.BETON)
		n.fest_kiste(Vector3(u, -STEG * 0.5, 0), Vector3(0.7, STEG, 1.4))
		var hier: Transform3D = n.basis
		Kram.setze(n, hier * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(u + 0.35, -STEG, 0.7)))
		Kram.tag(n, 0.3, 0.8, 0.9, Color.html(Kram.GRELL[rng.randi() % 8]), rng)
		Kram.setze(n, hier)
	Kram.setze(n, alt)


## Gerade Treppe von der Plattform (Punkt o am Boden, Richtung d) hinunter: massive Wange, nichts schwebt
static func _wegtreppe(n: RefCounted, T: Transform3D, o: Vector3, d: Vector2) -> void:
	Kram.setze(n, T * Transform3D(Basis(Vector3.UP, -d.angle()), o))
	var L := 10.8
	var zahl := 35
	for i in zahl:
		var y := STEG * (1.0 - float(i) / zahl)
		_k(n, L * i / zahl, L * (i + 1) / zahl, 0.0, y - 0.0 if i else y - 0.01, -1.6, 1.6, BETON.darkened(0.08 * (i % 2)), Netz.BETON)
	n.fest_dach([Vector3(0, STEG, -1.6), Vector3(0, STEG, 1.6), Vector3(L, STEG / zahl, -1.6), Vector3(L, STEG / zahl, 1.6), Vector3(0, -0.5, -1.6), Vector3(0, -0.5, 1.6), Vector3(L, -0.5, -1.6), Vector3(L, -0.5, 1.6)])
	for s in [-1.0, 1.0]:
		n.schlauch([Vector3(0, STEG + 1.0, s * 1.5), Vector3(L, 1.1, s * 1.5)], 0.045, Kram.ROST)
		for i in 6:
			var t := (i + 0.5) / 6.0
			_k(n, L * t - 0.03, L * t + 0.03, STEG * (1.0 - t), STEG * (1.0 - t) + 1.05, s * 1.5 - 0.03, s * 1.5 + 0.03, Kram.ROST)
			n.fest_duenn(Vector3(L * t, STEG * (1.0 - t) + 0.45, s * 1.5), Vector3(L / 6.0, 1.0, 0.1))
	Kram.setze(n, T)


# ---------------------------------------------------------------- Mitte

## Kaefig-Bolzplatz mit buntem Boden, ringsum Betonstufen
static func _bolzplatz(n: RefCounted, T: Transform3D, rng: RandomNumberGenerator) -> void:
	_scheibe(n, Vector3(BOGEN.x, P + 0.02, BOGEN.y), 27.0, 28, Color(0.42, 0.41, 0.4), Netz.BETON)
	_scheibe(n, Vector3(BOGEN.x, P + 0.035, BOGEN.y), 25.6, 28, PLATTEN.lightened(0.05), Netz.STEINE)
	Kram.setze(n, T * Transform3D(Basis(), Vector3(BOGEN.x, P, BOGEN.y)))
	var a := 15.0
	var b := 8.5
	var o := 0.055
	_flach(n, -a, a, -b, b, o, Color(0.2, 0.32, 0.5), Netz.ASPHALT)
	# grosse Farbflaechen (wie gemalt), je Lage 6 mm hoeher
	for f: Array in [[-15.0, -6.0, -8.5, 8.5, "#c8552e"], [6.0, 15.0, -8.5, 8.5, "#d8a02e"]]:
		_flach(n, f[0], f[1], f[2], f[3], o + 0.012, Color.html(f[4]), Netz.ASPHALT)
	for f: Array in [[0.0, 5.2, "#d8d0bc"], [0.0, 4.9, "#a8385a"]]:
		_scheibe(n, Vector3(f[0], o + (0.024 if f[1] > 5.0 else 0.036), 0), f[1], 20, Color.html(f[2]), Netz.ASPHALT)
	var weiss := Color(0.92, 0.9, 0.84)
	for u: float in [-14.9, -0.06, 14.78]:
		_flach(n, u, u + 0.12, -b + 0.1, b - 0.1, o + 0.048, weiss, Netz.GLATT)
	for v: float in [-b + 0.1, b - 0.22]:
		_flach(n, -a + 0.3, a - 0.3, v, v + 0.12, o + 0.042, weiss, Netz.GLATT)
	for s in [-1.0, 1.0]:
		# Zone, Korb, Tor aus Rohr
		for v: float in [-2.45, 2.33]:
			_flach(n, minf(s * 9.2, s * 14.7), maxf(s * 9.2, s * 14.7), v, v + 0.12, o + 0.048, weiss, Netz.GLATT)
		_flach(n, s * 9.14 - 0.06, s * 9.14 + 0.06, -2.45, 2.45, o + 0.054, weiss, Netz.GLATT)
		_k(n, s * 14.6 - 0.1, s * 14.6 + 0.1, 0.0, 3.6, -0.1, 0.1, EISEN, Netz.GLATT)
		n.fest_duenn(Vector3(s * 14.6, 1.8, 0), Vector3(0.24, 3.6, 0.24))
		_k(n, minf(s * 13.5, s * 14.6), maxf(s * 13.5, s * 14.6), 3.4, 3.52, -0.06, 0.06, EISEN)
		_k(n, s * 13.45 - 0.03, s * 13.45 + 0.03, 2.95, 4.0, -0.9, 0.9, weiss)
		n.fest_huelle(Vector3(s * 13.45, 3.47, 0), Vector3(0.1, 1.05, 1.8))
		var ring := []
		for i in 9:
			var w := TAU * i / 8.0
			ring.append(Vector3(s * 13.1 + cos(w) * 0.24, 3.1, sin(w) * 0.24))
		n.schlauch(ring, 0.025, Color(0.85, 0.35, 0.12))
	# Kaefig: Pfosten, Rohre, feine Staebe; zwei offene Ecken
	var gruen := Color(0.16, 0.3, 0.24)
	for w: Array in [[Vector3(-a, 0, b + 0.3), Vector3(a - 3.0, 0, b + 0.3)], [Vector3(-a + 3.0, 0, -b - 0.3), Vector3(a, 0, -b - 0.3)], [Vector3(a + 0.3, 0, -b), Vector3(a + 0.3, 0, b)], [Vector3(-a - 0.3, 0, -b), Vector3(-a - 0.3, 0, b)]]:
		var d: Vector3 = w[1] - w[0]
		var L := d.length()
		var alt := Kram.ein(n, w[0], atan2(-d.z, d.x))
		var zahl := roundi(L / 3.0)
		for i in zahl + 1:
			n.rolle(Vector3(L * i / zahl, 0, 0), 0.05, 0.05, 4.2, gruen, Netz.GLATT, Netz.MATT, 5)
		for y: float in [0.12, 1.1, 2.6, 4.15]:
			_k(n, 0.0, L, y, y + 0.05, -0.025, 0.025, gruen)
		for i in int(L / 0.32):
			_k(n.fuer_klein(), i * 0.32, i * 0.32 + 0.016, 0.12, 4.15, -0.008, 0.008, gruen.lightened(0.1))
		n.fest_duenn(Vector3(L * 0.5, 2.1, 0), Vector3(L, 4.2, 0.12))
		Kram.setze(n, alt)
	for i in 2:
		n.ding("ball", Vector3(-3.0 + i * 7.0, 0.24, 1.5 - i * 4.0), 0.0, Color(0.85, 0.42, 0.14))
	# Stufen zum Sitzen auf beiden Seiten
	for s in [-1.0, 1.0]:
		for i in 3:
			var z: float = s * (b + 3.2 + i * 1.0)
			var ab: float = 0.42 if i == 0 else 0.5       # vorn Platz fuer die Unterschenkel
			_k(n, -11.0, 11.0, 0.0, 0.42 * (i + 1), z - (ab if s > 0.0 else 0.5), z + (0.5 if s > 0.0 else ab), BETON.darkened(0.06 * i), Netz.BETON)
			n.fest_kiste(Vector3(0, 0.21 * (i + 1), z), Vector3(22.0, 0.42 * (i + 1), 1.0))
		for i in 4:
			n.platz("sitzen", Vector3(-8.0 + i * 5.0 + s, 0.0, s * (b + 3.0)), 0.0 if s < 0.0 else PI)
		Kram.streu(n, Vector3(0, 0.44, s * (b + 3.2)), 10.0, 9, rng, 0.3)
	Kram.setze(n, T)


## Ladenzeile mit begehbarem Dach: der Hochweg kommt oben an
static func _laeden(n: RefCounted, T: Transform3D, rng: RandomNumberGenerator) -> void:
	var r := EKZ
	var x0 := r.position.x
	var x1 := r.end.x
	var z0 := r.position.y + 4.0           # hinter dem ueberdachten Gang
	var z1 := r.end.y
	var o := P + STEG
	_k(n, x0, x1, P, o - 0.4, z0, z1, Color(0.55, 0.54, 0.5), Netz.BETON)
	_fest(n, x0, x1, P, o - 0.4, z0, z1)
	_k(n, x0 - 0.5, x1 + 0.5, o - 0.4, o, r.position.y, z1 + 0.5, BETON.darkened(0.1), Netz.BETON)
	_fest(n, x0 - 0.5, x1 + 0.5, o - 0.4, o, r.position.y, z1 + 0.5)
	for i in 9:
		var u := lerpf(x0 + 0.4, x1 - 0.4, i / 8.0)
		_k(n, u - 0.22, u + 0.22, P, o - 0.4, r.position.y + 0.3, r.position.y + 0.74, BETON, Netz.BETON)
		n.fest_kiste(Vector3(u, P + STEG * 0.5, r.position.y + 0.52), Vector3(0.46, STEG, 0.46))
	# Bruestungen oben, an den Stegen offen
	_bruestung(n, Vector3(x0 + 4.4, o, r.position.y + 0.2), Vector3(x1 - 4.4, o, r.position.y + 0.2), rng)
	_bruestung(n, Vector3(x0, o, z1 + 0.3), Vector3(x1, o, z1 + 0.3), rng)
	for u: float in [x0 - 0.2, x1 + 0.2]:
		_bruestung(n, Vector3(u, o, r.position.y + 6.0), Vector3(u, o, z1), rng)
	var L := S._wand(n, T * Transform3D(Basis(), Vector3(0, P, 0)), x0, z0, x1, z1, 2)
	var liste := [["DÖNER", "#c8342a"], ["KIOSK", "#d8a82a"], ["HANDY", "#2f8ab0"], ["FRISEUR", "#8a4ab0"], ["WETTEN", "#3a8a4a"], ["SHISHA", "#b05a2a"]]
	var b := L / liste.size()
	for i in liste.size():
		var a := i * b
		var f := Color.html(liste[i][1])
		_k(n, a + 0.12, a + b - 0.12, 3.3, 4.4, 0.0, 0.18, f.darkened(0.4), Netz.GLATT)
		Schrift.schreibe(n, Vector3(a + b * 0.5, 3.85, 0.21), liste[i][0], 0.72, Color(0.95, 0.92, 0.82), Netz.NEON if i % 2 == 0 else Netz.MATT, 0.04)
		if i == 3:
			_k(n, a + 0.4, a + b - 0.4, 0.0, 3.0, 0.0, 0.08, Color(0.45, 0.46, 0.46), Netz.BLECH)
			for k in 9:
				_k(n, a + 0.4, a + b - 0.4, 0.2 + k * 0.31, 0.23 + k * 0.31, 0.08, 0.11, Color(0.33, 0.34, 0.34))
			var wand: Transform3D = n.basis
			Kram.setze(n, wand * Transform3D(Basis(), Vector3(0, 0, 0.09)))
			Kram.bild(n, a + b * 0.5, 1.5, 1.0, rng, _wort(rng))
			Kram.setze(n, wand)
			continue
		_k(n, a + 0.3, a + b - 2.1, 0.55, 3.1, 0.0, 0.04, Color(0.25, 0.25, 0.26))
		n.scheibe(a + 0.4, a + b - 2.2, 0.65, 3.0, 0.09, rng.randf())
		_k(n, a + b - 1.8, a + b - 0.5, 0.0, 2.4, 0.0, 0.1, f.darkened(0.55), Netz.BLECH)
		n.platz("rauchen", Vector3(a + b - 2.6, 0, 0.7), 0.2)
		if i % 2 == 0:
			n.platz("trinken", Vector3(a + 2.0, 0, 1.0), 0.4)
			n.platz("kauern", Vector3(a + 3.6, 0, 0.45), 0.0)
	Kram.setze(n, T * Transform3D(Basis(), Vector3(0, P, 0)))
	# auf dem Dach: Tische, Sofa, Taubenschlag, Antennen, Lueftung
	for i in 3:
		var u := -14.0 + i * 11.0
		_kf(n, u - 1.0, u + 1.0, STEG, STEG + 1.3, 68.0, 70.4, Color(0.6, 0.6, 0.58), Netz.BLECH)
		n.rolle(Vector3(u, STEG + 1.3, 69.2), 0.5, 0.5, 0.35, Color(0.4, 0.4, 0.4), Netz.BLECH, Netz.MATT, 9)
	Kram.sofa(n, Vector3(-8, STEG, 72.0), PI, rng)
	Kram.sofa(n, Vector3(4, STEG, 72.0), PI, rng)
	Kram.feuertonne(n, Vector3(-2.0, STEG, 67.5))
	Kram.waesche(n, Vector3(10.0, STEG, 64.0), 0.0, 9.0, rng)
	_kf(n, 18.0, 21.5, STEG, STEG + 2.4, 68.5, 71.5, Kram.HOLZ, Netz.BRETTER)
	_k(n, 17.7, 21.8, STEG + 2.4, STEG + 2.55, 68.2, 71.8, Kram.ROST, Netz.BLECH)
	for i in 6:
		_k(n, 18.3 + i * 0.52, 18.6 + i * 0.52, STEG + 1.4, STEG + 1.8, 68.42, 68.5, Color(0.08, 0.07, 0.06))
	Kram.setze(n, T)


## Marktstaende zwischen Freitreppe und Bolzplatz
static func _markt(n: RefCounted, T: Transform3D, rng: RandomNumberGenerator) -> void:
	var stoff := ["#b0402e", "#3f7a8a", "#c8963a", "#4f7a4a", "#8a4a7a", "#c8c0a8"]
	for i in 6:
		var links := i % 2 == 0
		var v := -62.0 + (i / 2) * 10.5
		Kram.setze(n, T * Transform3D(Basis(Vector3.UP, PI * 0.5 if links else -PI * 0.5), Vector3(4.0 if links else 20.0, P, v)))
		var f := Color.html(stoff[i])
		for s in [-1.9, 1.9]:
			for t in [-1.2, 1.2]:
				_k(n, s - 0.04, s + 0.04, 0.0, 2.75 - t * 0.2, t - 0.04, t + 0.04, EISEN)
		n.platte(Vector3(-2.2, 2.5, 1.7), Vector3(2.2, 2.5, 1.7), Vector3(2.2, 3.0, -1.4), Vector3(-2.2, 3.0, -1.4), f, Netz.STOFF)
		n.platte(Vector3(-2.2, 2.99, -1.4), Vector3(2.2, 2.99, -1.4), Vector3(2.2, 2.49, 1.7), Vector3(-2.2, 2.49, 1.7), f.darkened(0.4), Netz.STOFF)
		_k(n, -2.0, 2.0, 0.75, 0.85, 0.2, 1.3, Kram.HOLZ, Netz.BRETTER)
		_k(n, -1.95, 1.95, 0.0, 0.75, 1.2, 1.26, f.darkened(0.3), Netz.STOFF)
		n.fest_duenn(Vector3(0, 0.43, 0.75), Vector3(4.0, 0.86, 1.1))
		var m: RefCounted = n.fuer_mittel()
		for k in 7:
			var c := Color.from_hsv(fposmod(0.07 * i + k * 0.13, 1.0), 0.55, 0.65)
			if i % 3 == 1:
				_k(m, -1.8 + k * 0.52, -1.42 + k * 0.52, 1.5, 2.55, -1.25, -1.2, c, Netz.STOFF)
			_k(m, -1.85 + k * 0.53, -1.42 + k * 0.53, 0.85, 1.02 + 0.06 * (k % 3), 0.35, 1.15, c.darkened(0.1), Netz.STOFF if i % 3 == 1 else Netz.GLATT)
		if i in [0, 3, 4]:
			n.platz("verkauf", Vector3(0.0, 0, -0.5))
			n.platz("kunde", Vector3(0.6, 0, 2.1), PI)
		Kram.streu(n, Vector3(0, 0.02, 2.4), 1.8, 6, rng, 0.8)
	Kram.setze(n, T)


# ---------------------------------------------------------------- hinter den Haeusern

static func _heizwerk(n: RefCounted, T: Transform3D, rng: RandomNumberGenerator) -> void:
	Kram.setze(n, T * Transform3D(Basis(), Vector3(-108.0, P, 52.0)))
	_kf(n, -8.0, 8.0, 0.0, 9.0, -6.0, 6.0, Color(0.5, 0.33, 0.26), Netz.ZIEGEL)
	_kf(n, -8.4, 8.4, 9.0, 9.5, -6.4, 6.4, BETON.darkened(0.3), Netz.BETON)
	for i in 4:
		_k(n, -6.8 + i * 3.7, -4.6 + i * 3.7, 4.0, 7.6, 6.0, 6.08, GLAS, Netz.GLATT, Netz.METALL)
		n.merke_scheibe(-6.8 + i * 3.7, -4.6 + i * 3.7, 4.0, 7.6, 6.1)
		for k in 3:
			_k(n, -6.8 + i * 3.7, -4.6 + i * 3.7, 4.9 + k * 0.9, 4.98 + k * 0.9, 6.08, 6.12, EISEN)
	_k(n, 2.0, 5.0, 0.0, 3.2, 6.0, 6.1, EISEN.lightened(0.15), Netz.BLECH)
	# Schornstein: rot-weisse Ringe
	var c := Vector3(-3.0, 0, -11.5)
	for i in 8:
		var y0 := i * 8.0
		n.rolle(c + Vector3(0, y0, 0), 2.7 - i * 0.16, 2.54 - i * 0.16, 8.0, BETON.darkened(0.1) if i < 4 else (Color(0.62, 0.2, 0.15) if i % 2 == 0 else Color(0.82, 0.8, 0.75)), Netz.BETON, Netz.MATT, 12, Basis(), i == 7)
	_rund(n, c, 2.6, -1.0, 32.0)
	_rund(n, c, 1.95, 32.0, 64.0)
	n.rolle(c + Vector3(0, 64.0, 0), 1.1, 1.1, 0.02, Color(0.05, 0.05, 0.05), Netz.GLATT, Netz.MATT, 12)
	for s in [-1.5, 1.5]:
		n.kugel(c + Vector3(s, 63.0, 0), Vector3(0.25, 0.25, 0.25), Color(1.0, 0.2, 0.12), Netz.GLATT, Netz.LEUCHT, 6, 4)
	Kram.setze(n, T)
	Kram.rohre(n, Vector3(-113.0, P, 78.0), PI * 0.5, 18.0, 0.0)
	Kram.rohre(n, Vector3(-99.4, P, 47.0), 0.0, 13.0, 6.5)


static func _boxclub(n: RefCounted, T: Transform3D, rng: RandomNumberGenerator) -> void:
	Kram.setze(n, T * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(109.0, P, 54.0)))
	var blech := Color(0.36, 0.42, 0.47)
	_kf(n, -9.0, 9.0, 0.0, 5.4, -6.5, 6.5, blech, Netz.BLECH)
	for s in [-1.0, 1.0]:
		var a := Vector3(-9.4, 5.3, s * 6.9)
		var b := Vector3(9.4, 5.3, s * 6.9)
		var e := [a, b, Vector3(9.4, 7.2, 0), Vector3(-9.4, 7.2, 0)] if s > 0.0 else [b, a, Vector3(-9.4, 7.2, 0), Vector3(9.4, 7.2, 0)]
		n.platte(e[0], e[1], e[2], e[3], Color(0.42, 0.28, 0.22), Netz.BLECH)
		n.platte(Vector3(s * 9.0, 5.4, 6.5 * s), Vector3(s * 9.0, 5.4, -6.5 * s), Vector3(s * 9.0, 7.12, 0), Vector3(s * 9.0, 7.12, 0), blech.darkened(0.1), Netz.BLECH)
	n.fest_dach([Vector3(-9.4, 5.2, -6.9), Vector3(9.4, 5.2, -6.9), Vector3(-9.4, 5.2, 6.9), Vector3(9.4, 5.2, 6.9), Vector3(-9.4, 7.2, 0), Vector3(9.4, 7.2, 0)])
	_k(n, -4.6, 4.6, 3.4, 4.9, 6.5, 6.62, Color(0.12, 0.11, 0.12))
	Schrift.schreibe(n, Vector3(0, 4.15, 6.65), "BOXCLUB", 1.1, Color(0.9, 0.25, 0.15), Netz.NEON, 0.06)
	_k(n, -1.4, 1.4, 0.0, 2.8, 6.5, 6.6, EISEN.lightened(0.1), Netz.BLECH)
	for s in [-5.6, 5.6]:
		# Boxer als Schattenriss an der Wand
		var f := Color(0.75, 0.68, 0.52)
		n.kugel(Vector3(s, 3.0, 6.52), Vector3(0.32, 0.36, 0.06), f, Netz.GLATT, Netz.MATT, 10, 4)
		_k(n, s - 0.42, s + 0.42, 1.5, 2.6, 6.5, 6.56, f)
		_k(n, s - 0.4, s - 0.1, 0.3, 1.5, 6.5, 6.56, f)
		_k(n, s + 0.1, s + 0.4, 0.3, 1.5, 6.5, 6.56, f)
		n.kiste(Vector3(s + 0.75 * signf(-s), 2.6, 6.54), Vector3(0.95, 0.26, 0.06), f, Netz.GLATT, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.BACK, 0.5 * signf(-s)))
	# Sandsack am Galgen
	n.schlauch([Vector3(-7.6, 0, 8.6), Vector3(-7.6, 2.9, 8.6), Vector3(-6.6, 2.9, 8.6)], 0.06, EISEN)
	n.rolle(Vector3(-6.6, 1.1, 8.6), 0.2, 0.2, 1.2, Color(0.5, 0.16, 0.12), Netz.STOFF, Netz.MATT, 8)
	n.fest_duenn(Vector3(-7.0, 1.5, 8.6), Vector3(1.4, 3.0, 0.4))
	Kram.reifen(n, Vector3(7.4, 0, 8.4), 5)
	Kram.reifen(n, Vector3(6.4, 0, 8.7), 3)
	n.platz("rauchen", Vector3(2.4, 0, 7.2), 0.0)
	n.platz("hocken", Vector3(-3.2, 0, 8.6), 0.6)
	Kram.saecke(n, Vector3(4.6, 0, 7.3), 6, rng)
	Kram.setze(n, T)


# ---------------------------------------------------------------- Leben auf der Platte

static func _leben(n: RefCounted, T: Transform3D, west: bool, nord: bool, rng: RandomNumberGenerator) -> void:
	Kram.setze(n, T * Transform3D(Basis(), Vector3(0, P, 0)))
	var farbe := func() -> Color: return Color.html(["#6a2a24", "#3a4a58", "#77736a", "#2a2c30", "#4a5a44", "#8a7a4a"][rng.randi() % 6])
	if west and nord:
		Kram.spielplatz(n, Vector3(-22.0, 0, -30.0), 0.2, rng)
		Kram.waesche(n, Vector3(-86.0, 0, -58.0), 0.0, 10.0, rng)
		Kram.waesche(n, Vector3(-86.0, 0, -22.0), 0.3, 9.0, rng)
		Kram.stange(n, Vector3(-76.0, 0, -12.0), 0.4)
		Kram.feuertonne(n, Vector3(-30.0, 0, -61.0))
		Kram.feuertonne(n, Vector3(-92.0, 0, -10.0))
		for t: Array in [[-14, -62, 0.0], [-24, -44, 0.0], [-34, -12, 1.2], [-78, -48, -0.8]]:
			Kram.bank(n, Vector3(t[0], 0, t[1]), t[2], rng.randf() < 0.3)
		for t: Array in [[-116, -14, 0.1], [-112, -14, -0.05], [-104, -13, 0.6]]:
			Kram.auto(n, Vector3(t[0], 0, t[1]), t[2], ["kombi", "limousine", "gelaende"][rng.randi() % 3], farbe.call(), rng.randf() < 0.5)
		n.platz("gebeugt", Vector3(-40.0, 0, -58.0), 0.7)
		n.platz("hocken", Vector3(-68.0, 0, -58.0), 1.0)
		n.platz("hocken", Vector3(-66.6, 0, -57.2), -2.2)
	elif nord:
		for i in 7:
			if i != 3:
				Kram.auto(n, Vector3(42.0 + i * 10.0, 0, -5.2 if i % 2 else -18.8), PI * 0.5 + rng.randf_range(-0.08, 0.08), ["kombi", "limousine", "gelaende"][i % 3], farbe.call(), i % 3 != 0, 1.0)
		Kram.bank(n, Vector3(36.0, 0, -28.0), -1.2, false)
		Kram.bank(n, Vector3(30.0, 0, -64.0), 0.0, true)
		Kram.waesche(n, Vector3(76.0, 0, -60.0), 0.0, 9.0, rng)
		Kram.feuertonne(n, Vector3(40.0, 0, -61.0))
		Kram.sperrmuell(n, Vector3(98.0, 0, -62.0), 0.4, rng)
		n.platz("hocken", Vector3(84.0, 0, -44.0), 0.5)
		n.platz("trinken", Vector3(85.4, 0, -43.0), -2.0)
		n.platz("gebeugt", Vector3(32.0, 0, -22.0), 1.4)
	elif west:
		Kram.bank(n, Vector3(-36.0, 0, 6.0), PI * 0.5, false)
		Kram.bank(n, Vector3(-36.0, 0, 14.0), PI * 0.5, true)
		Kram.waesche(n, Vector3(-46.0, 0, 62.0), 0.4, 9.0, rng)
		Kram.stange(n, Vector3(-36.0, 0, 56.0), 0.9)
		Kram.feuertonne(n, Vector3(-30.0, 0, 48.0))
		Kram.zelt(n, Vector3(-112.0, 0, 84.0), 0.6, rng)
		Kram.zelt(n, Vector3(-106.0, 0, 112.0), 2.8, rng)
		Kram.feuertonne(n, Vector3(-114.0, 0, 106.0))
		for t: Array in [[-104, 100, 1.4], [-26, 108.8, 1.6], [-112, 8, 0.1], [-108, 8.4, 0.0]]:
			Kram.auto(n, Vector3(t[0], 0, t[1]), t[2], ["kombi", "limousine", "gelaende"][rng.randi() % 3], farbe.call(), rng.randf() < 0.4, 1.0 if rng.randf() < 0.7 else 0.6)
		Kram.sperrmuell(n, Vector3(-24.0, 0, 114.0), PI, rng)
		n.platz("gebeugt", Vector3(-90.0, 0, 12.0), 0.7)
		n.platz("liegen", Vector3(-72.0, 0, 111.0), 1.4)
	else:
		Kram.bank(n, Vector3(36.0, 0, 6.0), -PI * 0.5, false)
		Kram.bank(n, Vector3(36.0, 0, 14.0), -PI * 0.5, false)
		Kram.waesche(n, Vector3(30.0, 0, 82.0), -0.3, 9.0, rng)
		Kram.feuertonne(n, Vector3(82.0, 0, 20.0))
		Kram.feuertonne(n, Vector3(8.0, 0, 113.0))
		for t: Array in [[90, 114, 1.6], [28, 109, 1.5], [116, 10, 0.0], [112, 10.6, -0.1], [118, 76, 0.05]]:
			Kram.auto(n, Vector3(t[0], 0, t[1]), t[2], ["kombi", "limousine", "gelaende"][rng.randi() % 3], farbe.call(), rng.randf() < 0.5)
		Kram.sperrmuell(n, Vector3(24.0, 0, 114.0), PI, rng)
		Kram.einkaufswagen(n, Vector3(30.0, 0, 52.0), 0.8, true, rng)
		n.platz("hocken", Vector3(90.0, 0, 8.0), 0.5)
		n.platz("trinken", Vector3(91.4, 0, 9.0), -2.0)
		n.platz("gebeugt", Vector3(38.0, 0, 70.0), 2.0)
	# grosse Betonkuebel mit Baeumen, Tischtennis, dahinter Reihen mit Garagen an der Stuetzwand
	var kuebel := []
	for t: Array in ([[-44, 0], [-28, -4]] if west and nord else [[32, -8], [44, -62]] if nord else [[-32, 40], [-44, 24], [-14, 48]] if west else [[14, 48], [44, 24], [32, 42]]):
		var c := Vector3(t[0], 0, t[1])
		n.rolle(c, 1.9, 2.2, 0.75, BETON.darkened(0.1), Netz.BETON, Netz.MATT, 10)
		n.rolle(c + Vector3(0, 0.7, 0), 1.95, 1.95, 0.08, Color(0.3, 0.25, 0.2), Netz.KIES, Netz.MATT, 10)
		_rund(n, c, 2.1, 0.0, 0.77)
		kuebel.append(c + Vector3(0, 0.7, 0))
	S._baeume(n, kuebel, rng)
	var tt := Vector3(-38.0 if west else 38.0, 0, -36.0 if nord else 34.0)
	if west != nord:
		_kf(n, tt.x - 1.37, tt.x + 1.37, 0.68, 0.76, tt.z - 0.76, tt.z + 0.76, Color(0.25, 0.42, 0.36), Netz.BETON)
		_k(n, tt.x - 0.02, tt.x + 0.02, 0.76, 0.91, tt.z - 0.8, tt.z + 0.8, EISEN)
		for s in [-0.9, 0.9]:
			_kf(n, tt.x + s - 0.15, tt.x + s + 0.15, 0.0, 0.68, tt.z - 0.5, tt.z + 0.5, BETON, Netz.BETON)
	if not nord:
		for i in 2:
			var u0 := (-94.0 + i * 24.6) if west else (69.0 + i * 24.6) - 20.0
			if west and i == 1:
				u0 = -45.0
			for k in 4:
				var f := Color.html(["#6a4a3a", "#4a5a50", "#77706a", "#3f4f60"][(k + i) % 4])
				_kf(n, u0 + k * 3.1, u0 + k * 3.1 + 3.04, 0.0, 2.6 + 0.02 * (k % 2), 111.0, 116.9, BETON.darkened(0.12), Netz.BETON)
				_k(n, u0 + k * 3.1 + 0.25, u0 + k * 3.1 + 2.8, 0.0, 2.2, 110.9, 111.0, f, Netz.BLECH)
				Kram.setze(n, T * Transform3D(Basis(Vector3.UP, PI), Vector3(u0 + k * 3.1 + 2.8, P, 110.89)))
				Kram.tag(n, 0.4, 0.7, 0.9, Color.html(Kram.GRELL[rng.randi() % 8]), rng)
				Kram.setze(n, T * Transform3D(Basis(), Vector3(0, P, 0)))
	if nord:
		# unten vor den Garagen: Autos, Lampen an der Mauer, Muell
		Kram.setze(n, T)
		for i in 5:
			var u := (-112.0 + i * 24.0) if west else (36.0 + i * 20.0)
			if absf(u - LOCH) > 5.0 and i % 5 != 3:
				Kram.auto(n, Vector3(u, 0, MAUER + 2.2), PI * 0.5 + rng.randf_range(-0.07, 0.07), ["kombi", "limousine", "gelaende"][rng.randi() % 3], farbe.call(), rng.randf() < 0.5, 1.0 if i != 2 else 0.6)
			Kram.laterne(n, Vector3(u + 10.0, 0, VORN - 1.2), PI, i % 3 == 1)
			Kram.streu(n, Vector3(u + 6.0, 0.02, -98.0), 5.0, 14, rng)
			Kram.saecke(n, Vector3(u + 7.0, 0, MAUER + 1.0), rng.randi_range(5, 9), rng)
			if i % 2:
				n.ding("container", Vector3(u + 13.0, 0.74, VORN - 2.2), PI * 0.5, Color(0.3, 0.42, 0.32))
		for i in 3:
			n.platz(["hocken", "trinken", "gebeugt"][i], Vector3((-60.0 if west else 50.0) + i * 1.5, 0, -100.0 - i), i * 2.0)
		Kram.setze(n, T * Transform3D(Basis(), Vector3(0, P, 0)))
	# Laternen, Tonnen, Muell
	for t: Array in ([[-30, -66], [-70, -56], [-90, -30], [-34, -20], [-8, -40]] if west and nord else [[30, -48], [44, -22], [74, -2], [100, -22], [92, -60]] if nord
			else [[-32, 24], [-70, 18], [-40, 50], [-74, 60], [-100, 80], [-30, 110], [-104, 24]] if west else [[32, 24], [74, 24], [40, 56], [30, 74], [100, 78], [34, 110], [104, 30]]):
		Kram.laterne(n, Vector3(t[0], 0, t[1]), rng.randf() * TAU, rng.randf() < 0.35)
		if rng.randf() < 0.6:
			n.ding("container", Vector3(t[0] + 2.6, 0.74, t[1] + 1.0), rng.randf() * TAU, [Color(0.3, 0.42, 0.32), Color(0.35, 0.36, 0.38), Color(0.5, 0.36, 0.2)][rng.randi() % 3])
			Kram.saecke(n, Vector3(t[0] + 2.4, 0, t[1] + 3.2), rng.randi_range(4, 8), rng)
		else:
			n.ding("fass", Vector3(t[0] + 1.6, 0.46, t[1] + 0.8), 0.0, Color(0.45, 0.28, 0.18))
	for i in 26:
		var o := Vector3(rng.randf_range(4.0, 78.0) * (-1.0 if west else 1.0), 0.05, rng.randf_range(4.0, 64.0) * (-1.0 if nord else 1.0))
		Kram.streu(n, o, 2.5, 4, rng)
	Kram.setze(n, T)
