extends RefCounted
## Was im Reichenviertel herumsteht: Schwimmbecken, Liegen, Bar, Brunnen, Tennis, Hubschrauber ...

const Netz := preload("res://bau/netz.gd")
const Kram := preload("res://stadt/siedlung_kram.gd")
const Baum := preload("res://stadt/baum.gd")
const Garten := preload("res://stadt/wohngarten.gd")

const WEISS := Color(0.93, 0.92, 0.89)
const HOLZ := Color(0.56, 0.38, 0.23)
const STEIN := Color(0.72, 0.67, 0.58)
const GOLD := Color(0.85, 0.66, 0.26)
const LICHT := Color(1.0, 0.86, 0.6)
const STAHL := Color(0.78, 0.8, 0.82)
const DUNKEL := Color(0.13, 0.13, 0.14)
const TIEF := 1.35              # Schwimmbecken
const SPIEGEL := 0.14           # Wasser so weit unter dem Rand


static func _k(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	Kram._k(n, x0, x1, y0, y1, z0, z1, farbe, schicht, art)


# ---------------------------------------------------------------- Pflanzen und Licht

static func zypresse(n: RefCounted, p: Vector3, h: float) -> void:
	n.rolle(p, 0.16, 0.12, 0.5, Color(0.34, 0.26, 0.19), Netz.BRETTER, Netz.MATT, 5, Basis(), false)
	n.kugel(p + Vector3(0, h * 0.52, 0), Vector3(h * 0.12, h * 0.48, h * 0.12), Color(0.17, 0.32, 0.15), Netz.GRAS, Netz.MATT, 7, 6)
	n.fest_duenn(p + Vector3(0, h * 0.42, 0), Vector3(h * 0.16, h * 0.84, h * 0.16))


static func agave(n: RefCounted, p: Vector3, r: float, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	for i in 9:
		var w := TAU * i / 9.0 + rng.randf() * 0.3
		var d := Vector3(cos(w), 0, sin(w))
		var q := Vector3(-d.z, 0, d.x) * r * 0.13
		var spitze := p + d * r * (0.75 if i % 2 else 0.45) + Vector3(0, r * (0.6 if i % 2 else 0.95), 0)
		var f := Color(0.42, 0.56, 0.44).lightened(0.08 * (i % 3))
		k.platte(p - q, p + q, spitze, spitze, f, Netz.GLATT)
		k.platte(p + q, p - q, spitze, spitze, f.darkened(0.2), Netz.GLATT)


## Bluetentupfer (Bougainvillea, Rosen)
static func blueten(n: RefCounted, p: Vector3, weit: float, rng: RandomNumberGenerator) -> void:
	var f: Color = [Color(0.86, 0.16, 0.5), Color(0.95, 0.45, 0.2), Color(0.95, 0.9, 0.92), Color(0.66, 0.2, 0.7)][rng.randi() % 4]
	for i in 7:
		var q := p + Vector3(rng.randf_range(-weit, weit), rng.randf_range(0.0, weit * 0.8), rng.randf_range(-weit, weit)) * 0.7
		n.fuer_klein().kugel(q, Vector3(0.13, 0.1, 0.13), f.lightened(rng.randf() * 0.15), Netz.GLATT, Netz.MATT, 5, 3)


## Schlanke schwarze Strassenlaterne mit zwei goldenen Kugeln
static func laterne(n: RefCounted, p: Vector3) -> void:
	n.rolle(p + Vector3(0, -0.3, 0), 0.09, 0.05, 4.9, DUNKEL, Netz.GLATT, Netz.METALL, 6)
	n.fuer_klein().rolle(p, 0.17, 0.12, 0.45, DUNKEL, Netz.GLATT, Netz.METALL, 8)
	_k(n, p.x - 0.5, p.x + 0.5, p.y + 4.45, p.y + 4.5, p.z - 0.025, p.z + 0.025, GOLD, Netz.GLATT, Netz.METALL)
	for s in [-0.5, 0.5]:
		n.kugel(p + Vector3(s, 4.72, 0), Vector3(0.2, 0.2, 0.2), Color(1.0, 0.93, 0.76), Netz.GLATT, Netz.LEUCHT, 7, 5)
	n.fest_duenn(p + Vector3(0, 1.5, 0), Vector3(0.24, 3.0, 0.24))


static func lichterkette(n: RefCounted, a: Vector3, b: Vector3) -> void:
	var hoch := Vector3(0, 3.6, 0)
	for p in [a, b, (a + b) * 0.5]:
		n.rolle(p, 0.05, 0.04, 3.7, DUNKEL, Netz.GLATT, Netz.MATT, 5)
		n.fest_duenn(p + Vector3(0, 1.8, 0), Vector3(0.14, 3.6, 0.14))
	var k: RefCounted = n.fuer_mittel()
	for i in 24:
		var t := (i + 0.5) / 24.0
		var durch := sin(fmod(t * 2.0, 1.0) * PI) * 0.5
		k.kugel(a.lerp(b, t) + hoch - Vector3(0, durch, 0), Vector3(0.07, 0.09, 0.07), [Color(1.0, 0.8, 0.45), Color(1.0, 0.5, 0.3), Color(1.0, 0.45, 0.75)][i % 3], Netz.GLATT, Netz.LEUCHT, 5, 3)


# ---------------------------------------------------------------- Wasser

## Schwimmbecken im Boden: r = Oeffnung (x, z), g = Gelaende. Das Wasser legt kern/pools.gd hinein.
static func becken(n: RefCounted, r: Rect2, g: float, rng: RandomNumberGenerator) -> void:
	var a := r.position
	var b := r.end
	var u := g - TIEF
	var kachel: Color = [Color(0.62, 0.86, 0.9), Color(0.5, 0.78, 0.86), Color(0.72, 0.88, 0.88)][rng.randi() % 3]
	n.platte(Vector3(a.x, u, b.y), Vector3(b.x, u, b.y), Vector3(b.x, u, a.y), Vector3(a.x, u, a.y), kachel, Netz.GLATT)
	n.fest_kiste(Vector3((a.x + b.x) * 0.5, u - 0.5, (a.y + b.y) * 0.5), Vector3(r.size.x + 1.0, 1.0, r.size.y + 1.0))
	var o := g + 0.03
	n.platte(Vector3(a.x, u, a.y), Vector3(b.x, u, a.y), Vector3(b.x, o, a.y), Vector3(a.x, o, a.y), kachel, Netz.GLATT)
	n.platte(Vector3(b.x, u, b.y), Vector3(a.x, u, b.y), Vector3(a.x, o, b.y), Vector3(b.x, o, b.y), kachel, Netz.GLATT)
	n.platte(Vector3(a.x, u, b.y), Vector3(a.x, u, a.y), Vector3(a.x, o, a.y), Vector3(a.x, o, b.y), kachel, Netz.GLATT)
	n.platte(Vector3(b.x, u, a.y), Vector3(b.x, u, b.y), Vector3(b.x, o, b.y), Vector3(b.x, o, a.y), kachel, Netz.GLATT)
	# heller Rand
	for e in [[a.x - 0.4, b.x + 0.4, a.y - 0.4, a.y + 0.05], [a.x - 0.4, b.x + 0.4, b.y - 0.05, b.y + 0.4], [a.x - 0.4, a.x + 0.05, a.y + 0.05, b.y - 0.05], [b.x - 0.05, b.x + 0.4, a.y + 0.05, b.y - 0.05]]:
		_k(n, e[0], e[1], g - 0.1, g + 0.09, e[2], e[3], WEISS, Netz.BETON)
	# Stufen in der Ecke
	for i in 3:
		_k(n, a.x + 0.05, a.x + 1.8, u, u + 0.33 * (3 - i), a.y + 0.05 + i * 0.42, a.y + 0.47 + i * 0.42, kachel.lightened(0.25))
		n.fest_kiste(Vector3(a.x + 0.9, u + 0.165 * (3 - i), a.y + 0.26 + i * 0.42), Vector3(1.8, 0.33 * (3 - i), 0.42))
	# Leiter
	var k: RefCounted = n.fuer_klein()
	for s in [-0.24, 0.24]:
		k.schlauch([Vector3(b.x - 1.4 + s, g - 0.9, b.y - 0.12), Vector3(b.x - 1.4 + s, g + 0.75, b.y - 0.12), Vector3(b.x - 1.4 + s, g + 0.75, b.y + 0.32), Vector3(b.x - 1.4 + s, g, b.y + 0.36)], 0.025, STAHL, Netz.METALL, 5)
	n.plaetze.append(["pool", Transform3D(Basis.from_scale(Vector3(r.size.x * 0.5, 1, r.size.y * 0.5)), n.basis * Vector3((a.x + b.x) * 0.5, g - SPIEGEL, (a.y + b.y) * 0.5))])


## Aufblasbares im Wasser: Ringe und ein Flamingo
static func ringe(n: RefCounted, r: Rect2, g: float, rng: RandomNumberGenerator) -> void:
	var o: RefCounted = n.fuer_mittel()
	var y := g - SPIEGEL + 0.05
	for j in 4:
		var m := Vector3(lerpf(r.position.x + 3.0, r.end.x - 3.0, (j + 0.5) / 4.0), y, r.position.y + rng.randf_range(2.5, r.size.y - 2.5))
		var f: Color = [Color(0.98, 0.5, 0.65), Color(0.98, 0.8, 0.25), Color(0.4, 0.75, 0.9), Color(0.95, 0.95, 0.95)][j]
		for i in 10:
			var w := TAU * i / 10.0
			o.kugel(m + Vector3(cos(w) * 0.5, 0.05, sin(w) * 0.5), Vector3(0.21, 0.16, 0.21), f if j == 0 or i % 2 else WEISS, Netz.GLATT, Netz.LACK, 6, 4)
		if j == 0:
			o.schlauch([m + Vector3(0, 0.1, 0.5), m + Vector3(0, 0.7, 0.75), m + Vector3(0, 1.05, 0.6), m + Vector3(0, 1.1, 0.85)], 0.1, f, Netz.LACK, 6)
			o.kugel(m + Vector3(0, 1.1, 0.85), Vector3(0.14, 0.12, 0.17), f, Netz.GLATT, Netz.LACK, 7, 5)
			o.kugel(m + Vector3(0, 1.04, 1.05), Vector3(0.06, 0.06, 0.12), DUNKEL, Netz.GLATT, Netz.LACK, 5, 3)


## Springbrunnen mit zwei Schalen. Plaetschern: kern/pools.gd
static func brunnen(n: RefCounted, p: Vector3, r: float) -> void:
	var wasser := Color(0.36, 0.66, 0.74)
	n.rolle(p, r, r, 0.55, STEIN, Netz.BETON, Netz.MATT, 12, Basis(), false)
	for i in 12:
		var w := TAU * (i + 0.5) / 12.0
		n.kiste(p + Vector3(cos(w) * r * 0.97, 0.58, sin(w) * r * 0.97), Vector3(0.34, 0.14, r * 0.55), WEISS, Netz.BETON, Netz.MATT, 0.0, -w)
	n.rolle(p + Vector3(0, 0.42, 0), r * 0.9, r * 0.9, 0.02, wasser, Netz.GLATT, Netz.LACK, 12)
	n.rolle(p, 0.24, 0.16, 1.5, STEIN, Netz.BETON, Netz.MATT, 8)
	n.rolle(p + Vector3(0, 1.3, 0), 0.25, r * 0.5, 0.25, WEISS, Netz.BETON, Netz.MATT, 12)
	n.rolle(p + Vector3(0, 1.54, 0), r * 0.44, r * 0.44, 0.03, wasser.lightened(0.15), Netz.GLATT, Netz.LACK, 12)
	n.rolle(p + Vector3(0, 1.5, 0), 0.12, 0.09, 0.8, STEIN, Netz.BETON, Netz.MATT, 7)
	n.rolle(p + Vector3(0, 2.2, 0), 0.12, r * 0.24, 0.16, WEISS, Netz.BETON, Netz.MATT, 10)
	n.kugel(p + Vector3(0, 2.5, 0), Vector3(0.14, 0.2, 0.14), GOLD, Netz.GLATT, Netz.METALL, 7, 5)
	n.fest_kiste(p + Vector3(0, 0.33, 0), Vector3(r * 1.55, 0.66, r * 1.55))
	n.fest_kiste(p + Vector3(0, 0.33, 0), Vector3(r * 1.55, 0.66, r * 1.55), PI * 0.25)
	n.fest_duenn(p + Vector3(0, 1.4, 0), Vector3(r * 0.6, 1.6, r * 0.6))
	n.plaetze.append(["brunnen", Transform3D(Basis.from_scale(Vector3.ONE * r), n.basis * (p + Vector3(0, 1.57, 0)))])


# ---------------------------------------------------------------- Terrasse

## Flache Liege, Kopf bei -z, Blick nach +z. belegt = hier sonnt sich jemand
static func liege(n: RefCounted, p: Vector3, dreh: float, rng: RandomNumberGenerator, belegt: bool) -> void:
	var alt := Kram.ein(n, p, dreh)
	var f: Color = [WEISS, Color(0.92, 0.88, 0.8), Color(0.5, 0.72, 0.8)][rng.randi() % 3]
	_k(n, -0.42, 0.42, 0.2, 0.26, -1.1, 1.1, HOLZ, Netz.BRETTER)
	_k(n, -0.38, 0.38, 0.26, 0.36, -1.06, 1.06, f, Netz.STOFF)
	_k(n.fuer_mittel(), -0.28, 0.28, 0.36, 0.45, -1.02, -0.72, f.darkened(0.12), Netz.STOFF)
	for x in [-0.36, 0.36]:
		for z in [-0.95, 0.95]:
			_k(n.fuer_klein(), x - 0.04, x + 0.04, 0.0, 0.2, z - 0.04, z + 0.04, HOLZ.darkened(0.2), Netz.BRETTER)
	n.fest_duenn(Vector3(0, 0.18, 0), Vector3(0.84, 0.36, 2.2))
	if belegt:
		n.platz("sonnen", Vector3(0, 0.36, 0.95), 0.0)
	# Tischchen mit Glas
	var k: RefCounted = n.fuer_klein()
	_k(k, 0.62, 1.0, 0.0, 0.4, -0.8, -0.42, WEISS)
	k.rolle(Vector3(0.8, 0.4, -0.6), 0.03, 0.045, 0.16, Color(0.95, 0.6, 0.3) if belegt else Color(0.7, 0.85, 0.9), Netz.GLATT, Netz.LACK, 6)
	Kram.setze(n, alt)


## Sofas im Viereck um eine Feuerschale
static func lounge(n: RefCounted, p: Vector3, rng: RandomNumberGenerator) -> void:
	var alt := Kram.ein(n, p)
	var f: Color = [Color(0.88, 0.85, 0.78), Color(0.45, 0.47, 0.5), Color(0.8, 0.72, 0.6)][rng.randi() % 3]
	for i in 3:
		var a := Kram.ein(n, Vector3([-1.95, 0.0, 1.95][i], 0, [0.0, -1.95, 0.0][i]), [PI * 0.5, 0.0, -PI * 0.5][i])
		_k(n, -1.1, 1.1, 0.08, 0.42, -0.45, 0.22, f, Netz.STOFF)
		_k(n, -1.1, 1.1, 0.42, 0.8, -0.5, -0.24, f.darkened(0.08), Netz.STOFF)
		for s in [-0.6, 0.1, 0.7]:
			n.fuer_klein().kiste(Vector3(s, 0.56, -0.18), Vector3(0.4, 0.34, 0.12), Color.from_hsv(rng.randf(), 0.5, 0.75), Netz.STOFF, Netz.MATT, 0.05, 0.0, false, Basis(Vector3.RIGHT, -0.25))
		n.fest_duenn(Vector3(0, 0.2, -0.11), Vector3(2.2, 0.4, 0.66))
		n.fest_duenn(Vector3(0, 0.42, -0.38), Vector3(2.2, 0.78, 0.2))
		for s in [-0.55, 0.55]:
			n.platz("sitzen", Vector3(s, 0, 0))
		Kram.setze(n, a)
	n.rolle(Vector3(0, 0, 0), 0.45, 0.62, 0.42, Color(0.4, 0.39, 0.38), Netz.BETON, Netz.MATT, 10, Basis(), false)
	n.rolle(Vector3(0, 0.33, 0), 0.55, 0.55, 0.03, Color(1.0, 0.42, 0.08), Netz.GLATT, Netz.LEUCHT, 9)
	n.fest_duenn(Vector3(0, 0.21, 0), Vector3(0.95, 0.42, 0.95))
	Kram.setze(n, alt)


## Bar mit Dach, Hockern, Flaschen und jemandem dahinter
static func bar(n: RefCounted, p: Vector3, rng: RandomNumberGenerator) -> void:
	var alt := Kram.ein(n, p)
	_k(n, -1.7, 1.7, 0.0, 1.05, 0.2, 0.65, HOLZ.darkened(0.25), Netz.BRETTER)
	_k(n, -1.85, 1.85, 1.05, 1.12, 0.1, 0.8, WEISS)
	_k(n, -1.7, 1.7, 0.0, 2.3, -1.45, -1.25, HOLZ, Netz.BRETTER)
	n.fest_duenn(Vector3(0, 0.56, 0.45), Vector3(3.7, 1.12, 0.6))
	n.fest_duenn(Vector3(0, 1.15, -1.35), Vector3(3.4, 2.3, 0.22))
	for x in [-1.75, 1.75]:
		_k(n, x - 0.06, x + 0.06, 0.0, 3.3, -1.45, -1.33, WEISS)
		_k(n, x - 0.06, x + 0.06, 0.0, 3.3, 0.68, 0.8, WEISS)
		n.fest_duenn(Vector3(x, 1.65, 0.74), Vector3(0.14, 3.3, 0.14))
	_k(n, -2.1, 2.1, 3.3, 3.45, -1.8, 1.2, WEISS)
	n.fest_kiste(Vector3(0, 3.37, -0.3), Vector3(4.2, 0.16, 3.0))
	n.fest_huelle(Vector3(0, 3.37, -0.3), Vector3(4.2, 0.16, 3.0))
	_k(n, -1.9, 1.9, 3.23, 3.29, 1.05, 1.1, LICHT, Netz.GLATT, Netz.LEUCHT)
	var k: RefCounted = n.fuer_klein()
	for y in [1.2, 1.7]:
		_k(k, -1.5, 1.5, y, y + 0.04, -1.25, -1.0, WEISS)
		for i in 9:
			k.rolle(Vector3(-1.35 + i * 0.33, y + 0.04, -1.12), 0.045, 0.025, 0.3, Color.from_hsv(rng.randf(), 0.6, 0.6), Netz.GLATT, Netz.LACK, 6)
	for i in 4:
		var x := -1.35 + i * 0.9
		k.rolle(Vector3(x, 0.0, 1.35), 0.2, 0.04, 0.05, STAHL, Netz.GLATT, Netz.METALL, 8)
		n.rolle(Vector3(x, 0.0, 1.35), 0.035, 0.035, 0.75, STAHL, Netz.GLATT, Netz.METALL, 5)
		n.rolle(Vector3(x, 0.74, 1.35), 0.2, 0.2, 0.08, Color(0.85, 0.82, 0.76), Netz.STOFF, Netz.MATT, 9)
		n.fest_duenn(Vector3(x, 0.4, 1.35), Vector3(0.36, 0.82, 0.36))
	n.platz("verkauf", Vector3(0, 0, -0.45))
	n.platz("sekt", Vector3(2.5, 0, 1.0), -2.2)
	Kram.setze(n, alt)


## Kunst: goldener Ring, Kugelstapel oder gedrehte Saeule
static func skulptur(n: RefCounted, p: Vector3, rng: RandomNumberGenerator) -> void:
	_k(n, p.x - 0.7, p.x + 0.7, p.y, p.y + 0.7, p.z - 0.7, p.z + 0.7, Color(0.2, 0.2, 0.21), Netz.BETON)
	n.fest_kiste(p + Vector3(0, 0.35, 0), Vector3(1.4, 0.7, 1.4))
	n.fest_duenn(p + Vector3(0, 1.7, 0), Vector3(0.9, 2.0, 0.6))
	match rng.randi() % 3:
		0:
			var punkte := []
			for i in 15:
				var w := TAU * i / 14.0
				punkte.append(p + Vector3(sin(w) * 0.9, 1.65 - cos(w) * 0.9, 0))
			n.schlauch(punkte, 0.14, GOLD, Netz.METALL, 8)
		1:
			for i in 3:
				n.kugel(p + Vector3(0, 1.15 + i * 0.75 - i * i * 0.06, 0), Vector3.ONE * (0.46 - i * 0.09), STAHL, Netz.GLATT, Netz.METALL, 12, 7)
		2:
			for i in 9:
				n.kiste(p + Vector3(0, 0.82 + i * 0.25, 0), Vector3(0.8, 0.23, 0.35), Color(0.8, 0.12, 0.2), Netz.GLATT, Netz.LACK, 0.0, i * 0.3)


# ---------------------------------------------------------------- Sport

## Tennisplatz 24 x 13 m laengs z, mit Zaun an den Enden
static func tennis(n: RefCounted, p: Vector3, farbe: Color, rng: RandomNumberGenerator) -> void:
	var alt := Kram.ein(n, p)
	var o := 0.045
	n.platte(Vector3(-9.0, o, 17.5), Vector3(9.0, o, 17.5), Vector3(9.0, o, -17.5), Vector3(-9.0, o, -17.5), Color(0.3, 0.45, 0.33), Netz.ASPHALT)
	n.platte(Vector3(-5.5, o + 0.015, 11.9), Vector3(5.5, o + 0.015, 11.9), Vector3(5.5, o + 0.015, -11.9), Vector3(-5.5, o + 0.015, -11.9), farbe, Netz.ASPHALT)
	var l := func(x0: float, x1: float, z0: float, z1: float) -> void:
		n.platte(Vector3(x0, o + 0.03, z1), Vector3(x1, o + 0.03, z1), Vector3(x1, o + 0.03, z0), Vector3(x0, o + 0.03, z0), WEISS)
	for x in [-5.45, -4.1, 4.02, 5.37]:
		l.call(x, x + 0.08, -11.9, 11.9)
	for z in [-11.88, -6.4, 6.32, 11.8]:
		l.call(-5.45, 5.45, z, z + 0.08)
	l.call(-0.04, 0.04, -6.4, 6.4)
	# Netz
	for s in [-6.2, 6.2]:
		n.rolle(Vector3(s, 0, 0), 0.05, 0.05, 1.1, DUNKEL, Netz.GLATT, Netz.MATT, 6)
	_k(n, -6.2, 6.2, 0.98, 1.06, -0.02, 0.02, WEISS)
	var k: RefCounted = n.fuer_mittel()
	for i in 31:
		_k(k, -6.2 + i * 0.41, -6.18 + i * 0.41, 0.05, 1.0, -0.008, 0.008, DUNKEL)
	for y in [0.2, 0.4, 0.6, 0.8]:
		_k(k, -6.2, 6.2, y, y + 0.015, -0.008, 0.008, DUNKEL)
	n.fest_duenn(Vector3(0, 0.53, 0), Vector3(12.5, 1.06, 0.1))
	# Zaun: gruene Pfosten mit duennem Gitter
	for z in [-17.6, 17.6]:
		for i in 7:
			var x := -9.0 + i * 3.0
			n.rolle(Vector3(x, 0, z), 0.045, 0.045, 3.0, Color(0.14, 0.3, 0.2), Netz.GLATT, Netz.MATT, 5)
		for y in [0.1, 1.0, 2.0, 2.95]:
			_k(k, -9.0, 9.0, y, y + 0.03, z - 0.015, z + 0.015, Color(0.14, 0.3, 0.2))
		for i in 60:
			_k(n.fuer_klein(), -9.0 + i * 0.3, -8.985 + i * 0.3, 0.1, 2.95, z - 0.006, z + 0.006, Color(0.2, 0.36, 0.26))
		n.fest_duenn(Vector3(0, 1.5, z), Vector3(18.0, 3.0, 0.1))
	Garten.sitz(n, Vector3(-8.0, 0.03, 0.0), PI * 0.5, 1.8, WEISS)
	for i in 5:
		n.ding("ball", Vector3(rng.randf_range(-7.0, 7.0), 0.24, rng.randf_range(-15.0, 15.0)), 0.0, Color(0.85, 0.95, 0.3)) if i < 2 else k.kugel(Vector3(rng.randf_range(-5.0, 5.0), 0.1, rng.randf_range(-11.0, 11.0)), Vector3(0.04, 0.04, 0.04), Color(0.85, 0.95, 0.2), Netz.GLATT, Netz.MATT, 5, 3)
	n.platz("handy", Vector3(-7.4, 0.05, 2.4), PI * 0.5)
	Kram.setze(n, alt)


## Golfgruen mit Fahnen, Sandbunker und Golfwagen
static func golf(n: RefCounted, p: Vector3, rng: RandomNumberGenerator) -> void:
	var alt := Kram.ein(n, p)
	var fleck := func(m: Vector3, rx: float, rz: float, f: Color, schicht: int, y: float) -> void:
		var ecken := []
		for i in 18:
			var w := TAU * i / 18.0
			var r := 1.0 + 0.13 * sin(w * 3.0 + m.x)
			ecken.append(m + Vector3(cos(w) * rx * r, y, -sin(w) * rz * r))
		for i in 18:
			n.platte(m + Vector3(0, y, 0), ecken[i], ecken[(i + 1) % 18], ecken[(i + 1) % 18], f, schicht)
	fleck.call(Vector3.ZERO, 15.0, 9.5, Color(0.42, 0.66, 0.26), Netz.GRAS, 0.03)
	fleck.call(Vector3(5.0, 0, 2.0), 6.0, 4.4, Color(0.5, 0.76, 0.32), Netz.GRAS, 0.045)
	fleck.call(Vector3(-6.0, 0, -2.0), 5.0, 3.6, Color(0.5, 0.76, 0.32), Netz.GRAS, 0.045)
	fleck.call(Vector3(-2.0, 0, 6.4), 3.2, 1.6, Color(0.9, 0.82, 0.62), Netz.KIES, 0.06)
	fleck.call(Vector3(12.4, 0, -3.4), 2.0, 2.6, Color(0.9, 0.82, 0.62), Netz.KIES, 0.06)
	for f in [[Vector3(6.0, 0.05, 2.4), Color(0.85, 0.16, 0.12)], [Vector3(-7.0, 0.05, -2.6), Color(0.95, 0.8, 0.15)]]:
		var o: Vector3 = f[0]
		n.rolle(o, 0.02, 0.02, 2.3, WEISS, Netz.GLATT, Netz.MATT, 5)
		for d in [0.0, PI]:
			var q := Kram.ein(n, o, d)
			n.platte(Vector3(0, 1.85, 0.01), Vector3(0.6 if d == 0.0 else -0.6, 2.07, 0.01), Vector3(0, 2.29, 0.01), Vector3(0, 2.29, 0.01), f[1], Netz.STOFF)
			Kram.setze(n, q)
		n.fuer_klein().rolle(o, 0.07, 0.07, 0.01, DUNKEL, Netz.GLATT, Netz.MATT, 7)
		n.platz("handy", o + Vector3(1.6, 0, 1.2), 3.6)
	# Golfwagen
	var a := Kram.ein(n, Vector3(-11.0, 0, 7.4), 1.2)
	_k(n, -0.6, 0.6, 0.3, 0.55, -1.2, 1.2, WEISS, Netz.GLATT, Netz.LACK)
	_k(n, -0.55, 0.55, 0.55, 0.85, -0.5, 0.05, Color(0.75, 0.6, 0.42), Netz.STOFF)
	_k(n, -0.55, 0.55, 0.85, 1.3, -0.62, -0.48, Color(0.75, 0.6, 0.42), Netz.STOFF)
	_k(n, -0.6, 0.6, 0.55, 0.95, 0.85, 1.2, WEISS, Netz.GLATT, Netz.LACK)
	_k(n, -0.68, 0.68, 1.95, 2.03, -1.1, 1.0, WEISS)
	for s in [-0.6, 0.6]:
		for z in [-0.95, 0.9]:
			_k(n, s - 0.025, s + 0.025, 0.5, 1.95, z - 0.025, z + 0.025, DUNKEL)
		for z in [-0.8, 0.8]:
			n.rolle(Vector3(s - 0.08, 0.23, z), 0.23, 0.23, 0.16, DUNKEL, Netz.GLATT, Netz.MATT, 9, Basis(Vector3.BACK, -PI * 0.5))
	n.fest_kiste(Vector3(0, 1.0, 0), Vector3(1.35, 2.0, 2.4))
	Kram.setze(n, a)
	Kram.setze(n, alt)


# ---------------------------------------------------------------- Party und Hubschrauber

## Pult mit zwei Boxentuermen, Blick nach -z zum Pool. Musik: kern/pools.gd
static func buehne(n: RefCounted, p: Vector3, rng: RandomNumberGenerator) -> void:
	var alt := Kram.ein(n, p, PI)
	_k(n, -5.0, 5.0, 0.0, 0.35, -2.4, 1.8, DUNKEL, Netz.BRETTER)
	n.fest_kiste(Vector3(0, 0.175, -0.3), Vector3(10.0, 0.35, 4.2))
	_k(n, -5.0, 5.0, 0.12, 0.2, 1.8, 1.86, Color(1.0, 0.3, 0.7), Netz.GLATT, Netz.LEUCHT)
	_k(n, -1.4, 1.4, 0.35, 1.4, 0.1, 0.8, WEISS)
	_k(n, -1.5, 1.5, 1.4, 1.46, 0.05, 0.85, DUNKEL)
	n.fest_duenn(Vector3(0, 0.9, 0.45), Vector3(3.0, 1.1, 0.8))
	var k: RefCounted = n.fuer_klein()
	for s in [-0.75, 0.75]:
		k.rolle(Vector3(s, 1.46, 0.45), 0.24, 0.24, 0.05, STAHL, Netz.GLATT, Netz.METALL, 10)
	for i in 8:
		_k(k, -0.35 + i * 0.09, -0.3 + i * 0.09, 1.46, 1.5, 0.3, 0.6, Color.from_hsv(i / 8.0, 0.8, 1.0), Netz.GLATT, Netz.LEUCHT)
	for s in [-1.0, 1.0]:
		_k(n, s * 3.8 - 0.65, s * 3.8 + 0.65, 0.35, 2.75, -0.4, 0.7, Color(0.1, 0.1, 0.11))
		n.fest_kiste(Vector3(s * 3.8, 1.55, 0.15), Vector3(1.3, 2.4, 1.1))
		for y in [0.95, 1.95]:
			n.rolle(Vector3(s * 3.8, y, 0.7), 0.42, 0.42, 0.04, Color(0.24, 0.24, 0.26), Netz.GLATT, Netz.MATT, 11, Basis(Vector3.RIGHT, PI * 0.5))
			n.rolle(Vector3(s * 3.8, y, 0.73), 0.16, 0.12, 0.05, STAHL, Netz.GLATT, Netz.METALL, 8, Basis(Vector3.RIGHT, PI * 0.5))
	# Traverse mit bunten Lampen
	for s in [-4.8, 4.8]:
		n.rolle(Vector3(s, 0.35, -1.9), 0.09, 0.09, 4.0, STAHL, Netz.GLATT, Netz.METALL, 6)
		n.fest_duenn(Vector3(s, 2.3, -1.9), Vector3(0.2, 4.0, 0.2))
	_k(n, -4.9, 4.9, 4.25, 4.45, -2.0, -1.8, STAHL, Netz.GLATT, Netz.METALL)
	for i in 7:
		n.kugel(Vector3(-4.2 + i * 1.4, 4.1, -1.8), Vector3(0.17, 0.17, 0.17), Color.from_hsv(i / 7.0, 0.65, 1.0), Netz.GLATT, Netz.LEUCHT, 7, 5)
	n.platz("verkauf", Vector3(0, 0.35, -0.55))
	Kram.setze(n, alt)
	n.platz("musik", p + Vector3(0, 1.5, 0))
	rng.randf()


static func hubschrauber(n: RefCounted, p: Vector3, rng: RandomNumberGenerator) -> void:
	# Landeplatz: runde Betonplatte mit H
	var alt := Kram.ein(n, p)
	n.rolle(Vector3(0, 0, 0), 9.0, 9.0, 0.3, Color(0.42, 0.43, 0.45), Netz.BETON, Netz.MATT, 12)
	n.fest_dach(range(12).map(func(i): return Vector3(cos(TAU * i / 12.0) * 9.0, 0.3, sin(TAU * i / 12.0) * 9.0)) + range(12).map(func(i): return Vector3(cos(TAU * i / 12.0) * 9.0, -0.3, sin(TAU * i / 12.0) * 9.0)))
	for i in 24:
		var w := TAU * i / 24.0
		n.kiste(Vector3(cos(w) * 7.4, 0.32, sin(w) * 7.4), Vector3(0.35, 0.03, 1.97), Color(0.95, 0.8, 0.2), Netz.GLATT, Netz.MATT, 0.0, -w)
		if i % 3 == 0:
			n.kugel(Vector3(cos(w) * 8.6, 0.36, sin(w) * 8.6), Vector3(0.12, 0.1, 0.12), Color(0.3, 1.0, 0.5), Netz.GLATT, Netz.LEUCHT, 6, 4)
	for s in [-1.0, 1.0]:
		_k(n, s * 4.6 - 0.35, s * 4.6 + 0.35, 0.3, 0.335, -2.6, 2.6, WEISS)
	Kram.setze(n, alt)
	alt = Kram.ein(n, p + Vector3(0, 0.3, 0), 0.5)
	var lack := Color(0.1, 0.12, 0.2)
	n.kugel(Vector3(0, 1.75, 0.3), Vector3(1.05, 1.1, 2.1), lack, Netz.GLATT, Netz.LACK, 12, 7)
	n.kugel(Vector3(0, 1.85, 1.05), Vector3(0.95, 0.9, 1.5), Color(0.14, 0.22, 0.3), Netz.GLATT, Netz.METALL, 12, 7)
	n.rolle(Vector3(0, 1.95, -1.2), 0.5, 0.16, 4.6, lack, Netz.GLATT, Netz.LACK, 9, Basis(Vector3.RIGHT, -PI * 0.5))
	_k(n, -0.05, 0.05, 1.7, 3.2, -6.0, -5.3, GOLD, Netz.GLATT, Netz.LACK)
	_k(n, -1.0, 1.0, 2.0, 2.06, -5.3, -4.8, lack, Netz.GLATT, Netz.LACK)
	n.kiste(Vector3(0.14, 2.5, -5.6), Vector3(0.03, 1.5, 0.14), STAHL, Netz.GLATT, Netz.METALL, 0.0, 0.0, false, Basis(Vector3.RIGHT, 0.6))
	_k(n, -0.45, 0.45, 2.7, 3.05, -0.9, 0.8, lack, Netz.GLATT, Netz.LACK)
	n.rolle(Vector3(0, 3.0, 0), 0.1, 0.08, 0.5, STAHL, Netz.GLATT, Netz.METALL, 7)
	for i in 4:
		n.kiste(Vector3(0, 3.45, 0) + Vector3(cos(PI * 0.5 * i + 0.3), 0, sin(PI * 0.5 * i + 0.3)) * 2.6, Vector3(5.2, 0.05, 0.28), DUNKEL, Netz.GLATT, Netz.MATT, 0.0, -(PI * 0.5 * i + 0.3))
	for s in [-0.95, 0.95]:
		n.schlauch([Vector3(s, 0.05, -1.6), Vector3(s, 0.05, 1.7), Vector3(s, 0.3, 2.1)], 0.06, STAHL, Netz.METALL, 6)
		for z in [-0.8, 0.9]:
			n.schlauch([Vector3(s, 0.05, z), Vector3(s * 0.6, 0.95, z)], 0.045, STAHL, Netz.METALL, 5)
		_k(n, s * 1.04 - 0.01, s * 1.04 + 0.01, 1.2, 1.26, -1.0, 1.4, GOLD, Netz.GLATT, Netz.METALL)
	n.fest_kiste(Vector3(0, 1.55, 0.3), Vector3(2.0, 2.9, 3.8))
	n.fest_duenn(Vector3(0, 1.95, -3.6), Vector3(0.6, 0.7, 4.4))
	n.fest_duenn(Vector3(0, 2.45, -5.65), Vector3(0.2, 1.5, 0.8))
	Kram.setze(n, alt)
	n.platz("handy", p + Vector3(4.6, 0.33, 3.4), 0.6)
	rng.randf()


## Breite Steintreppe von (z0, y0) hinauf nach -z bis (z1, y1), mit Mauern aus Stein
static func treppe(n: RefCounted, x: float, z0: float, y0: float, z1: float, y1: float) -> void:
	var zahl := roundi((y1 - y0) / 0.18)
	var b := 1.5
	var tritt := (z0 - z1) / zahl
	for i in zahl:
		var y := y0 + (y1 - y0) * (i + 1) / zahl
		_k(n, x - b, x + b, y - 0.5, y, z0 - (i + 1) * tritt, z0 - i * tritt, WEISS.darkened(0.05 * (i % 2)), Netz.BETON)
	var h := (y1 - y0) / zahl
	n.fest_dach([Vector3(x - b, y0 + h, z0), Vector3(x + b, y0 + h, z0), Vector3(x - b, y1, z1 + tritt), Vector3(x + b, y1, z1 + tritt), Vector3(x - b, y1, z1), Vector3(x + b, y1, z1),
		Vector3(x - b, y0, z0 + tritt), Vector3(x + b, y0, z0 + tritt), Vector3(x - b, y0 - 1.5, z0), Vector3(x + b, y0 - 1.5, z0), Vector3(x - b, y1 - 1.5, z1), Vector3(x + b, y1 - 1.5, z1)])
	for s in [-1.0, 1.0]:
		var q: float = x + s * (b + 0.08)
		n.schlauch([Vector3(q, y0 + 0.95, z0), Vector3(q, y1 + 0.95, z1)], 0.04, STAHL, Netz.METALL, 6)
		for i in 7:
			var t := (i + 0.5) / 7.0
			var m := Vector3(q, lerpf(y0, y1, t), lerpf(z0, z1, t))
			_k(n.fuer_mittel(), q - 0.02, q + 0.02, m.y, m.y + 0.95, m.z - 0.02, m.z + 0.02, STAHL, Netz.GLATT, Netz.METALL)
			n.fest_duenn(m + Vector3(0, 0.45, 0), Vector3(0.1, 1.0, (z0 - z1) / 7.0))
