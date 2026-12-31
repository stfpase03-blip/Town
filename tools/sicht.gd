extends SceneTree
## Was steht zwischen Kamera und Figur? Stichproben auf dem Wegenetz, je 8 Blickrichtungen.
## godot --headless -s tools/sicht.gd    TEIL=0..3 (je ein Viertel der Zellen), JE=60 Orte je Zelle
## "offen" = weder Haus (Ebene 1) noch Schmales (8/16): dort steckt die Kamera in etwas Sichtbarem.

var spiel: Node
var bild := 0


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)


func _process(_d: float) -> bool:
	bild += 1
	var Plan := load("res://stadt/plan.gd")
	if bild == 2:
		for z in Plan.alle():
			spiel.stadt.sofort(Plan.mitte(z))
	if bild < 6:
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var raum: PhysicsDirectSpaceState3D = spiel.get_world_3d().direct_space_state
	var orte := {}
	for p: Vector3 in spiel.menschen.wege.orte:
		var z := Vector2i(roundi(p.x / Plan.RASTER), roundi(p.z / Plan.RASTER))
		(orte.get_or_add(z, []) as Array).append(p)
	var teil := int(OS.get_environment("TEIL"))
	var je := int(OS.get_environment("JE")) if OS.get_environment("JE") != "" else 60
	var frage := PhysicsShapeQueryParameters3D.new()
	var kugel := SphereShape3D.new()
	kugel.radius = 0.22
	frage.shape = kugel
	var alle := 0
	var schmal := 0
	var offen := {}
	var netze := {}
	for mi: Node in spiel.stadt.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh.get_surface_count() > 0:
			netze[mi] = [mi.mesh.get_aabb(), null]
	var nr := 0
	for z: Vector2i in orte:
		nr += 1
		if nr % 4 != teil:
			continue
		var hier := netze.keys().filter(func(mi): return (netze[mi][0] as AABB).grow(1.0).intersects(AABB(Plan.mitte(z) - Vector3(68, 10, 68), Vector3(136, 40, 136))))
		for i in je:
			var kopf: Vector3 = orte[z][rng.randi() % orte[z].size()] + Vector3.UP * 1.55
			for r in 8:
				var w := TAU * r / 8.0
				var weg := (-Vector3(sin(w), 0, cos(w)) * cos(0.2) + Vector3(0, sin(0.2), 0)) * 5.2
				frage.collision_mask = 1
				frage.transform = Transform3D(Basis(), kopf)
				frage.motion = weg
				var kam := kopf + weg * raum.cast_motion(frage)[0]
				alle += 1
				var o := Vector3.INF
				for mi in hier:
					if not (netze[mi][0] as AABB).intersects_segment(kopf, kam):
						continue
					if netze[mi][1] == null:
						netze[mi][1] = mi.mesh.generate_triangle_mesh()
					var h: Dictionary = netze[mi][1].intersect_segment(kopf, kam)
					if not h.is_empty():
						o = h.position
						break
				if o == Vector3.INF:
					continue
				var strahl := PhysicsRayQueryParameters3D.create(kam, kopf, 8 | 16)
				strahl.hit_from_inside = true
				if not raum.intersect_ray(strahl).is_empty():
					schmal += 1
					continue
				var k := Vector3i((o / 4.0).floor())
				var e: Array = offen.get_or_add(k, [0, o, Plan.viertel(z)])
				e[0] += 1
	var liste := offen.values()
	liste.sort_custom(func(a, b): return a[0] > b[0])
	var summe := 0
	for e in liste:
		summe += e[0]
	print("Sicht %d: %d Blicke, %d hinter Schmalem, %d offen" % [teil, alle, schmal, summe])
	for e in liste.slice(0, 14):
		print("   ", e[0], "x  ", (e[1] as Vector3).snapped(Vector3.ONE * 0.1), "  ", e[2])
	return true
