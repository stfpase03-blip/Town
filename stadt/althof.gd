extends RefCounted
## Hinter den alten Haeusern: Rueckseiten (Tueren, Laeden, Lauben, Schuppen, Efeu) und die Hoefe
## (vier kleine Bereiche um eine Mitte, jeder Hof anders gemischt).

const Netz := preload("res://bau/netz.gd")
const Baum := preload("res://stadt/baum.gd")
const Moebel := preload("res://stadt/moebel.gd")
const Haus := preload("res://stadt/althaus.gd")
const Bauten := preload("res://stadt/altbauten.gd")

const RAND := 2.05            # Gang vor den Hauswaenden
const ERDE := Color(0.3, 0.2, 0.13)
const WIESE := Color(0.42, 0.54, 0.28)
const BRETT := Color(0.52, 0.37, 0.23)
const GRAU := Color(0.45, 0.38, 0.31)


## Rueckseite eines Hauses: x = 0..w an der Wand entlang, z = 0 Wand, positiv = in den Hof.
## stil: holz, laden, rahmen, fach, stein, ecke, frei (bis zu diesem x ist Platz vor der Wand)
static func rueckseite(n: RefCounted, w: float, stock: int, stil: Dictionary, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	var zahl := maxi(2, int(w / 2.8))
	var fw := w / zahl
	var holz: Color = stil.holz
	var laden: Variant = stil.laden
	if laden == null and rng.randf() < 0.5:
		laden = Color.html(Haus.LADEN[rng.randi() % Haus.LADEN.size()])
	if stil.ecke:
		# hier steht das Nachbarhaus davor: nur ganz oben schaut etwas heraus
		for e in range(2, stock):
			for i in zahl:
				Haus.fenster(n, fw * (i + 0.5), Haus.EG + e * Haus.STOCK + 0.85, 0.0, 0.9, 1.25, stil.rahmen, laden, rng, 0.0)
		return
	if not stil.stein:
		Haus._l(n, 0.02, w - 0.02, 0.0, 0.5, 0.0, 0.07, Haus.STEIN.darkened(0.15), Netz.STEINE, false, false)
	if not stil.fach:
		Haus._l(n, 0.02, w - 0.02, Haus.EG - 0.1, Haus.EG + 0.06, 0.0, 0.08, Haus.STEIN.lightened(0.1), Netz.BETON)
	# Laube: Holzgalerie vor dem ersten Stock
	var frei: float = stil.frei
	var plaetze := int((frei + 0.35) / fw)      # so viele Felder haben Platz davor
	var laube := rng.randf() < 0.38 and frei > 3.5
	var lt := rng.randi() % maxi(1, plaetze)
	for e in stock:
		var y := Haus.EG + e * Haus.STOCK
		if stil.fach:
			Haus._fachwerk(n, w, y, 0.0, zahl, holz, rng)
		for i in zahl:
			var x := fw * (i + 0.5)
			if laube and e == 0 and i == lt:
				Haus._p(k, x - 0.58, x + 0.58, y + 0.1, y + 2.2, 0.08, stil.rahmen)
				Haus._p(n, x - 0.48, x + 0.48, y + 0.1, y + 2.1, 0.115, holz.lightened(0.15), Netz.BRETTER)
				Haus._p(k, x - 0.3, x + 0.3, y + 1.15, y + 1.9, 0.15, Color(0.13, 0.2, 0.26), Netz.GLATT, Netz.METALL)
			else:
				Haus.fenster(n, x, y + 0.85, 0.0, 0.9, 1.25, stil.rahmen, laden, rng, 0.0 if laube and e == 0 else 0.22)
	if laube:
		_laube(n, frei, holz, rng)

	# ---- Erdgeschoss: Hintertuer, Fenster und was davor steht
	if plaetze == 0:
		return
	var tuer := rng.randi() % plaetze
	var tx := fw * (tuer + 0.5)
	var tf := Color.html(["#3f5a44", "#6b2f28", "#2f4a63", "#5a3d24", "#7a6a4a"][rng.randi() % 5])
	for s in [-1.0, 1.0]:
		Haus._l(k, tx + s * 0.55 - 0.08, tx + s * 0.55 + 0.08, 0.0, 2.1, 0.0, 0.12, holz, Netz.BRETTER, true, false)
	Haus._l(k, tx - 0.66, tx + 0.66, 2.09, 2.27, 0.0, 0.14, holz, Netz.BRETTER, true)
	Haus._p(n, tx - 0.48, tx + 0.48, 0.05, 2.1, 0.095, tf, Netz.BRETTER)
	Haus._p(k, tx + 0.3, tx + 0.38, 1.0, 1.08, 0.135, Color(0.8, 0.65, 0.3), Netz.GLATT, Netz.METALL)
	Haus._l(k, tx - 0.7, tx + 0.7, 0.0, 0.13, 0.0, 0.5, Haus.STEIN.darkened(0.1), Netz.STEINE, true, false)
	if not laube and rng.randf() < 0.55:
		# kleines Vordach mit Ziegeln
		var a := Vector3(tx - 0.95, 2.45, 0.85)
		var b := Vector3(tx + 0.95, 2.45, 0.85)
		var c := Vector3(tx + 0.95, 2.85, 0.02)
		var d := Vector3(tx - 0.95, 2.85, 0.02)
		var u := Vector3(0, -0.07, 0)
		n.platte(a, b, c, d, Color.html(Haus.DACH[rng.randi() % 5]), Netz.DACH)
		n.platte(d + u, c + u, b + u, a + u, holz, Netz.BRETTER)
		n.platte(a + u, b + u, b, a, holz, Netz.BRETTER)
		for s in [-0.8, 0.8]:
			k.schlauch([Vector3(tx + s, 2.2, 0.03), Vector3(tx + s, 2.44, 0.7)], 0.035, holz, Netz.MATT, 4)
		n.fest_dach([a, b, c, d, a + u, b + u])
		n.fest_huelle(Vector3(tx, 2.62, 0.43), Vector3(1.9, 0.5, 0.88))
	var schuppen := false
	for i in plaetze:
		if i == tuer:
			continue
		var x := fw * (i + 0.5)
		if not schuppen and not laube and rng.randf() < 0.28:
			schuppen = true
			_schuppen(n, x, minf(fw - 0.35, 2.5), rng)
			continue
		Haus.fenster(n, x, 1.05, 0.0, 0.9, 1.15, stil.rahmen, laden, rng, 0.35)
		match rng.randi() % 6:
			0:
				_stapel(n, Vector3(x, 0, 0.32), 1.5, 4, rng)
			1:
				n.basis = n.basis * Transform3D(Basis(), Vector3(x, -0.15, 0.5))
				k.basis = k.basis * Transform3D(Basis(), Vector3(x, -0.15, 0.5))
				Moebel.bank(n, 0.0, 0.0)
				n.basis = n.basis * Transform3D(Basis(), Vector3(-x, 0.15, -0.5))
				k.basis = k.basis * Transform3D(Basis(), Vector3(-x, 0.15, -0.5))
			2, 3:
				# Blumenbeet an der Wand
				_beet(n, x - fw * 0.36, x + fw * 0.36, 0.12, 0.85, rng)
			4:
				Haus.fass(n, Vector3(x - 0.5, 0, 0.5))
				n.ding("kiste", Vector3(x + 0.5, 0.35, 0.55), rng.randf_range(-0.2, 0.2))
	if not laube and plaetze > 1 and rng.randf() < 0.45:
		_efeu(n, fw * (1 + rng.randi() % (plaetze - 1)), Haus.EG + (stock - 0.6) * Haus.STOCK * rng.randf_range(0.5, 1.0), rng)
	elif frei > w - 0.1 and rng.randf() < 0.6:
		# Fallrohr mit Regentonne
		var x := 0.35 if tuer != 0 else w - 0.35
		k.schlauch([Vector3(x, Haus.EG + stock * Haus.STOCK - 0.1, 0.13), Vector3(x, 1.15, 0.13), Vector3(x, 0.98, 0.4)], 0.05, Color(0.35, 0.4, 0.38), Netz.METALL, 5)
		Haus.fass(n, Vector3(x, 0, 0.5))


static func _laube(n: RefCounted, w: float, holz: Color, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	var y := Haus.EG
	var a := 0.35
	var b := w - 0.35
	var t := 1.25
	Haus._k(n, a, b, y - 0.11, y + 0.045, 0.09, t, holz, Netz.BRETTER)
	n.fest_kiste(Vector3(w * 0.5, y - 0.02, t * 0.5), Vector3(b - a, 0.16, t))
	n.fest_huelle(Vector3(w * 0.5, y + 0.45, t * 0.5), Vector3(b - a, 1.1, t + 0.06))
	n.fest_duenn(Vector3(w * 0.5, y + 0.55, t - 0.05), Vector3(b - a, 1.0, 0.1))
	for x in [a + 0.08, b - 0.08]:
		Haus._k(n, x - 0.08, x + 0.08, 0.0, y - 0.1, t - 0.2, t - 0.04, holz, Netz.BRETTER)
		n.fest_duenn(Vector3(x, y * 0.5, t - 0.12), Vector3(0.18, y, 0.18))
		n.fest_duenn(Vector3(x, y + 0.55, t * 0.5), Vector3(0.1, 1.0, t))
		k.schlauch([Vector3(x, y - 0.95, t - 0.12), Vector3(x + (0.75 if x < w * 0.5 else -0.75), y - 0.12, t - 0.12)], 0.05, holz, Netz.MATT, 4)
		Haus._k(k, x - 0.035, x + 0.035, y + 0.96, y + 1.05, 0.04, t - 0.11, holz, Netz.BRETTER)
		for i in 4:
			var z := 0.18 + i * 0.25
			_latte(k, Vector3(x, y + 0.06, z), Vector3(x, y + 0.06, z + 0.08), 0.9, holz)
	Haus._k(n, a, b, y + 0.96, y + 1.05, t - 0.11, t, holz, Netz.BRETTER)
	var zahl := int((b - a) / 0.3)
	for i in zahl + 1:
		var x := lerpf(a + 0.05, b - 0.05, float(i) / zahl)
		_latte(k, Vector3(x - 0.05, y + 0.06, t - 0.055), Vector3(x + 0.05, y + 0.06, t - 0.055), 0.9, holz)
	if rng.randf() < 0.6:
		# Bettzeug ueber dem Gelaender
		for i in 2:
			var halb := (b - a) * 0.5
			var x := a + 0.25 + halb * i + rng.randf() * maxf(0.0, halb - 1.35)
			var f := Color.from_hsv(rng.randf(), 0.3, 0.92)
			Haus._l(k, x, x + 0.85, y + 0.35, y + 1.09, t - 0.15, t + 0.045, f, Netz.STOFF, true, false)
	else:
		for i in 3:
			var x := lerpf(a + 0.7, b - 0.7, i * 0.5)
			Haus._l(k, x - 0.4, x + 0.4, y + 0.72, y + 0.92, t, t + 0.24, Color(0.42, 0.27, 0.16), Netz.BRETTER, true)
			Baum.busch(n, Vector3(x, y + 0.84, t + 0.12), 0.27, rng)


## Flache Latte, von beiden Seiten zu sehen
static func _latte(k: RefCounted, a: Vector3, b: Vector3, h: float, f: Color) -> void:
	var u := Vector3.UP * h
	k.platte(a, b, b + u, a + u, f, Netz.BRETTER)
	k.platte(b, a, a + u, b + u, f, Netz.BRETTER)


## Schraeger Bretterschuppen an der Wand
static func _schuppen(n: RefCounted, x: float, b: float, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	var f: Color = [BRETT, GRAU, Color(0.36, 0.42, 0.36)][rng.randi() % 3]
	var t := 1.35
	var a := x - b * 0.5
	var c := x + b * 0.5
	Haus._p(n, a, c, 0, 1.95, t, f, Netz.BRETTER)
	n.platte(Vector3(a, 0, 0), Vector3(a, 0, t), Vector3(a, 1.95, t), Vector3(a, 2.5, 0), f, Netz.BRETTER)
	n.platte(Vector3(c, 0, t), Vector3(c, 0, 0), Vector3(c, 2.5, 0), Vector3(c, 1.95, t), f, Netz.BRETTER)
	var p := Vector3(a - 0.15, 1.93, t + 0.2)
	var q := Vector3(c + 0.15, 1.93, t + 0.2)
	var r := Vector3(c + 0.15, 2.58, 0.02)
	var s := Vector3(a - 0.15, 2.58, 0.02)
	var u := Vector3(0, -0.06, 0)
	n.platte(p, q, r, s, Color.html(Haus.DACH[rng.randi() % 5]), Netz.DACH)
	n.platte(s + u, r + u, q + u, p + u, f.darkened(0.3), Netz.BRETTER)
	n.platte(p + u, q + u, q, p, f.darkened(0.3), Netz.BRETTER)
	Haus._p(k, x - 0.45, x + 0.45, 0.05, 1.75, t + 0.035, f.darkened(0.25), Netz.BRETTER)
	for y in [0.4, 1.35]:
		Haus._p(k, x - 0.45, x + 0.45, y, y + 0.12, t + 0.07, f.darkened(0.45), Netz.BRETTER)
	n.fest_kiste(Vector3(x, 0.97, t * 0.5), Vector3(b, 1.94, t))
	n.fest_dach([p, q, r, s, p + u, q + u])
	n.fest_huelle(Vector3(x, 1.25, t * 0.5 + 0.1), Vector3(b + 0.3, 2.5, t + 0.2))


## Holzstapel: oben runde Scheite, darunter nur die Stirnseiten vor einem Kern (spart viele Dreiecke)
static func _stapel(n: RefCounted, p: Vector3, b: float, hoch: int, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	var je := int(b / 0.27)
	b = je * 0.27
	Haus._k(n, p.x - b * 0.5 + 0.06, p.x + b * 0.5 - 0.06, 0.0, (hoch - 1) * 0.235, p.z - 0.24, p.z + 0.2, Color(0.24, 0.17, 0.11), Netz.BRETTER)
	for y in hoch:
		for i in je - (y % 2):
			var f := Color(0.62, 0.47, 0.3).darkened(rng.randf() * 0.25)
			var c := p + Vector3((i + 0.5 + 0.5 * (y % 2)) * 0.27 - b * 0.5, 0.135 + y * 0.235, 0)
			if y == hoch - 1:
				k.rolle(c + Vector3(0, 0, -0.24), 0.128, 0.128, 0.5, f, Netz.BRETTER, Netz.MATT, 6, Basis(Vector3.RIGHT, PI * 0.5))
				continue
			for s in [1.0, -1.0]:
				var e: Array[Vector3] = []
				for j in 6:
					e.append(c + Vector3(cos(TAU * j / 6.0) * 0.13 * s, sin(TAU * j / 6.0) * 0.13, 0.26 * s if s > 0.0 else -0.28))
				k.platte(e[0], e[1], e[2], e[3], f, Netz.BRETTER)
				k.platte(e[0], e[3], e[4], e[5], f, Netz.BRETTER)
	n.fest_duenn(p + Vector3(0, hoch * 0.12, 0), Vector3(b, hoch * 0.24 + 0.04, 0.52))


static func _beet(n: RefCounted, x0: float, x1: float, z0: float, z1: float, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	Haus._k(n, x0, x1, 0.0, 0.1, z0, z1, ERDE, Netz.KIES)
	var x := x0 + 0.25
	var ton := rng.randf_range(-0.28, 0.16)      # rot bis gelb, lila
	while x < x1 - 0.1:
		var z := rng.randf_range(z0 + 0.2, z1 - 0.2)
		if rng.randf() < 0.45:
			Baum.busch(n, Vector3(x, 0.05, z), rng.randf_range(0.22, 0.34), rng)
		else:
			_blume(k, Vector3(x, 0.1, z), Color.from_hsv(fposmod(ton + rng.randf_range(-0.08, 0.08), 1.0), 0.65, 0.95), rng.randf_range(0.25, 0.5))
		x += rng.randf_range(0.2, 0.32)


static func _blume(k: RefCounted, p: Vector3, f: Color, h: float) -> void:
	k.rolle(p, 0.05, 0.012, h, Color(0.3, 0.55, 0.22), Netz.GLATT, Netz.MATT, 3, Basis(), false)
	k.rolle(p + Vector3(0, h - 0.03, 0), 0.025, 0.1, 0.1, f, Netz.GLATT, Netz.MATT, 5)


static func _efeu(n: RefCounted, x: float, bis: float, rng: RandomNumberGenerator) -> void:
	var weg: Array = [Vector3(x, 0, 0.09)]
	var y := 0.3
	var q := x
	while y < bis:
		q = x + clampf(q - x + rng.randf_range(-0.22, 0.22), -0.35, 0.35)
		weg.append(Vector3(q, y, 0.09))
		var r := rng.randf_range(0.34, 0.5) * (1.0 - 0.35 * y / bis)
		Baum.busch(n, Vector3(q + rng.randf_range(-0.15, 0.15), y - r * 0.65, 0.02), r, rng)
		y += 0.5
	n.fuer_klein().schlauch(weg, 0.045, Color(0.3, 0.23, 0.17), Netz.MATT, 4)


# ---------------------------------------------------------------- Hof

## innen: die vier Ecken zwischen den Hauswaenden (Suedwest, Suedost, Nordost, Nordwest)
static func hof(n: RefCounted, innen: Array[Vector2], rng: RandomNumberGenerator) -> void:
	var m := (innen[0] + innen[1] + innen[2] + innen[3]) * 0.25
	var teile := ["gemuese", "tisch", "waesche", "werk", "stall", "wiese"]
	for i in range(teile.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var alt: String = teile[i]
		teile[i] = teile[j]
		teile[j] = alt
	teile[0] = "baum"
	var dazu := rng.randi() % 4
	for s in 4:
		var d := (innen[(s + 1) % 4] - innen[s]).normalized()
		var ecke := innen[s]
		# Platz zwischen Weg (Mitte) und Rand (an den Waenden stehen Sachen)
		var zur := (ecke - m)
		var quer := Vector2(-d.y, d.x)
		var hx := (absf(zur.dot(d)) - 0.85 - RAND) * 0.5
		var hz := (absf(zur.dot(quer)) - 0.85 - RAND) * 0.5
		if hx < 1.0 or hz < 1.0:
			continue
		var c := m + d * signf(zur.dot(d)) * (0.85 + hx) + quer * signf(zur.dot(quer)) * (0.85 + hz)
		# x am Haus entlang, z zur Wand
		var t := Transform3D(Basis(Vector3.UP, atan2(-d.y, d.x)), Vector3(c.x, 0, c.y))
		n.basis = t
		n.klein.basis = t
		_teil(n, teile[(s + dazu) % 4], minf(hx, 3.0), minf(hz, 3.0), rng)
	n.basis = Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(m.x, 0, m.y))
	n.klein.basis = n.basis
	if rng.randf() < 0.5:
		Bauten.ziehbrunnen(n, Vector3.ZERO)
	else:
		# rundes Blumenbeet mit Laterne
		n.rolle(Vector3.ZERO, 0.85, 0.8, 0.42, Haus.STEIN, Netz.STEINE, Netz.MATT, 10)
		n.fest_duenn(Vector3(0, 0.21, 0), Vector3(1.4, 0.42, 1.4))
		n.rolle(Vector3(0, 0.42, 0), 0.66, 0.66, 0.03, ERDE, Netz.KIES, Netz.MATT, 10)
		var k: RefCounted = n.fuer_klein()
		n.rolle(Vector3(0, 0.45, 0), 0.06, 0.045, 2.2, Haus.EISEN, Netz.GLATT, Netz.METALL, 6)
		n.fest_duenn(Vector3(0, 1.6, 0), Vector3(0.2, 2.6, 0.2))
		k.rolle(Vector3(0, 2.65, 0), 0.11, 0.17, 0.34, Color(1.0, 0.85, 0.55), Netz.GLATT, Netz.LEUCHT, 6)
		k.rolle(Vector3(0, 2.99, 0), 0.22, 0.03, 0.16, Haus.EISEN, Netz.GLATT, Netz.METALL, 6)
		var ton := rng.randf_range(-0.28, 0.16)      # rot bis gelb, lila
		for i in 12:
			var w := TAU * i / 12.0
			_blume(k, Vector3(cos(w) * 0.48, 0.45, sin(w) * 0.48), Color.from_hsv(fposmod(ton + (i % 2) * 0.12, 1.0), 0.7, 0.95), 0.28 + 0.1 * (i % 3))
	n.basis = Transform3D()
	n.klein.basis = Transform3D()


## Rechteckiges Stueck Boden mit Steinkante
static func _flaeche(n: RefCounted, a: float, b: float, farbe: Color, schicht: int) -> void:
	n.platte(Vector3(-a, 0.03, b), Vector3(a, 0.03, b), Vector3(a, 0.03, -b), Vector3(-a, 0.03, -b), farbe, schicht)
	var k: RefCounted = n.fuer_klein()
	for s in [-1.0, 1.0]:
		k.kiste(Vector3(0, 0.03, s * b), Vector3(a * 2.0 + 0.16, 0.12, 0.16), Haus.STEIN, Netz.STEINE, Netz.MATT, 0.0)
		k.kiste(Vector3(s * a, 0.025, 0), Vector3(0.16, 0.12, b * 2.0 - 0.16), Haus.STEIN, Netz.STEINE, Netz.MATT, 0.0)


static func _teil(n: RefCounted, art: String, a: float, b: float, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	match art:
		"baum":
			_flaeche(n, a, b, WIESE, Netz.GRAS)
			Baum.pflanze(n, Vector3(a * 0.25, 0, b * 0.2), rng.randf_range(5.5, 7.5), rng)
			for i in 4:
				Baum.busch(n, Vector3(lerpf(-a, a, (i + 0.5) / 4.0), 0, b * 0.8), rng.randf_range(0.35, 0.6), rng)
			for i in 9:
				_blume(k, Vector3(rng.randf_range(-a, a) * 0.85, 0.03, rng.randf_range(-0.8, 0.5) * b), Color.from_hsv([0.0, 0.14, 0.8][i % 3], 0.6, 0.95), rng.randf_range(0.15, 0.3))
		"wiese":
			_flaeche(n, a, b, WIESE, Netz.GRAS)
			for i in 7:
				var w := TAU * i / 7.0
				Baum.busch(n, Vector3(cos(w) * a * 0.75, 0, sin(w) * b * 0.75), rng.randf_range(0.35, 0.75), rng)
			for i in 12:
				_blume(k, Vector3(rng.randf_range(-a, a) * 0.6, 0.03, rng.randf_range(-b, b) * 0.6), Color.from_hsv(rng.randf_range(0.75, 1.0), 0.55, 0.95), rng.randf_range(0.2, 0.4))
		"gemuese":
			_flaeche(n, a, b, ERDE.lightened(0.12), Netz.KIES)
			var reihen := maxi(2, int(b * 2.0 / 0.95))
			for r in reihen:
				var z := lerpf(-b, b, (r + 0.5) / reihen)
				Haus._k(n, -a + 0.3, a - 0.3, 0.0, 0.15, z - 0.24, z + 0.24, ERDE, Netz.KIES)
				var kohl := r % 3
				var x := -a + 0.55
				while x < a - 0.4:
					match kohl:
						0:
							k.kugel(Vector3(x, 0.24, z), Vector3(0.17, 0.14, 0.17), Color(0.4, rng.randf_range(0.6, 0.7), 0.35), Netz.GLATT, Netz.MATT, 6, 3)
						1:
							# Stangenbohnen
							k.rolle(Vector3(x, 0.15, z), 0.025, 0.02, 1.3, BRETT, Netz.GLATT, Netz.MATT, 4)
							Baum.busch(n, Vector3(x, 0.4, z), 0.3, rng)
						2:
							k.rolle(Vector3(x, 0.15, z), 0.13, 0.01, 0.34, Color(0.32, 0.58, 0.22), Netz.GLATT, Netz.MATT, 5, Basis(), false)
					x += 0.55
			if rng.randf() < 0.6:
				_scheuche(n, Vector3(a - 0.35, 0, -b + 0.35), rng)
		"tisch":
			_flaeche(n, a, b, Color(0.72, 0.62, 0.5), Netz.STEINE)
			for s in [-1.0, 1.0]:
				Haus._k(k, -0.95, 0.95, 0.42, 0.48, s * 0.8 - 0.16, s * 0.8 + 0.16, BRETT, Netz.BRETTER)
				Haus._k(k, s * 0.7 - 0.05, s * 0.7 + 0.05, 0.03, 0.7, -0.35, 0.35, BRETT, Netz.BRETTER)
				for d in [-0.7, 0.7]:
					Haus._k(k, d - 0.04, d + 0.04, 0.03, 0.42, s * 0.8 - 0.14, s * 0.8 + 0.14, BRETT, Netz.BRETTER)
			Haus._k(n, -1.0, 1.0, 0.7, 0.78, -0.42, 0.42, BRETT, Netz.BRETTER)
			n.fest_duenn(Vector3(0, 0.39, 0), Vector3(2.0, 0.78, 0.84))
			for s in [-1.0, 1.0]:
				n.fest_duenn(Vector3(0, 0.24, s * 0.8), Vector3(1.9, 0.48, 0.34))
			k.rolle(Vector3(0.3, 0.78, 0.05), 0.09, 0.11, 0.22, Color(0.75, 0.42, 0.26), Netz.GLATT, Netz.LACK, 8)
			for s in [-0.5, 0.05, 0.7]:
				k.rolle(Vector3(s, 0.78, -0.2), 0.05, 0.05, 0.13, Color(0.85, 0.8, 0.65), Netz.GLATT, Netz.LACK, 6)
			# Weinlaube darueber (so hoch, dass man auf dem Tisch stehen kann): vier Pfosten, Latten, Ranken
			var px := 1.55
			var pz := minf(b - 0.2, 1.45)
			for x in [-px, px]:
				for z in [-pz, pz]:
					Haus._k(n, x - 0.06, x + 0.06, 0.0, 2.95, z - 0.06, z + 0.06, GRAU, Netz.BRETTER)
					n.fest_duenn(Vector3(x, 1.45, z), Vector3(0.14, 2.9, 0.14))
				Haus._k(n, x - 0.07, x + 0.07, 2.92, 3.06, -pz - 0.3, pz + 0.3, GRAU, Netz.BRETTER)
			for i in 6:
				var z := lerpf(-pz - 0.15, pz + 0.15, i / 5.0)
				Haus._k(k, -px - 0.3, px + 0.3, 3.03, 3.11, z - 0.04, z + 0.04, GRAU, Netz.BRETTER)
				Baum.busch(n, Vector3(rng.randf_range(-px, px), 2.85, z), rng.randf_range(0.4, 0.6), rng)
				Baum.busch(n, Vector3([-px, px][i % 2], [0.3, 1.0, 1.7, 2.35][i % 4], pz * [1, -1][i / 3]), 0.28, rng)
			n.fest_kiste(Vector3(0, 3.02, 0), Vector3(px * 2.0 + 0.6, 0.18, pz * 2.0 + 0.5))
			n.fest_huelle(Vector3(0, 3.02, 0), Vector3(px * 2.0 + 0.6, 0.3, pz * 2.0 + 0.6))
		"waesche":
			_flaeche(n, a, b, WIESE, Netz.GRAS)
			for z in [-b * 0.45, b * 0.45]:
				for x in [-a + 0.3, a - 0.3]:
					Haus._k(n, x - 0.05, x + 0.05, 0, 2.0, z - 0.05, z + 0.05, GRAU, Netz.BRETTER)
					Haus._k(k, x - 0.05, x + 0.05, 1.98, 2.07, z - 0.4, z + 0.4, GRAU, Netz.BRETTER)
					n.fest_duenn(Vector3(x, 1.0, z), Vector3(0.12, 2.0, 0.12))
				k.schlauch([Vector3(-a + 0.3, 1.95, z), Vector3(0, 1.86, z), Vector3(a - 0.3, 1.95, z)], 0.012, Color(0.25, 0.22, 0.2), Netz.MATT, 3)
				var x := -a + 0.55
				while x < a - 1.0:
					var w := rng.randf_range(0.4, 0.95)
					var f := Color.from_hsv(rng.randf(), rng.randf_range(0.05, 0.4), 0.93)
					var y := 1.9 - rng.randf_range(0.6, 1.1)
					var p := [Vector3(x, y, z), Vector3(x + w, y, z), Vector3(x + w, 1.88, z), Vector3(x, 1.88, z)]
					k.platte(p[0], p[1], p[2], p[3], f, Netz.STOFF)
					k.platte(p[1], p[0], p[3], p[2], f, Netz.STOFF)
					x += w + rng.randf_range(0.1, 0.35)
			# Waschzuber und Korb
			k.rolle(Vector3(0, 0.03, 0), 0.38, 0.45, 0.42, BRETT, Netz.BRETTER, Netz.MATT, 10)
			k.rolle(Vector3(0, 0.45, 0), 0.4, 0.4, 0.015, Color(0.75, 0.87, 0.92), Netz.GLATT, Netz.LACK, 10)
			n.fest_duenn(Vector3(0, 0.23, 0), Vector3(0.75, 0.46, 0.75))
		"werk":
			_flaeche(n, a, b, Color(0.55, 0.45, 0.33), Netz.KIES)
			_stapel(n, Vector3(0, 0, b - 0.35), minf(a * 1.5, 2.7), 5, rng)
			_wagen(n, Vector3(-a * 0.25, 0, -b * 0.2), rng)
			# Hackklotz mit Beil
			var p := Vector3(a * 0.72, 0.0, -b * 0.1)
			k.rolle(p, 0.27, 0.25, 0.5, Color(0.5, 0.38, 0.25), Netz.BRETTER, Netz.MATT, 8)
			k.schlauch([p + Vector3(0.02, 0.56, 0), p + Vector3(0.45, 0.95, 0.05)], 0.022, BRETT, Netz.MATT, 4)
			k.kiste(p + Vector3(0.0, 0.55, 0), Vector3(0.18, 0.16, 0.04), Color(0.6, 0.62, 0.65), Netz.GLATT, Netz.METALL, 0.0)
			n.fest_duenn(p + Vector3(0, 0.25, 0), Vector3(0.45, 0.5, 0.45))
			for i in 6:
				var w := rng.randf() * TAU
				k.kiste(p + Vector3(cos(w), 0, sin(w)) * rng.randf_range(0.4, 0.75) + Vector3(0, 0.09, 0), Vector3(0.36, 0.11, 0.1), Color(0.7, 0.54, 0.35), Netz.BRETTER, Netz.MATT, 0.0, rng.randf() * PI)
			n.ding("kiste", Vector3(a * 0.7, 0.38, -b * 0.75), rng.randf())
			n.ding("fass", Vector3(-a * 0.85, 0.48, b * 0.35), 0.0, Color(0.5, 0.34, 0.2))
		"stall":
			_flaeche(n, a, b, WIESE.lerp(ERDE, 0.35), Netz.GRAS)
			_stall(n, Vector3(0, 0, b - 1.0), rng)
			for s in [-1.0, 1.0]:
				Baum.busch(n, Vector3(s * a * 0.8, 0, -b * 0.6), rng.randf_range(0.35, 0.55), rng)
			# Heuhaufen mit Gabel
			var p := Vector3(-a * 0.6, 0.0, -b * 0.25)
			n.kugel(p, Vector3(0.85, 0.7, 0.75), Color(0.85, 0.7, 0.36), Netz.STOFF, Netz.MATT, 9, 5, 0.0)
			n.fest_duenn(p + Vector3(0, 0.3, 0), Vector3(1.2, 0.6, 1.1))
			k.schlauch([p + Vector3(0.2, 0.4, 0.1), p + Vector3(0.75, 1.55, 0.3)], 0.025, BRETT, Netz.MATT, 4)
			Haus.fass(n, Vector3(a * 0.7, 0, 0))


## Kleiner Stall auf Fuessen mit Leiter
static func _stall(n: RefCounted, m: Vector3, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	var f: Color = [Color(0.55, 0.2, 0.16), Color(0.3, 0.42, 0.36), BRETT][rng.randi() % 3]
	var x0 := m.x - 1.0
	var x1 := m.x + 1.0
	var z0 := m.z - 0.65
	var z1 := m.z + 0.65
	Haus._k(n, x0, x1, 0.45, 1.6, z0, z1, f, Netz.BRETTER)
	for x in [x0 + 0.08, x1 - 0.08]:
		for z in [z0 + 0.08, z1 - 0.08]:
			Haus._k(k, x - 0.06, x + 0.06, 0, 0.45, z - 0.06, z + 0.06, GRAU, Netz.BRETTER)
	n.fest_kiste(Vector3(m.x, 0.8, m.z), Vector3(2.0, 1.6, 1.3))
	var a := Vector3(x0 - 0.2, 1.5, z0 - 0.25)
	var b := Vector3(x1 + 0.2, 1.5, z0 - 0.25)
	var c := Vector3(x1 + 0.2, 1.5, z1 + 0.25)
	var d := Vector3(x0 - 0.2, 1.5, z1 + 0.25)
	var g := Vector3(x0 - 0.2, 2.15, m.z)
	var h := Vector3(x1 + 0.2, 2.15, m.z)
	var dach := Color.html(Haus.DACH[rng.randi() % 5])
	n.platte(b, a, g, h, dach, Netz.DACH)
	n.platte(d, c, h, g, dach, Netz.DACH)
	n.platte(Vector3(x1, 1.6, z1), Vector3(x1, 1.6, z0), Vector3(x1, 2.1, m.z), Vector3(x1, 2.1, m.z), f, Netz.BRETTER)
	n.platte(Vector3(x0, 1.6, z0), Vector3(x0, 1.6, z1), Vector3(x0, 2.1, m.z), Vector3(x0, 2.1, m.z), f, Netz.BRETTER)
	n.fest_dach([a, b, c, d, g, h])
	# Schlupfloch und Leiter zur Hofseite, Gitterfenster
	k.kiste(Vector3(m.x - 0.45, 0.85, z0 - 0.02), Vector3(0.4, 0.55, 0.05), Color(0.08, 0.07, 0.06), Netz.GLATT, Netz.MATT, 0.0)
	k.kiste(Vector3(m.x + 0.4, 1.1, z0 - 0.02), Vector3(0.7, 0.45, 0.05), Color(0.16, 0.14, 0.11), Netz.GLATT, Netz.MATT, 0.0)
	for i in 4:
		k.kiste(Vector3(m.x + 0.13 + i * 0.18, 1.1, z0 - 0.055), Vector3(0.03, 0.47, 0.03), Haus.WEISS, Netz.GLATT, Netz.MATT, 0.0)
	n.platte(Vector3(m.x - 0.6, 0.04, z0 - 0.85), Vector3(m.x - 0.3, 0.04, z0 - 0.85), Vector3(m.x - 0.3, 0.58, z0 - 0.02), Vector3(m.x - 0.6, 0.58, z0 - 0.02), GRAU, Netz.BRETTER)


## Leiterwagen
static func _wagen(n: RefCounted, p: Vector3, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	Haus._k(n, p.x - 0.95, p.x + 0.95, 0.52, 0.6, p.z - 0.45, p.z + 0.45, BRETT, Netz.BRETTER)
	for s in [-1.0, 1.0]:
		for y in [0.72, 0.98]:
			Haus._k(k, p.x - 0.98, p.x + 0.98, y, y + 0.08, p.z + s * 0.5 - 0.03, p.z + s * 0.5 + 0.03, BRETT, Netz.BRETTER)
		for x in [-0.85, -0.3, 0.3, 0.85]:
			Haus._k(k, p.x + x - 0.03, p.x + x + 0.03, 0.55, 1.12, p.z + s * 0.46 - 0.025, p.z + s * 0.46 + 0.025, GRAU, Netz.BRETTER)
		for x in [-0.6, 0.6]:
			k.rolle(Vector3(p.x + x, 0.33, p.z + s * 0.62 - 0.035), 0.33, 0.33, 0.07, GRAU, Netz.BRETTER, Netz.MATT, 12, Basis(Vector3.RIGHT, PI * 0.5))
			k.rolle(Vector3(p.x + x, 0.33, p.z + s * 0.62 - 0.06), 0.09, 0.09, 0.12, Haus.EISEN, Netz.GLATT, Netz.METALL, 8, Basis(Vector3.RIGHT, PI * 0.5))
	k.schlauch([p + Vector3(0.95, 0.5, 0), p + Vector3(1.75, 0.08, 0)], 0.035, BRETT, Netz.MATT, 5)
	n.fest_duenn(p + Vector3(0, 0.55, 0), Vector3(1.95, 1.1, 1.3))
	# Ladung: Heu oder Saecke
	if rng.randf() < 0.5:
		k.kugel(p + Vector3(0, 0.6, 0), Vector3(0.85, 0.65, 0.42), Color(0.85, 0.7, 0.36), Netz.STOFF, Netz.MATT, 9, 5, 0.0)
	else:
		for i in 3:
			k.kugel(p + Vector3(-0.55 + i * 0.52, 0.82, 0.05 * (i - 1)), Vector3(0.27, 0.27, 0.33), Color(0.75, 0.66, 0.48), Netz.STOFF, Netz.MATT, 8, 5)


static func _scheuche(n: RefCounted, p: Vector3, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	var f := Color.from_hsv(rng.randf(), 0.5, 0.6)
	k.schlauch([p, p + Vector3(0, 1.75, 0)], 0.035, GRAU, Netz.MATT, 5)
	k.schlauch([p + Vector3(-0.65, 1.32, 0), p + Vector3(0.65, 1.32, 0)], 0.03, GRAU, Netz.MATT, 5)
	k.rolle(p + Vector3(0, 0.7, 0), 0.27, 0.15, 0.7, f, Netz.STOFF, Netz.MATT, 8)
	for s in [-1.0, 1.0]:
		Haus._k(k, p.x + (0.1 if s > 0 else -0.55), p.x + (0.55 if s > 0 else -0.1), 1.2, 1.4, p.z - 0.06, p.z + 0.06, f, Netz.STOFF)
	k.kugel(p + Vector3(0, 1.58, 0), Vector3(0.15, 0.17, 0.15), Color(0.85, 0.75, 0.52), Netz.STOFF, Netz.MATT, 8, 6)
	k.rolle(p + Vector3(0, 1.68, 0), 0.3, 0.28, 0.03, Color(0.6, 0.45, 0.2), Netz.STOFF, Netz.MATT, 10)
	k.rolle(p + Vector3(0, 1.7, 0), 0.17, 0.1, 0.2, Color(0.6, 0.45, 0.2), Netz.STOFF, Netz.MATT, 10)
	n.fest_duenn(p + Vector3(0, 0.9, 0), Vector3(0.3, 1.8, 0.3))
