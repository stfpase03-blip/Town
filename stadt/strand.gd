extends RefCounted
## Der Strand unter dem Reichenviertel: Klippe, Promenade mit Palmen, Sand mit Schirmen und Rettungstuermen,
## bunte Strandhaeuser auf Stelzen, Seebruecke mit Buden, Gasthaus und Riesenrad (es dreht sich: kern/riesenrad.gd).
## Alles in Weltkoordinaten. Hoehen: Plan.hang_roh (Promenade y = 0, der Sand faellt bis unter Wasser).

const Plan := preload("res://stadt/plan.gd")
const Netz := preload("res://bau/netz.gd")
const Hang := preload("res://stadt/schlucht.gd")
const Kram := preload("res://stadt/siedlung_kram.gd")
const Luxus := preload("res://stadt/villen_kram.gd")
const Villa := preload("res://stadt/villa.gd")
const Garten := preload("res://stadt/wohngarten.gd")
const Baum := preload("res://stadt/baum.gd")
const Schrift := preload("res://bau/schrift.gd")
const Fluss := preload("res://stadt/fluss.gd")

const SAND := Color(0.91, 0.82, 0.63)
const FELS := Color(0.72, 0.6, 0.45)
const PLATTEN := Color(0.83, 0.77, 0.67)
const HOLZ := Color(0.58, 0.45, 0.32)
const WEISS := Color(0.95, 0.94, 0.91)
const BUNT := ["#d8433a", "#f2f0e8", "#2f7fc0", "#f0b429", "#38a08a", "#e8784a"]

const Y := 0.15                    # Promenade
const STEG := 0.6                  # Deck der Seebruecke
const STEG_Z := -378.0             # ihre Mitte
const RAD := Vector3(728.0, 20.4, -378.0)      # Nabe des Riesenrads
const RAD_R := 16.5


static func _k(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	Kram._k(n, x0, x1, y0, y1, z0, z1, farbe, schicht, art)


static func _kf(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	Hang._kf(n, x0, x1, y0, y1, z0, z1, farbe, schicht, art)


static func sand(x: float) -> float:
	return Plan.hang_roh(x, -400.0)


static func baue(n: RefCounted, zelle: Vector2i, m: Vector3, rng: RandomNumberGenerator) -> void:
	Kram.setze(n, Transform3D())
	var zs := Hang.schritte(zelle, 12.5)
	var z0: float = zs[0]
	var z1: float = zs[-1]
	# Klippe
	Hang.gelaende(n, [570.0, Plan.KLIPPE, 574.0, 577.5, 581.0, 584.5, Plan.KLIPPE_FUSS], Hang.schritte(zelle, 5.5), func(_x: float, _z: float) -> Color: return FELS.lerp(Color(0.62, 0.48, 0.33), rng.randf()), Netz.FELS, 0.02, 6.0, 1.3)
	var tr: float = m.z - 55.0           # hier geht die Treppe hinunter
	var luecken := [[tr - 1.35, tr + 1.35]] if zelle.y == -3 else []
	Hang.bruestung(n, zelle, 570.35, luecken, rng)
	_bewachsen(n, z0, z1, rng, tr if zelle.y == -3 else 999.0)
	# Promenade: Palmenbeet, Weg, Radweg
	for q in [[588.0, 590.4, SAND.darkened(0.12), Netz.KIES, 0.1], [590.4, 595.4, PLATTEN, Netz.STEINE, Y], [595.4, 598.0, Color(0.62, 0.4, 0.34), Netz.ASPHALT, Y - 0.012], [598.0, 598.4, WEISS, Netz.BETON, Y + 0.02]]:
		n.platte(Vector3(q[0], q[4], z1), Vector3(q[1], q[4], z1), Vector3(q[1], q[4], z0), Vector3(q[0], q[4], z0), q[2], q[3])
	n.fest_kiste(Vector3(593.2, 0.0, (z0 + z1) * 0.5), Vector3(10.4, Y * 2.0, z1 - z0))
	n.platte(Vector3(590.4, 0, z0), Vector3(590.4, 0, z1), Vector3(590.4, Y, z1), Vector3(590.4, Y, z0), PLATTEN, Netz.BETON)
	n.platte(Vector3(598.4, -0.1, z1), Vector3(598.4, -0.1, z0), Vector3(598.4, Y + 0.02, z0), Vector3(598.4, Y + 0.02, z1), WEISS, Netz.BETON)
	var z := z0 + 3.0
	var i := 0
	while z < z1 - 1.0:
		if absf(z - tr) > 2.4 or zelle.y != -3:
			Baum.palme(n, Vector3(589.2, 0.1, z), rng.randf_range(8.0, 12.0), rng)
		if i % 3 == 1:
			Luxus.laterne(n, Vector3(597.9, Y, z + 3.0))
		elif i % 3 == 2:
			var alt := Kram.ein(n, Vector3(590.9, 0.0, z + 3.2), PI * 0.5)
			load("res://stadt/moebel.gd").bank(n, 0.0, 0.0)
			Kram.setze(n, alt)
		z += 6.4
		i += 1
	# Sand bis unter Wasser, nah am Wasser dunkler
	Hang.gelaende(n, [598.4, Plan.SAND, 612.0, 621.0, 630.0, 637.0, 642.0, Plan.SAND_ENDE], zs, func(x: float, _z: float) -> Color: return SAND.darkened(rng.randf() * 0.035 + (0.0 if x < 636.0 else 0.22)), Netz.KIES, 0.04, 3.0)
	if zelle.y == -3:
		_mole(n, rng)
		_badestrand(n, rng)
		_seebruecke(n, rng)
		Hang.treppe(n, Vector3(570.2, Plan.STEIGUNG + Plan.KANTE, tr), Vector3(592.4, Y, tr), PLATTEN.lightened(0.08), Luxus.STAHL)
	else:
		_strandhaeuser(n, rng)
	var T := Transform3D(Basis(), Vector3(m.x, Plan.STEIGUNG * Plan.stufe(zelle), m.z))
	Kram.setze(n, T)
	load("res://stadt/villen.gd")._strassenrand(n, zelle, T, 3, rng)
	Kram.setze(n, Transform3D())
	n.nimm_mittel()


static func _bewachsen(n: RefCounted, z0: float, z1: float, rng: RandomNumberGenerator, frei: float) -> void:
	for i in 90:
		var z := rng.randf_range(z0 + 1.0, z1 - 1.0)
		if absf(z - frei) < 2.6:
			continue
		var x := rng.randf_range(572.0, 587.0)
		var p := Vector3(x, Plan.hang_roh(x, z), z)
		match i % 6:
			0: Luxus.agave(n, p, rng.randf_range(0.6, 1.1), rng)
			1, 2: Hang.fels(n, p, rng.randf_range(0.6, 1.8), FELS, rng, p.y < 3.0)
			_:
				Baum.busch(n, p, rng.randf_range(0.6, 1.5), rng)
				if i % 4 == 0:
					Luxus.blueten(n, p + Vector3(0.3, 0.3, 0), 0.9, rng)


## Steinmole zwischen Hafen und Strand
static func _mole(n: RefCounted, rng: RandomNumberGenerator) -> void:
	var a := -322.2
	var b := -326.0
	var stein := Color(0.56, 0.53, 0.48)
	n.platte(Vector3(604, 0.3, a), Vector3(664, 0.3, a), Vector3(664, 0.3, b), Vector3(604, 0.3, b), stein.lightened(0.12), Netz.STEINE)
	n.platte(Vector3(604, Plan.GRUND, a), Vector3(664, Plan.GRUND, a), Vector3(664, 0.3, a), Vector3(604, 0.3, a), stein, Netz.STEINE)
	n.platte(Vector3(664, Plan.GRUND, b - 3.0), Vector3(604, Plan.GRUND, b - 3.0), Vector3(604, 0.3, b), Vector3(664, 0.3, b), stein, Netz.STEINE)
	n.platte(Vector3(664, Plan.GRUND, a), Vector3(664, Plan.GRUND, b - 3.0), Vector3(664, 0.3, b), Vector3(664, 0.3, a), stein, Netz.STEINE)
	n.fest_dach([Vector3(603.5, 0.3, a), Vector3(664, 0.3, a), Vector3(664, 0.3, b), Vector3(603.5, 0.3, b), Vector3(603.5, Plan.GRUND, a), Vector3(664, Plan.GRUND, a), Vector3(664, Plan.GRUND, b - 3.0), Vector3(603.5, Plan.GRUND, b - 3.0)])
	for i in 40:
		var x := 606.0 + i * 1.5
		Hang.fels(n, Vector3(x, minf(0.0, sand(x) + 0.9) if x < 640.0 else rng.randf_range(-4.8, -1.0), b - rng.randf_range(0.6, 2.8)), rng.randf_range(0.7, 1.3), stein, rng)
	n.rolle(Vector3(662, 0.3, -324.1), 0.5, 0.35, 3.6, Color(0.2, 0.6, 0.35), Netz.GLATT, Netz.LACK, 10)
	n.kugel(Vector3(662, 4.2, -324.1), Vector3(0.35, 0.35, 0.35), Color(0.4, 1.0, 0.5), Netz.GLATT, Netz.LEUCHT, 8, 5)
	n.fest_duenn(Vector3(662, 2.1, -324.1), Vector3(0.9, 3.6, 0.9))


static func _schirm(n: RefCounted, p: Vector3, f: Color, rng: RandomNumberGenerator) -> void:
	var kipp := Basis(Vector3.BACK, rng.randf_range(-0.12, 0.12)) * Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12))
	n.rolle(p - Vector3(0, 0.3, 0), 0.04, 0.03, 2.75, WEISS, Netz.GLATT, Netz.MATT, 5, kipp)
	var o := p + kipp * Vector3(0, 2.05, 0)
	for i in 8:
		var a := TAU * i / 8.0
		var b := TAU * (i + 1) / 8.0
		var q := o + kipp * Vector3(cos(a) * 1.65, 0, sin(a) * 1.65)
		var r := o + kipp * Vector3(cos(b) * 1.65, 0, sin(b) * 1.65)
		var t := o + kipp * Vector3(0, 0.55, 0)
		var farbe := f if i % 2 else WEISS
		n.platte(r, q, t, t, farbe, Netz.STOFF)
		n.platte(q, r, t, t, farbe.darkened(0.25), Netz.STOFF)
	n.fest_duenn(p + Vector3(0, 1.1, 0), Vector3(0.12, 2.2, 0.12))


static func _handtuch(n: RefCounted, p: Vector3, dreh: float, f: Color, belegt: bool) -> void:
	var neig := atan(6.0 / 52.0)
	n.kiste(p + Vector3(0, 0.03, 0), Vector3(2.0, 0.05, 1.0), f, Netz.STOFF, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.BACK, -neig) * Basis(Vector3.UP, dreh))
	if belegt:
		n.platz("sonnen", p + Vector3(-0.85, 0.08, 0).rotated(Vector3.UP, dreh), dreh - PI * 0.5)


static func _badestrand(n: RefCounted, rng: RandomNumberGenerator) -> void:
	# Schirme in lockeren Reihen, darunter Liegen oder Handtuecher
	var nr := 0
	for r in 4:
		var x := 606.5 + r * 6.6
		var z := -335.0 + rng.randf() * 3.0
		while z > -444.0:
			if absf(z - STEG_Z) > 12.5 and rng.randf() < 0.82 and not (x > 610.0 and z < -404.0 and z > -426.0):
				var p := Vector3(x + rng.randf_range(-1.2, 1.2), 0, z)
				p.y = sand(p.x)
				var f := Color.html(BUNT[nr % 6])
				_schirm(n, p, f, rng)
				for s in [-1.0, 1.0]:
					var q := p + Vector3(0.4, 0, s * 1.25)
					q.y = sand(q.x) + 0.04
					if nr % 3:
						Luxus.liege(n, q + Vector3(0, 0.06, 0), PI * 0.5 + rng.randf_range(-0.1, 0.1), rng, rng.randf() < 0.45)
					else:
						_handtuch(n, q, rng.randf_range(-0.2, 0.2), Color.html(BUNT[(nr + 2) % 6]), rng.randf() < 0.6)
				if nr % 4 == 0:
					n.ding("ball", p + Vector3(2.4, 0.25, 0.6), 0.0)
				if nr % 5 == 1:
					_kf(n.fuer_mittel(), p.x - 1.7, p.x - 1.2, p.y, p.y + 0.42, p.z - 0.3, p.z + 0.3, Color.html(BUNT[(nr + 3) % 6]))
				nr += 1
			z -= rng.randf_range(5.4, 8.0)
	for q in [Vector3(628, 0, -350), Vector3(628, 0, -434)]:
		_turm(n, Vector3(q.x, sand(q.x), q.z), 7 if q.z > -400.0 else 8)
	_volleyball(n, Vector3(618, sand(618), -415), rng)
	# Bretter zum Leihen, Strandbar, Eis
	var alt := Kram.ein(n, Vector3(601.5, 0.04, -343.0), PI * 0.5)
	Luxus.bar(n, Vector3.ZERO, rng)
	Kram.setze(n, alt)
	_bude(n, Vector3(600.9, 0.04, -358.0), "EIS", Color.html("#e79ab0"), PI)
	_bude(n, Vector3(600.9, 0.04, -399.0), "BRETTER", Color.html("#3f9ab8"), PI)
	for i in 7:
		var z := -403.6 - i * 0.75
		n.kiste(Vector3(601.0, 1.15, z), Vector3(0.09, 2.5, 0.55), Color.html(BUNT[i % 6]), Netz.GLATT, Netz.LACK, 0.05, 0.0, false, Basis(Vector3.BACK, 0.16))
	_k(n, 601.05, 601.15, 1.3, 1.4, -408.6, -403.2, HOLZ, Netz.BRETTER)
	for z in [-403.1, -408.7]:
		_k(n, 601.05, 601.17, 0.0, 1.45, z - 0.06, z + 0.06, HOLZ, Netz.BRETTER)
	n.fest_duenn(Vector3(601.0, 1.1, -405.9), Vector3(0.5, 2.2, 5.7))
	# Duschen und Fahrraeder an der Promenade
	for z in [-336.0, -424.0]:
		_k(n, 599.5, 599.62, 0.0, 2.3, z - 0.06, z + 0.06, Luxus.STAHL, Netz.GLATT, Netz.METALL)
		_k(n, 599.5, 600.1, 2.2, 2.28, z - 0.04, z + 0.04, Luxus.STAHL, Netz.GLATT, Netz.METALL)
		_k(n, 599.3, 601.1, 0.0, 0.1, z - 0.9, z + 0.9, PLATTEN, Netz.STEINE)
		n.fest_duenn(Vector3(599.56, 1.15, z), Vector3(0.2, 2.3, 0.2))
	for q in [Vector3(634.0, 0, -340), Vector3(635.0, 0, -362), Vector3(634.5, 0, -398), Vector3(635.0, 0, -441)]:
		n.platz("handy", Vector3(q.x, sand(q.x) + 0.04, q.z), PI * 0.5)
	for i in 5:
		n.platz("sekt", Vector3(594.0, Y, -330.0 - i * 22.0), i * 1.3)


## Buntes Holzhaeuschen, Tresen nach vorn (+z vor der Drehung zeigt nach Westen zur Promenade)
static func _bude(n: RefCounted, p: Vector3, wort: String, f: Color, dreh: float) -> void:
	var alt := Kram.ein(n, p, dreh + PI * 0.5)
	_k(n, -1.7, 1.7, 0.0, 1.0, 0.7, 0.95, f, Netz.BRETTER)
	_k(n, -1.85, 1.85, 1.0, 1.1, 0.6, 1.2, WEISS)
	_k(n, -1.7, 1.7, 0.0, 2.6, -1.0, -0.85, f, Netz.BRETTER)
	for s in [-1.0, 1.0]:
		_k(n, minf(s * 1.7, s * 1.58), maxf(s * 1.7, s * 1.58), 0.0, 2.6, -0.9, 0.95, f.darkened(0.1), Netz.BRETTER)
		n.fest_kiste(Vector3(s * 1.65, 1.3, 0.0), Vector3(0.14, 2.6, 1.95))
	n.fest_kiste(Vector3(0, 1.3, -0.92), Vector3(3.4, 2.6, 0.16))
	n.fest_kiste(Vector3(0, 0.55, 0.88), Vector3(3.7, 1.1, 0.6))
	_kf(n, -1.95, 1.95, 2.6, 2.75, -1.2, 1.2, WEISS)
	# gestreiftes Vordach
	for i in 8:
		var x := -1.9 + i * 0.475
		n.platte(Vector3(x, 2.25, 2.2), Vector3(x + 0.475, 2.25, 2.2), Vector3(x + 0.475, 2.72, 1.1), Vector3(x, 2.72, 1.1), f if i % 2 else WEISS, Netz.STOFF)
		n.platte(Vector3(x + 0.475, 2.24, 2.2), Vector3(x, 2.24, 2.2), Vector3(x, 2.71, 1.1), Vector3(x + 0.475, 2.71, 1.1), (f if i % 2 else WEISS).darkened(0.25), Netz.STOFF)
	n.fest_huelle(Vector3(0, 2.5, 1.65), Vector3(3.8, 0.5, 1.1))
	n.fest_schraeg(Vector3(0, 2.46, 1.65), Vector3(3.8, 0.06, 1.2), Basis(Vector3.RIGHT, 0.403))
	_k(n, -1.5, 1.5, 2.75, 3.45, 0.75, 0.87, f.darkened(0.15), Netz.BRETTER)
	Schrift.schreibe(n, Vector3(0, 2.9, 0.88), wort, 0.4, WEISS, Netz.MATT, 0.04)
	var k: RefCounted = n.fuer_klein()
	for i in 6:
		k.rolle(Vector3(-1.4 + i * 0.5, 1.1, 0.8), 0.09, 0.12, 0.22, Color.html(BUNT[i]), Netz.GLATT, Netz.LACK, 7)
	n.platz("verkauf", Vector3(0, 0.02, -0.1))
	n.platz("kunde", Vector3(-0.7, 0, 1.9), PI)
	Kram.setze(n, alt)


## Rettungsturm auf Stelzen mit Rampe
static func _turm(n: RefCounted, p: Vector3, nr: int) -> void:
	var y := p.y + 2.0
	var blau := Color(0.36, 0.68, 0.8)
	for a in [-1.7, 1.7]:
		for c in [-1.7, 1.7]:
			_kf(n, p.x + a - 0.12, p.x + a + 0.12, p.y - 1.0, y, p.z + c - 0.12, p.z + c + 0.12, WEISS, Netz.BRETTER)
	_kf(n, p.x - 2.3, p.x + 2.3, y, y + 0.16, p.z - 2.2, p.z + 2.2, WEISS, Netz.BRETTER)
	_kf(n, p.x - 1.4, p.x + 1.0, y + 0.16, y + 2.7, p.z - 1.4, p.z + 1.4, blau, Netz.BRETTER)
	_k(n, p.x + 0.98, p.x + 1.05, y + 1.1, y + 2.3, p.z - 1.1, p.z + 1.1, Color(0.2, 0.32, 0.4), Netz.GLATT, Netz.METALL)
	_kf(n, p.x - 1.9, p.x + 2.2, y + 2.7, y + 2.86, p.z - 2.0, p.z + 2.0, WEISS)
	var alt := Kram.ein(n, Vector3(p.x - 0.2, y + 0.9, p.z + 1.42))
	Schrift.schreibe(n, Vector3.ZERO, str(nr), 1.1, WEISS, Netz.MATT, 0.05)
	Kram.setze(n, alt)
	for s in [-1.0, 1.0]:
		Villa.gelaender(n, Vector3(p.x - 2.25, y + 0.16, p.z + s * 2.15), Vector3(p.x + 2.25, y + 0.16, p.z + s * 2.15), 0.95, WEISS)
	Villa.gelaender(n, Vector3(p.x + 2.25, y + 0.16, p.z - 2.1), Vector3(p.x + 2.25, y + 0.16, p.z + 2.1), 0.95, WEISS)
	# Rampe zur Promenade hin
	var u := Vector3(p.x - 8.6, p.y + 8.6 * 6.0 / 52.0, p.z)
	var o := Vector3(p.x - 2.3, y + 0.16, p.z)
	var w := o - u
	var kipp := atan2(w.y, w.x)
	n.kiste((u + o) * 0.5 - Vector3(0, 0.07, 0), Vector3(w.length(), 0.12, 1.5), HOLZ, Netz.BRETTER, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.BACK, kipp))
	n.fest_rampe((u + o) * 0.5 - Vector3(-sin(kipp), cos(kipp), 0) * 0.13, Vector3(w.length(), 0.26, 1.5), kipp)
	n.kiste(Vector3(p.x - 1.7, y + 3.9, p.z - 1.7), Vector3(0.06, 2.2, 0.06), WEISS)
	_k(n, p.x - 1.67, p.x - 0.7, y + 4.3, y + 4.95, p.z - 1.72, p.z - 1.68, Color(0.9, 0.25, 0.15), Netz.STOFF)
	n.ding("kiste", Vector3(p.x + 1.7, y + 0.5, p.z + 1.6))


static func _volleyball(n: RefCounted, p: Vector3, _rng: RandomNumberGenerator) -> void:
	for s in [-1.0, 1.0]:
		n.rolle(Vector3(p.x, p.y - 0.3, p.z + s * 4.6), 0.07, 0.06, 2.8, WEISS, Netz.GLATT, Netz.MATT, 6)
		n.fest_duenn(Vector3(p.x, p.y + 1.2, p.z + s * 4.6), Vector3(0.14, 2.5, 0.14))
		for q in [[p.x + s * 8.0 - 0.04, p.x + s * 8.0 + 0.04, p.z - 4.2, p.z + 4.2]]:
			var y: float = p.y - s * 8.0 * 6.0 / 52.0 + 0.06
			_k(n, q[0], q[1], y - 0.02, y + 0.02, q[2], q[3], Color(0.2, 0.4, 0.75), Netz.STOFF)
	for y in 5:
		_k(n.fuer_mittel(), p.x - 0.01, p.x + 0.01, p.y + 1.45 + y * 0.22, p.y + 1.47 + y * 0.22, p.z - 4.6, p.z + 4.6, WEISS)
	for i in 24:
		_k(n.fuer_klein(), p.x - 0.01, p.x + 0.01, p.y + 1.45, p.y + 2.35, p.z - 4.6 + i * 0.4, p.z - 4.58 + i * 0.4, WEISS)
	for y in [1.42, 2.35]:
		_k(n, p.x - 0.015, p.x + 0.015, p.y + y, p.y + y + 0.05, p.z - 4.6, p.z + 4.6, WEISS)
	n.fest_duenn(Vector3(p.x, p.y + 1.9, p.z), Vector3(0.06, 1.0, 9.2))
	n.ding("ball", p + Vector3(3.0, -0.15, 1.0))


# ---------------------------------------------------------------- Seebruecke

static func _seebruecke(n: RefCounted, rng: RandomNumberGenerator) -> void:
	var z0 := STEG_Z - 7.0
	var z1 := STEG_Z + 7.0
	var dunkel := HOLZ.darkened(0.4)
	# Rampe von der Promenade auf das Deck
	n.platte(Vector3(594.0, Y, z1), Vector3(598.0, STEG, z1), Vector3(598.0, STEG, z0), Vector3(594.0, Y, z0), HOLZ, Netz.DIELEN)
	n.fest_dach([Vector3(594.0, Y, z1), Vector3(598.0, STEG, z1), Vector3(598.0, STEG, z0), Vector3(594.0, Y, z0), Vector3(598.0, 0, z0), Vector3(598.0, 0, z1), Vector3(594.0, 0, z0), Vector3(594.0, 0, z1)])
	for z in [z0, z1]:
		_k(n, 594.0, 598.0, -0.1, STEG - 0.02, z - 0.1, z + 0.1, dunkel, Netz.BRETTER)
	var teile := [[598.0, 700.0, z0, z1], [700.0, 778.0, STEG_Z - 26.0, STEG_Z + 22.0]]
	for t in teile:
		n.platte(Vector3(t[0], STEG, t[3]), Vector3(t[1], STEG, t[3]), Vector3(t[1], STEG, t[2]), Vector3(t[0], STEG, t[2]), HOLZ, Netz.DIELEN)
		n.platte(Vector3(t[0], STEG - 0.6, t[2]), Vector3(t[1], STEG - 0.6, t[2]), Vector3(t[1], STEG - 0.6, t[3]), Vector3(t[0], STEG - 0.6, t[3]), dunkel, Netz.BRETTER)
		n.fest_kiste(Vector3((t[0] + t[1]) * 0.5, STEG - 0.3, (t[2] + t[3]) * 0.5), Vector3(t[1] - t[0], 0.6, t[3] - t[2]))
		for z in [t[2], t[3]]:
			_k(n, t[0], t[1], STEG - 0.62, STEG + 0.12, z - 0.12, z + 0.12, HOLZ.darkened(0.15), Netz.BRETTER)
	for x in [700.0, 778.0]:
		_k(n, x - 0.12, x + 0.12, STEG - 0.62, STEG + (0.12 if x > 710.0 else -0.02), STEG_Z - 26.0, STEG_Z + 22.0, HOLZ.darkened(0.15), Netz.BRETTER)
	# Pfaehle
	for i in 25:
		var x := 606.0 + i * 7.1
		var aussen := [z0 + 0.5, STEG_Z, z1 - 0.5] if x < 700.0 else [STEG_Z - 25.4, STEG_Z - 13.0, STEG_Z, STEG_Z + 11.0, STEG_Z + 21.4]
		var g := maxf(sand(x), Plan.GRUND) - 1.0
		for z: float in aussen:
			n.rolle(Vector3(x, g, z), 0.32, 0.28, STEG - 0.5 - g, dunkel, Netz.BRETTER, Netz.MATT, 7)
			n.fest_kiste(Vector3(x, (g + STEG - 0.5) * 0.5, z), Vector3(0.55, STEG - 0.5 - g, 0.55))
		_k(n, x - 0.14, x + 0.14, STEG - 0.95, STEG - 0.55, aussen[0], aussen[-1], dunkel, Netz.BRETTER)
	# Gelaender
	for s in [[Vector3(598.2, 0, z0), Vector3(700, 0, z0)], [Vector3(598.2, 0, z1), Vector3(700, 0, z1)], [Vector3(700, 0, STEG_Z - 26.0), Vector3(778, 0, STEG_Z - 26.0)], [Vector3(700, 0, STEG_Z + 22.0), Vector3(778, 0, STEG_Z + 22.0)],
			[Vector3(778, 0, STEG_Z - 26.0), Vector3(778, 0, STEG_Z + 22.0)], [Vector3(700, 0, STEG_Z - 26.0), Vector3(700, 0, z0)], [Vector3(700, 0, z1), Vector3(700, 0, STEG_Z + 22.0)]]:
		Villa.gelaender(n, s[0] + Vector3(0, STEG, 0), s[1] + Vector3(0, STEG, 0), 1.1, WEISS)
	for i in 14:
		var x := 604.0 + i * 13.0
		for z in ([z0 + 0.4, z1 - 0.4] if x < 700.0 else [STEG_Z - 25.5, STEG_Z + 21.5]):
			n.rolle(Vector3(x, STEG, z), 0.09, 0.06, 4.4, WEISS, Netz.GLATT, Netz.MATT, 7)
			n.kugel(Vector3(x, STEG + 4.6, z), Vector3(0.3, 0.3, 0.3), Villa.LICHT, Netz.GLATT, Netz.LEUCHT, 8, 5)
			n.fest_duenn(Vector3(x, STEG + 2.2, z), Vector3(0.2, 4.4, 0.2))
	# Torbogen mit Schriftzug
	for z in [z0 + 0.8, z1 - 0.8]:
		_kf(n, 599.4, 600.6, STEG, 7.4, z - 0.6, z + 0.6, WEISS, Netz.PUTZ)
		n.kugel(Vector3(600, 7.9, z), Vector3(0.6, 0.6, 0.6), Color.html(BUNT[0]), Netz.GLATT, Netz.LACK, 10, 6)
	_kf(n, 599.7, 600.3, 5.4, 7.2, z0 + 1.4, z1 - 1.4, Color.html("#1f6a8a"), Netz.BRETTER)
	for s in [-1.0, 1.0]:
		var alt := Kram.ein(n, Vector3(600.0 + s * 0.31, 5.85, STEG_Z), s * PI * 0.5)
		Schrift.schreibe(n, Vector3.ZERO, "SEEBRÜCKE", 0.95, WEISS, Netz.LEUCHT, 0.06)
		Kram.setze(n, alt)
	# Buden an der Nordseite, Baenke gegenueber
	var namen := ["CREPES", "FISCH", "WAFFELN", "KAFFEE", "LOSE", "PIZZA"]
	for i in 6:
		var alt := Kram.ein(n, Vector3(616.0 + i * 13.5, STEG, z0 + 2.4))
		var b := Kram.ein(n, Vector3.ZERO, -PI * 0.5)
		_bude(n, Vector3.ZERO, namen[i], Color.html(BUNT[[0, 2, 3, 4, 5, 0][i]]), 0.0)
		Kram.setze(n, b)
		Kram.setze(n, alt)
		var bank := Kram.ein(n, Vector3(622.5 + i * 13.0, STEG - 0.15, z1 - 1.4), PI if i % 2 else 0.0)
		load("res://stadt/moebel.gd").bank(n, 0.0, 0.0)
		Kram.setze(n, bank)
		n.ding("muelleimer", Vector3(625.4 + i * 13.0, STEG + 0.55, z1 - 1.0))
	_gasthaus(n, rng)
	_radgestell(n)
	# Kassenhaus, Losbude, Fernrohre am Ende
	_bude(n, Vector3(RAD.x - 13.0, STEG, STEG_Z + 13.0), "RIESENRAD", Color.html("#d8433a"), PI * 0.5)
	for z in [STEG_Z - 4.0, STEG_Z + 6.0, STEG_Z + 16.0]:
		n.rolle(Vector3(776.6, STEG, z), 0.1, 0.07, 1.35, Luxus.STAHL, Netz.GLATT, Netz.METALL, 7)
		n.rolle(Vector3(776.3, STEG + 1.4, z), 0.1, 0.14, 0.7, Color(0.2, 0.3, 0.45), Netz.GLATT, Netz.LACK, 9, Basis(Vector3.BACK, -PI * 0.5 - 0.1))
		n.fest_duenn(Vector3(776.6, STEG + 0.7, z), Vector3(0.3, 1.4, 0.3))
		n.platz("handy", Vector3(775.8, STEG, z + 2.0), PI * 0.5)


## Gasthaus am Ende: rotes Dach, Fensterfront zum Meer, Tische davor
static func _gasthaus(n: RefCounted, rng: RandomNumberGenerator) -> void:
	var alt := Kram.ein(n, Vector3(763.0, STEG, STEG_Z - 17.0))
	Villa.geschoss(n, -11.0, 11.0, -6.0, 5.0, 0.0, 4.0, WEISS, [[[0.05, 0.42], [0.58, 0.95]], [[0.08, 0.92]], [[0.1, 0.9]], [[0.1, 0.9]]], rng, Netz.BRETTER, Color.html("#1f6a8a"))
	Villa.walm(n, -11.0, 11.0, -6.0, 5.0, 4.0, 2.8, Color(0.75, 0.26, 0.2), 1.0)
	_k(n, -0.8, 0.8, 0.0, 2.5, 5.0, 5.1, Color.html("#1f6a8a"), Netz.BRETTER)
	Schrift.schreibe(n, Vector3(0, 3.05, 5.06), "ZUM ANKER", 0.75, Color.html("#1f6a8a"), Netz.MATT, 0.05)
	for i in 6:
		var o := Vector3(-9.0 + (i % 3) * 9.0, 0, 9.0 + (i / 3) * 4.4)
		Garten._tisch(n, o, 0.55, WEISS)
		_schirm(n, o + Vector3(0, 0.3, 0), Color.html(BUNT[i]), rng)
		for s in [-1.0, 1.0]:
			Garten.sitz(n, o + Vector3(s * 1.05, 0, 0), -s * PI * 0.5, 0.7, HOLZ)
	Kram.setze(n, alt)


## Feste Beine des Riesenrads und die Einstiegsrampe
static func _radgestell(n: RefCounted) -> void:
	var blau := Color.html("#2f6fae")
	for s in [-1.0, 1.0]:
		var z: float = RAD.z + s * 3.0
		for e in [-1.0, 1.0]:
			var u := Vector3(RAD.x + e * 8.5, STEG, z + s * 1.6)
			var o := Vector3(RAD.x, RAD.y, z - s * 0.5)
			var d := (o - u).normalized()
			var x := d.cross(Vector3.BACK).normalized()
			n.rolle(u, 0.42, 0.3, u.distance_to(o), blau, Netz.GLATT, Netz.LACK, 9, Basis(x, d, x.cross(d)))
			_kf(n, u.x - 0.9, u.x + 0.9, STEG, STEG + 0.5, u.z - 0.9, u.z + 0.9, Color(0.7, 0.7, 0.68), Netz.BETON)
			for k in 9:
				var p := u.lerp(o, (k + 0.5) / 9.0)
				n.fest_duenn(p, Vector3(0.95, u.distance_to(o) / 9.0, 0.7))
		_k(n, RAD.x - 5.6, RAD.x + 5.6, 7.3, 7.7, z + s * 0.9 - 0.15, z + s * 0.9 + 0.15, blau, Netz.GLATT, Netz.LACK)
	n.rolle(RAD - Vector3(0, 0, 3.4), 0.5, 0.5, 6.8, Color(0.85, 0.85, 0.83), Netz.GLATT, Netz.LACK, 12, Basis(Vector3.RIGHT, PI * 0.5))
	# Podest zum Einsteigen auf der Suedseite
	_kf(n, RAD.x - 3.0, RAD.x + 3.0, STEG, STEG + 0.45, RAD.z + 1.5, RAD.z + 3.6, HOLZ.lightened(0.15), Netz.BRETTER)
	n.platte(Vector3(RAD.x - 3.0, STEG, RAD.z + 5.4), Vector3(RAD.x + 3.0, STEG, RAD.z + 5.4), Vector3(RAD.x + 3.0, STEG + 0.45, RAD.z + 3.6), Vector3(RAD.x - 3.0, STEG + 0.45, RAD.z + 3.6), HOLZ, Netz.BRETTER)
	n.fest_dach([Vector3(RAD.x - 3.0, STEG, RAD.z + 5.4), Vector3(RAD.x + 3.0, STEG, RAD.z + 5.4), Vector3(RAD.x + 3.0, STEG + 0.45, RAD.z + 3.6), Vector3(RAD.x - 3.0, STEG + 0.45, RAD.z + 3.6), Vector3(RAD.x - 3.0, STEG, RAD.z + 3.6), Vector3(RAD.x + 3.0, STEG, RAD.z + 3.6)])


# ---------------------------------------------------------------- Strandhaeuser

static func _strandhaeuser(n: RefCounted, rng: RandomNumberGenerator) -> void:
	var farben := ["#f4f1ea", "#7fb4c8", "#f0c96a", "#e08a72", "#a9cbb0", "#e8e0d0", "#5f87a8"]
	for i in 7:
		var z := -457.0 - i * 16.2
		var f := Color.html(farben[i])
		var x := 606.0
		var y := 2.4
		# Stelzen
		for a in [-5.5, 0.0, 5.5]:
			for c in [-4.6, 4.6]:
				_kf(n, x + a - 0.22, x + a + 0.22, sand(x + a) - 1.0, y - 0.2, z + c - 0.22, z + c + 0.22, HOLZ.darkened(0.25), Netz.BRETTER)
		_kf(n, x - 7.0, x + 9.0, y - 0.3, y, z - 5.6, z + 5.6, HOLZ.lightened(0.1), Netz.BRETTER)
		var alt := Kram.ein(n, Vector3(x, y, z), PI * 0.5)       # vorn (+z) zeigt zum Meer
		var zwei := i % 2 == 0
		Villa.geschoss(n, -4.6, 4.6, -5.0, 4.6, 0.0, 3.1, f, [[[0.06, 0.94]], [[0.2, 0.4], [0.6, 0.8]], [[0.62, 0.85]], [[0.2, 0.4], [0.6, 0.8]]], rng, Netz.BRETTER, WEISS)
		_k(n, -1.9, -0.8, 0.0, 2.2, -5.1, -5.0, WEISS, Netz.BRETTER)
		if zwei:
			Villa.dach(n, -4.6, 4.6, -5.0, 4.6, 3.1, WEISS, [2.2, 0.3, 0.3, 0.3], 0.25)
			Villa.geschoss(n, -4.6, 2.2, -5.0, 2.6, 3.35, 2.9, f, [[[0.08, 0.92]], [[0.3, 0.7]], [[0.3, 0.6]], [[0.3, 0.7]]], rng, Netz.BRETTER, WEISS)
			Villa.dach(n, -4.6, 2.2, -5.0, 2.6, 6.25, WEISS, [1.2, 0.4, 0.4, 0.4], 0.25)
			Villa.gelaender(n, Vector3(-4.8, 3.35, 6.6), Vector3(4.8, 3.35, 6.6), 1.0, WEISS)
		else:
			Villa.walm(n, -4.6, 4.6, -5.0, 4.6, 3.1, 2.4, [Color(0.42, 0.44, 0.47), Color(0.55, 0.32, 0.24)][i / 2 % 2], 0.8)
		Villa.gelaender(n, Vector3(-5.5, 0, 8.9), Vector3(5.5, 0, 8.9), 1.0, WEISS)
		for s in [-1.0, 1.0]:
			Villa.gelaender(n, Vector3(s * 5.5, 0, 5.0), Vector3(s * 5.5, 0, 8.9), 1.0, WEISS)
		for s in [-1.0, 1.0]:
			Garten.sitz(n, Vector3(s * 1.6, 0.02, 6.4), 0.0, 0.8, Color.html(BUNT[i % 6]))
		n.platz("sekt", Vector3(3.4, 0.0, 7.4), 0.2)
		Kram.setze(n, alt)
		# Treppe von der Promenade hinauf
		var stufen := 12
		for k in stufen:
			var sx := 595.6 + k * 0.28
			var sy := Y + (y - Y) * (k + 1) / stufen
			_k(n, sx, sx + 0.28, 0.02, sy, z - 0.9, z + 0.9, WEISS.darkened(0.05 * (k % 2)), Netz.BRETTER)
		n.fest_dach([Vector3(595.4, Y, z - 0.9), Vector3(595.4, Y, z + 0.9), Vector3(599.0, y, z - 0.9), Vector3(599.0, y, z + 0.9), Vector3(599.0, Y, z - 0.9), Vector3(599.0, Y, z + 0.9), Vector3(599.0, y - 0.01, z)])
		for s in [-1.0, 1.0]:
			var g: float = z + s * 0.84
			n.schlauch([Vector3(595.7, Y + 1.0, g), Vector3(598.95, y + 1.0, g)], 0.035, WEISS, Netz.MATT, 5)
			for q in [595.75, 597.35, 598.9]:
				_k(n.fuer_mittel(), q - 0.03, q + 0.03, Y, lerpf(Y, y, (q - 595.7) / 3.25) + 1.0, g - 0.03, g + 0.03, WEISS)
			Villa.gelaender(n, Vector3(598.95, y, z + s * 0.95), Vector3(598.95, y, z + s * 5.6), 1.0, WEISS)
		# Brett und Handtuch am Haus, Sonnenplatz im Sand
		n.kiste(Vector3(598.6, 1.2, z + 4.2), Vector3(0.09, 2.4, 0.55), Color.html(BUNT[(i + 1) % 6]), Netz.GLATT, Netz.LACK, 0.05, 0.0, false, Basis(Vector3.BACK, -0.14))
		if i % 2:
			var p := Vector3(624.0, sand(624.0), z)
			_schirm(n, p, Color.html(BUNT[i % 6]), rng)
			_handtuch(n, p + Vector3(0.4, 0.04 + sand(624.4) - p.y, 1.4), 0.1, Color.html(BUNT[(i + 2) % 6]), true)
		if i % 3 == 1:
			# umgedrehtes Ruderboot
			n.kugel(Vector3(630.0, sand(630.0) + 0.1, z + 3.0), Vector3(2.3, 0.7, 0.8), Color.html(farben[(i + 2) % 7]), Netz.BRETTER, Netz.LACK, 10, 5)
			n.fest_kiste(Vector3(630.0, sand(630.0) + 0.3, z + 3.0), Vector3(3.6, 0.9, 1.2))
