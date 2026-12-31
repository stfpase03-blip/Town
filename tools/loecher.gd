extends SceneTree
## Sucht Sichtbares in Koerperhoehe (und auf Daechern), durch das man hindurchlaufen kann, weil ein fester Koerper fehlt.
## godot --headless -s tools/loecher.gd    ZELLE=-4,-2 (sonst Markt)

var spiel: Node
var bild := 0


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)


func _process(_d: float) -> bool:
	bild += 1
	var z := Vector2i(-3, 0)
	if OS.get_environment("ZELLE") != "":
		var q := OS.get_environment("ZELLE").split(",")
		z = Vector2i(int(q[0]), int(q[1]))
	var Plan := load("res://stadt/plan.gd")
	if bild == 2:
		spiel.spieler.position = Plan.mitte(z) + Vector3.UP * 60.0
		spiel.stadt.sofort(Plan.mitte(z))
	if bild < 6:
		return false
	var Netz := load("res://bau/netz.gd")
	var n = Netz.new()
	n.klein = Netz.new()
	load("res://stadt/block.gd").baue(z, n)
	var raum: PhysicsDirectSpaceState3D = spiel.get_world_3d().direct_space_state
	var kugel := SphereShape3D.new()
	kugel.radius = 0.3
	var frage := PhysicsShapeQueryParameters3D.new()
	frage.shape = kugel
	frage.collision_mask = 1 | 8 | 16
	var haufen := {}      # 1,5-m-Wuerfel -> [Anzahl, Farbe, Art, Punkt]
	var gesehen := {}
	for m in [n, n.klein, n.mittel] if n.mittel else [n, n.klein]:
		for i in m.v.size():
			var p: Vector3 = m.v[i]
			var k := Vector3i((p * 5.0).round())
			if gesehen.has(k):
				continue
			gesehen[k] = true
			# gibt es darunter etwas zum Stehen? Hoehe darueber 0,35 bis 1,6 m
			var h := raum.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.02, p - Vector3.UP * 1.6, 1))
			if h.is_empty() or p.y - h.position.y < 0.35:
				continue
			frage.transform = Transform3D(Basis(), p)
			if raum.intersect_shape(frage, 1).is_empty():
				var w := Vector3i((p / 1.5).round())
				var e: Array = haufen.get_or_add(w, [0, m.c[i].to_html(false), int(m.uv[i].y), p])
				e[0] += 1
	var arten := {}
	for e in haufen.values():
		var a: Array = arten.get_or_add("%s/%d" % [e[1], e[2]], [0, []])
		a[0] += 1
		if a[1].size() < 2:
			a[1].append(e[3].snapped(Vector3.ONE * 0.1))
	print("Loecher in ", z, ": ", haufen.size())
	var namen := arten.keys()
	namen.sort_custom(func(x, y): return arten[x][0] > arten[y][0])
	for a in namen.slice(0, 14):
		print("  ", arten[a][0], "  Farbe ", a, "  ", arten[a][1])
	return true
