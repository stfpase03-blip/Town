extends RefCounted
## Der Rand, solange die Stadt hier endet: Boden, niedrige Betonsperre, ferne Haeuser.
## Verschwindet Stueck fuer Stueck, wenn neue Viertel dazukommen.

const Plan := preload("res://stadt/plan.gd")
const Netz := preload("res://bau/netz.gd")


static func baue(n: RefCounted) -> void:
	var r := Plan.grenze()
	var a := r.position
	var b := r.end
	var w := 700.0
	var boden := Color(0.46, 0.45, 0.43)
	for f in [Rect2(a.x - w, a.y - w, r.size.x + 2 * w, w), Rect2(a.x - w, b.y, r.size.x + 2 * w, w),
			Rect2(a.x - w, a.y, w, r.size.y), Rect2(b.x, a.y, w, r.size.y)]:
		var q: Rect2 = f
		n.platte(Vector3(q.position.x, 0, q.end.y), Vector3(q.end.x, 0, q.end.y), Vector3(q.end.x, 0, q.position.y), Vector3(q.position.x, 0, q.position.y), boden, Netz.BETON)
	# Betonsperre ringsum, darueber eine unsichtbare Wand
	for s in [[Vector3((a.x + b.x) * 0.5, 0, a.y), Vector3(r.size.x, 1.0, 0.6)], [Vector3((a.x + b.x) * 0.5, 0, b.y), Vector3(r.size.x, 1.0, 0.6)],
			[Vector3(a.x, 0, (a.y + b.y) * 0.5), Vector3(0.6, 1.0, r.size.y)], [Vector3(b.x, 0, (a.y + b.y) * 0.5), Vector3(0.6, 1.0, r.size.y)]]:
		var p: Vector3 = s[0]
		var g: Vector3 = s[1]
		n.kiste(p + Vector3(0, 0.5, 0), g, Color(0.7, 0.69, 0.65), Netz.BETON, Netz.MATT, 0.0)
		n.fest_kiste(p + Vector3(0, 6, 0), Vector3(g.x, 12, g.z))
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
