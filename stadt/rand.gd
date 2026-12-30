extends RefCounted
## Der Rand, solange die Stadt hier endet: Boden, niedrige Betonsperre, ferne Haeuser.
## Verschwindet Stueck fuer Stueck, wenn neue Viertel dazukommen.

const Plan := preload("res://stadt/plan.gd")
const Netz := preload("res://bau/netz.gd")
const Baum := preload("res://stadt/baum.gd")
const Fluss := preload("res://stadt/fluss.gd")


static func baue(n: RefCounted) -> void:
	var r := Plan.grenze()
	var a := r.position
	var b := r.end
	var w := 700.0
	var boden := Color(0.4, 0.52, 0.27)
	for f in [Rect2(a.x - w, a.y - w, r.size.x + 2 * w, w), Rect2(a.x - w, b.y, r.size.x + 2 * w, w),
			Rect2(a.x - w, a.y, w, r.size.y), Rect2(b.x, a.y, w, r.size.y)]:
		var q: Rect2 = f
		if Plan.im_nassen(q.position.x):
			continue
		# Fluss und Meer laufen oben und unten weiter
		if q.end.x > Plan.meer_x():
			Fluss.draussen(n, q.position.y, q.end.y)
			var mx := Plan.meer_x()
			n.platte(Vector3(mx, Plan.WASSER_Y - 0.4, q.end.y), Vector3(mx, Plan.WASSER_Y - 0.4, q.position.y), Vector3(mx - 9.0, 0, q.position.y), Vector3(mx - 9.0, 0, q.end.y), Color(0.5, 0.48, 0.42), Netz.STEINE)
		for t in Plan.land(q.position.x, q.end.x):
			var x1: float = t[1] - (9.0 if t[1] == Plan.meer_x() else 0.0)
			n.platte(Vector3(t[0], 0, q.end.y), Vector3(x1, 0, q.end.y), Vector3(x1, 0, q.position.y), Vector3(t[0], 0, q.position.y), boden, Netz.GRAS)
	# Betonsperre ringsum, darueber eine unsichtbare Wand (eigene Ebene: haelt nur die Figur)
	for s in [[Vector3((a.x + b.x) * 0.5, 0, a.y), Vector3(r.size.x, 1.0, 0.6)], [Vector3((a.x + b.x) * 0.5, 0, b.y), Vector3(r.size.x, 1.0, 0.6)],
			[Vector3(a.x, 0, (a.y + b.y) * 0.5), Vector3(0.6, 1.0, r.size.y)], [Vector3(b.x, 0, (a.y + b.y) * 0.5), Vector3(0.6, 1.0, r.size.y)]]:
		var p: Vector3 = s[0]
		var g: Vector3 = s[1]
		if g.x > g.z:
			# am Wasser offen: dort nur Bojen
			for t in Plan.land(a.x, b.x):
				n.kiste(Vector3((t[0] + t[1]) * 0.5, 0.5, p.z), Vector3(t[1] - t[0], 1.0, 0.6), Color(0.7, 0.69, 0.65), Netz.BETON, Netz.MATT, 0.0)
			var bx := Plan.fluss_x() + Plan.KAI_W + 3.0
			while bx < b.x:
				if Plan.im_nassen(bx, -2.0):
					_boje(n, bx, p.z)
				bx += 5.0 if bx < Plan.meer_x() else 9.0
		elif Plan.im_nassen(p.x):
			var bz := a.y + 6.0
			while bz < b.y:
				_boje(n, p.x, bz)
				bz += 12.0
		else:
			n.kiste(p + Vector3(0, 0.5, 0), g, Color(0.7, 0.69, 0.65), Netz.BETON, Netz.MATT, 0.0)
		n.fest_kiste(p + Vector3(0, 295, 0), Vector3(g.x, 610, g.z))
	# hinter der Sperre: Haeuschen und Baeume, damit nichts leer ist
	var g := RandomNumberGenerator.new()
	g.seed = 7
	var mi := r.get_center()
	for reihe in [14.0, 40.0]:
		var aussen := r.grow(reihe)
		var umfang := (aussen.size.x + aussen.size.y) * 2.0
		var d := 0.0
		while d < umfang:
			var p := _am_rand(aussen, d)
			if Plan.im_nassen(p.x, 9.0) or p.x > Plan.meer_x() - 18.0:
				d += 12.0
				continue
			if g.randf() < 0.55:
				var breit := g.randf_range(7.0, 10.0)
				var hoch := g.randf_range(3.5, 6.5)
				var f := Color.html(["#c9b291", "#9a5540", "#8fb0c4", "#d9d2c0", "#a9c49a"][g.randi() % 5])
				n.kiste(Vector3(p.x, hoch * 0.5, p.y), Vector3(breit, hoch, breit), f, Netz.PUTZ, Netz.MATT, 0.0)
				n.kiste(Vector3(p.x, hoch + 0.6, p.y), Vector3(breit * 0.8, 1.2, breit * 0.8), Color(0.35, 0.22, 0.2), Netz.DACH, Netz.MATT, 0.0)
			else:
				Baum.pflanze(n, Vector3(p.x, 0, p.y), g.randf_range(6.0, 9.0), g)
			d += g.randf_range(11.0, 16.0)
	# ferne Haeuser als einfache Kulisse
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var mitte := r.get_center()
	for i in 90:
		var w2 := TAU * i / 90.0 + rng.randf_range(-0.02, 0.02)
		var d := maxf(r.size.x, r.size.y) * 0.5 * 1.42 + rng.randf_range(40.0, 260.0)
		var breit := rng.randf_range(22.0, 45.0)
		var hoch := rng.randf_range(20.0, 110.0)
		var p := Vector3(mitte.x + cos(w2) * d, hoch * 0.5, mitte.y + sin(w2) * d)
		if Plan.im_nassen(p.x, breit * 0.5 + 13.0):
			continue
		var x0 := p.x - breit * 0.5
		var z0 := p.z - breit * 0.5
		var ecken := [Vector3(x0, 0, z0 + breit), Vector3(x0 + breit, 0, z0 + breit), Vector3(x0 + breit, 0, z0), Vector3(x0, 0, z0)]
		var farbe := Color.html(["#9a958c", "#7f8894", "#8c7a6c", "#a8a296"][rng.randi() % 4])
		for k in 4:
			n.fassade(ecken[k], ecken[(k + 1) % 4], 0.0, hoch, farbe, Netz.GLATT, 4, 6.0, 3.8)
		n.platte(Vector3(x0, hoch, z0 + breit), Vector3(x0 + breit, hoch, z0 + breit), Vector3(x0 + breit, hoch, z0), Vector3(x0, hoch, z0), farbe.darkened(0.4), Netz.DACH)
	_horizont(n, r)


static func _boje(n: RefCounted, x: float, z: float) -> void:
	n.rolle(Vector3(x, Plan.WASSER_Y - 0.2, z), 0.5, 0.35, 0.9, Color(0.9, 0.35, 0.1), Netz.GLATT, Netz.LACK, 8)


## Weit draussen auf dem Meer: Windraeder, Schiffe, eine flache Insel.
static func _horizont(n: RefCounted, r: Rect2) -> void:
	var x0 := r.end.x
	var z0 := r.get_center().y
	var weiss := Color(0.88, 0.9, 0.92)
	for i in 9:
		var p := Vector3(x0 + 420.0 + (i % 3) * 110.0, Plan.WASSER_Y, z0 - 420.0 + i * 62.0)
		n.rolle(p, 2.4, 1.3, 74.0, weiss, Netz.GLATT, Netz.MATT, 8)
		n.kiste(p + Vector3(0, 75.0, 0), Vector3(6.0, 3.0, 3.0), weiss, Netz.GLATT, Netz.MATT, 0.0)
		for k in 3:
			var w := TAU * k / 3.0 + i * 0.7
			n.kiste(p + Vector3(-3.6, 75.0 + cos(w) * 18.0, sin(w) * 18.0), Vector3(0.5, 36.0, 2.0), weiss, Netz.GLATT, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.RIGHT, w))
	for s in [[330.0, -160.0, 90.0, "#7d3026"], [560.0, 210.0, 120.0, "#23405c"], [250.0, 330.0, 60.0, "#3b4a44"]]:
		var p := Vector3(x0 + s[0], Plan.WASSER_Y, z0 + s[1])
		var l: float = s[2]
		var f := Color.html(s[3])
		n.kiste(p + Vector3(0, 4.0, 0), Vector3(l * 0.16, 8.0, l), f, Netz.GLATT, Netz.MATT, 0.0)
		n.kiste(p + Vector3(0, 13.0, l * 0.36), Vector3(l * 0.14, 12.0, l * 0.1), weiss, Netz.GLATT, Netz.MATT, 0.0)
		for i in 5:
			n.kiste(p + Vector3(0, 11.0, l * (-0.4 + i * 0.14)), Vector3(l * 0.14, 6.0 + (i * 7 % 3) * 2.4, l * 0.12), Color.html(["#b0452f", "#2f6a8c", "#c9a23a", "#8a8f94", "#3f7a55"][i]), Netz.BLECH, Netz.MATT, 0.0)
	for i in 7:
		var p := Vector3(x0 + 760.0 + (i % 2) * 40.0, Plan.WASSER_Y - 4.0, z0 + 150.0 + i * 62.0)
		n.kugel(p, Vector3(70.0, 16.0 + (i * 5 % 4) * 5.0, 62.0), Color(0.3, 0.42, 0.28), Netz.GRAS, Netz.MATT, 12, 5, 0.0)


## Punkt nach d Metern rings um das Rechteck.
static func _am_rand(r: Rect2, d: float) -> Vector2:
	if d < r.size.x:
		return r.position + Vector2(d, 0)
	d -= r.size.x
	if d < r.size.y:
		return Vector2(r.end.x, r.position.y + d)
	d -= r.size.y
	if d < r.size.x:
		return Vector2(r.end.x - d, r.end.y)
	return Vector2(r.position.x, r.end.y - (d - r.size.x))
