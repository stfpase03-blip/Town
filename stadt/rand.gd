extends RefCounted
## Alles ausserhalb der Zellen: Bojenkette mit unsichtbarer Wand rund um die Insel, der Schriftzug auf der Felsnase
## und weit draussen im Meer kleine Inseln und Windraeder. Das Land selbst endet an der Kueste (stadt/kueste.gd),
## fahrende Schiffe: kern/seefahrt.gd.

const Plan := preload("res://stadt/plan.gd")
const Netz := preload("res://bau/netz.gd")
const Schrift := preload("res://bau/schrift.gd")


static func baue(n: RefCounted) -> void:
	var b := Plan.grenze().end
	var hz := Plan.HUEGEL_Z
	var ox := Plan.HUEGEL_OST
	var w := Plan.KUESTE_X - Plan.BOJEN
	var s := Plan.KUESTE_Z + Plan.BOJEN
	# Ecken der Grenze der Reihe nach; vor dem Hafen liegt sie naeher (dort ankern die Schiffe)
	var ecken := [Vector2(w, -s), Vector2(ox, -s), Vector2(ox, -hz), Vector2(b.x, -hz), Vector2(b.x, hz), Vector2(ox, hz), Vector2(ox, s), Vector2(w, s)]
	for i in ecken.size():
		var p: Vector2 = ecken[i]
		var q: Vector2 = ecken[(i + 1) % ecken.size()]
		var m := (p + q) * 0.5
		n.fest_kiste(Vector3(m.x, 295, m.y), Vector3(maxf(absf(q.x - p.x), 0.6), 610, maxf(absf(q.y - p.y), 0.6)))
		var zahl := int(p.distance_to(q) / 12.0)
		for k in zahl:
			var o := p.lerp(q, float(k) / zahl)
			if Plan.im_nassen(o.x, -4.0, o.y):
				_boje(n, o.x, o.y)
	_schriftzug(n, -Plan.KUESTE_Z - 27.0)
	_horizont(n)


## Wie in Hollywood: grosse weisse Buchstaben am Berg ueber dem Reichenviertel, von ueberall zu sehen
static func _schriftzug(n: RefCounted, z: float) -> void:
	var x := -42.0
	for b in ["T", "O", "W", "N"]:
		var y := Plan.hang(x, z)
		for zug: String in Schrift.Z[b]:
			var teile := zug.split(" ")
			for k in range(0, teile.size() - 2, 2):
				var a := Vector2(float(teile[k]) - 2.0, float(teile[k + 1])) * 2.5
				var c := Vector2(float(teile[k + 2]) - 2.0, float(teile[k + 3])) * 2.5
				n.kiste(Vector3(x + (a.x + c.x) * 0.5, y + 3.0 + (a.y + c.y) * 0.5, z), Vector3(a.distance_to(c) + 2.6, 2.6, 0.7), Color(0.97, 0.97, 0.95), Netz.GLATT, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.BACK, (c - a).angle()))
		for s in [-3.6, 3.6]:
			n.kiste(Vector3(x + s, y + 3.0, z - 1.6), Vector3(0.35, 9.0, 0.35), Color(0.4, 0.4, 0.42), Netz.GLATT, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.RIGHT, 0.3))
		x += 28.0


static func _boje(n: RefCounted, x: float, z: float) -> void:
	n.rolle(Vector3(x, Plan.WASSER_Y - 0.2, z), 0.5, 0.35, 0.9, Color(0.9, 0.35, 0.1), Netz.GLATT, Netz.LACK, 8)


## Weit draussen auf dem Meer, in jeder Richtung etwas anderes: Windraeder, Felseninseln, eine Insel mit Leuchtturm.
static func _horizont(n: RefCounted) -> void:
	var weiss := Color(0.88, 0.9, 0.92)
	for i in 9:
		var p := Vector3(1130.0 + (i % 3) * 110.0, Plan.WASSER_Y, -420.0 + i * 62.0)
		n.rolle(p, 2.4, 1.3, 74.0, weiss, Netz.GLATT, Netz.MATT, 8)
		n.kiste(p + Vector3(0, 75.0, 0), Vector3(6.0, 3.0, 3.0), weiss, Netz.GLATT, Netz.MATT, 0.0)
		for k in 3:
			var w := TAU * k / 3.0 + i * 0.7
			n.kiste(p + Vector3(-3.6, 75.0 + cos(w) * 18.0, sin(w) * 18.0), Vector3(0.5, 36.0, 2.0), weiss, Netz.GLATT, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.RIGHT, w))
	var g := RandomNumberGenerator.new()
	g.seed = 5
	# [Winkel, Abstand, Groesse, Buckel]: 0 = Osten, 90 Grad = Sueden
	for t: Array in [[18.0, 1420.0, 62.0, 6], [62.0, 1330.0, 40.0, 3], [118.0, 1380.0, 74.0, 7], [168.0, 1300.0, 46.0, 4], [205.0, 1400.0, 80.0, 7], [252.0, 1330.0, 36.0, 3], [300.0, 1400.0, 66.0, 6]]:
		var a := deg_to_rad(t[0])
		var m := Vector3(cos(a) * t[1], Plan.WASSER_Y - 3.0, sin(a) * t[1])
		var quer := Vector3(-sin(a), 0, cos(a))
		for i in t[3]:
			var u: float = (i + 0.5) / t[3] * 2.0 - 1.0
			var r: float = t[2] * (1.05 - absf(u) * 0.55) * g.randf_range(0.65, 1.0)
			var p: Vector3 = m + quer * u * t[2] * 2.0 + Vector3(cos(a), 0, sin(a)) * g.randf_range(-20.0, 20.0)
			n.kugel(p, Vector3(r, r * g.randf_range(0.32, 0.6), r), Color(0.44, 0.44, 0.38).lerp(Color(0.3, 0.42, 0.27), g.randf()), Netz.FELS if i % 2 else Netz.GRAS, Netz.MATT, 10, 5, 0.0)
	# der Leuchtturm auf der Insel im Suedwesten
	var a := deg_to_rad(118.0)
	var l := Vector3(cos(a) * 1370.0, 28.0, sin(a) * 1370.0)
	for i in 4:
		n.rolle(l + Vector3(0, i * 9.0, 0), 5.0 - i * 0.6, 4.4 - i * 0.6, 9.0, weiss if i % 2 else Color(0.7, 0.24, 0.18), Netz.GLATT, Netz.MATT, 9)
	n.rolle(l + Vector3(0, 36.0, 0), 2.6, 2.6, 4.0, Color(1.0, 0.88, 0.6), Netz.GLATT, Netz.LEUCHT, 8)
	n.rolle(l + Vector3(0, 40.0, 0), 3.4, 0.4, 3.0, Color(0.7, 0.24, 0.18), Netz.GLATT, Netz.MATT, 8)
