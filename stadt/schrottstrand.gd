extends RefCounted
## Das Ufer unter dem Armenviertel: graue Boeschung voller Muell, zerbrochener Beton, Huetten aus Containern,
## Feuertonnen und ein gestrandeter, verrosteter Frachter, auf den man klettern kann. Alles in Weltkoordinaten.

const Plan := preload("res://stadt/plan.gd")
const Netz := preload("res://bau/netz.gd")
const Hang := preload("res://stadt/schlucht.gd")
const Kram := preload("res://stadt/siedlung_kram.gd")
const Baum := preload("res://stadt/baum.gd")
const Schiffe := preload("res://stadt/schiffe.gd")

const BETON := Color(0.56, 0.55, 0.51)
const ERDE := Color(0.46, 0.42, 0.36)
const SAND := Color(0.54, 0.51, 0.45)
const ROT := ["#9a4a2e", "#3f6a7c", "#7a7f4a", "#8a8580", "#a8702e", "#5b4a6a"]


static func _k(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	Kram._k(n, x0, x1, y0, y1, z0, z1, farbe, schicht, art)


static func sand(x: float) -> float:
	return Plan.hang_roh(x, 400.0)


static func baue(n: RefCounted, zelle: Vector2i, m: Vector3, rng: RandomNumberGenerator) -> void:
	Kram.setze(n, Transform3D())
	var zs := Hang.schritte(zelle, 12.5)
	var z0: float = zs[0]
	var z1: float = zs[-1]
	Hang.gelaende(n, [570.0, Plan.KLIPPE, 574.0, 577.5, 581.0, 584.5, Plan.KLIPPE_FUSS], Hang.schritte(zelle, 5.5), func(_x: float, _z: float) -> Color: return ERDE.lerp(Color(0.5, 0.49, 0.45), rng.randf()), Netz.FELS, 0.02, 6.0, 1.0)
	var tr: float = m.z - 57.0
	Hang.bruestung(n, zelle, 570.35, [[tr - 1.35, tr + 1.35]] if zelle.y == 4 else [], rng)
	# Muell und Gestruepp auf der Boeschung
	for i in 70:
		var z := rng.randf_range(z0 + 1.0, z1 - 1.0)
		if zelle.y == 4 and absf(z - tr) < 2.6:
			continue
		var x := rng.randf_range(572.0, 587.0)
		var p := Vector3(x, Plan.hang_roh(x, z), z)
		match i % 5:
			0: Baum.busch(n, p, rng.randf_range(0.4, 1.0), rng)
			1: Hang.fels(n, p, rng.randf_range(0.5, 1.4), ERDE, rng, p.y < 3.0)
			2: Kram.reifen(n, p - Vector3(0, 0.1, 0), 1)
			_:
				n.kiste(p, Vector3(rng.randf_range(0.4, 1.4), rng.randf_range(0.1, 0.5), rng.randf_range(0.4, 1.1)), Color.html(ROT[i % 6]).darkened(0.1), Netz.BLECH, Netz.MATT, 0.0, rng.randf() * 3.0, false, Basis(Vector3.BACK, rng.randf_range(-1.0, 0.0)))
	# alter Fahrweg aus Platten, viele fehlen oder sind gekippt
	for a in [588.0, 594.0]:
		var z := z0
		while z < z1 - 0.5:
			var bis := minf(z + 6.2, z1)
			if rng.randf() < 0.8:
				var schief := rng.randf() < 0.3
				var b := Basis(Vector3.RIGHT, rng.randf_range(-0.05, 0.05)) * Basis(Vector3.BACK, rng.randf_range(-0.05, 0.05)) if schief else Basis()
				Hang.brocken(n, Vector3(a + 3.0, -0.08, (z + bis) * 0.5), Vector3(5.9, 0.4, bis - z - 0.12), b, BETON.darkened(rng.randf() * 0.16))
			z = bis
	Hang.gelaende(n, [Plan.KLIPPE_FUSS, 598.0, Plan.SAND, 612.0, 621.0, 630.0, 637.0, 642.0, Plan.SAND_ENDE], zs, func(x: float, _z: float) -> Color: return SAND.darkened(rng.randf() * 0.07 + (0.0 if x < 636.0 else 0.2)), Netz.KIES, 0.03, 3.0)
	# zerbrochene Kaimauer im Sand
	var z := z0 + 8.0
	var i := 0
	while z < z1 - 6.0:
		if not (zelle.y == 3 and i in [3, 4]):
			var kipp := rng.randf_range(-0.22, 0.22)
			Hang.brocken(n, Vector3(616.0 + rng.randf_range(-1.6, 1.6), sand(616.0) + 0.5 + rng.randf_range(-0.6, 0.4), z), Vector3(2.6, 2.8, 11.0), Basis(Vector3.UP, rng.randf_range(-0.12, 0.12)) * Basis(Vector3.BACK, kipp) * Basis(Vector3.RIGHT, rng.randf_range(-0.05, 0.05)), BETON.darkened(rng.randf() * 0.12))
		z += 15.5
		i += 1
	# Brocken und Tetrapoden bis ins Wasser
	for k in 34:
		var p := Vector3(rng.randf_range(607.0, 646.0), 0, rng.randf_range(z0 + 3.0, z1 - 3.0))
		if zelle.y == 3 and p.z < 440.0 and p.x > 624.0:
			continue             # dort liegt das Schiff
		p.y = sand(p.x) + 0.1
		if k % 3 == 0:
			_tetrapod(n, p + Vector3(0, 0.75, 0), rng)
		else:
			Hang.fels(n, p, rng.randf_range(0.5, 1.2), BETON, rng)
	if zelle.y == 3:
		_molenrest(n, rng)
		_frachter(n, rng)
	else:
		_boote(n, rng)
		Hang.treppe(n, Vector3(570.2, Plan.STEIGUNG + Plan.KANTE, tr), Vector3(592.4, 0.15, tr), BETON, Kram.ROST)
	_huetten(n, zelle, z0, z1, tr if zelle.y == 4 else 999.0, rng)
	var T := Transform3D(Basis(), Vector3(m.x, Plan.STEIGUNG * Plan.stufe(zelle), m.z))
	Kram.setze(n, T)
	load("res://stadt/siedlung.gd")._strassenrand(n, zelle, T, 3, rng)
	Kram.setze(n, Transform3D())
	n.nimm_mittel()


static func _tetrapod(n: RefCounted, p: Vector3, rng: RandomNumberGenerator) -> void:
	var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3))
	for r: Vector3 in [Vector3(0, 1, 0), Vector3(0.94, -0.33, 0), Vector3(-0.47, -0.33, 0.82), Vector3(-0.47, -0.33, -0.82)]:
		var y := (b * r).normalized()
		var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.FORWARD).normalized()
		n.rolle(p - y * 0.1, 0.52, 0.32, 1.25, BETON.darkened(rng.randf() * 0.12), Netz.BETON, Netz.MATT, 7, Basis(x, y, x.cross(y)))
	n.fest_dach([p + b * Vector3(0, 1.1, 0), p + b * Vector3(0.95, -0.7, 0.2), p + b * Vector3(0.95, -0.7, -0.2), p + b * Vector3(-0.5, -0.7, 0.9), p + b * Vector3(-0.5, -0.7, -0.9)])


## Rest einer Mole neben dem Hafen: gekippte Platten
static func _molenrest(n: RefCounted, rng: RandomNumberGenerator) -> void:
	for i in 8:
		var x := 607.5 + i * 6.8
		Hang.brocken(n, Vector3(x, -2.2 - i * 0.22 + rng.randf_range(-0.2, 0.2), 324.4 + rng.randf_range(-0.2, 0.3)), Vector3(6.6, 5.0, 3.6), Basis(Vector3.RIGHT, rng.randf_range(-0.08, 0.08)) * Basis(Vector3.BACK, rng.randf_range(-0.09, 0.05)), BETON.darkened(rng.randf() * 0.15))


## Der Frachter liegt schief auf dem Strand, Bug zum Land
static func _frachter(n: RefCounted, rng: RandomNumberGenerator) -> void:
	var o := Netz.new()
	o.klein = Netz.new()
	Schiffe.frachter(o, rng)
	var t := Transform3D(Basis(Vector3.UP, 0.42) * Basis(Vector3.BACK, 0.13) * Basis(Vector3.RIGHT, 0.045), Vector3(652.0, 1.9, 388.0))
	var rost := Color(0.4, 0.21, 0.12)
	Hang.schief(n, o, t, func(c: Color, _s: int) -> Color:
		var neu := c.lerp(rost, 0.62).darkened(0.08)
		neu.a = c.a
		return neu)
	for q in o.dinge + o.klein.dinge:
		var a: Transform3D = t * (q[1] as Transform3D)
		n.ding(q[0], a.origin + Vector3(0, 0.1, 0), 0.42, q[2])
	# Rostloecher und Schmierereien an der Seite zum Strand
	Kram.setze(n, Transform3D())
	for i in 7:
		var p := t * Vector3(-6.54, -2.2 + (i % 3) * 1.2, -24.0 + i * 7.0)
		n.kiste(p, Vector3(0.12, 0.7 + (i % 2) * 0.5, 1.2), Color(0.09, 0.07, 0.06), Netz.GLATT, Netz.MATT, 0.0, 0.0, false, t.basis)
	# Seil und Leiter aus Brettern hinauf
	var u := Vector3(633.0, sand(633.0), 397.0)
	var deck := t * Vector3(-5.4, 1.75, 4.0)
	_steg(n, u, deck, 1.5)
	n.platz("trinken", u + Vector3(-2.0, 0.2, 2.0), 1.0)
	n.platz("gebeugt", u + Vector3(-3.0, 0.3, -3.0), 0.0)


## Schraege Bohle von a hinauf nach b (beliebige Richtung)
static func _steg(n: RefCounted, a: Vector3, b: Vector3, breit: float) -> void:
	var d := b - a
	var flach := Vector3(d.x, 0, d.z).normalized()
	var quer := Vector3(-flach.z, 0, flach.x)
	var x := d.normalized()
	var basis := Basis(x, quer.cross(x), quer)
	if basis.y.y < 0.0:
		basis = Basis(x, -basis.y, -quer)
	n.kiste((a + b) * 0.5, Vector3(d.length() + 0.4, 0.12, breit), Color(0.45, 0.35, 0.25), Netz.BRETTER, Netz.MATT, 0.0, 0.0, false, basis)
	Hang.brocken_fest(n, Transform3D(basis, (a + b) * 0.5), Vector3(d.length() + 0.4, 0.14, breit))
	for i in int(d.length() / 0.9):
		n.fuer_mittel().kiste(a + x * (0.6 + i * 0.9) + basis.y * 0.08, Vector3(0.1, 0.06, breit), Color(0.36, 0.28, 0.2), Netz.BRETTER, Netz.MATT, 0.0, 0.0, false, basis)


## Kaputte Fischerboote
static func _boote(n: RefCounted, rng: RandomNumberGenerator) -> void:
	for i in 4:
		var o := Netz.new()
		o.klein = Netz.new()
		Schiffe.kutter(o, Color.html(["#5a7a86", "#8a4a34", "#6a6a5a", "#7a6a8a"][i]), "")
		var x := 622.0 + (i % 2) * 7.0
		var t := Transform3D(Basis(Vector3.UP, 0.7 + i * 1.7) * Basis(Vector3.BACK, 0.3 if i % 2 else -0.26), Vector3(x, sand(x) + 5.0, 466.0 + i * 24.0))
		Hang.schief(n, o, t, func(c: Color, _s: int) -> Color:
			var neu := c.lerp(Color(0.42, 0.36, 0.3), 0.45)
			neu.a = c.a
			return neu)
	# eingestuerzter Steg
	for i in 5:
		var x := 634.0 + i * 5.5
		for s in [-1.0, 1.0]:
			n.rolle(Vector3(x, -7.0, 548.0 + s * 1.6), 0.24, 0.2, 6.4 - (i % 3) * 0.8, Color(0.3, 0.24, 0.18), Netz.BRETTER, Netz.MATT, 6)
			n.fest_kiste(Vector3(x, -4.0, 548.0 + s * 1.6), Vector3(0.4, 5.6, 0.4))
		if i < 4:
			Hang.brocken(n, Vector3(x + 2.4, -1.6 - i * 0.55, 548.0), Vector3(5.6, 0.2, 3.2), Basis(Vector3.BACK, rng.randf_range(-0.16, 0.02)) * Basis(Vector3.RIGHT, rng.randf_range(-0.1, 0.1)), Color(0.4, 0.33, 0.25), Netz.BRETTER)


## Huetten aus Containern am Fuss der Boeschung
static func _huetten(n: RefCounted, zelle: Vector2i, z0: float, z1: float, frei: float, rng: RandomNumberGenerator) -> void:
	var z := z0 + 9.0
	var i := zelle.y * 3
	while z < z1 - 7.0:
		if absf(z - frei) < 9.0:
			z += 6.0
			continue
		var f := Color.html(ROT[i % 6])
		var x := 602.6 + rng.randf_range(-0.6, 0.6)
		var y := 0.13
		var alt := Kram.ein(n, Vector3(x, y, z), rng.randf_range(-0.1, 0.1))
		# Container, Tuer zur Boeschung hin
		_k(n, -1.25, 1.25, 0.0, 2.6, -3.0, 3.0, f, Netz.BLECH)
		n.fest_kiste(Vector3(0, 1.0, 0), Vector3(2.5, 3.2, 6.0))
		_k(n, -1.31, -1.25, 0.0, 2.1, -0.6, 0.6, Color(0.2, 0.17, 0.15), Netz.BRETTER)
		_k(n, -1.3, -1.25, 1.2, 1.9, 1.3, 2.3, Color(1.0, 0.75, 0.4) if i % 2 else Color(0.12, 0.13, 0.14), Netz.GLATT, Netz.LEUCHT if i % 2 else Netz.METALL)
		# Vordach aus Wellblech auf Latten
		n.kiste(Vector3(-2.7, 2.45, 0), Vector3(3.2, 0.06, 5.0), Color(0.5, 0.45, 0.4), Netz.BLECH, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.BACK, 0.13))
		n.fest_huelle(Vector3(-2.7, 2.45, 0), Vector3(3.2, 0.5, 5.0))
		n.fest_schraeg(Vector3(-2.7, 2.45, 0), Vector3(3.2, 0.08, 5.0), Basis(Vector3.BACK, 0.13))
		for s in [-2.3, 2.3]:
			_k(n, -4.2, -4.1, -0.1, 2.25, s - 0.05, s + 0.05, Color(0.4, 0.31, 0.22), Netz.BRETTER)
			n.fest_duenn(Vector3(-4.15, 1.1, s), Vector3(0.14, 2.3, 0.14))
		if i % 3 == 0:
			# zweiter Container obendrauf, schief
			_k(n, -1.2, 1.25, 2.6, 5.2, -2.2, 3.6, Color.html(ROT[(i + 2) % 6]), Netz.BLECH)
			n.fest_kiste(Vector3(0, 3.9, 0.7), Vector3(2.45, 2.6, 5.8))
			_k(n, -1.24, -1.2, 3.7, 4.5, 0.6, 1.8, Color(1.0, 0.75, 0.4), Netz.GLATT, Netz.LEUCHT)
		else:
			Kram.reifen(n, Vector3(0.2, 2.6, -1.5), 1)
			load("res://stadt/siedlung.gd")._schuessel(n, Vector3(1.22, 2.6, 2.4))
		var w := Kram.ein(n, Vector3(1.26, 0, 0), PI * 0.5)
		Kram.bild(n, 0.0, 0.7, 1.2, rng)
		Kram.setze(n, w)
		Kram.setze(n, alt)
		match i % 4:
			0:
				Kram.feuertonne(n, Vector3(x - 6.4, y, z + 4.6))
				Kram.sofa(n, Vector3(x - 6.4, y, z + 7.4), PI, rng)
			1:
				Kram.waesche(n, Vector3(x - 2.0, y, z + 4.6), 0.0, 5.0, rng)
				n.platz("hocken", Vector3(x - 3.0, y, z - 1.0), -PI * 0.5)
			2:
				Kram.sperrmuell(n, Vector3(x - 1.4, y, z + 5.6), 0.0, rng)
				n.platz("rauchen", Vector3(x - 1.9, y, z + 1.6), -PI * 0.5)
			3:
				Kram.auto(n, Vector3(x - 9.0, y, z + 5.0), PI * 0.5 + 0.2, ["kombi", "limousine"][i % 2], Color(0.28, 0.2, 0.16), false)
				n.platz("trinken", Vector3(x - 3.2, y, z + 0.4), -1.2)
		Kram.streu(n, Vector3(x + 4.0, sand(x + 4.0) + 0.05, z), 2.4, 10, rng, 5.0)
		Kram.streu(n, Vector3(594.0, 0.14, z), 5.0, 14, rng, 6.0)
		z += 14.5
		i += 1
