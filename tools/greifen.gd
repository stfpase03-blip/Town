extends SceneTree
## Kann ich irgendwo durch Sichtbares hindurchgreifen? Fuer jedes greifbare Ding der Stadt: von allen Stellen rundherum
## und von Daechern darueber wird verglichen, was die Arme aufhaelt (feste Koerper) und was man sieht (Netze).
## godot --headless -s tools/greifen.gd   TEIL=0..3 (ein Viertel der Zellen), LAUT=1 nennt alle Orte

const Plan := preload("res://stadt/plan.gd")
const G := preload("res://figuren/greifarme.gd")
var spiel: Node
var bild := 0
var zellen: Array = []
var netze := {}              # Zelle -> [TriangleMesh]
var zahl := 0
var proben := 0
var gesperrt := 0
var orte := {}


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)


func _process(_d: float) -> bool:
	bild += 1
	if bild == 1:
		spiel.set_process(false)
		spiel.set_physics_process(false)
		spiel.verkehr.ruhe(true)
		spiel.menschen.ruhe(true)
		var teil := OS.get_environment("TEIL")
		var i := 0
		for z in Plan.alle():
			i += 1
			if teil == "" or i % 4 == int(teil):
				zellen.append(z)
			if not spiel.stadt._zellen.has(z):
				spiel.stadt._haenge_an(z, spiel.stadt.Gebacken.zelle(z))
		return false
	if bild < 6:
		return false
	for z in zellen:
		_zelle(z)
	print("Greifen: %d Dinge, %d Stellen, %d davon richtig gesperrt, durch Sichtbares: %d" % [zahl, proben, gesperrt, orte.size()])
	for o in orte.keys().slice(0, 400 if OS.get_environment("LAUT") != "" else 25):
		print("  ", o, "  ", orte[o])
	return true


func _strahl(a: Vector3, b: Vector3, maske := 1) -> Dictionary:
	return spiel.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, maske))


## Mitten in einem Haus? (Strahlen von innen treffen nichts)
func _drinnen(p: Vector3) -> bool:
	var f := PhysicsPointQueryParameters3D.new()
	f.collision_mask = 1
	for y in [0.3, 0.9, 1.65]:
		f.position = p + Vector3.UP * float(y)
		if not spiel.get_world_3d().direct_space_state.intersect_point(f, 1).is_empty():
			return true
	return false


func _zelle(z: Vector2i) -> void:
	var tm: Array = []
	for g in spiel.stadt._zellen[z].get_children():
		if g is MeshInstance3D and g.mesh and g.mesh.get_surface_count() > 0 \
				and (g.visibility_range_end <= 0.0 or g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF):
			tm.append([g.mesh.get_aabb().grow(0.5), g.mesh.generate_triangle_mesh()])
	for d in spiel.stadt._dinge[z]:
		zahl += 1
		var o: Vector3 = d.ort
		var halb: float = spiel.stadt.Dinge.ARTEN[d.art].gr.y * 0.5
		var stellen: Array = []
		for i in 12:
			var w := TAU * i / 12.0
			var weit := 1.4 + 1.3 * (i % 3)
			stellen.append(o + Vector3(sin(w) * weit, 3.0, cos(w) * weit))
			stellen.append(o + Vector3(sin(w) * weit * 0.5, 7.5, cos(w) * weit * 0.5))       # auf Daechern und Balkonen
			stellen.append(o + Vector3(sin(w) * weit, -1.0, cos(w) * weit))      # darunter
		for q: Vector3 in stellen:
			var h := _strahl(q, q - Vector3.UP * 6.5)
			if h.is_empty() or h.normal.y < 0.6:
				continue
			var p: Vector3 = h.position
			if (p + Vector3.UP * 0.8).distance_to(o) > G.GREIF_WEIT or not _strahl(p + Vector3.UP * 0.1, p + Vector3.UP * 1.8).is_empty() or _drinnen(p):
				continue
			proben += 1
			var frei := false          # wie greifarme.gd, erreichbar()
			var sicht := false
			for von in [0.9, 1.65]:
				for zu in [0.0, 0.36]:
					var a := p + Vector3.UP * float(von)
					var b := o + Vector3.UP * float(zu)
					if G.versperrt(spiel.get_world_3d().direct_space_state, a, b):
						continue
					frei = true
					# knapp ueber einen Zaun zaehlt als frei
					for hoeher in [0.0, 0.2, 0.45]:
						sicht = sicht or _sieht(tm, a + Vector3.UP * hoeher, b + Vector3.UP * hoeher)
			if not frei:
				gesperrt += 1
			elif not sicht:
				var e := _strahl(p + Vector3.UP * 1.65, o + Vector3.UP * 0.36, 8 | 16 | 32)
				var name := "%s bei (%.1f, %.1f, %.1f)" % [d.art, o.x, o.y, o.z]
				if not orte.has(name):
					orte[name] = "von (%.1f, %.1f, %.1f), Ebene %s" % [p.x, p.y, p.z, "-" if e.is_empty() else str(e.collider.collision_layer)] + " " + _was(tm, p + Vector3.UP * 1.65, o + Vector3.UP * 0.36)


## Wo man dagegen schaut (Ort)
func _was(tm: Array, a: Vector3, b: Vector3) -> String:
	for t in tm:
		var h := (t[1] as TriangleMesh).intersect_segment(a, b)
		if not h.is_empty():
			return "sichtbar bei %s" % (h.position as Vector3).snapped(Vector3.ONE * 0.1)
	return ""


func _sieht(tm: Array, a: Vector3, b: Vector3) -> bool:
	var kasten := AABB(a, Vector3.ZERO).expand(b)
	for t in tm:
		if (t[0] as AABB).intersects(kasten) and not (t[1] as TriangleMesh).intersect_segment(a, b).is_empty():
			return false
	return true
