extends RefCounted
## Der Rand, solange die Stadt hier endet: Boden, niedrige Betonsperre, ferne Haeuser.
## Verschwindet Stueck fuer Stueck, wenn neue Viertel dazukommen.

const Plan := preload("res://stadt/plan.gd")
const Netz := preload("res://bau/netz.gd")
const Baum := preload("res://stadt/baum.gd")


static func baue(n: RefCounted) -> void:
	var r := Plan.grenze()
	var a := r.position
	var b := r.end
	var w := 700.0
	var boden := Color(0.4, 0.52, 0.27)
	for f in [Rect2(a.x - w, a.y - w, r.size.x + 2 * w, w), Rect2(a.x - w, b.y, r.size.x + 2 * w, w),
			Rect2(a.x - w, a.y, w, r.size.y), Rect2(b.x, a.y, w, r.size.y)]:
		var q: Rect2 = f
		n.platte(Vector3(q.position.x, 0, q.end.y), Vector3(q.end.x, 0, q.end.y), Vector3(q.end.x, 0, q.position.y), Vector3(q.position.x, 0, q.position.y), boden, Netz.GRAS)
	# Betonsperre ringsum, darueber eine unsichtbare Wand (eigene Ebene: haelt nur die Figur)
	for s in [[Vector3((a.x + b.x) * 0.5, 0, a.y), Vector3(r.size.x, 1.0, 0.6)], [Vector3((a.x + b.x) * 0.5, 0, b.y), Vector3(r.size.x, 1.0, 0.6)],
			[Vector3(a.x, 0, (a.y + b.y) * 0.5), Vector3(0.6, 1.0, r.size.y)], [Vector3(b.x, 0, (a.y + b.y) * 0.5), Vector3(0.6, 1.0, r.size.y)]]:
		var p: Vector3 = s[0]
		var g: Vector3 = s[1]
		n.kiste(p + Vector3(0, 0.5, 0), g, Color(0.7, 0.69, 0.65), Netz.BETON, Netz.MATT, 0.0)
		n.fest_kiste(p + Vector3(0, 300, 0), Vector3(g.x, 600, g.z))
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
		var d := r.size.x * 0.5 * 1.42 + rng.randf_range(40.0, 260.0)
		var breit := rng.randf_range(22.0, 45.0)
		var hoch := rng.randf_range(20.0, 110.0)
		var p := Vector3(mitte.x + cos(w2) * d, hoch * 0.5, mitte.y + sin(w2) * d)
		var x0 := p.x - breit * 0.5
		var z0 := p.z - breit * 0.5
		var ecken := [Vector3(x0, 0, z0 + breit), Vector3(x0 + breit, 0, z0 + breit), Vector3(x0 + breit, 0, z0), Vector3(x0, 0, z0)]
		var farbe := Color.html(["#9a958c", "#7f8894", "#8c7a6c", "#a8a296"][rng.randi() % 4])
		for k in 4:
			n.fassade(ecken[k], ecken[(k + 1) % 4], 0.0, hoch, farbe, Netz.GLATT, 4, 6.0, 3.8)
		n.platte(Vector3(x0, hoch, z0 + breit), Vector3(x0 + breit, hoch, z0 + breit), Vector3(x0 + breit, hoch, z0), Vector3(x0, hoch, z0), farbe.darkened(0.4), Netz.DACH)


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
