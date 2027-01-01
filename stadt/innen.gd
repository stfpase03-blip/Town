extends RefCounted
## Innenraeume der Plattenbauten: Treppenhaus und Wohnungen als fertige Bausteine. kern/haeuser.gd stellt sie dort auf,
## wo ich gerade bin; hohl() macht im Haus den Platz dafuer (fester Mantel, innen leer).
## Koordinaten eines Bausteins: x laengs der Hauswand ab Mitte der Haustuer, y ab Fussboden des Stockwerks,
## z nach aussen (0 = Hauswand, innen negativ). Die linke Wohnung ist die rechte, gespiegelt.
## Die Hauswand sieht man von innen nicht (nur von aussen gezeichnet): durch die Fensterloecher schaut man auf die Stadt.

const Netz := preload("res://bau/netz.gd")
const Schrift := preload("res://bau/schrift.gd")
const Kram := preload("res://stadt/siedlung_kram.gd")

const STOCK := 3.0
const F := -0.32                # Innenseite der Hauswand
const X := 2.0                  # Treppenhaus, halbe Breite
const W := 2.15                 # hier faengt die Wohnung an
const X1 := 7.45                # hier hoert sie auf
const Z1 := -9.2
const HINTEN := -6.75           # Rueckwand des Treppenhauses
const A := -4.7                 # Treppenlaeufe zwischen A (innen, Stockwerk) und B (vorn, halbe Hoehe)
const B := -2.0
## Haeuser, Villen und Laeden zum Hineingehen? Aus (sein Wunsch: drinnen kann man nichts tun, Kampf ist wichtiger).
## Aus = ueberall feste Koerper und geschlossene Tueren, kern/haeuser.gd tut nichts. Nach dem Umschalten neu backen, tools/wege.gd.
const BEGEHBAR := false
const SPALT := 0.25             # halbes Treppenauge
const TIEF := -9.25             # so tief ist das Haus hohl
const DECKE := 2.78
const TUER_B := 0.7             # Haustuer: halbe Breite, Hoehe
const TUER_H := 2.12
const WT0 := -6.2               # Wohnungstuer: z von, bis, Hoehe
const WT1 := -5.2
const WT_H := 2.08
const DT_B := 0.6               # Tuer zum Dach
const DT_H := 2.05
const DACH := 3.5               # Dach ueber dem Boden des obersten Stocks
const KOPF := 2.55              # Hoehe des Haeuschens auf dem Dach
const STUFEN := [0.85, 1.85, 2.85, 3.0]     # Hoehe des Hochparterres ueber der Haustuer
const STILE := 3                # Farben der Treppenhaeuser
const RAEUME := ["wohnung", "matratzen", "pflanzen", "messie", "brand", "studio", "familie"]

const WEISS := Color(0.74, 0.72, 0.65)
const GRAU := Color(0.5, 0.5, 0.48)
const EISEN := Color(0.17, 0.18, 0.19)
const HOLZ := Color(0.44, 0.31, 0.2)
const SOCKEL := ["#4f7468", "#8a7742", "#6d5a66"]


# ---------------------------------------------------------------- Im Haus (Wand-Koordinaten der Eingangswand)

## Fester Koerper eines Hauses, L lang, D tief. eing = [[Mitte der Tuer, links Wohnung?, rechts?], ...]
static func hohl(n: RefCounted, L: float, D: float, g: float, erd: float, top: float, eing: Array) -> void:
	_f(n, 0, L, g - 1.5, top, -D, TIEF)
	var ab := 0.0
	for e: Array in eing:
		var u: float = e[0]
		var a := u - (7.5 if e[1] else X)
		var b := u + (7.5 if e[2] else X)
		if a > ab + 0.01:
			_f(n, ab, a, g - 1.5, top, TIEF, 0)
		ab = b
		_f(n, a, b, g - 1.5, g + 0.05, TIEF, 0)
		for s: Array in [[a, u - X], [u + X, b]]:
			if s[1] > s[0] + 0.01:
				_f(n, s[0], s[1], g, erd - 0.2, TIEF, 0)
				_f(n, s[0], s[1], top - 0.5, top, TIEF, 0)
		_f(n, u - X, u + X, top - 0.3, top, TIEF, A)
		# Hauswand mit Loch fuer die Tuer
		_f(n, a, u - TUER_B, g, top, -0.25, 0)
		_f(n, u + TUER_B, b, g, top, -0.25, 0)
		_f(n, u - TUER_B, u + TUER_B, g + TUER_H, top, -0.25, 0)
		# Haeuschen auf dem Dach
		for s: float in [-1.0, 1.0]:
			_f(n, u + minf(s * X, s * W), u + maxf(s * X, s * W), top, top + KOPF + 0.15, HINTEN - 0.15, 0)
			_f(n, u + minf(s * DT_B, s * W), u + maxf(s * DT_B, s * W), top, top + KOPF + 0.15, HINTEN - 0.15, HINTEN)
		_f(n, u - DT_B, u + DT_B, top + DT_H, top + KOPF + 0.15, HINTEN - 0.15, HINTEN)
		_f(n, u - W, u + W, top, top + KOPF + 0.15, -0.25, 0)
		_f(n, u - W, u + W, top + KOPF, top + KOPF + 0.18, HINTEN - 0.15, 0)
	if L > ab + 0.01:
		_f(n, ab, L, g - 1.5, top, TIEF, 0)


static func _f(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	n.fest_kiste(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0))


## Rechteck a..b x y0..y1 an der Wand, mit ausgesparten Loechern [u0, u1, y0, y1] (nebeneinander)
static func stuecke(a: float, b: float, y0: float, y1: float, loecher: Array) -> Array:
	var aus := []
	var ab := a
	for l: Array in loecher:
		aus.append([ab, l[0], y0, y1])
		if l[2] > y0 + 0.001:
			aus.append([l[0], l[1], y0, minf(l[2], y1)])
		if l[3] < y1 - 0.001:
			aus.append([l[0], l[1], maxf(l[3], y0), y1])
		ab = l[1]
	aus.append([ab, b, y0, y1])
	return aus


## Dachflaeche mit Loechern ueber den Treppen
static func dachflaeche(n: RefCounted, L: float, D: float, top: float, eing: Array, farbe: Color) -> void:
	var platte := func(a: float, b: float, z0: float, z1: float) -> void:
		n.platte(Vector3(a, top, z1), Vector3(b, top, z1), Vector3(b, top, z0), Vector3(a, top, z0), farbe, Netz.DACH)
	platte.call(0.0, L, -D, A)
	platte.call(0.0, L, F, 0.0)
	var ab := 0.0
	for e: Array in eing:
		platte.call(ab, e[0] - X, A, F)
		ab = e[0] + X
	platte.call(ab, L, A, F)


## Geschlossene Tuer im Stadtnetz an der Stelle p (Angel links unten); baue = Funktion, die das Blatt in n setzt
static func zu(n: RefCounted, p: Transform3D, baue: Callable) -> void:
	var alt: Transform3D = n.basis
	n.basis = alt * p
	baue.call()
	n.basis = alt


## Das Haeuschen auf dem Dach, von aussen
static func dachhaus(n: RefCounted, u: float, top: float, farbe: Color) -> void:
	var y1 := top + KOPF + 0.02
	var h := HINTEN - 0.15
	n.platte(Vector3(u - W, top + 0.5, 0.0), Vector3(u + W, top + 0.5, 0.0), Vector3(u + W, y1, 0.0), Vector3(u - W, y1, 0.0), farbe, Netz.BETON)
	n.platte(Vector3(u - W, top, h), Vector3(u - W, top, 0), Vector3(u - W, y1, 0), Vector3(u - W, y1, h), farbe, Netz.BETON)
	n.platte(Vector3(u + W, top, 0), Vector3(u + W, top, h), Vector3(u + W, y1, h), Vector3(u + W, y1, 0), farbe, Netz.BETON)
	for s: Array in stuecke(-W, W, top, y1, [[-DT_B, DT_B, top, top + DT_H]]):
		n.platte(Vector3(u + s[1], s[2], h), Vector3(u + s[0], s[2], h), Vector3(u + s[0], s[3], h), Vector3(u + s[1], s[3], h), farbe, Netz.BETON)
	n.kiste(Vector3(u, y1 + 0.1, h * 0.5), Vector3(W * 2.0 + 0.4, 0.2, -h + 0.34), Color(0.35, 0.35, 0.36), Netz.DACH, Netz.MATT, 0.0)
	for s: float in [-1.0, 1.0]:
		n.kiste(Vector3(u + s * (DT_B + 0.05), top + DT_H * 0.5, h - 0.02), Vector3(0.1, DT_H, 0.1), EISEN, Netz.BLECH, Netz.MATT, 0.0)
	n.kiste(Vector3(u, top + DT_H + 0.05, h - 0.02), Vector3(DT_B * 2.0 + 0.2, 0.1, 0.1), EISEN, Netz.BLECH, Netz.MATT, 0.0)
	n.kiste(Vector3(u, top + DT_H + 0.24, h - 0.08), Vector3(0.3, 0.14, 0.14), Color(1.0, 0.8, 0.5), Netz.GLATT, Netz.LEUCHT, 0.0)


# ---------------------------------------------------------------- Bausteine

## n = Netz (kisten: Ebene 1, duenn: Ebene 8 oder 16, daecher: schraege Koerper), gel = Gelaender (Ebene 8)
static func _neu(saat: int) -> Dictionary:
	var n := Netz.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = saat
	return {"n": n, "gel": [], "lampen": [], "rng": rng}


## Viereck, das nach `nach` zeigt
static func _v(n: RefCounted, a: Vector3, b: Vector3, c: Vector3, d: Vector3, nach: Vector3, farbe: Color, schicht := Netz.PUTZ) -> void:
	if (b - a).cross(c - a).dot(nach) < 0.0:
		n.platte(d, c, b, a, farbe, schicht)
	else:
		n.platte(a, b, c, d, farbe, schicht)


## Wand bei x = const (Blick nach s) von z0 bis z1; unten farbig (bis sockel ueber der Unterkante)
static func _wx(n: RefCounted, x: float, s: float, z0: float, z1: float, y0: float, y1: float, farbe: Color, schicht := Netz.PUTZ) -> void:
	_v(n, Vector3(x, y0, z0), Vector3(x, y0, z1), Vector3(x, y1, z1), Vector3(x, y1, z0), Vector3(s, 0, 0), farbe, schicht)


static func _wz(n: RefCounted, z: float, s: float, x0: float, x1: float, y0: float, y1: float, farbe: Color, schicht := Netz.PUTZ) -> void:
	_v(n, Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z), Vector3(0, 0, s), farbe, schicht)


static func _wy(n: RefCounted, y: float, s: float, x0: float, x1: float, z0: float, z1: float, farbe: Color, schicht := Netz.BETON) -> void:
	_v(n, Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1), Vector3(0, s, 0), farbe, schicht)


## schraege Wandflaeche: Unterkante ya0 -> ya1, Oberkante yb0 -> yb1
static func _ws(n: RefCounted, x: float, s: float, z0: float, ya0: float, yb0: float, z1: float, ya1: float, yb1: float, farbe: Color) -> void:
	_v(n, Vector3(x, ya0, z0), Vector3(x, ya1, z1), Vector3(x, yb1, z1), Vector3(x, yb0, z0), Vector3(s, 0, 0), farbe)


static func _k(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	n._nr = 10              # hier ohne die kleinen Zufallsmasse von kiste(): alles liegt genau voreinander
	n.kiste(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0), farbe, schicht, art, 0.0)


## schraeger Balken von (z0, y0) nach (z1, y1): unten/oben = Abstand der Kanten von der Linie
static func _balken(n: RefCounted, x0: float, x1: float, z0: float, y0: float, z1: float, y1: float, unten: float, oben: float, farbe: Color, schicht := Netz.BETON) -> void:
	for s: Array in [[x0, -1.0], [x1, 1.0]]:
		_v(n, Vector3(s[0], y0 + unten, z0), Vector3(s[0], y1 + unten, z1), Vector3(s[0], y1 + oben, z1), Vector3(s[0], y0 + oben, z0), Vector3(s[1], 0, 0), farbe, schicht)
	for s: Array in [[unten, -1.0], [oben, 1.0]]:
		_v(n, Vector3(x0, y0 + s[0], z0), Vector3(x1, y0 + s[0], z0), Vector3(x1, y1 + s[0], z1), Vector3(x0, y1 + s[0], z1), Vector3(0, s[1], 0), farbe, schicht)
	for s: Array in [[z0, y0, z0 - z1], [z1, y1, z1 - z0]]:
		_v(n, Vector3(x0, s[1] + unten, s[0]), Vector3(x1, s[1] + unten, s[0]), Vector3(x1, s[1] + oben, s[0]), Vector3(x0, s[1] + oben, s[0]), Vector3(0, 0, s[2]), farbe, schicht)


## Ein Treppenlauf mit Laufplatte, Wange und Gelaender an der Innenseite
static func _lauf(m: Dictionary, x0: float, x1: float, z0: float, y0: float, z1: float, y1: float, farbe: Color) -> void:
	var n: RefCounted = m.n
	var zahl := roundi((y1 - y0) / 0.183)
	var dz := (z1 - z0) / zahl
	var dy := (y1 - y0) / zahl
	# an der Gelaenderseite enden die Stufen in der Wange, nichts liegt aufeinander (sonst flackert es)
	var xa := x0 + (0.035 if absf(x0) < absf(x1) else 0.0)
	var xb := x1 - (0.035 if absf(x1) < absf(x0) else 0.0)
	for i in zahl:
		var za := z0 + i * dz
		var zk := za + signf(dz) * 0.05
		var y := y0 + i * dy
		_wz(n, za, -signf(dz), xa, xb, y, y + dy, GRAU.darkened(0.3), Netz.BETON)
		_wy(n, y + dy, 1.0, xa, xb, minf(zk, za + dz), maxf(zk, za + dz), GRAU, Netz.BETON)
		# abgetretene helle Kante
		_wy(n, y + dy, 1.0, xa, xb, minf(za, zk), maxf(za, zk), GRAU.lightened(0.18), Netz.BETON)
	_v(n, Vector3(x0, y0 - 0.2, z0), Vector3(x1, y0 - 0.2, z0), Vector3(x1, y1 - 0.2, z1), Vector3(x0, y1 - 0.2, z1), Vector3.DOWN, WEISS.darkened(0.12))
	m.n.fest_dach([Vector3(x0, y0 + 0.02, z0), Vector3(x1, y0 + 0.02, z0), Vector3(x0, y1, z1), Vector3(x1, y1, z1),
		Vector3(x0, y0 - 0.2, z0), Vector3(x1, y0 - 0.2, z0), Vector3(x0, y1 - 0.2, z1), Vector3(x1, y1 - 0.2, z1)])
	var x := x1 if absf(x1) < absf(x0) else x0
	_balken(n, x - 0.035, x + 0.035, z0, y0, z1, y1, -0.21, dy + 0.05, GRAU.darkened(0.12))
	_gelaender(m, x, z0, y0, z1, y1, farbe)


static func _gelaender(m: Dictionary, x: float, z0: float, y0: float, z1: float, y1: float, farbe: Color) -> void:
	var zahl := maxi(2, roundi(absf(z1 - z0) / 0.24))
	for i in zahl + 1:
		var q := lerpf(0.02, 0.98, float(i) / zahl)
		var y := lerpf(y0, y1, q)
		var z := lerpf(z0, z1, q)
		_k(m.n, x - 0.011, x + 0.011, y + 0.05, y + 0.95, z - 0.011, z + 0.011, EISEN)
	_balken(m.n, x - 0.035, x + 0.035, z0, y0, z1, y1, 0.94, 1.0, farbe, Netz.GLATT)
	var e := PackedVector3Array()
	for s: float in [-0.04, 0.04]:
		for h: float in [0.0, 1.05]:
			e.append(Vector3(x + s, y0 + h, z0))
			e.append(Vector3(x + s, y1 + h, z1))
	m.gel.append(e)


## Wand mit farbigem Sockel (1,3 m Oelfarbe), daneben Loecher
static func _zwei(n: RefCounted, art: String, wo: float, s: float, a: float, b: float, y0: float, y1: float, loecher: Array, unten: Color, oben: Color, kante := 1.3) -> void:
	for t: Array in stuecke(a, b, y0, y1, loecher):
		if t[1] - t[0] < 0.001:
			continue
		for h: Array in [[t[2], minf(t[3], y0 + kante), unten], [maxf(t[2], y0 + kante), t[3], oben]]:
			if h[1] > h[0] + 0.001:
				if art == "x":
					_wx(n, wo, s, t[0], t[1], h[0], h[1], h[2])
				else:
					_wz(n, wo, s, t[0], t[1], h[0], h[1], h[2])


## Ein Stock Treppenhaus: Podest mit zwei Wohnungstueren, Lauf A nach vorn, halbes Podest am Fenster, Lauf B zurueck.
## oben = letzter Stock: Lauf B geht hinauf aufs Dach.
static func treppe(stil: int, oben: bool) -> Dictionary:
	var m := _neu(100 + stil)
	var n: RefCounted = m.n
	var u := Color.html(SOCKEL[stil])
	var o := WEISS.darkened(0.05)
	var H := DACH if oben else STOCK
	var ende := DACH + KOPF if oben else 0.0
	_wy(n, 0.0, 1.0, -X, X, HINTEN, A, Color(0.44, 0.42, 0.38))
	_wy(n, -0.18, -1.0, -X, X, HINTEN, A, WEISS.darkened(0.1), Netz.PUTZ)
	_wz(n, A, 1.0, -X, X, -0.2, 0.0, GRAU.darkened(0.2), Netz.BETON)
	_f(n, -X, X, -0.2, 0.0, HINTEN - 0.15, A)
	_wy(n, 1.5, 1.0, -X, X, B, F, Color(0.44, 0.42, 0.38))
	_wy(n, 1.34, -1.0, -X, X, B, F, WEISS.darkened(0.1), Netz.PUTZ)
	_wz(n, B, -1.0, -X, X, 1.33, 1.5, GRAU.darkened(0.2), Netz.BETON)
	_f(n, -X, X, 1.34, 1.5, B, -0.25)
	var griff: Color = [Color(0.34, 0.14, 0.1), Color(0.13, 0.13, 0.14), Color(0.2, 0.3, 0.24)][stil]
	_lauf(m, -X, -SPALT, A, 0.0, B, 1.5, griff)
	_lauf(m, SPALT, X, B, 1.5, A, H, griff)
	# Ende des Treppenauges
	for q: Array in [[A + 0.02, 0.0], [B - 0.02, 1.5]]:
		_k(n, -SPALT, SPALT, q[1] + 0.94, q[1] + 1.0, q[0] - 0.035, q[0] + 0.035, griff)
	var tuer := [[WT0, WT1, 0.0, WT_H]]
	for s: float in [-1.0, 1.0]:
		_zwei(n, "x", s * X, -s, HINTEN, A, 0.0, H, tuer, u, o)
		var l0 := 0.0 if s < 0.0 else H       # Hoehe des Laufs an dieser Wand bei A
		_ws(n, s * X, -s, A, l0, l0 + 1.3, B, 1.5, 2.8, u)
		_ws(n, s * X, -s, A, l0 + 1.3, ende if oben else l0 + 3.0, B, 2.8, ende if oben else 4.5, o)
		_zwei(n, "x", s * X, -s, B, F, 1.5, ende if oben else 4.5, [], u, o)
		if oben:
			_zwei(n, "x", s * X, -s, HINTEN, A, DACH, ende, [], u, o)
			if s > 0.0:         # Keil unter dem steileren letzten Lauf
				_ws(n, s * X, -s, A, STOCK - 0.05, H, B, 1.4, 1.5, u)
		# feste Waende zu den Wohnungen, Tuerzarge
		var a := minf(s * X, s * W)
		var b := maxf(s * X, s * W)
		_f(n, a, b, -0.2, H, WT1, -0.25)
		_f(n, a, b, -0.2, H, HINTEN - 0.15, WT0)
		_f(n, a, b, WT_H, H, WT0, WT1)
		for z: float in [WT0, WT1]:
			_k(n, a - 0.02, b + 0.02, 0.0, WT_H - 0.02, z - 0.05, z + 0.05, Color(0.28, 0.21, 0.16))
		_k(n, a - 0.02, b + 0.02, WT_H - 0.02, WT_H + 0.08, WT0 - 0.05, WT1 + 0.05, Color(0.28, 0.21, 0.16))
		_k(n, s * (X - 0.02) - 0.02, s * (X - 0.02) + 0.02, 1.2, 1.3, WT1 + 0.16, WT1 + 0.24, Color(0.86, 0.84, 0.78))       # Klingel
	_zwei(n, "z", F, -1.0, -X, X, 1.5, ende if oben else 4.5, [[-0.84, 0.84, 1.6, 2.5]], u, o)
	_fenster(n, -0.84, 0.84, 1.6, 2.5)
	_zwei(n, "z", HINTEN, 1.0, -X, X, 0.0, H, [], u, o)
	_f(n, -W, W, -0.2, H, HINTEN - 0.15, HINTEN)
	# Leuchte unter der Decke, Zaehlerkasten, Kabel
	_k(n, -0.22, 0.22, 2.7, 2.79, -5.85, -5.6, Color(1.0, 0.86, 0.6), Netz.GLATT, Netz.LEUCHT)
	m.lampen.append(Vector3(0, 2.3, -5.6))
	_k(n, 0.75, 1.5, 0.95, 2.0, HINTEN, HINTEN + 0.12, Color(0.6, 0.6, 0.56), Netz.BLECH)
	_k(n, 0.82, 1.1, 1.55, 1.85, HINTEN + 0.12, HINTEN + 0.135, Color(0.1, 0.12, 0.13))
	n.schlauch([Vector3(0.9, 2.0, HINTEN + 0.03), Vector3(0.9, 2.72, HINTEN + 0.03), Vector3(0.1, 2.72, -5.8)], 0.015, Color(0.2, 0.2, 0.2))
	# Muellschlucker (zu)
	_k(n, -1.55, -0.95, 0.5, 1.15, HINTEN, HINTEN + 0.1, Color(0.4, 0.38, 0.34), Netz.BLECH, Netz.METALL)
	_k(n, -1.4, -1.1, 1.0, 1.05, HINTEN + 0.1, HINTEN + 0.15, EISEN)
	if oben:
		_wy(n, DACH - 0.3, -1.0, -X, X, HINTEN, A, WEISS.darkened(0.15), Netz.PUTZ)
		_wz(n, A, 1.0, -X, SPALT, DACH - 0.3, DACH, GRAU.darkened(0.2), Netz.BETON)
		_wy(n, DACH + KOPF, -1.0, -X, X, HINTEN, F, WEISS.darkened(0.15), Netz.PUTZ)
		_zwei(n, "z", HINTEN, 1.0, -X, X, DACH, ende, [[-DT_B, DT_B, DACH, DACH + DT_H]], u, o)
		for s: float in [-1.0, 1.0]:
			_wx(n, s * DT_B, -s, HINTEN - 0.15, HINTEN, DACH, DACH + DT_H, GRAU)
		_wy(n, DACH + DT_H, -1.0, -DT_B, DT_B, HINTEN - 0.15, HINTEN, GRAU)
		_quer(m, -X, -SPALT, A + 0.02, DACH, griff)
		_k(n, -0.2, 0.2, DACH + KOPF - 0.09, DACH + KOPF, -5.0, -4.75, Color(1.0, 0.86, 0.6), Netz.GLATT, Netz.LEUCHT)
		m.lampen.append(Vector3(0, DACH + 2.2, -4.4))
	return m


## Gelaender quer (laengs x)
static func _quer(m: Dictionary, x0: float, x1: float, z: float, y: float, farbe: Color) -> void:
	var zahl := maxi(2, roundi((x1 - x0) / 0.24))
	for i in zahl + 1:
		var x := lerpf(x0 + 0.02, x1 - 0.02, float(i) / zahl)
		_k(m.n, x - 0.011, x + 0.011, y, y + 0.95, z - 0.011, z + 0.011, EISEN)
	_k(m.n, x0, x1, y + 0.94, y + 1.0, z - 0.035, z + 0.035, farbe)
	var e := PackedVector3Array()
	for a: float in [x0, x1]:
		for h: float in [0.0, 1.05]:
			for s: float in [-0.04, 0.04]:
				e.append(Vector3(a, y + h, z + s))
	m.gel.append(e)


## Fensterloch in der Hauswand (z = F): Laibung, Rahmen, Sprosse
static func _fenster(n: RefCounted, x0: float, x1: float, y0: float, y1: float, farbe := Color(0.7, 0.68, 0.62)) -> void:
	_wx(n, x0, 1.0, F, -0.02, y0, y1, WEISS)
	_wx(n, x1, -1.0, F, -0.02, y0, y1, WEISS)
	_wy(n, y0, 1.0, x0, x1, F, -0.02, WEISS.lightened(0.1), Netz.PUTZ)
	_wy(n, y1, -1.0, x0, x1, F, -0.02, WEISS.darkened(0.2), Netz.PUTZ)
	var z := -0.17
	for s: Array in [[x0, x0 + 0.07, y0, y1], [x1 - 0.07, x1, y0, y1], [x0 + 0.07, x1 - 0.07, y0, y0 + 0.07], [x0 + 0.07, x1 - 0.07, y1 - 0.07, y1], [(x0 + x1) * 0.5 - 0.035, (x0 + x1) * 0.5 + 0.035, y0 + 0.07, y1 - 0.07]]:
		_k(n, s[0], s[1], s[2], s[3], z - 0.03, z + 0.03, farbe)


## Hausflur unten: Haustuer, Briefkaesten, Stufen hinauf ins Hochparterre. tief = Hoehe des Hochparterres.
static func eingang(stil: int, tief: float) -> Dictionary:
	var m := _neu(200 + stil + int(tief * 10.0))
	var n: RefCounted = m.n
	var u := Color.html(SOCKEL[stil])
	var o := WEISS.darkened(0.05)
	var y := -tief
	var b := y + 0.06
	var zs := A + clampf(tief * 1.42, 1.3, 3.15)
	_wy(n, b, 1.0, -X, X, A, 0.0, [Color(0.42, 0.36, 0.3), Color(0.4, 0.4, 0.38), Color(0.36, 0.3, 0.28)][stil], Netz.STEINE)
	_wz(n, A, 1.0, -X, SPALT, y, -0.2, u, Netz.PUTZ)
	_f(n, -X, X, y - 0.2, -0.2, A - 0.3, A)
	_lauf(m, SPALT, X, zs, b, A, 0.0, EISEN)
	_ws(n, -X, 1.0, A, y, 0.0, B, y, 1.5, u)
	_ws(n, X, -1.0, A, y, STOCK, B, y, 1.5, u)
	for s: float in [-1.0, 1.0]:
		_zwei(n, "x", s * X, -s, B, F, y, 1.5, [], u, o)
		_f(n, minf(s * X, s * W), maxf(s * X, s * W), y, 0.0, HINTEN, -0.25)
		_wx(n, s * TUER_B, -s, F, 0.0, y, y + TUER_H, GRAU)
	_wy(n, y + TUER_H, -1.0, -TUER_B, TUER_B, F, 0.0, GRAU)
	_zwei(n, "z", F, -1.0, -X, X, y, 1.5, [[-TUER_B, TUER_B, y, y + TUER_H]], u, o)
	# Briefkaesten links, verbeult, einer steht offen
	for i in 12:
		var z := -1.75 + (i % 4) * 0.33
		var h := y + 0.9 + (i / 4) * 0.36
		var offen := i in [2, 9]
		_k(n, -X, -X + 0.2, h, h + 0.33, z, z + 0.3, Color(0.52, 0.53, 0.5).darkened(0.08 * ((i * 5) % 4)), Netz.BLECH, Netz.METALL)
		_k(n, -X + 0.2, -X + 0.21, h + 0.22, h + 0.26, z + 0.05, z + 0.25, Color(0.06, 0.06, 0.06))
		if offen:
			n.kiste(Vector3(-X + 0.32, h + 0.16, z), Vector3(0.26, 0.32, 0.015), Color(0.5, 0.5, 0.48), Netz.BLECH, Netz.METALL, 0.0, 0.3)
			_k(n, -X + 0.12, -X + 0.3, h + 0.02, h + 0.05, z + 0.06, z + 0.26, Color(0.86, 0.84, 0.78))
	# Leuchte ueber der Tuer (unter dem halben Podest)
	_k(n, -0.3, 0.3, 1.27, 1.34, -1.3, -1.1, Color(1.0, 0.86, 0.6), Netz.GLATT, Netz.LEUCHT)
	m.lampen.append(Vector3(0, 1.05, -1.3))
	# Kinderwagen und Fahrrad unter der Treppe
	var alt := Kram.ein(n, Vector3(-1.45, b, -2.5), 0.2)
	for s: float in [-0.22, 0.22]:
		for z: float in [-0.3, 0.3]:
			n.rolle(Vector3(s, 0.12, z), 0.12, 0.12, 0.04, Color(0.08, 0.08, 0.08), Netz.GLATT, Netz.MATT, 8, Basis(Vector3.BACK, PI * 0.5))
	_k(n, -0.2, 0.2, 0.35, 0.68, -0.36, 0.32, Color(0.24, 0.3, 0.44), Netz.STOFF)
	_k(n, -0.21, 0.21, 0.68, 0.95, -0.38, -0.02, Color(0.18, 0.22, 0.34), Netz.STOFF)
	for s: float in [-0.19, 0.19]:
		n.schlauch([Vector3(s, 0.12, -0.3), Vector3(s, 0.45, 0.1), Vector3(s, 1.0, 0.55)], 0.015, EISEN)
	_k(n, -0.2, 0.2, 0.98, 1.02, 0.53, 0.57, EISEN)
	Kram.setze(n, alt)
	n.fest_duenn(Vector3(-1.45, b + 0.45, -2.5), Vector3(0.5, 0.9, 0.8))
	var rng: RandomNumberGenerator = m.rng
	Kram.streu(n, Vector3(-0.8, b - 0.01, -1.6), 1.0, 6, rng, 1.1)
	return m


## Schmutz und Schmierereien fuer einen Stock (kern/haeuser.gd waehlt aus): Wand-Bilder, Muell, was so im Flur steht
static func schmutz(nr: int) -> Dictionary:
	var m := _neu(300 + nr)
	var n: RefCounted = m.n
	var rng: RandomNumberGenerator = m.rng
	var auf := func(x: float, z: float, dreh: float) -> Transform3D:
		var alt: Transform3D = n.basis
		Kram.setze(n, Transform3D(Basis(Vector3.UP, dreh), Vector3(x, 0, z)))
		return alt
	var dunkel := [Color(0.07, 0.07, 0.09), Color(0.12, 0.2, 0.5), Color(0.55, 0.1, 0.1)]
	# Rueckwand
	var alt: Transform3D = auf.call(0.0, HINTEN, 0.0)
	Kram.tag(n, -0.8, 1.3, 0.7, dunkel[nr % 3], rng)
	if nr % 2 == 0:
		Kram.tag(n, -1.9, 0.5, 0.5, dunkel[(nr + 1) % 3], rng)
	# linke Wand am Lauf A und am halben Podest
	Kram.setze(n, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-X, 0, 0)))
	Kram.tag(n, 0.5, 1.9, 0.8, dunkel[(nr + 2) % 3], rng)
	Kram.tag(n, 2.6, 2.2, 0.6, Color.html(Kram.GRELL[nr % 8]), rng)
	Kram.setze(n, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(X, 0, 0)))
	if nr % 3 == 1:
		Kram.bild(n, -1.15, 2.6, 0.5, rng, ["", "RATTE", "", "", "WUT", ""][nr % 6])
	else:
		Kram.tag(n, -1.8, 1.9, 0.8, dunkel[nr % 3], rng)
	Kram.setze(n, alt)
	Kram.streu(n, Vector3(0, 0, -5.7), 1.6, 5, rng, 0.8)
	Kram.streu(n, Vector3(0, 1.5, -1.1), 1.6, 4, rng, 0.6)
	match nr % 6:
		0:
			Kram.saecke(n, Vector3(1.6, 1.5, -0.75), 3, rng)
		1:
			# Stuhl mit Aschenbecher
			for s in 4:
				_k(n, -1.75 + (s % 2) * 0.36, -1.71 + (s % 2) * 0.36, 1.5, 1.95, -0.95 + (s / 2) * 0.36, -0.91 + (s / 2) * 0.36, HOLZ)
			_k(n, -1.77, -1.33, 1.94, 1.99, -0.97, -0.53, Color(0.5, 0.2, 0.15), Netz.STOFF)
			_k(n, -1.77, -1.33, 1.99, 2.42, -0.56, -0.52, HOLZ)
			n.fest_duenn(Vector3(-1.55, 1.75, -0.75), Vector3(0.46, 0.5, 0.46))
		2:
			_k(n, 1.35, 1.9, 0.0, 0.42, -6.65, -6.25, Color(0.56, 0.43, 0.28))
			_k(n, 1.4, 1.85, 0.42, 0.75, -6.62, -6.3, Color(0.5, 0.38, 0.25))
			n.fest_duenn(Vector3(1.62, 0.38, -6.45), Vector3(0.56, 0.76, 0.42))
		3:
			# alte Matratze am Fenster
			n.kiste(Vector3(-1.1, 2.15, -0.62), Vector3(1.5, 1.3, 0.2), Color(0.66, 0.6, 0.48), Netz.STOFF, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.RIGHT, 0.2))
			n.fest_duenn(Vector3(-1.1, 2.05, -0.6), Vector3(1.5, 1.1, 0.4))
		4:
			# Fussmatten und Schuhe
			for s: float in [-1.0, 1.0]:
				_k(n, s * 1.62 - 0.22, s * 1.62 + 0.22, 0.0, 0.025, -6.1, -5.3, Color(0.3, 0.24, 0.16), Netz.STOFF)
				for i in 3:
					_k(n, s * 1.86 - 0.05, s * 1.86 + 0.05, 0.0, 0.1, -5.06 + i * 0.12, -4.98 + i * 0.12 + 0.02, [Color(0.1, 0.1, 0.1), Color(0.7, 0.68, 0.64), Color(0.4, 0.15, 0.12)][i])
		5:
			n.platz("kauern", Vector3(1.45, 1.5, -0.72), PI)
	if nr % 6 in [1, 4]:
		n.platz("rauchen", Vector3(1.4, 1.5, -0.8), PI)
	return m


## Zahl des Stocks an der Rueckwand
static func nummer(k: int) -> Dictionary:
	var m := _neu(1)
	Schrift.schreibe(m.n, Vector3(0.1, 2.3, HINTEN + 0.02), "EG" if k == 0 else str(k), 0.42, Color(0.2, 0.2, 0.21), Netz.MATT, 0.015)
	return m


## Tuerblatt: Angel bei x = 0, geschlossen in Richtung +x, y ab Boden, Dicke um z = 0
## ziel: gleich in dieses Netz bauen (geschlossene Tuer im Stadtnetz)
static func blatt(art: String, nr := 0, ziel: RefCounted = null) -> Dictionary:
	var m := _neu(400 + nr)
	if ziel:
		m.n = ziel
	var n: RefCounted = m.n
	match art:
		"haus":
			var b := TUER_B * 2.0 - 0.02
			_k(n, 0.0, b, 0.07, TUER_H - 0.02, -0.03, 0.03, Color(0.3, 0.32, 0.33), Netz.BLECH)
			for s: float in [-1.0, 1.0]:
				_k(n, 0.2, b - 0.3, 1.05, 1.92, s * 0.04 - 0.012, s * 0.04 + 0.012, Color(0.12, 0.16, 0.19), Netz.GLATT, Netz.METALL)
				_k(n, b - 0.17, b - 0.1, 0.85, 1.25, s * 0.06 - 0.03, s * 0.06 + 0.03, Color(0.6, 0.6, 0.6), Netz.GLATT, Netz.METALL)
				_k(n, 0.08, b - 0.08, 0.1, 0.36, s * 0.035 - 0.006, s * 0.035 + 0.006, Color(0.2, 0.21, 0.22), Netz.BLECH)
		"dach":
			var b := DT_B * 2.0 - 0.02
			_k(n, 0.0, b, 0.03, DT_H - 0.02, -0.025, 0.025, Color(0.42, 0.2, 0.13), Netz.BLECH)
			for s: float in [-1.0, 1.0]:
				_k(n, b - 0.16, b - 0.08, 0.95, 1.1, s * 0.05 - 0.025, s * 0.05 + 0.025, EISEN)
		"laden":
			_k(n, 0.0, LT_B, 0.03, LT_H - 0.02, -0.03, 0.03, Color(0.2, 0.21, 0.22), Netz.BLECH)
			for s: float in [-1.0, 1.0]:
				_k(n, 0.12, LT_B - 0.14, 0.5, LT_H - 0.25, s * 0.034 - 0.006, s * 0.034 + 0.006, Color(0.14, 0.19, 0.23), Netz.GLATT, Netz.METALL)
				_k(n, LT_B - 0.1, LT_B - 0.05, 0.85, 1.35, s * 0.06 - 0.025, s * 0.06 + 0.025, Color(0.65, 0.65, 0.65), Netz.GLATT, Netz.METALL)
				_k(n, 0.3, 0.62, 1.45, 1.62, s * 0.045 - 0.004, s * 0.045 + 0.004, Color(0.85, 0.82, 0.72))
		"wohnung":
			var b := WT1 - WT0 - 0.1
			var f: Color = [Color(0.36, 0.24, 0.17), Color(0.5, 0.47, 0.42), Color(0.24, 0.32, 0.3), Color(0.42, 0.2, 0.18)][nr % 4]
			_k(n, 0.0, b, 0.02, WT_H - 0.03, -0.022, 0.022, f, Netz.BRETTER if nr % 2 == 0 else Netz.GLATT)
			for s: float in [-1.0, 1.0]:
				if nr % 4 != 1:
					for h: Array in [[0.2, 0.9], [1.05, 1.85]]:
						_k(n, 0.13, b - 0.13, h[0], h[1], s * 0.026 - 0.006, s * 0.026 + 0.006, f.darkened(0.2))
				_k(n, b - 0.11, b - 0.07, 1.0, 1.04, s * 0.055 - 0.03, s * 0.055 + 0.03, Color(0.62, 0.6, 0.55), Netz.GLATT, Netz.METALL)
				_k(n, b - 0.2, b - 0.07, 1.0, 1.03, s * 0.08 - 0.012, s * 0.08 + 0.012, Color(0.62, 0.6, 0.55), Netz.GLATT, Netz.METALL)
			_k(n, b * 0.5 - 0.02, b * 0.5 + 0.02, 1.52, 1.56, -0.04, 0.04, Color(0.75, 0.7, 0.5), Netz.GLATT, Netz.METALL)       # Spion
	return m


# ---------------------------------------------------------------- Wohnungen (rechte Seite)

## Masse der Raeume: Wohnzimmer vorn, Flur an der Tuer, Schlafzimmer hinten rechts, Bad hinten links
const P1 := -4.65         # Wand Wohnzimmer / Flur
const PX := 4.8           # Wand Flur / Schlafzimmer
const P3 := -6.95         # Wand Flur / Bad


static func wohnung(nr: int) -> Dictionary:
	var m := _neu(500 + nr)
	var n: RefCounted = m.n
	var art: String = RAEUME[nr]
	# Tapeten: Wohnen, Flur, Schlafen, Bad
	var tap: Array = {
		"wohnung": ["#a99a78", "#a39a88", "#8c98a0", "#9fb0a8"],
		"matratzen": ["#8f8a74", "#868272", "#7f8478", "#8e9a90"],
		"pflanzen": ["#c4c6c8", "#8c8a80", "#c4c6c8", "#a0a8a0"],
		"messie": ["#a08a62", "#96886a", "#8a7a60", "#98988a"],
		"brand": ["#625a52", "#6e665c", "#57504a", "#6c6a66"],
		"studio": ["#4a3f5c", "#4c4a50", "#3c4a5a", "#7c8488"],
		"familie": ["#c8a878", "#bcae90", "#9ab0c0", "#a8c0c0"]}[art].map(func(c): return Color.html(c))
	var boden: Array = {
		"wohnung": [Color(0.42, 0.29, 0.18), Netz.BRETTER], "matratzen": [Color(0.36, 0.33, 0.28), Netz.BETON],
		"pflanzen": [Color(0.4, 0.4, 0.38), Netz.BETON], "messie": [Color(0.34, 0.28, 0.2), Netz.STOFF],
		"brand": [Color(0.27, 0.25, 0.23), Netz.BETON], "studio": [Color(0.2, 0.2, 0.24), Netz.STOFF],
		"familie": [Color(0.5, 0.35, 0.21), Netz.BRETTER]}[art]
	var decke := Color(0.36, 0.34, 0.32) if art == "brand" else WEISS.lightened(0.05)
	_wy(n, 0.0, 1.0, W, X1, P1 - 0.1, F, boden[0], boden[1])
	_wy(n, 0.0, 1.0, W, PX, P3 - 0.1, P1 - 0.1, boden[0].darkened(0.12), boden[1])
	_wy(n, 0.0, 1.0, PX, X1, Z1, P1 - 0.1, boden[0].darkened(0.06), boden[1])
	_wy(n, 0.0, 1.0, W, PX, Z1, P3 - 0.1, Color(0.6, 0.6, 0.56) if art != "brand" else Color(0.14, 0.14, 0.14), Netz.STEINE)
	_wy(n, DECKE, -1.0, W, X1, Z1, F, decke, Netz.PUTZ)
	_f(n, X, 7.55, -0.2, 0.0, TIEF - 0.05, -0.2)
	_f(n, X, 7.55, DECKE, DECKE + 0.18, TIEF - 0.05, -0.2)
	# Aussenwand mit zwei Fenstern
	for t: Array in stuecke(W, X1, 0.0, DECKE, [[2.16, 3.84, 0.9, 2.52], [5.16, 6.84, 0.9, 2.52]]):
		if t[1] - t[0] > 0.001:
			_wz(n, F, -1.0, t[0], t[1], t[2], t[3], tap[0])
	for x: float in [2.16, 5.16]:
		_fenster(n, x, x + 1.68, 0.9, 2.52, Color(0.1, 0.09, 0.08) if art == "brand" else Color(0.72, 0.7, 0.64))
		if art != "brand":
			for i in 8:
				_k(n, x + 0.24 + i * 0.15, x + 0.35 + i * 0.15, 0.18, 0.72, F - 0.13, F - 0.04, Color(0.74, 0.72, 0.66), Netz.GLATT, Netz.LACK)
	_wx(n, X1, -1.0, P1, F, 0.0, DECKE, tap[0])
	_wx(n, W, 1.0, P1, F, 0.0, DECKE, tap[0])
	# Wand Wohnen / Flur mit breitem Durchgang
	var g1 := [[2.6, 4.2, 0.0, 2.25]]
	_trenn_z(n, P1, W, X1, g1, tap[0], tap[1], tap[2])
	# Wand Flur + Bad / Schlafzimmer
	var g2 := [[-6.6, -5.6, 0.0, 2.1]]
	for t: Array in stuecke(Z1, P1 - 0.1, 0.0, DECKE, g2):
		_wx(n, PX, -1.0, t[0], t[1], t[2], t[3], tap[1])
		_wx(n, PX + 0.1, 1.0, t[0], t[1], t[2], t[3], tap[2])
		_f(n, PX, PX + 0.1, t[2], t[3], t[0], t[1])
	for z: float in [-6.6, -5.6]:
		_k(n, PX - 0.02, PX + 0.12, 0.0, 2.08, z - 0.04, z + 0.04, HOLZ.darkened(0.2))
	_k(n, PX - 0.02, PX + 0.12, 2.08, 2.16, -6.64, -5.56, HOLZ.darkened(0.2))
	# Wand Flur / Bad
	var g3 := [[3.6, 4.55, 0.0, 2.1]]
	_trenn_z(n, P3, W, PX, g3, tap[1], tap[3], tap[3])
	for x: float in [3.6, 4.55]:
		_k(n, x - 0.04, x + 0.04, 0.0, 2.1, P3 - 0.12, P3 + 0.02, HOLZ.darkened(0.2))
	# uebrige Aussenseiten
	for t: Array in stuecke(P3, P1 - 0.1, 0.0, DECKE, [[WT0, WT1, 0.0, WT_H]]):
		_wx(n, W, 1.0, t[0], t[1], t[2], t[3], tap[1])
	_wx(n, W, 1.0, Z1, P3 - 0.1, 0.0, DECKE, tap[3])
	_wz(n, Z1, 1.0, W, PX, 0.0, DECKE, tap[3])
	_wz(n, Z1, 1.0, PX + 0.1, X1, 0.0, DECKE, tap[2])
	_wx(n, X1, -1.0, Z1, P1 - 0.1, 0.0, DECKE, tap[2])
	if art != "brand":
		_bad(m, art)
		for l: Vector3 in [Vector3(4.8, 2.15, -2.5), Vector3(3.4, 2.2, -5.8), Vector3(6.2, 2.2, -6.9)]:
			n.schlauch([Vector3(l.x, DECKE, l.z), Vector3(l.x, 2.42, l.z)], 0.008, Color(0.1, 0.1, 0.1))
			n.kugel(Vector3(l.x, 2.36, l.z), Vector3(0.05, 0.07, 0.05), Color(1.0, 0.88, 0.62), Netz.GLATT, Netz.LEUCHT, 6, 4)
			m.lampen.append(l)
	else:
		m.lampen = [Vector3(4.8, 2.0, -1.8), Vector3(3.4, 2.0, -5.8), Vector3(6.2, 2.0, -6.9)]
	match art:
		"wohnung": _normal(m)
		"matratzen": _matratzen(m)
		"pflanzen": _pflanzen(m)
		"messie": _messie(m)
		"brand": _brand(m)
		"studio": _studio(m)
		"familie": _familie(m)
	return m


## Was man lesen kann, wird nicht gespiegelt: je Seite ein eigenes Netz (seite 1 = rechte Wohnung, -1 = linke)
static func worte(nr: int, seite: int) -> Dictionary:
	var m := _neu(700 + nr)
	var n: RefCounted = m.n
	# Aussenwand der Wohnung (Blick zur Treppe) und Wand zum Treppenhaus
	var aussen := Transform3D(Basis(Vector3.UP, -PI * 0.5 * seite), Vector3(X1 * seite, 0, 0))
	var treppenseite := Transform3D(Basis(Vector3.UP, PI * 0.5 * seite), Vector3((W + 0.02) * seite, 0, 0))
	match RAEUME[nr]:
		"matratzen":
			Kram.setze(n, aussen)
			Kram.bild(n, -2.4 * seite, 1.6, 0.62, m.rng, "ENDE")
		"studio":
			Kram.setze(n, aussen)
			Kram.bild(n, -2.7 * seite, 1.55, 0.7, m.rng, "KRAKE")
			Kram.setze(n, treppenseite)
			Schrift.schreibe(n, Vector3(2.6 * seite, 1.85, 0.0), "BLOCK", 0.45, Color(1.0, 0.25, 0.55), Netz.NEON, 0.04)
		"familie":
			Kram.setze(n, aussen)
			Schrift.schreibe(n, Vector3(-7.4 * seite, 1.9, 0.02), "ZUHAUSE", 0.16, Color(0.3, 0.2, 0.12), Netz.MATT, 0.02)
		_:
			return {}
	Kram.setze(n, Transform3D())
	return m


## Trennwand bei z (vorn) .. z - 0.1; vorn = Farbe nach +z, hinten nach -z (rechts von PX: hinten2)
static func _trenn_z(n: RefCounted, z: float, x0: float, x1: float, loch: Array, vorn: Color, hinten: Color, hinten2: Color) -> void:
	for t: Array in stuecke(x0, x1, 0.0, DECKE, loch):
		_wz(n, z, 1.0, t[0], t[1], t[2], t[3], vorn)
		if t[0] < PX and t[1] > PX + 0.1:
			_wz(n, z - 0.1, -1.0, t[0], PX, t[2], t[3], hinten)
			_wz(n, z - 0.1, -1.0, PX + 0.1, t[1], t[2], t[3], hinten2)
		else:
			_wz(n, z - 0.1, -1.0, t[0], t[1], t[2], t[3], hinten)
		_f(n, t[0], t[1], t[2], t[3], z - 0.1, z)
	for l: Array in loch:
		_wx(n, l[0], 1.0, z - 0.1, z, 0.0, l[3], vorn)
		_wx(n, l[1], -1.0, z - 0.1, z, 0.0, l[3], vorn)
		_wy(n, l[3], -1.0, l[0], l[1], z - 0.1, z, vorn, Netz.PUTZ)


## Moebelstueck: Kiste und (niedrig) Ebene 16 oder (hoch) fest auch fuer die Kamera
static func _m(m: Dictionary, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	_k(m.n, x0, x1, y0, y1, z0, z1, farbe, schicht, art)
	_steht(m, x0, x1, 0.0 if y0 < 0.5 else y0, y1, z0, z1)


static func _steht(m: Dictionary, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	if y1 > 1.4:
		_f(m.n, x0, x1, y0, y1, z0, z1)
	else:
		m.n.fest_duenn(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0))


## Sofa: Mitte, dreh = Blickrichtung (0 = +z), fest als Kasten
static func _sofa(m: Dictionary, x: float, z: float, dreh: float, farbe: Color, sitzt := true) -> void:
	var n: RefCounted = m.n
	var alt := Kram.ein(n, Vector3(x, 0, z), dreh)
	# vorn nicht tiefer als 0,22: sonst gehen die Unterschenkel durch das Sofa
	_k(n, -0.92, 0.92, 0.1, 0.38, -0.4, 0.19, farbe, Netz.STOFF)
	_k(n, -0.92, 0.92, 0.38, 0.86, -0.46, -0.24, farbe, Netz.STOFF)
	for s: float in [-1.0, 1.0]:
		_k(n, s * 1.05 - 0.13, s * 1.05 + 0.13, 0.05, 0.62, -0.46, 0.24, farbe.darkened(0.15), Netz.STOFF)
		_k(n, s * 0.46 - 0.44, s * 0.46 + 0.44, 0.38, 0.44, -0.24, 0.22, farbe.lightened(0.06), Netz.STOFF)
		_k(n, s * 0.46 - 0.43, s * 0.46 + 0.43, 0.44, 0.82, -0.24, -0.12, farbe.lightened(0.03), Netz.STOFF)
	if sitzt:
		n.platz("sitzen", Vector3(0.45, 0, 0))
	n.fest_duenn(Vector3(0, 0.2, -0.1), Vector3(2.3, 0.4, 0.62))
	n.fest_duenn(Vector3(0, 0.45, -0.36), Vector3(2.3, 0.85, 0.2))
	Kram.setze(n, alt)


static func _bett(m: Dictionary, x0: float, x1: float, z0: float, z1: float, decke: Color) -> void:
	_m(m, x0, x1, 0.12, 0.34, z0, z1, HOLZ, Netz.BRETTER)
	_k(m.n, x0 + 0.04, x1 - 0.04, 0.34, 0.5, z0 + 0.05, z1 - 0.04, Color(0.78, 0.75, 0.66), Netz.STOFF)
	m.n.kiste(Vector3((x0 + x1) * 0.5, 0.53, (z0 + z1) * 0.5 + 0.3), Vector3(x1 - x0 + 0.04, 0.1, (z1 - z0) - 0.66), decke, Netz.STOFF, Netz.MATT, 0.04)
	m.n.kiste(Vector3((x0 + x1) * 0.5, 0.56, z0 + 0.32), Vector3((x1 - x0) * 0.7, 0.13, 0.36), Color(0.82, 0.8, 0.74), Netz.STOFF, Netz.MATT, 0.05, 0.06)
	_k(m.n, x0, x1, 0.1, 0.9, z0 - 0.05, z0, HOLZ.darkened(0.15), Netz.BRETTER)


static func _fernseher(m: Dictionary, z: float, an := true) -> void:
	# rechte Wand, Blick nach links
	var n: RefCounted = m.n
	_m(m, 6.98, 7.42, 0.0, 0.5, z - 0.75, z + 0.75, HOLZ.darkened(0.25), Netz.BRETTER)
	_k(n, 7.08, 7.4, 0.52, 1.14, z - 0.42, z + 0.42, Color(0.08, 0.08, 0.09))
	_k(n, 7.06, 7.08, 0.58, 1.08, z - 0.36, z + 0.36, Color(0.3, 0.5, 0.75) if an else Color(0.03, 0.04, 0.04), Netz.GLATT, Netz.LEUCHT if an else Netz.METALL)
	n.schlauch([Vector3(7.2, 1.14, z), Vector3(7.12, 1.5, z - 0.25)], 0.008, Color(0.5, 0.5, 0.5))
	n.schlauch([Vector3(7.2, 1.14, z), Vector3(7.12, 1.5, z + 0.25)], 0.008, Color(0.5, 0.5, 0.5))
	if an:
		n.platz("fernseher", Vector3(7.0, 0.9, z))


## Kuechenzeile an der Wand zum Flur, rechts vom Durchgang
static func _kueche(m: Dictionary, farbe: Color, dreck: bool) -> void:
	var n: RefCounted = m.n
	var z1 := P1 + 0.6
	_m(m, 4.4, 6.75, 0.0, 0.86, P1, z1, farbe, Netz.GLATT)
	_k(n, 4.36, 6.79, 0.86, 0.9, P1, z1 + 0.03, Color(0.3, 0.28, 0.26))
	for i in 4:
		_k(n, 4.45 + i * 0.58, 4.97 + i * 0.58, 0.1, 0.8, z1, z1 + 0.018, farbe.darkened(0.06 + 0.05 * (i % 2)))
		_k(n, 4.86 + i * 0.58, 4.9 + i * 0.58, 0.55, 0.72, z1 + 0.018, z1 + 0.04, Color(0.55, 0.55, 0.55))
	# Herd, Spuele, Haengeschraenke, Kuehlschrank
	for i in 4:
		n.rolle(Vector3(5.75 + (i % 2) * 0.26, 0.9, P1 + 0.17 + (i / 2) * 0.26), 0.1, 0.1, 0.015, Color(0.08, 0.08, 0.08), Netz.GLATT, Netz.MATT, 10)
	n.rolle(Vector3(5.75, 0.915, P1 + 0.43), 0.12, 0.13, 0.14, Color(0.5, 0.5, 0.52), Netz.GLATT, Netz.METALL, 10)
	_k(n, 4.6, 5.05, 0.895, 0.91, P1 + 0.12, P1 + 0.48, Color(0.55, 0.56, 0.57), Netz.GLATT, Netz.METALL)
	n.schlauch([Vector3(4.82, 0.9, P1 + 0.08), Vector3(4.82, 1.14, P1 + 0.08), Vector3(4.82, 1.12, P1 + 0.24)], 0.014, Color(0.6, 0.6, 0.6), Netz.METALL)
	_k(n, 4.4, 6.1, 1.5, 2.1, P1, P1 + 0.32, farbe.lightened(0.06))
	_f(n, 4.4, 6.1, 1.5, 2.1, P1, P1 + 0.32)
	for i in 3:
		_k(n, 4.44 + i * 0.56, 4.96 + i * 0.56, 1.54, 2.06, P1 + 0.32, P1 + 0.335, farbe.darkened(0.04 + 0.04 * (i % 2)))
	_m(m, 6.82, 7.42, 0.0, 1.55, P1, P1 + 0.6, Color(0.82, 0.81, 0.77), Netz.GLATT, Netz.LACK)
	_k(n, 6.85, 7.39, 0.5, 0.52, P1 + 0.6, P1 + 0.61, Color(0.3, 0.3, 0.3))
	_k(n, 6.88, 6.92, 0.6, 1.1, P1 + 0.6, P1 + 0.64, Color(0.5, 0.5, 0.5))
	var rng: RandomNumberGenerator = m.rng
	for i in (14 if dreck else 5):
		# Teller, Flaschen
		var x := rng.randf_range(4.5, 6.6)
		if i % 2:
			n.rolle(Vector3(x, 0.9, P1 + rng.randf_range(0.1, 0.5)), 0.035, 0.03, 0.24, [Color(0.12, 0.3, 0.14), Color(0.35, 0.2, 0.08), Color(0.7, 0.7, 0.7)][i % 3], Netz.GLATT, Netz.LACK, 6)
		else:
			n.rolle(Vector3(x, 0.9, P1 + rng.randf_range(0.15, 0.5)), 0.08, 0.11, 0.03 * (1 + i % 3), Color(0.8, 0.78, 0.7), Netz.GLATT, Netz.LACK, 8)


static func _bad(m: Dictionary, art: String) -> void:
	var n: RefCounted = m.n
	var dreck: bool = art in ["matratzen", "messie", "pflanzen"]
	var weiss := Color(0.7, 0.67, 0.56) if dreck else Color(0.84, 0.84, 0.8)
	# Wanne hinten, WC links, Waschbecken rechts
	_steht(m, 2.2, 3.95, 0.0, 0.56, Z1 + 0.02, Z1 + 0.74)
	for t: Array in [[2.2, 3.95, 0.0, 0.56, Z1 + 0.68, Z1 + 0.74], [2.2, 3.95, 0.0, 0.56, Z1 + 0.02, Z1 + 0.08], [2.2, 2.26, 0.0, 0.56, Z1 + 0.08, Z1 + 0.68], [3.89, 3.95, 0.0, 0.56, Z1 + 0.08, Z1 + 0.68]]:
		_k(n, t[0], t[1], t[2], t[3], t[4], t[5], weiss, Netz.GLATT, Netz.LACK)
	_k(n, 2.26, 3.89, 0.12, 0.16, Z1 + 0.08, Z1 + 0.68, weiss.darkened(0.25) if not dreck else Color(0.3, 0.27, 0.18), Netz.GLATT, Netz.LACK)
	n.schlauch([Vector3(3.8, 0.75, Z1), Vector3(3.8, 0.75, Z1 + 0.16)], 0.02, Color(0.6, 0.6, 0.6), Netz.METALL)
	_k(n, 2.17, 2.35, 0.4, 0.8, -7.95, -7.55, weiss, Netz.GLATT, Netz.LACK)
	n.rolle(Vector3(2.62, 0.0, -7.75), 0.13, 0.2, 0.4, weiss, Netz.GLATT, Netz.LACK, 10)
	n.rolle(Vector3(2.62, 0.4, -7.75), 0.22, 0.22, 0.04, weiss.darkened(0.1) if not dreck else Color(0.25, 0.2, 0.14), Netz.GLATT, Netz.LACK, 10)
	n.fest_duenn(Vector3(2.5, 0.35, -7.75), Vector3(0.66, 0.7, 0.44))
	_k(n, 4.4, 4.78, 0.72, 0.86, -8.35, -7.85, weiss, Netz.GLATT, Netz.LACK)
	n.schlauch([Vector3(4.6, 0.72, -8.1), Vector3(4.6, 0.3, -8.1), Vector3(4.78, 0.3, -8.1)], 0.03, Color(0.55, 0.55, 0.55), Netz.METALL)
	n.schlauch([Vector3(4.76, 0.86, -8.1), Vector3(4.76, 0.98, -8.1), Vector3(4.62, 0.96, -8.1)], 0.014, Color(0.6, 0.6, 0.6), Netz.METALL)
	n.fest_duenn(Vector3(4.6, 0.6, -8.1), Vector3(0.36, 0.5, 0.5))
	_k(n, 4.77, 4.795, 1.2, 1.8, -8.35, -7.85, Color(0.4, 0.48, 0.52), Netz.GLATT, Netz.METALL)
	if dreck:
		Kram.streu(n, Vector3(3.4, 0.0, -7.8), 0.8, 5, m.rng, 0.5)


## Vorhang: haengt links und rechts vom Fenster, oder (zu) ein Laken davor
static func _vorhang(n: RefCounted, x: float, farbe: Color, zu := false) -> void:
	var streifen := [[x - 0.12, x + 0.32], [x + 1.36, x + 1.8]] if not zu else [[x - 0.1, x + 1.78]]
	for s: Array in streifen:
		var zahl := maxi(4, roundi((s[1] - s[0]) / 0.11))
		for i in zahl:
			var a := lerpf(maxf(s[0], W + 0.02), s[1], float(i) / zahl)
			var b := lerpf(maxf(s[0], W + 0.02), s[1], float(i + 1) / zahl)
			var t := F - 0.16
			var za := t - 0.03 * (i % 2)
			var zb := t - 0.03 * ((i + 1) % 2)
			var u := 0.75 if zu else 0.35
			for r: float in [-1.0, 1.0]:
				_v(n, Vector3(a, u, za), Vector3(b, u, zb), Vector3(b, 2.62, zb), Vector3(a, 2.62, za), Vector3(0, 0, r), farbe.darkened(0.1 * (i % 2)), Netz.STOFF)
	_k(n, maxf(x - 0.15, W + 0.01), x + 1.85, 2.6, 2.63, F - 0.19, F - 0.16, EISEN)


static func _teppich(n: RefCounted, x0: float, x1: float, z0: float, z1: float, farbe: Color, rand: Color) -> void:
	_k(n, x0, x1, 0.0, 0.02, z0, z1, rand, Netz.STOFF)
	_k(n, x0 + 0.12, x1 - 0.12, 0.02, 0.03, z0 + 0.12, z1 - 0.12, farbe, Netz.STOFF)


static func _schrank(m: Dictionary, x0: float, x1: float, z0: float, z1: float, farbe: Color) -> void:
	_m(m, x0, x1, 0.0, 2.1, z0, z1, farbe, Netz.BRETTER)


static func _normal(m: Dictionary) -> void:
	var n: RefCounted = m.n
	_teppich(n, 3.0, 5.6, -3.0, -1.0, Color(0.42, 0.2, 0.16), Color(0.24, 0.16, 0.12))
	_sofa(m, 2.68, -1.95, PI * 0.5, Color(0.36, 0.3, 0.24))
	_m(m, 3.75, 4.35, 0.36, 0.42, -2.45, -1.45, HOLZ, Netz.BRETTER)
	for x: float in [3.8, 4.24]:
		for z: float in [-2.4, -1.56]:
			_k(n, x, x + 0.06, 0.03, 0.36, z, z + 0.06, HOLZ.darkened(0.2))
	for i in 4:
		n.rolle(Vector3(3.9 + 0.1 * i, 0.42, -1.7 - 0.17 * i), 0.033, 0.03, 0.2, [Color(0.35, 0.2, 0.08), Color(0.12, 0.3, 0.14)][i % 2], Netz.GLATT, Netz.LACK, 6)
	_fernseher(m, -1.6)
	_kueche(m, Color(0.62, 0.56, 0.42), false)
	_vorhang(n, 2.16, Color(0.5, 0.34, 0.2))
	_vorhang(n, 5.16, Color(0.5, 0.34, 0.2))
	# Bilder, Kalender
	_k(n, W, W + 0.02, 1.4, 1.95, -2.4, -1.6, Color(0.3, 0.2, 0.12))
	_k(n, W + 0.02, W + 0.03, 1.45, 1.9, -2.34, -1.66, Color(0.35, 0.45, 0.42))
	_bett(m, 5.0, 6.3, -9.1, -7.1, Color(0.3, 0.36, 0.48))
	_schrank(m, 6.85, 7.42, -7.0, -5.3, HOLZ)
	_m(m, 6.45, 6.95, 0.0, 0.5, -9.1, -8.65, HOLZ.darkened(0.1), Netz.BRETTER)
	_schrank(m, 2.2, 2.6, -5.15, -4.8, HOLZ.darkened(0.15))


static func _matratzen(m: Dictionary) -> void:
	var n: RefCounted = m.n
	var rng: RandomNumberGenerator = m.rng
	for t: Array in [[2.75, -1.6, 0.05], [4.9, -1.2, 1.5], [6.6, -3.0, -0.1], [6.4, -8.0, 0.08], [6.7, -5.9, 0.0]]:
		n.kiste(Vector3(t[0], 0.1, t[1]), Vector3(0.95, 0.18, 1.95), [Color(0.6, 0.55, 0.42), Color(0.5, 0.48, 0.42), Color(0.56, 0.46, 0.36)][rng.randi() % 3], Netz.STOFF, Netz.MATT, 0.05, t[2])
		n.kiste(Vector3(t[0], 0.24, t[1]) + Basis(Vector3.UP, t[2]) * Vector3(0.05, 0, 0.2), Vector3(0.85, 0.12, 1.1), [Color(0.3, 0.3, 0.34), Color(0.36, 0.22, 0.18), Color(0.24, 0.3, 0.26)][rng.randi() % 3], Netz.STOFF, Netz.MATT, 0.05, t[2] + 0.2)
	n.platz("liegen", Vector3(6.6, 0.2, -3.0), 0.0)
	n.platz("kauern", Vector3(4.9, 0.0, -4.25), 0.0)
	n.platz("gebeugt", Vector3(4.2, 0.0, -2.6), 2.4)
	_vorhang(n, 2.16, Color(0.42, 0.4, 0.34), true)
	_vorhang(n, 5.16, Color(0.36, 0.26, 0.24), true)
	# Kiste mit Kerzen, Eimer
	_m(m, 3.75, 4.25, 0.0, 0.4, -1.3, -0.85, HOLZ, Netz.BRETTER)
	for i in 3:
		n.rolle(Vector3(3.87 + i * 0.13, 0.4, -1.05), 0.022, 0.022, 0.08 + 0.05 * i, Color(0.85, 0.8, 0.68), Netz.GLATT, Netz.MATT, 6)
		n.kugel(Vector3(3.87 + i * 0.13, 0.52 + 0.05 * i, -1.05), Vector3(0.014, 0.03, 0.014), Color(1.0, 0.7, 0.3), Netz.GLATT, Netz.LEUCHT, 5, 4)
	n.rolle(Vector3(7.1, 0.0, -4.4), 0.13, 0.16, 0.3, Color(0.2, 0.3, 0.5), Netz.GLATT, Netz.LACK, 10)
	Kram.saecke(n, Vector3(7.0, 0, -0.9), 6, rng)
	Kram.streu(n, Vector3(4.6, 0.0, -2.5), 2.2, 16, rng, 1.8)
	Kram.streu(n, Vector3(3.4, 0.0, -5.8), 1.1, 6, rng, 0.8)
	Kram.streu(n, Vector3(6.2, 0.0, -7.0), 1.0, 8, rng, 1.8)
	Kram.setze(n, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(X1, 0, 0)))
	Kram.tag(n, -8.2, 1.2, 0.8, Color(0.1, 0.1, 0.12), rng)
	Kram.setze(n, Transform3D())


static func _pflanzen(m: Dictionary) -> void:
	var n: RefCounted = m.n
	var rng: RandomNumberGenerator = m.rng
	var topf := func(x: float, z: float, y: float, gross: float) -> void:
		n.rolle(Vector3(x, y, z), 0.1, 0.13, 0.2, Color(0.1, 0.1, 0.1), Netz.GLATT, Netz.MATT, 8)
		n.rolle(Vector3(x, y + 0.2, z), 0.012, 0.008, gross, Color(0.3, 0.42, 0.16), Netz.GLATT, Netz.MATT, 4)
		for i in 9:
			var w := i * 2.4 + x * 3.0
			var h := 0.28 + gross * (i / 9.0)
			var r := 0.3 * (1.0 - 0.6 * i / 9.0)
			var s := Vector3(cos(w), 0, sin(w))
			var q := s.cross(Vector3.UP) * 0.07
			var c := Vector3(x, y + h, z)
			for r2: float in [-1.0, 1.0]:
				_v(n, c, c + s * r * 0.5 + q + Vector3.UP * 0.08, c + s * r + Vector3.DOWN * 0.03, c + s * r * 0.5 - q + Vector3.UP * 0.08, Vector3.UP * r2, Color(0.16, 0.4, 0.12).lightened(0.05 * (i % 3)))
	for reihe: Array in [[2.4, 5.0, -1.55, -0.6], [2.4, 5.0, -3.3, -2.35], [5.3, 7.2, -8.9, -8.1], [5.3, 7.2, -7.2, -6.7]]:
		_m(m, reihe[0], reihe[1], 0.0, 0.42, reihe[2], reihe[3], Color(0.3, 0.31, 0.32), Netz.BLECH)
		var x: float = reihe[0] + 0.28
		while x < reihe[1] - 0.15:
			topf.call(x, (reihe[2] + reihe[3]) * 0.5 + rng.randf_range(-0.18, 0.18), 0.42, rng.randf_range(0.55, 0.85))
			x += 0.42
		_k(n, reihe[0] + 0.2, reihe[1] - 0.2, 2.02, 2.1, (reihe[2] + reihe[3]) * 0.5 - 0.16, (reihe[2] + reihe[3]) * 0.5 + 0.16, Color(0.3, 0.3, 0.3), Netz.BLECH)
		_k(n, reihe[0] + 0.25, reihe[1] - 0.25, 1.99, 2.02, (reihe[2] + reihe[3]) * 0.5 - 0.12, (reihe[2] + reihe[3]) * 0.5 + 0.12, Color(1.0, 0.72, 0.85), Netz.GLATT, Netz.LEUCHT)
		for s: float in [reihe[0] + 0.3, reihe[1] - 0.3]:
			n.schlauch([Vector3(s, 2.1, (reihe[2] + reihe[3]) * 0.5), Vector3(s, DECKE, (reihe[2] + reihe[3]) * 0.5)], 0.008, EISEN)
	# Lueftungsrohr unter der Decke, Ventilator, Wasserfaesser, Duenger
	n.rolle(Vector3(6.6, 2.5, P1 + 0.02), 0.17, 0.17, 4.1, Color(0.62, 0.64, 0.66), Netz.BLECH, Netz.METALL, 10, Basis(Vector3.RIGHT, PI * 0.5), false)
	for x: float in [6.55, 7.1]:
		n.rolle(Vector3(x, 0.0, -4.2), 0.24, 0.24, 0.75, Color(0.16, 0.3, 0.5), Netz.GLATT, Netz.LACK, 12)
	n.fest_duenn(Vector3(6.85, 0.38, -4.2), Vector3(1.0, 0.76, 0.5))
	n.rolle(Vector3(6.9, 0.0, -1.2), 0.16, 0.16, 0.03, EISEN, Netz.GLATT, Netz.MATT, 10)
	n.rolle(Vector3(6.9, 0.03, -1.2), 0.015, 0.015, 1.1, EISEN)
	n.rolle(Vector3(6.94, 1.2, -1.2), 0.24, 0.24, 0.1, Color(0.7, 0.7, 0.7), Netz.GLATT, Netz.METALL, 12, Basis(Vector3.BACK, PI * 0.5))
	for x: float in [2.16, 5.16]:
		_k(n, x + 0.02 if x > 2.2 else W + 0.01, x + 1.72, 0.86, 2.56, F - 0.05, F - 0.02, Color(0.62, 0.64, 0.66), Netz.BLECH, Netz.METALL)       # Folie vor dem Fenster
	n.platz("stehen", Vector3(5.7, 0.0, -2.4), -1.4)
	n.platz("luefter", Vector3(6.6, 2.4, -2.5))
	m.lampen = [Vector3(3.9, 1.7, -2.0), Vector3(3.4, 2.2, -5.8), Vector3(6.2, 1.7, -7.6)]
	m.licht = [Color(1.0, 0.62, 0.8), Color(1.0, 0.85, 0.6), Color(1.0, 0.62, 0.8)]


static func _messie(m: Dictionary) -> void:
	var n: RefCounted = m.n
	var rng: RandomNumberGenerator = m.rng
	var karton := [Color(0.56, 0.43, 0.28), Color(0.5, 0.38, 0.24), Color(0.62, 0.5, 0.34), Color(0.4, 0.4, 0.38)]
	# Stapel an den Waenden, in der Mitte ein schmaler Weg
	for t: Array in [[2.5, -1.0, 3], [2.55, -1.75, 4], [2.5, -3.3, 3], [3.4, -0.75, 2], [4.4, -0.75, 3], [5.0, -0.8, 2], [6.9, -0.8, 4], [7.0, -1.6, 3], [6.95, -2.4, 2], [6.9, -3.3, 4], [2.5, -5.0, 2], [5.3, -8.8, 3], [6.1, -8.8, 2], [7.0, -6.8, 4], [7.0, -6.0, 3]]:
		var y := 0.0
		for i in int(t[2]):
			var g := Vector3(rng.randf_range(0.45, 0.66), rng.randf_range(0.28, 0.48), rng.randf_range(0.45, 0.66))
			n.kiste(Vector3(t[0], y + g.y * 0.5, t[1]), g, karton[rng.randi() % 4], Netz.GLATT, Netz.MATT, 0.0, rng.randf_range(-0.18, 0.18))
			y += g.y + 0.005
		_steht(m, t[0] - 0.32, t[0] + 0.32, 0.0, y, t[1] - 0.32, t[1] + 0.32)
	# Zeitungsstapel
	for i in 6:
		var x := 4.4 + (i % 3) * 0.4
		var h := rng.randf_range(0.3, 0.8)
		_k(n, x - 0.15, x + 0.15, 0.0, h, -4.45 + (i / 3) * 0.36, -4.2 + (i / 3) * 0.36, Color(0.7, 0.68, 0.6))
	n.fest_duenn(Vector3(4.8, 0.35, -4.15), Vector3(1.2, 0.7, 0.66))
	_sofa(m, 5.6, -3.0, PI, Color(0.42, 0.2, 0.16))
	_fernseher(m, -1.6, false)
	Kram.saecke(n, Vector3(3.6, 0, -3.95), 7, rng)
	Kram.streu(n, Vector3(4.7, 0.0, -2.2), 2.0, 16, rng, 1.4)
	Kram.streu(n, Vector3(3.6, 0.0, -5.8), 1.0, 8, rng, 0.9)
	Kram.streu(n, Vector3(6.0, 0.0, -7.0), 0.8, 8, rng, 1.6)
	_vorhang(n, 5.16, Color(0.5, 0.46, 0.36), true)
	_vorhang(n, 2.16, Color(0.5, 0.46, 0.36))


static func _brand(m: Dictionary) -> void:
	var n: RefCounted = m.n
	var rng: RandomNumberGenerator = m.rng
	var kohle := Color(0.13, 0.12, 0.11)
	_sofa(m, 3.0, -1.4, 0.9, kohle.lightened(0.05), false)
	for i in 14:
		n.kiste(Vector3(rng.randf_range(2.8, 7.0), 0.08 + 0.02 * (i % 5), rng.randf_range(-4.2, -0.8)), Vector3(rng.randf_range(0.5, 1.6), 0.07, 0.12), kohle.lightened(0.03 * (i % 3)), Netz.BRETTER, Netz.MATT, 0.0, rng.randf() * TAU, false, Basis(Vector3.BACK, rng.randf_range(-0.12, 0.12)))
	# verkohlter Schrank, umgekippt; Drahtgestell vom Bett
	n.kiste(Vector3(6.6, 0.3, -2.6), Vector3(1.9, 0.55, 0.9), kohle, Netz.BRETTER, Netz.MATT, 0.0, 0.3)
	n.fest_duenn(Vector3(6.6, 0.3, -2.6), Vector3(1.7, 0.6, 0.9), 0.3)
	for i in 9:
		_k(n, 5.2, 6.4, 0.3, 0.32, -9.0 + i * 0.22, -8.98 + i * 0.22, Color(0.25, 0.16, 0.1))
	for x: float in [5.2, 6.4]:
		_k(n, x - 0.02, x + 0.02, 0.0, 0.6, -9.02, -7.2, Color(0.22, 0.14, 0.09))
	n.fest_duenn(Vector3(5.8, 0.25, -8.1), Vector3(1.3, 0.5, 1.8))
	Kram.setze(n, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(X1, 0, 0)))
	Kram.tag(n, -3.4, 1.1, 0.9, Color(0.72, 0.7, 0.66), rng)
	Kram.setze(n, Transform3D())
	Kram.streu(n, Vector3(3.4, 0.0, -5.8), 1.1, 6, rng, 0.8)
	# Regen tropft durch: Pfuetze
	for t: Array in [[5.0, -2.9, 0.7], [3.3, -7.9, 0.5]]:
		n.rolle(Vector3(t[0], 0.0, t[1]), t[2], t[2], 0.008, Color(0.05, 0.055, 0.06), Netz.GLATT, Netz.METALL, 12)
	n.platz("tropfen", Vector3(5.0, 1.0, -2.9))
	m.licht = [Color(0.75, 0.84, 1.0), Color(0.75, 0.84, 1.0), Color(0.75, 0.84, 1.0)]


static func _studio(m: Dictionary) -> void:
	var n: RefCounted = m.n
	var rng: RandomNumberGenerator = m.rng
	# Pult mit Reglern, zwei Schirme, Boxen
	_m(m, 5.0, 7.0, 0.68, 0.74, -1.15, -0.55, Color(0.16, 0.13, 0.12), Netz.BRETTER)
	for x: float in [5.05, 6.88]:
		_k(n, x, x + 0.07, 0.0, 0.68, -1.1, -0.6, Color(0.12, 0.12, 0.12))
	n.kiste(Vector3(5.7, 0.79, -0.95), Vector3(0.9, 0.09, 0.36), Color(0.1, 0.1, 0.12), Netz.GLATT, Netz.MATT, 0.0)
	for i in 16:
		_k(n, 5.32 + i * 0.05, 5.34 + i * 0.05, 0.835, 0.86, -1.02 + 0.03 * ((i * 7) % 5), -0.99 + 0.03 * ((i * 7) % 5), Color.html(Kram.GRELL[i % 8]), Netz.GLATT, Netz.LEUCHT if i % 3 == 0 else Netz.MATT)
	for x: float in [5.45, 6.2]:
		_k(n, x - 0.3, x + 0.3, 0.98, 1.36, -0.66, -0.62, Color(0.05, 0.05, 0.05))
		_k(n, x - 0.27, x + 0.27, 1.01, 1.33, -0.672, -0.66, Color(0.2, 0.5, 0.42), Netz.GLATT, Netz.LEUCHT)
		_k(n, x - 0.03, x + 0.03, 0.74, 0.98, -0.65, -0.62, Color(0.05, 0.05, 0.05))
	for t: Array in [[4.65, -0.75], [7.2, -0.8], [2.45, -0.7]]:
		_m(m, t[0] - 0.24, t[0] + 0.24, 0.0, 1.5, t[1] - 0.22, t[1] + 0.22, Color(0.07, 0.07, 0.08))
		for h: Array in [[0.4, 0.18], [0.95, 0.18], [1.3, 0.07]]:
			n.rolle(Vector3(t[0], h[0], t[1] - 0.225), h[1], h[1] * 0.7, 0.012, Color(0.22, 0.22, 0.24), Netz.GLATT, Netz.MATT, 12, Basis(Vector3.RIGHT, -PI * 0.5))
	_sofa(m, 2.68, -2.6, PI * 0.5, Color(0.22, 0.12, 0.3))
	# Neonschrift ueber dem Sofa
	Kram.setze(n, Transform3D())
	# Hantelbank und Boxsack im Schlafzimmer
	_m(m, 5.4, 5.75, 0.4, 0.5, -8.7, -7.4, Color(0.4, 0.1, 0.1), Netz.STOFF)
	for z: float in [-8.6, -7.55]:
		_k(n, 5.42, 5.73, 0.0, 0.4, z, z + 0.06, EISEN)
	_k(n, 5.1, 5.14, 0.0, 1.05, -8.6, -8.56, EISEN)
	_k(n, 6.0, 6.04, 0.0, 1.05, -8.6, -8.56, EISEN)
	n.rolle(Vector3(4.95, 1.06, -8.58), 0.018, 0.018, 1.3, Color(0.6, 0.6, 0.6), Netz.GLATT, Netz.METALL, 6, Basis(Vector3.BACK, -PI * 0.5))
	for x: float in [5.0, 6.1]:
		n.rolle(Vector3(x, 1.06, -8.58), 0.2, 0.2, 0.06, Color(0.08, 0.08, 0.08), Netz.GLATT, Netz.MATT, 12, Basis(Vector3.BACK, -PI * 0.5))
	n.rolle(Vector3(6.8, 0.85, -6.6), 0.19, 0.19, 1.15, Color(0.36, 0.1, 0.08), Netz.STOFF, Netz.MATT, 12)
	n.schlauch([Vector3(6.8, 2.0, -6.6), Vector3(6.8, DECKE, -6.6)], 0.015, EISEN)
	n.fest_duenn(Vector3(6.8, 1.4, -6.6), Vector3(0.36, 1.25, 0.36))
	_vorhang(n, 2.16, Color(0.14, 0.12, 0.2), true)
	Kram.streu(n, Vector3(3.8, 0.0, -2.4), 1.4, 5, rng, 1.2)
	n.platz("reden", Vector3(5.7, 0.0, -1.75), 0.0)
	n.platz("beat", Vector3(5.8, 1.0, -0.9))
	m.licht = [Color(0.9, 0.55, 1.0), Color(1.0, 0.8, 0.6), Color(0.7, 0.8, 1.0)]


static func _familie(m: Dictionary) -> void:
	var n: RefCounted = m.n
	_teppich(n, 2.9, 5.0, -3.4, -1.2, Color(0.26, 0.4, 0.5), Color(0.75, 0.66, 0.45))
	_sofa(m, 2.68, -2.3, PI * 0.5, Color(0.32, 0.42, 0.32))
	_fernseher(m, -2.6)
	_kueche(m, Color(0.72, 0.74, 0.7), false)
	# Esstisch am Fenster mit Stuehlen
	_m(m, 5.2, 6.5, 0.7, 0.75, -1.5, -0.75, HOLZ.lightened(0.15), Netz.BRETTER)
	for x: float in [5.25, 6.39]:
		for z: float in [-1.45, -0.86]:
			_k(n, x, x + 0.06, 0.0, 0.7, z, z + 0.06, HOLZ)
	_k(n, 5.2, 6.5, 0.755, 0.76, -1.3, -0.95, Color(0.7, 0.25, 0.2), Netz.STOFF)
	for t: Array in [[5.5, -1.85], [6.2, -1.85]]:
		_k(n, t[0] - 0.2, t[0] + 0.2, 0.42, 0.46, t[1] - 0.2, t[1] + 0.2, HOLZ)
		_k(n, t[0] - 0.2, t[0] + 0.2, 0.46, 0.92, t[1] - 0.2, t[1] - 0.17, HOLZ)
		for i in 4:
			_k(n, t[0] - 0.2 + (i % 2) * 0.36, t[0] - 0.16 + (i % 2) * 0.36, 0.0, 0.42, t[1] - 0.2 + (i / 2) * 0.36, t[1] - 0.16 + (i / 2) * 0.36, HOLZ)
		n.fest_duenn(Vector3(t[0], 0.45, t[1]), Vector3(0.4, 0.9, 0.4))
	n.rolle(Vector3(5.85, 0.76, -1.1), 0.12, 0.17, 0.08, Color(0.85, 0.82, 0.74), Netz.GLATT, Netz.LACK, 10)
	for i in 4:
		n.kugel(Vector3(5.8 + 0.09 * (i % 2), 0.85, -1.15 + 0.09 * (i / 2)), Vector3(0.045, 0.045, 0.045), [Color(0.8, 0.2, 0.12), Color(0.85, 0.6, 0.15)][i % 2], Netz.GLATT, Netz.LACK, 6, 4)
	_vorhang(n, 2.16, Color(0.78, 0.6, 0.3))
	_vorhang(n, 5.16, Color(0.78, 0.6, 0.3))
	# Familienbilder
	for i in 3:
		_k(n, W, W + 0.02, 1.45 + 0.12 * (i % 2), 1.85 + 0.12 * (i % 2), -3.1 + i * 0.55, -2.78 + i * 0.55, [Color(0.3, 0.2, 0.12), Color(0.7, 0.6, 0.3), Color(0.15, 0.15, 0.15)][i])
		_k(n, W + 0.02, W + 0.028, 1.5 + 0.12 * (i % 2), 1.8 + 0.12 * (i % 2), -3.06 + i * 0.55, -2.82 + i * 0.55, [Color(0.6, 0.55, 0.45), Color(0.4, 0.5, 0.6), Color(0.6, 0.45, 0.4)][i])
	# Kinderzimmer: Stockbett, Kiste mit Spielzeug, Ball
	_m(m, 5.0, 5.95, 0.2, 0.4, -9.12, -7.215, Color(0.72, 0.3, 0.2))
	_k(n, 5.0, 5.95, 1.35, 1.5, -9.12, -7.215, Color(0.72, 0.3, 0.2))
	_f(n, 5.0, 5.95, 1.35, 1.55, -9.12, -7.215)
	for x: float in [5.0, 5.89]:
		for z: float in [-9.12, -7.26]:
			_k(n, x, x + 0.06, 0.0, 1.85, z, z + 0.06, Color(0.6, 0.24, 0.16))
	_k(n, 5.06, 5.9, 0.4, 0.5, -9.05, -7.28, Color(0.3, 0.45, 0.7), Netz.STOFF)
	_k(n, 5.06, 5.9, 1.5, 1.6, -9.05, -7.28, Color(0.8, 0.7, 0.3), Netz.STOFF)
	_schrank(m, 6.85, 7.42, -9.1, -7.6, Color(0.6, 0.62, 0.58))
	_m(m, 6.8, 7.4, 0.0, 0.4, -6.2, -5.4, Color(0.3, 0.5, 0.42))
	for i in 5:
		_k(n, 6.85 + 0.1 * i, 6.95 + 0.1 * i, 0.4, 0.5 + 0.04 * (i % 3), -5.95 + 0.07 * (i % 4), -5.83 + 0.07 * (i % 4), Color.html(Kram.GRELL[i]))
	n.kugel(Vector3(6.3, 0.12, -5.2), Vector3(0.12, 0.12, 0.12), Color(0.85, 0.3, 0.2), Netz.GLATT, Netz.LACK, 10, 7)
	_schrank(m, 2.2, 2.6, -5.15, -4.8, HOLZ.lightened(0.1))
	n.platz("reden", Vector3(5.3, 0.0, -3.5), 0.4)


# ---------------------------------------------------------------- Laeden der Ladenzeile (stadt/siedlung.gd _zentrum)
## x = 0 linke Trennwand (von draussen gesehen), Tuer bei LT0 .. LT0 + LT_B, y = 0 Boden, z wie oben

const LADEN_B := 8.8
const LADEN_T := -8.0
const LADEN_H := 3.4
const LT0 := 7.0
const LT_B := 1.2
const LT_H := 2.3
const LAEDEN := ["kiosk", "wett", "spiel", "getraenke"]
const BUNT := [Color(0.75, 0.16, 0.12), Color(0.85, 0.65, 0.12), Color(0.14, 0.35, 0.65), Color(0.2, 0.5, 0.24), Color(0.8, 0.78, 0.7), Color(0.5, 0.2, 0.5), Color(0.85, 0.42, 0.1)]


## Fester Mantel des Ladens in der Ladenzeile (a = linke Kante, y = Boden), dahinter ist es massiv
static func laden_hohl(n: RefCounted, a: float, y: float, hoch: float) -> void:
	_f(n, a, a + 0.12, y, y + hoch, LADEN_T, 0)
	_f(n, a + LADEN_B - 0.12, a + LADEN_B, y, y + hoch, LADEN_T, 0)
	_f(n, a, a + LADEN_B, y + LADEN_H, y + hoch, LADEN_T, 0)
	_f(n, a, a + LT0, y, y + hoch, -0.25, 0)
	_f(n, a + LT0 + LT_B, a + LADEN_B, y, y + hoch, -0.25, 0)
	_f(n, a + LT0, a + LT0 + LT_B, y + LT_H, y + hoch, -0.25, 0)
	_f(n, a, a + LADEN_B, y - 0.4, y + 0.04, LADEN_T, 0)


static func laden(art: String) -> Dictionary:
	var m := _neu(900 + LAEDEN.find(art))
	var n: RefCounted = m.n
	var rng: RandomNumberGenerator = m.rng
	var wand: Color = {"kiosk": Color(0.66, 0.6, 0.44), "wett": Color(0.24, 0.36, 0.28), "spiel": Color(0.3, 0.16, 0.36), "getraenke": Color(0.6, 0.62, 0.6)}[art]
	var x0 := 0.12
	var x1 := LADEN_B - 0.12
	_wy(n, 0.05, 1.0, x0, x1, LADEN_T, 0.0, {"kiosk": Color(0.5, 0.5, 0.46), "wett": Color(0.34, 0.36, 0.34), "spiel": Color(0.36, 0.12, 0.16), "getraenke": Color(0.46, 0.46, 0.44)}[art], Netz.STOFF if art == "spiel" else Netz.STEINE)
	_wy(n, LADEN_H, -1.0, x0, x1, LADEN_T, F, WEISS.darkened(0.05) if art != "spiel" else Color(0.14, 0.12, 0.17), Netz.PUTZ)
	_wx(n, x0, 1.0, LADEN_T, F, 0.0, LADEN_H, wand)
	_wx(n, x1, -1.0, LADEN_T, F, 0.0, LADEN_H, wand)
	_wz(n, LADEN_T, 1.0, x0, x1, 0.0, LADEN_H, wand)
	for t: Array in stuecke(x0, x1, 0.0, LADEN_H, [[0.4, 6.6, 0.7, 2.8], [LT0, LT0 + LT_B, 0.0, LT_H]]):
		if t[1] - t[0] > 0.001:
			_wz(n, F, -1.0, t[0], t[1], t[2], t[3], wand)
	_wx(n, 0.4, 1.0, F, 0.0, 0.7, 2.8, WEISS)
	_wx(n, 6.6, -1.0, F, 0.0, 0.7, 2.8, WEISS)
	_wy(n, 0.7, 1.0, 0.4, 6.6, F, 0.0, WEISS, Netz.PUTZ)
	_wy(n, 2.8, -1.0, 0.4, 6.6, F, 0.0, WEISS.darkened(0.2), Netz.PUTZ)
	for q: Array in [[LT0, 1.0], [LT0 + LT_B, -1.0]]:
		_wx(n, q[0], q[1], F, 0.0, 0.0, LT_H, GRAU)
	_wy(n, LT_H, -1.0, LT0, LT0 + LT_B, F, 0.0, GRAU, Netz.PUTZ)
	for z: float in [-2.2, -5.6]:
		_k(n, 2.4, 6.4, LADEN_H - 0.1, LADEN_H - 0.02, z - 0.08, z + 0.08, Color(1.0, 0.95, 0.84) if art != "spiel" else Color(0.85, 0.35, 1.0), Netz.GLATT, Netz.LEUCHT)
		m.lampen.append(Vector3(4.4, 2.7, z))
	if art == "spiel":
		m.licht = [Color(0.95, 0.6, 1.0), Color(0.95, 0.6, 1.0)]
	# Tuer nach hinten (zu)
	_k(n, 0.6, 1.5, 0.03, 2.05, LADEN_T, LADEN_T + 0.05, HOLZ.darkened(0.3), Netz.BRETTER)
	match art:
		"kiosk":
			_tresen(m, 1.0, 5.2, -5.9, Color(0.5, 0.36, 0.22))
			n.platz("verkauf", Vector3(2.8, 0.03, -6.7), 0.0)
			_regal(m, 1.8, 6.6, LADEN_T + 0.02, 0, rng)
			_regal(m, 0.0, 0.0, 0.0, 1, rng)
			_kuehler(m, x1 - 0.72, -6.6)
			_kuehler(m, x1 - 0.72, -5.6)
			# Zeitungen am Fenster, Eistruhe
			_m(m, 0.8, 2.6, 0.03, 0.62, -0.85, -0.4, Color(0.4, 0.4, 0.42), Netz.BLECH)
			for i in 12:
				_k(n, 0.85 + (i % 6) * 0.29, 1.1 + (i % 6) * 0.29, 0.62, 0.66 + 0.02 * (i % 3), -0.82 + (i / 6) * 0.2, -0.64 + (i / 6) * 0.2, BUNT[(i * 3) % 7].lightened(0.25))
			_m(m, 3.4, 4.9, 0.03, 0.88, -1.2, -0.45, Color(0.82, 0.84, 0.86), Netz.GLATT, Netz.LACK)
			_k(n, 3.46, 4.84, 0.88, 0.91, -1.14, -0.51, Color(0.3, 0.44, 0.5), Netz.GLATT, Netz.METALL)
			n.platz("stehen", Vector3(4.4, 0.03, -4.7), PI)
			n.platz("kuehlschrank", Vector3(7.8, 1.0, -6.0))
		"getraenke":
			_tresen(m, 5.4, 7.6, -6.2, Color(0.36, 0.4, 0.44))
			n.platz("verkauf", Vector3(6.4, 0.03, -7.0), 0.0)
			for t: Array in [[0.5, -1.6, 5], [0.5, -2.6, 4], [0.5, -3.6, 5], [0.5, -4.6, 3], [0.5, -5.6, 5], [3.0, -2.2, 3], [3.55, -2.2, 4], [3.0, -3.2, 4], [3.55, -3.2, 2], [3.0, -4.2, 5], [3.55, -4.2, 4]]:
				for i in int(t[2]):
					_kasten(n, Vector3(t[0] + rng.randf_range(-0.02, 0.02), 0.03 + i * 0.31, t[1]), BUNT[int(-t[1] * 1.7 + t[0] * 2.0 + i / 3) % 7])
				_steht(m, t[0] - 0.2, t[0] + 0.2, 0.0, 0.03 + int(t[2]) * 0.31, t[1] - 0.3, t[1] + 0.3)
			_regal(m, 1.8, 6.6, LADEN_T + 0.02, 2, rng)
			_kuehler(m, x1 - 0.72, -4.4)
			_kuehler(m, x1 - 0.72, -3.4)
			_kuehler(m, x1 - 0.72, -2.4)
			n.platz("trinken", Vector3(5.2, 0.03, -2.0), 0.6)
			n.platz("kuehlschrank", Vector3(7.8, 1.0, -3.4))
		"wett":
			_tresen(m, 5.0, 8.0, -6.4, Color(0.16, 0.26, 0.2))
			for x: float in [5.05, 6.5, 7.95]:
				_k(n, x - 0.03, x + 0.03, 1.1, 2.3, -6.35, -6.29, EISEN)
			_k(n, 5.0, 8.0, 2.3, 2.36, -6.36, -6.28, EISEN)
			n.platz("verkauf", Vector3(6.4, 0.03, -7.2), 0.0)
			# Bildschirme: Rasen, Rennbahn, Zahlen
			for i in 6:
				var z := -7.2 + i * 1.12
				var unten := 1.45 + 0.02 * (i % 2)
				_k(n, x0, x0 + 0.08, unten, unten + 0.68, z, z + 1.02, Color(0.04, 0.04, 0.05))
				var f: Color = [Color(0.16, 0.5, 0.2), Color(0.1, 0.16, 0.4), Color(0.55, 0.4, 0.22)][i % 3]
				_k(n, x0 + 0.08, x0 + 0.085, unten + 0.04, unten + 0.64, z + 0.04, z + 0.98, f, Netz.GLATT, Netz.LEUCHT)
				for j in 5:
					if i % 3 == 1:
						_k(n, x0 + 0.085, x0 + 0.09, unten + 0.1 + j * 0.1, unten + 0.14 + j * 0.1, z + 0.1, z + 0.4 + 0.1 * ((j * 3) % 5), Color(0.9, 0.9, 0.8), Netz.GLATT, Netz.LEUCHT)
					else:
						_k(n, x0 + 0.085, x0 + 0.09, unten + 0.12 + 0.09 * ((j * 2) % 5), unten + 0.18 + 0.09 * ((j * 2) % 5), z + 0.14 + j * 0.16, z + 0.18 + j * 0.16, BUNT[j % 5 if j != 3 else 4], Netz.GLATT, Netz.LEUCHT)
			for t: Array in [[2.6, -2.4], [2.6, -5.0], [5.0, -3.4]]:
				n.rolle(Vector3(t[0], 0.03, t[1]), 0.28, 0.24, 0.03, EISEN, Netz.GLATT, Netz.MATT, 10)
				n.rolle(Vector3(t[0], 0.06, t[1]), 0.035, 0.035, 1.0, EISEN)
				n.rolle(Vector3(t[0], 1.06, t[1]), 0.38, 0.38, 0.04, HOLZ, Netz.GLATT, Netz.MATT, 14)
				n.rolle(Vector3(t[0] + 0.1, 1.1, t[1] + 0.05), 0.05, 0.05, 0.1, Color(0.8, 0.76, 0.66), Netz.GLATT, Netz.MATT, 7)
				n.fest_duenn(Vector3(t[0], 0.56, t[1]), Vector3(0.6, 1.12, 0.6))
			for i in 26:
				var p := Vector3(rng.randf_range(0.8, 6.4), 0.056 + 0.0006 * i, rng.randf_range(-5.8, -0.9))
				n.platte(p + Vector3(-0.05, 0, 0.09), p + Vector3(0.05, 0, 0.07), p + Vector3(0.06, 0, -0.08), p + Vector3(-0.05, 0, -0.07), [Color(0.85, 0.83, 0.76), Color(0.85, 0.7, 0.35)][i % 2], Netz.GLATT)
			n.platz("stehen", Vector3(1.7, 0.03, -3.6), -PI * 0.5)
			n.platz("reden", Vector3(3.3, 0.03, -2.4), -PI * 0.5)
			n.platz("fernseher", Vector3(0.6, 1.5, -3.6))
		"spiel":
			for reihe: Array in [[x0 + 0.32, PI * 0.5, -7.0, 6], [x1 - 0.32, -PI * 0.5, -7.0, 5], [4.0, PI * 0.5, -5.6, 4], [3.36, -PI * 0.5, -5.6, 4]]:
				for i in int(reihe[3]):
					var z: float = reihe[2] + i * 0.98
					var alt := Kram.ein(n, Vector3(reihe[0], 0.03, z), reihe[1])
					_automat(n, i + int(reihe[0] * 2.0))
					Kram.setze(n, alt)
				var a: float = reihe[2] - 0.45
				_steht(m, reihe[0] - 0.33, reihe[0] + 0.33, 0.0, 1.75, a, a + int(reihe[3]) * 0.98)
			_tresen(m, 2.6, 5.4, -7.0, Color(0.2, 0.1, 0.24))
			n.platz("sitzen", Vector3(5.1, 0.07, -4.62), -PI * 0.5)
			n.platz("stehen", Vector3(1.4, 0.03, -3.05), -PI * 0.5)
			n.platz("verkauf", Vector3(4.2, 0.03, -7.6), 0.0)
			n.platz("automaten", Vector3(3.7, 1.2, -4.2))
	return m


static func _tresen(m: Dictionary, x0: float, x1: float, z: float, farbe: Color) -> void:
	_m(m, x0, x1, 0.03, 1.02, z - 0.3, z + 0.3, farbe, Netz.BRETTER)
	_k(m.n, x0 - 0.04, x1 + 0.04, 1.02, 1.07, z - 0.34, z + 0.34, farbe.darkened(0.4))
	var x := x0 + (x1 - x0) * 0.6
	_k(m.n, x - 0.2, x + 0.2, 1.07, 1.22, z - 0.2, z + 0.16, Color(0.16, 0.16, 0.17))
	_k(m.n, x - 0.16, x + 0.16, 1.22, 1.42, z - 0.02, z + 0.02, Color(0.12, 0.12, 0.13))
	_k(m.n, x - 0.13, x + 0.13, 1.25, 1.39, z - 0.026, z - 0.02, Color(0.4, 0.75, 0.5), Netz.GLATT, Netz.LEUCHT)
	for i in 5:
		_k(m.n, x0 + 0.12 + i * 0.16, x0 + 0.24 + i * 0.16, 1.07, 1.16 + 0.04 * (i % 2), z - 0.05, z + 0.16, BUNT[(i * 2 + 1) % 7])


## was: 0 = bunte Packungen (Wand hinten), 1 = Regal links laengs, 2 = Flaschen
static func _regal(m: Dictionary, x0: float, x1: float, z: float, was: int, rng: RandomNumberGenerator) -> void:
	var n: RefCounted = m.n
	var alt: Transform3D = n.basis
	var lang := x1 - x0
	if was == 1:
		lang = 4.6
		Kram.setze(n, alt * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.14, 0, -1.2)))
		_steht(m, 0.12, 0.54, 0.0, 2.1, -5.8, -1.2)
	else:
		Kram.setze(n, alt * Transform3D(Basis(), Vector3(x0, 0, z)))
		_steht(m, x0, x1, 0.0, 2.1, z, z + 0.4)
	_k(n, 0.0, lang, 0.03, 2.1, 0.0, 0.03, Color(0.42, 0.42, 0.42))
	for i in 5:
		_k(n, 0.0, lang, 0.12 + i * 0.44, 0.15 + i * 0.44, 0.03, 0.4, Color(0.66, 0.66, 0.64))
	for x: float in [0.0, lang * 0.5, lang]:
		_k(n, x - 0.02, x + 0.02, 0.03, 2.1, 0.03, 0.4, Color(0.55, 0.55, 0.55))
	for i in 4:
		var x := 0.08
		while x < lang - 0.2:
			var b := rng.randf_range(0.14, 0.34)
			var f: Color = BUNT[rng.randi() % 7].darkened(rng.randf() * 0.25)
			if was == 2:
				b = 0.13
				if rng.randf() < 0.85:
					n.rolle(Vector3(x + 0.06, 0.15 + i * 0.44, 0.24), 0.04, 0.035, 0.2, [Color(0.1, 0.3, 0.14), Color(0.36, 0.2, 0.08), Color(0.62, 0.64, 0.66)][(i + int(x)) % 3], Netz.GLATT, Netz.LACK, 5)
					n.rolle(Vector3(x + 0.06, 0.35 + i * 0.44, 0.24), 0.015, 0.015, 0.08, f, Netz.GLATT, Netz.MATT, 4)
			elif rng.randf() < 0.85:
				_k(n, x, x + b - 0.02, 0.15 + i * 0.44, 0.15 + i * 0.44 + rng.randf_range(0.12, 0.34), 0.1, 0.36, f)
			x += b
	Kram.setze(n, alt)


## Getraenke-Kuehlschrank an der rechten Wand, leuchtet innen
static func _kuehler(m: Dictionary, x: float, z: float) -> void:
	var n: RefCounted = m.n
	_steht(m, x, x + 0.7, 0.0, 2.05, z - 0.46, z + 0.46)
	_k(n, x + 0.1, x + 0.7, 0.03, 2.05, z - 0.45, z + 0.45, Color(0.7, 0.12, 0.1), Netz.GLATT, Netz.LACK)
	_k(n, x + 0.08, x + 0.1, 0.2, 1.75, z - 0.4, z + 0.4, Color(0.75, 0.88, 0.95), Netz.GLATT, Netz.LEUCHT)
	for r in 4:
		for i in 6:
			_k(n, x + 0.03, x + 0.08, 0.24 + r * 0.39, 0.48 + r * 0.39, z - 0.37 + i * 0.13, z - 0.29 + i * 0.13, BUNT[(r * 2 + i / 2) % 7])
	for s: float in [-0.43, 0.4]:
		_k(n, x, x + 0.1, 0.15, 1.8, z + s, z + s + 0.03, EISEN)


static func _kasten(n: RefCounted, p: Vector3, farbe: Color) -> void:
	_k(n, p.x - 0.19, p.x + 0.19, p.y, p.y + 0.28, p.z - 0.27, p.z + 0.27, farbe.darkened(0.15))
	_k(n, p.x - 0.12, p.x + 0.12, p.y + 0.17, p.y + 0.23, p.z - 0.275, p.z + 0.275, farbe.darkened(0.6))
	for i in 6:
		n.rolle(p + Vector3(-0.1 + (i % 2) * 0.2, 0.26, -0.17 + (i / 2) * 0.17), 0.035, 0.03, 0.045, Color(0.12, 0.14, 0.1), Netz.GLATT, Netz.LACK, 5)


## Spielautomat, Blick nach +z, mit Hocker
static func _automat(n: RefCounted, nr: int) -> void:
	var f: Color = BUNT[absi(nr * 3) % 7]
	_k(n, -0.33, 0.33, 0.0, 0.75, -0.3, 0.26, Color(0.12, 0.1, 0.14))
	_k(n, -0.33, 0.33, 0.75, 1.75, -0.3, 0.05, Color(0.12, 0.1, 0.14))
	_k(n, -0.28, 0.28, 0.98, 1.38, 0.05, 0.06, Color(0.95, 0.88, 0.7), Netz.GLATT, Netz.LEUCHT)
	for i in 3:
		for j in 3:
			_k(n, -0.23 + i * 0.17, -0.11 + i * 0.17, 1.01 + j * 0.12, 1.1 + j * 0.12, 0.06, 0.068, BUNT[absi(nr + i * 2 + j * 3) % 7], Netz.GLATT, Netz.LEUCHT)
	_k(n, -0.3, 0.3, 1.44, 1.7, 0.05, 0.07, f, Netz.GLATT, Netz.LEUCHT)
	_k(n, -0.3, 0.3, 0.75, 0.79, 0.05, 0.25, Color(0.4, 0.4, 0.42), Netz.GLATT, Netz.METALL)
	for i in 4:
		n.rolle(Vector3(-0.18 + i * 0.12, 0.79, 0.16), 0.03, 0.03, 0.015, BUNT[(i * 2) % 7], Netz.GLATT, Netz.LEUCHT, 7)
	n.rolle(Vector3(0, 0, 0.72), 0.17, 0.15, 0.03, EISEN, Netz.GLATT, Netz.MATT, 8)
	n.rolle(Vector3(0, 0.03, 0.72), 0.03, 0.03, 0.4, EISEN)
	n.rolle(Vector3(0, 0.43, 0.72), 0.17, 0.17, 0.06, Color(0.5, 0.1, 0.12), Netz.STOFF, Netz.MATT, 10)


# ---------------------------------------------------------------- Alles zusammen (gebacken/innen.bin)

static func alle() -> Dictionary:
	var aus := {}
	for s in STILE:
		aus["treppe_%d" % s] = treppe(s, false)
		aus["dach_%d" % s] = treppe(s, true)
		for i in STUFEN.size():
			aus["eingang_%d_%d" % [s, i]] = eingang(s, STUFEN[i])
	for i in 12:
		aus["schmutz_%d" % i] = schmutz(i)
	for i in 18:
		aus["nummer_%d" % i] = nummer(i)
	aus.blatt_haus = blatt("haus")
	aus.blatt_dach = blatt("dach")
	aus.blatt_laden = blatt("laden")
	for a: String in LAEDEN:
		aus["laden_" + a] = laden(a)
	for i in 4:
		aus["blatt_wohnung_%d" % i] = blatt("wohnung", i)
	for i in RAEUME.size():
		aus["wohnung_%d" % i] = wohnung(i)
		for s: int in [-1, 1]:
			var w := worte(i, s)
			if not w.is_empty():
				aus["worte_%d_%d" % [i, s]] = w
	aus.merge(load("res://stadt/villa_innen.gd").alle())
	aus.merge(load("res://stadt/laden_innen.gd").alle())
	return aus
