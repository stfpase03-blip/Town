extends RefCounted
## Ein altes Haus. Koordinaten: x = 0..w an der Gasse entlang, z = 0 Hausfront, negativ = nach hinten.

const Netz := preload("res://bau/netz.gd")
const Schrift := preload("res://bau/schrift.gd")
const Baum := preload("res://stadt/baum.gd")
const Hof := preload("res://stadt/althof.gd")

const FARBEN := ["#e6d3a3", "#d99a6c", "#c9705a", "#a9bfa0", "#f0e6d2", "#9db4c4", "#e0b64f", "#d8a7a0", "#c8b89a", "#b9c7a8"]
const HOLZ := ["#4a2f1f", "#3a2a22", "#5e3a24", "#2e3a34"]
const DACH := ["#a24a30", "#8f3f2b", "#b3583a", "#7a3a2c", "#6a4438"]
const LADEN := ["#35604a", "#7c2f2a", "#33506e", "#6b4a2a", "#8a8f86"]
const NAMEN := ["BÄCKER", "SCHMIED", "KERZEN", "GASTHAUS", "KRÄUTER", "TÖPFER", "KÄSE", "WEIN", "HUTMACHER", "TEESTUBE", "UHRMACHER", "SEIFEN", "BÜCHER", "WOLLE"]
const STEIN := Color(0.62, 0.57, 0.49)
const WEISS := Color(0.93, 0.9, 0.83)
const EISEN := Color(0.11, 0.12, 0.12)
const EG := 3.1
const STOCK := 2.75


static func _k(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	n.kiste(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0), farbe, schicht, art, 0.0)


## Rechteck an einer Wand (Blick nach +z)
static func _p(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	n.platte(Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z), farbe, schicht, art)


## Leiste an einer Wand: nur die Seiten, die man sieht (vorn, oben, unten; enden = auch links und rechts)
static func _l(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, enden := false, unten := true) -> void:
	_p(n, x0, x1, y0, y1, z1, farbe, schicht)
	n.platte(Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(x0, y1, z0), farbe, schicht)
	if unten:
		n.platte(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), farbe, schicht)
	if enden:
		n.platte(Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), farbe, schicht)
		n.platte(Vector3(x1, y0, z1), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), farbe, schicht)


## Flache Schrift (viel weniger Dreiecke als bau/schrift.gd)
static func _schrift(n: RefCounted, p: Vector3, text: String, h: float, farbe: Color) -> void:
	var e := h / 6.0
	var x := p.x - Schrift.breite(text, h) * 0.5
	for b in text:
		var nr := 0
		for zug: String in Schrift.Z.get(b, []):
			var t := zug.split(" ", false)
			for i in range(0, t.size() - 3, 2):
				# jeder Strich eine Spur weiter vorn, damit nichts flimmert
				nr += 1
				_balken(n, Vector2(x + float(t[i]) * e, p.y + float(t[i + 1]) * e - h * 0.5), Vector2(x + float(t[i + 2]) * e, p.y + float(t[i + 3]) * e - h * 0.5), p.z + 0.002 * nr, farbe, h * 0.06)
		x += h * 0.82


## Balken auf der Wand von a nach b, d = halbe Dicke
static func _balken(n: RefCounted, a: Vector2, b: Vector2, z: float, farbe: Color, d := 0.09) -> void:
	var q := (b - a).normalized().orthogonal() * d
	n.platte(Vector3(a.x + q.x, a.y + q.y, z), Vector3(b.x + q.x, b.y + q.y, z), Vector3(b.x - q.x, b.y - q.y, z), Vector3(a.x - q.x, a.y - q.y, z), farbe, Netz.BRETTER)


static func fenster(n: RefCounted, x: float, y: float, z: float, b: float, h: float, rahmen: Color, laden: Variant, rng: RandomNumberGenerator, blumen := 0.3) -> void:
	_p(n, x - b * 0.5 - 0.09, x + b * 0.5 + 0.09, y - 0.09, y + h + 0.09, z + 0.075, rahmen)
	var glas := Color(0.13, 0.2, 0.26).lerp(Color(0.75, 0.6, 0.35), 0.5 if rng.randf() < 0.2 else 0.0)
	_p(n, x - b * 0.5, x + b * 0.5, y, y + h, z + 0.11, glas, Netz.GLATT, Netz.METALL)
	n.merke_scheibe(x - b * 0.5, x + b * 0.5, y, y + h, z + 0.11)
	var k: RefCounted = n.fuer_klein()
	_p(k, x - 0.03, x + 0.03, y, y + h, z + 0.145, rahmen)
	_p(k, x - b * 0.5, x + b * 0.5, y + h * 0.62 - 0.03, y + h * 0.62 + 0.03, z + 0.145, rahmen)
	if laden != null:
		for s in [-1.0, 1.0]:
			var m: float = x + s * (b * 0.75 + 0.12)
			_p(k, m - b * 0.25, m + b * 0.25, y - 0.05, y + h + 0.05, z + 0.07, laden, Netz.BRETTER)
	if rng.randf() < blumen:
		_l(k, x - b * 0.5 - 0.05, x + b * 0.5 + 0.05, y - 0.3, y - 0.08, z, z + 0.3, Color(0.42, 0.27, 0.16), Netz.BRETTER, true)
		var f := Color.from_hsv([0.0, 0.93, 0.13, 0.78][rng.randi() % 4], 0.7, 0.9)
		for i in 5:
			var bx := x - b * 0.42 + b * 0.21 * i
			_l(k, bx - 0.09, bx + 0.09, y - 0.1, y + 0.06 + 0.01 * i, z + 0.14, z + 0.23 + 0.01 * i, Color(0.2, 0.42, 0.16) if i % 2 else f, Netz.GLATT, false, false)
	else:
		_l(k, x - b * 0.5 - 0.14, x + b * 0.5 + 0.14, y - 0.17, y - 0.08, z, z + 0.2, rahmen)


## ecke: die linke Seite steht frei an der Quergasse. haupt: Hauptgasse, hier sind Laeden.
## eng: so viel der Rueckseite (vom linken Rand) liegt in der Hofecke, dort steht nichts davor.
static func baue(n: RefCounted, w: float, D: float, farbe: Color, ecke: bool, haupt: bool, rng: RandomNumberGenerator, eng := 0.0) -> void:
	var fach := rng.randf() < 0.55
	var stein := not fach and rng.randf() < 0.2
	if fach:
		farbe = farbe.lerp(WEISS, 0.55)
	if stein:
		farbe = STEIN.lightened(0.1)
	var wand: int = Netz.STEINE if stein else Netz.PUTZ
	var stock := 1 + rng.randi() % 2 + (1 if haupt and rng.randf() < 0.5 else 0)
	var kragen := rng.randf_range(0.22, 0.34) if fach else 0.0
	var holz := Color.html(HOLZ[rng.randi() % HOLZ.size()])
	var laden: Variant = null
	if not fach or rng.randf() < 0.3:
		laden = Color.html(LADEN[rng.randi() % LADEN.size()])
	var rahmen := WEISS if not stein else Color(0.35, 0.28, 0.22)
	var dach := Color.html(DACH[rng.randi() % DACH.size()])
	var trauf := EG + stock * STOCK
	var vorn := kragen * stock
	var k: RefCounted = n.fuer_klein()

	# ---- Waende
	_p(n, 0, w, 0, EG, 0.0, farbe if not fach else farbe.darkened(0.06), wand)
	n.fest_kiste(Vector3(w * 0.5, trauf * 0.5, -D * 0.5), Vector3(w, trauf, D))
	for e in stock:
		var y := EG + e * STOCK
		var z := kragen * (e + 1)
		_p(n, 0, w, y, y + STOCK, z, farbe, wand)
		if fach:
			for x in [0.0, w]:
				var nach := -1.0 if x == 0.0 else 1.0
				var a := Vector3(x, y, z if nach > 0.0 else -0.01)
				var b := Vector3(x, y, -0.01 if nach > 0.0 else z)
				n.platte(a, b, b + Vector3.UP * STOCK, a + Vector3.UP * STOCK, farbe, wand)
			# Unterseite und Balkenkopf der Auskragung
			n.platte(Vector3(0, y, z - kragen), Vector3(w, y, z - kragen), Vector3(w, y, z), Vector3(0, y, z), holz, Netz.BRETTER)
			_l(n, 0.02, w - 0.02, y - 0.16, y + 0.1, z - kragen, z + 0.1, holz, Netz.BRETTER)
			n.fest_kiste(Vector3(w * 0.5, y + STOCK * 0.5, z * 0.5), Vector3(w, STOCK, z))
	n.platte(Vector3(0, 0, -D), Vector3(0, 0, 0), Vector3(0, trauf, 0), Vector3(0, trauf, -D), farbe.darkened(0.05), wand)
	n.platte(Vector3(w, 0, 0), Vector3(w, 0, -D), Vector3(w, trauf, -D), Vector3(w, trauf, 0), farbe.darkened(0.05), wand)
	n.platte(Vector3(w, 0, -D), Vector3(0, 0, -D), Vector3(0, trauf, -D), Vector3(w, trauf, -D), farbe.darkened(0.08), wand)
	if not stein:
		_l(n, 0.02, w - 0.02, 0.0, 0.55, 0.0, 0.07, STEIN.darkened(0.15), Netz.STEINE, false, false)
	if not fach:
		_l(n, 0.02, w - 0.02, EG - 0.12, EG + 0.08, 0.0, 0.1, STEIN.lightened(0.15), Netz.BETON)
		_l(n, 0.02, w - 0.02, trauf - 0.2, trauf - 0.02, 0.0, 0.16, STEIN.lightened(0.15), Netz.BETON)

	# ---- Fenster und Balken der oberen Stockwerke
	var zahl := maxi(2, int(w / (2.3 if laden != null else 1.9)))
	var feld := w / zahl
	var fb := 0.95 if fach else 1.0
	for e in stock:
		var y := EG + e * STOCK
		var z := kragen * (e + 1)
		for i in zahl:
			fenster(n, feld * (i + 0.5), y + 0.85, z, fb, 1.35, rahmen if not fach else WEISS, laden, rng)
		if fach:
			_fachwerk(n, w, y, z, zahl, holz, rng)
	# Rueckseite zum Hof und freie Seite zur Quergasse
	var alt: Transform3D = n.basis
	var alt_k: Transform3D = k.basis
	var seiten := [[Vector3(w, 0, -D), PI, w]]
	if ecke:
		seiten.append([Vector3(0, 0, -D), -PI * 0.5, D])
	for s in seiten:
		var t := Transform3D(Basis(Vector3.UP, s[1]), s[0])
		n.basis = alt * t
		k.basis = alt_k * t
		var z2 := maxi(2, int(s[2] / 2.8))
		if s[1] == PI:
			# eigener Zufall, damit die Strassenseite bleibt, wie sie ist
			var r := RandomNumberGenerator.new()
			r.seed = hash(Vector2i(n.basis.origin.x * 10.0, n.basis.origin.z * 10.0))
			Hof.rueckseite(n, w, stock, {"holz": holz, "laden": laden, "rahmen": rahmen, "fach": fach, "stein": stein, "ecke": ecke, "frei": w - eng}, r)
			continue
		for e in stock + 1:
			var y := 1.0 if e == 0 else EG + (e - 1) * STOCK + 0.85
			for i in z2:
				fenster(n, s[2] / z2 * (i + 0.5), y, 0.0, 0.9, 1.25, rahmen, laden, rng, 0.25)
			if e > 0 and fach:
				_fachwerk(n, s[2], EG + (e - 1) * STOCK, 0.0, z2, holz, rng)
		if not stein:
			_l(n, 0.02, s[2] - 0.02, 0.0, 0.55, 0.0, 0.07, STEIN.darkened(0.15), Netz.STEINE, true, false)
	n.basis = alt
	k.basis = alt_k

	_dach(n, w, D, trauf, vorn, dach, farbe, wand, fach, holz, rahmen, rng)
	_unten(n, w, farbe, holz, haupt, stein, rng)


static func _fachwerk(n: RefCounted, w: float, y: float, z: float, zahl: int, holz: Color, rng: RandomNumberGenerator) -> void:
	var feld := w / zahl
	for v in [0.17, 0.72, STOCK - 0.12]:
		_balken(n, Vector2(0.02, y + v), Vector2(w - 0.02, y + v), z + 0.05, holz, 0.1 if v > 1.0 else 0.08)
	for i in zahl + 1:
		var x := clampf(i * feld, 0.11, w - 0.11)
		_balken(n, Vector2(x, y + 0.1), Vector2(x, y + STOCK), z + 0.042, holz, 0.1)
	var k: RefCounted = n.fuer_klein()
	# Streben unter den Fenstern: Kreuz, Raute oder schraeg
	var art := rng.randi() % 3
	for i in zahl:
		var a := i * feld + 0.15
		var b := (i + 1) * feld - 0.15
		if art == 0 or art == 2 and i % 2 == 0:
			_balken(k, Vector2(a, y + 0.2), Vector2(b, y + 0.7), z + 0.034, holz, 0.06)
		if art == 0 or art == 2 and i % 2 == 1:
			_balken(k, Vector2(b, y + 0.2), Vector2(a, y + 0.7), z + 0.034, holz, 0.06)
	if art != 0:
		# lange Streben aussen
		_balken(k, Vector2(0.15, y + 0.75), Vector2(feld * 0.24, y + STOCK - 0.2), z + 0.034, holz, 0.07)
		_balken(k, Vector2(w - 0.15, y + 0.75), Vector2(w - feld * 0.24, y + STOCK - 0.2), z + 0.034, holz, 0.07)


static func _dach(n: RefCounted, w: float, D: float, trauf: float, vorn: float, dach: Color, farbe: Color, wand: int, fach: bool, holz: Color, rahmen: Color, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	var u := 0.4
	if rng.randf() < 0.6:
		# Giebel zur Gasse
		var first := trauf + w * rng.randf_range(0.55, 0.68)
		var m := w * 0.5
		var zv := vorn + u
		var zh := -D - 0.2
		var lv := Vector3(0, trauf - 0.1, zv)
		var lh := Vector3(0, trauf - 0.1, zh)
		var rv := Vector3(w, trauf - 0.1, zv)
		var rh := Vector3(w, trauf - 0.1, zh)
		var fv := Vector3(m, first, zv)
		var fh := Vector3(m, first, zh)
		n.platte(lh, lv, fv, fh, dach, Netz.DACH)
		n.platte(rv, rh, fh, fv, dach, Netz.DACH)
		n.fest_dach([lv, lh, rv, rh, fv, fh])
		# Unterseite des Ueberstands
		var tiefer := Vector3(0, -0.06, 0)
		var zur := Vector3(0, 0, -u - 0.05)
		n.platte(lv + tiefer, lv + zur + tiefer, fv + zur + tiefer, fv + tiefer, holz, Netz.BRETTER)
		n.platte(rv + zur + tiefer, rv + tiefer, fv + tiefer, fv + zur + tiefer, holz, Netz.BRETTER)
		for q in [[vorn, false], [-D, true]]:
			var a := Vector3(0, trauf, q[0])
			var b := Vector3(w, trauf, q[0])
			var c := Vector3(m, first - 0.1, q[0])
			if q[1]:
				n.platte(b, a, c, c, farbe.darkened(0.08), wand)
			else:
				n.platte(a, b, c, c, farbe, wand)
		for p in [[lv, fv], [fv, rv]]:
			k.schlauch([p[0], p[1]], 0.1, holz if fach else WEISS, Netz.MATT, 4)
		var hoch := first - trauf
		fenster(n, m, trauf + hoch * 0.2, vorn, 0.85, 1.15, WEISS, null, rng, 0.0)
		if fach:
			_balken(n, Vector2(w * 0.09, trauf + hoch * 0.13), Vector2(w * 0.91, trauf + hoch * 0.13), vorn + 0.05, holz)
			var y2 := trauf + hoch * 0.2 + 1.35
			var halb := maxf(0.2, (1.0 - (y2 - trauf) / hoch) * m - 0.12)
			_balken(n, Vector2(m - halb, y2), Vector2(m + halb, y2), vorn + 0.05, holz)
			_balken(n, Vector2(m, y2), Vector2(m, first - 0.35), vorn + 0.042, holz)
			for s in [-1.0, 1.0]:
				var x: float = m + s * m * 0.45
				_balken(n, Vector2(x, trauf + 0.05), Vector2(x, trauf + hoch * 0.5), vorn + 0.042, holz)
				_balken(n, Vector2(m + s * m * 0.8, trauf + 0.08), Vector2(x, trauf + hoch * 0.46), vorn + 0.034, holz, 0.07)
		elif rng.randf() < 0.5:
			n.rolle(Vector3(m, trauf + hoch * 0.72, vorn + 0.02), 0.28, 0.28, 0.07, WEISS, Netz.GLATT, Netz.MATT, 10, Basis(Vector3.RIGHT, PI * 0.5))
		# hinten: kleines Dachfenster und Balken
		var hz := -D - 0.05
		var hy := trauf + hoch * 0.22
		if fach:
			for v in [trauf + hoch * 0.12, hy + 1.12]:
				var hb: float = (1.0 - (v - trauf) / hoch) * m - 0.2
				n.platte(Vector3(m + hb, v - 0.09, hz), Vector3(m - hb, v - 0.09, hz), Vector3(m - hb, v + 0.09, hz), Vector3(m + hb, v + 0.09, hz), holz, Netz.BRETTER)
		n.platte(Vector3(m + 0.46, hy - 0.08, hz - 0.03), Vector3(m - 0.46, hy - 0.08, hz - 0.03), Vector3(m - 0.46, hy + 0.98, hz - 0.03), Vector3(m + 0.46, hy + 0.98, hz - 0.03), rahmen)
		n.platte(Vector3(m + 0.38, hy, hz - 0.065), Vector3(m - 0.38, hy, hz - 0.065), Vector3(m - 0.38, hy + 0.9, hz - 0.065), Vector3(m + 0.38, hy + 0.9, hz - 0.065), Color(0.13, 0.2, 0.26), Netz.GLATT, Netz.METALL)
		k.platte(Vector3(m + 0.03, hy, hz - 0.1), Vector3(m - 0.03, hy, hz - 0.1), Vector3(m - 0.03, hy + 0.9, hz - 0.1), Vector3(m + 0.03, hy + 0.9, hz - 0.1), rahmen)
		# Schornstein
		_k(n, w * 0.72, w * 0.72 + 0.6, trauf + 0.3, first + 0.5, -D * 0.6, -D * 0.6 + 0.6, Color(0.5, 0.27, 0.2), Netz.ZIEGEL)
		n.fest_kiste(Vector3(w * 0.72 + 0.3, (trauf + first) * 0.5 + 0.4, -D * 0.6 + 0.3), Vector3(0.6, first - trauf + 0.2, 0.6))
	else:
		# Traufe zur Gasse, mit Gauben
		var first := trauf + D * rng.randf_range(0.48, 0.58)
		var zv := vorn + u
		var zh := -D - u
		var zm := (vorn - D) * 0.5
		var y0 := trauf - 0.12
		var a := Vector3(0, y0, zv)
		var b := Vector3(w, y0, zv)
		var c := Vector3(w, y0, zh)
		var d := Vector3(0, y0, zh)
		var fl := Vector3(0, first, zm)
		var fr := Vector3(w, first, zm)
		n.platte(a, b, fr, fl, dach, Netz.DACH)
		n.platte(c, d, fl, fr, dach, Netz.DACH)
		n.fest_dach([a, b, c, d, fl, fr])
		# Seitendreiecke: genau ueber der Hauswand (nicht davor, das wuerde flimmern)
		var ein := Vector3(0, 0.12, 0.12 * (zv - zm) / (first - y0))
		var ein_v := Vector3(0, ein.y, -ein.z)
		n.platte(d + ein, a + ein_v, fl, fl, farbe.darkened(0.05), wand)
		n.platte(b + ein_v, c + ein, fr, fr, farbe.darkened(0.05), wand)
		_k(n, 0.02, w - 0.02, trauf - 0.24, trauf - 0.12, vorn - 0.05, zv + 0.06, holz, Netz.BRETTER)
		var zahl := maxi(1, int(w / 3.4))
		var steig := (first - y0) / (zv - zm)
		for i in zahl:
			var x := w / zahl * (i + 0.5)
			var gz := zv - 1.1
			var gy := y0 + 1.1 * steig
			var tief := 1.9 / steig + 0.3
			# Gaube: Kasten mit kleinem Satteldach
			for s in [-1.0, 1.0]:
				var gx: float = x + s * 0.7
				var v0 := Vector3(gx, gy - 0.2, gz)
				var h0 := Vector3(gx, gy + 1.45, gz - tief)
				if s > 0.0:
					n.platte(v0, h0, h0, Vector3(gx, gy + 1.45, gz), farbe, wand)
				else:
					n.platte(h0, v0, Vector3(gx, gy + 1.45, gz), h0, farbe, wand)
			_p(n, x - 0.7, x + 0.7, gy - 0.2, gy + 1.45, gz, farbe, wand)
			fenster(n, x, gy + 0.2, gz, 0.8, 1.05, WEISS, null, rng, 0.0)
			var gv := Vector3(x, gy + 2.1, gz + 0.25)
			var gh := Vector3(x, gy + 2.1, gz - tief - 0.5)
			for s in [-1.0, 1.0]:
				var ev := Vector3(x + s * 0.9, gy + 1.38, gz + 0.25)
				var eh := Vector3(x + s * 0.9, gy + 1.38, gz - tief)
				if s > 0.0:
					n.platte(ev, eh, gh, gv, dach, Netz.DACH)
				else:
					n.platte(eh, ev, gv, gh, dach, Netz.DACH)
			n.platte(Vector3(x - 0.75, gy + 1.42, gz + 0.02), Vector3(x + 0.75, gy + 1.42, gz + 0.02), Vector3(x, gy + 2.05, gz + 0.02), Vector3(x, gy + 2.05, gz + 0.02), farbe, wand)
			n.fest_dach([Vector3(x - 0.7, gy - 0.2, gz), Vector3(x + 0.7, gy - 0.2, gz), Vector3(x - 0.9, gy + 1.38, gz + 0.25), Vector3(x + 0.9, gy + 1.38, gz + 0.25),
					Vector3(x - 0.9, gy + 1.38, gz - tief), Vector3(x + 0.9, gy + 1.38, gz - tief), gv, gh])
		_k(n, w * 0.2, w * 0.2 + 0.65, trauf + 1.0, first + 0.8, zm - 0.9, zm - 0.3, Color(0.5, 0.27, 0.2), Netz.ZIEGEL)
		n.fest_kiste(Vector3(w * 0.2 + 0.325, (trauf + first) * 0.5 + 0.9, zm - 0.6), Vector3(0.65, first - trauf - 0.2, 0.6))


## Erdgeschoss: Tuer, Laden oder Fenster, Zunftschild, Laterne, Dinge vor dem Haus.
static func _unten(n: RefCounted, w: float, farbe: Color, holz: Color, haupt: bool, stein: bool, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	var links := rng.randf() < 0.5
	var tx := 1.25 if links else w - 1.25
	var tuer := Color.html(["#3f5a44", "#6b2f28", "#2f4a63", "#5a3d24", "#8a6a2f"][rng.randi() % 5])
	# steinerner Rahmen aus drei Teilen, dahinter die Tuer
	for s in [-1.0, 1.0]:
		_l(k, tx + s * 0.62 - 0.1, tx + s * 0.62 + 0.1, 0.0, 2.23, 0.0, 0.14, STEIN, Netz.BETON, true, false)
	_l(k, tx - 0.74, tx + 0.74, 2.22, 2.45, 0.0, 0.16, STEIN, Netz.BETON, true)
	_p(n, tx - 0.55, tx + 0.55, 0.05, 2.25, 0.09, tuer, Netz.BRETTER)
	_p(k, tx + 0.36, tx + 0.44, 1.02, 1.1, 0.13, Color(0.8, 0.65, 0.3), Netz.GLATT, Netz.METALL)
	_l(k, tx - 0.85, tx + 0.85, 0.0, 0.14, 0.0, 0.55, STEIN.darkened(0.1), Netz.STEINE, true, false)
	var x0 := 2.3 if links else 0.6
	var x1 := w - 0.6 if links else w - 2.3
	if haupt and rng.randf() < 0.75 or rng.randf() < 0.18:
		# Laden: Schaufenster in Holz, Name darueber, Markise oder Schild
		var f := Color.html(LADEN[rng.randi() % LADEN.size()])
		n.scheibe(x0, x1, 0.75, 2.25, 0.1, rng.randf())
		for x in [x0, x1 - 0.1]:
			_l(k, x, x + 0.1, 0.72, 2.27, 0.0, 0.18, f, Netz.BRETTER, true, false)
		_l(k, x0, x1, 0.55, 0.72, 0.0, 0.2, f, Netz.BRETTER, true)
		_l(n, x0, x1, 2.27, 2.75, 0.0, 0.2, f, Netz.BRETTER, true)
		var name: String = NAMEN[rng.randi() % NAMEN.size()]
		var h := minf(0.3, (x1 - x0 - 0.3) / (name.length() * 0.82))
		_schrift(k, Vector3((x0 + x1) * 0.5, 2.51, 0.235), name, h, Color(0.95, 0.85, 0.6))
		# Zunftschild quer zur Gasse
		var sx := x0 + 0.2 if links else x1 - 0.2
		k.schlauch([Vector3(sx, 3.25, 0.05), Vector3(sx, 3.25, 1.15)], 0.025, EISEN, Netz.METALL, 4)
		k.schlauch([Vector3(sx, 2.9, 0.05), Vector3(sx, 3.25, 0.75)], 0.018, EISEN, Netz.METALL, 4)
		_k(k, sx - 0.03, sx + 0.03, 2.45, 3.15, 0.5, 1.1, f)
		k.rolle(Vector3(sx + 0.09, 2.8, 0.8), 0.2, 0.2, 0.18, Color(0.85, 0.65, 0.25), Netz.GLATT, Netz.METALL, 8, Basis(Vector3.BACK, -PI * 0.5))
	else:
		var zahl := maxi(1, int((x1 - x0) / 2.0))
		for i in zahl:
			fenster(n, x0 + (x1 - x0) / zahl * (i + 0.5), 1.0, 0.0, 0.95, 1.2, WEISS, null if stein else tuer, rng, 0.45)
	# Wandlaterne neben der Tuer
	if rng.randf() < 0.5:
		var lx := tx + (0.95 if links else -0.95)
		k.schlauch([Vector3(lx, 2.75, 0.0), Vector3(lx, 2.85, 0.4)], 0.025, EISEN, Netz.METALL, 4)
		k.rolle(Vector3(lx, 2.42, 0.4), 0.09, 0.14, 0.3, Color(1.0, 0.85, 0.55), Netz.GLATT, Netz.LEUCHT, 6)
		k.rolle(Vector3(lx, 2.72, 0.4), 0.18, 0.03, 0.13, EISEN, Netz.GLATT, Netz.METALL, 6)
	# vor dem Haus
	var px := (x0 + x1) * 0.5 + rng.randf_range(-0.8, 0.8)
	match rng.randi() % 6:
		0:
			for i in 2:
				fass(n, Vector3(px + i * 0.75, 0, 0.55))
		1:
			n.ding("kiste", Vector3(px, 0.35, 0.65), rng.randf_range(-0.2, 0.2))
			if rng.randf() < 0.5:
				n.ding("kiste", Vector3(px + 0.8, 0.35, 0.6), rng.randf_range(-0.2, 0.2))
		2, 3:
			for i in 3:
				var bx := px - 0.9 + i * 0.9
				k.rolle(Vector3(bx, 0, 0.5), 0.17, 0.25, 0.4, Color(0.7, 0.38, 0.24), Netz.GLATT, Netz.MATT, 8)
				Baum.busch(n, Vector3(bx, 0.32, 0.5), rng.randf_range(0.28, 0.42), rng)
			n.fest_duenn(Vector3(px, 0.35, 0.5), Vector3(2.3, 0.7, 0.45))
		4:
			# Sitzbank an der Wand
			_k(k, px - 0.8, px + 0.8, 0.4, 0.48, 0.3, 0.72, holz, Netz.BRETTER)
			for s in [-0.65, 0.65]:
				_k(k, px + s - 0.05, px + s + 0.05, 0.0, 0.4, 0.34, 0.68, holz, Netz.BRETTER)
			n.fest_duenn(Vector3(px, 0.25, 0.5), Vector3(1.6, 0.5, 0.45))


static func fass(n: RefCounted, p: Vector3) -> void:
	var holz := Color(0.5, 0.34, 0.2)
	var k: RefCounted = n.fuer_klein()
	k.rolle(p, 0.26, 0.33, 0.45, holz, Netz.BRETTER, Netz.MATT, 8, Basis(), false)
	k.rolle(p + Vector3(0, 0.45, 0), 0.33, 0.26, 0.45, holz, Netz.BRETTER, Netz.MATT, 8)
	for y in [0.16, 0.68]:
		k.rolle(p + Vector3(0, y, 0), 0.335, 0.335, 0.06, EISEN, Netz.GLATT, Netz.METALL, 8, Basis(), false)
	n.fest_duenn(p + Vector3(0, 0.45, 0), Vector3(0.6, 0.9, 0.6))


## Schmaler Durchgang in den Hof, oben zugebaut.
static func durchgang(n: RefCounted, w: float, D: float, rng: RandomNumberGenerator) -> void:
	var farbe := Color.html(FARBEN[rng.randi() % FARBEN.size()]).lerp(WEISS, 0.3)
	var y0 := 3.6
	var y1 := 6.6
	_p(n, 0, w, y0, y1, -0.35, farbe, Netz.PUTZ)
	n.platte(Vector3(w, y0, -D + 0.3), Vector3(0, y0, -D + 0.3), Vector3(0, y1, -D + 0.3), Vector3(w, y1, -D + 0.3), farbe, Netz.PUTZ)
	n.platte(Vector3(0, y0, -D + 0.3), Vector3(w, y0, -D + 0.3), Vector3(w, y0, -0.35), Vector3(0, y0, -0.35), Color(0.3, 0.21, 0.15), Netz.BRETTER)
	n.platte(Vector3(0, y1, -0.1), Vector3(w, y1, -0.1), Vector3(w, y1 + 1.6, -D * 0.5), Vector3(0, y1 + 1.6, -D * 0.5), Color.html(DACH[0]), Netz.DACH)
	n.platte(Vector3(w, y1, -D), Vector3(0, y1, -D), Vector3(0, y1 + 1.6, -D * 0.5), Vector3(w, y1 + 1.6, -D * 0.5), Color.html(DACH[0]), Netz.DACH)
	n.fest_kiste(Vector3(w * 0.5, (y0 + y1) * 0.5, -D * 0.5), Vector3(w, y1 - y0, D - 0.6))
	n.fest_dach([Vector3(0, y1, -0.1), Vector3(w, y1, -0.1), Vector3(0, y1, -D), Vector3(w, y1, -D), Vector3(0, y1 + 1.6, -D * 0.5), Vector3(w, y1 + 1.6, -D * 0.5)])
	_k(n, 0.0, w, y0 - 0.18, y0 + 0.06, -0.45, -0.22, Color(0.3, 0.21, 0.15), Netz.BRETTER)
	fenster(n, w * 0.5, y0 + 0.9, -0.35, 0.95, 1.3, WEISS, null, rng, 0.6)


## Zimmer quer ueber die Gasse (g = Breite der Gasse), man geht darunter durch.
static func brueckenhaus(n: RefCounted, x: float, g: float, rng: RandomNumberGenerator) -> void:
	var farbe := Color.html(FARBEN[rng.randi() % FARBEN.size()]).lerp(WEISS, 0.5)
	var holz := Color.html(HOLZ[rng.randi() % HOLZ.size()])
	var alt: Transform3D = n.basis
	# gedreht: x quer ueber die Gasse, z entlang
	var t := alt * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, 0, g + 1.6))
	n.basis = t
	n.klein.basis = t
	var L := g + 3.2
	var b := 1.7
	var y0 := 4.3
	var y1 := y0 + STOCK
	_p(n, 0, L, y0, y1, b, farbe, Netz.PUTZ)
	n.platte(Vector3(L, y0, -b), Vector3(0, y0, -b), Vector3(0, y1, -b), Vector3(L, y1, -b), farbe, Netz.PUTZ)
	n.platte(Vector3(0, y0, -b), Vector3(L, y0, -b), Vector3(L, y0, b), Vector3(0, y0, b), holz, Netz.BRETTER)
	for s in [-1.0, 1.0]:
		_k(n, 0, L, y0 - 0.2, y0 + 0.08, s * b - 0.12, s * b + 0.12, holz, Netz.BRETTER)
	var dach := Color.html(DACH[rng.randi() % DACH.size()])
	var fy := y1 + 1.5
	n.platte(Vector3(0, y1 - 0.1, b + 0.3), Vector3(L, y1 - 0.1, b + 0.3), Vector3(L, fy, 0), Vector3(0, fy, 0), dach, Netz.DACH)
	n.platte(Vector3(L, y1 - 0.1, -b - 0.3), Vector3(0, y1 - 0.1, -b - 0.3), Vector3(0, fy, 0), Vector3(L, fy, 0), dach, Netz.DACH)
	n.fest_kiste(Vector3(L * 0.5, (y0 + y1) * 0.5 - 0.05, 0), Vector3(L, STOCK + 0.1, b * 2.0))
	n.fest_dach([Vector3(0, y1, b + 0.3), Vector3(L, y1, b + 0.3), Vector3(0, y1, -b - 0.3), Vector3(L, y1, -b - 0.3), Vector3(0, fy, 0), Vector3(L, fy, 0)])
	for seite in 2:
		var u := t * (Transform3D() if seite == 0 else Transform3D(Basis(Vector3.UP, PI), Vector3(L, 0, 0)))
		n.basis = u
		n.klein.basis = u
		var zahl := 3
		_fachwerk(n, L, y0, b, zahl, holz, rng)
		for i in zahl:
			fenster(n, L / zahl * (i + 0.5), y0 + 0.85, b, 0.9, 1.3, WEISS, null, rng, 0.5)
	n.basis = alt
	n.klein.basis = alt


## Waesche oder bunte Wimpel quer ueber die Gasse
static func leine(n: RefCounted, x: float, g: float, rng: RandomNumberGenerator, waesche: bool) -> void:
	var k: RefCounted = n.fuer_klein()
	var hoch := rng.randf_range(5.0, 5.8)
	var tief := 0.45
	var y := func(u: float) -> float: return hoch - sin(u * PI) * tief
	var punkte: Array = []
	for i in 7:
		punkte.append(Vector3(x, y.call(i / 6.0), lerpf(-0.2, g + 0.2, i / 6.0)))
	k.schlauch(punkte, 0.014, Color(0.25, 0.22, 0.2), Netz.MATT, 3)
	var u := 0.14
	while u < 0.86:
		var b := rng.randf_range(0.35, 0.75) if waesche else 0.3
		var h := rng.randf_range(0.5, 0.95) if waesche else 0.42
		var f := Color.from_hsv(rng.randf(), 0.25 if waesche else 0.75, 0.9)
		var z0 := lerpf(-0.2, g + 0.2, u)
		var yy: float = y.call(u) - 0.02
		var a := Vector3(x, yy, z0)
		var c := Vector3(x, yy, z0 + b)
		var ua := Vector3(x, yy - h, z0) if waesche else Vector3(x, yy - h, z0 + b * 0.5)
		var uc := Vector3(x, yy - h, z0 + b) if waesche else ua
		for s in 2:
			var q := Vector3(0.012 if s == 0 else -0.012, 0, 0)
			if s == 0:
				k.platte(uc + q, ua + q, a + q, c + q, f, Netz.STOFF)
			else:
				k.platte(ua + q, uc + q, c + q, a + q, f, Netz.STOFF)
		u += (b + rng.randf_range(0.1, 0.35)) / (g + 0.4)
