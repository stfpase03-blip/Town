extends SceneTree
## Kann man irgendwo unter oder hinter die Karte schauen? Von allen Stellen, auf denen ich stehen kann, gehen
## Strahlen rundherum. "Durchgang": von hier kommt man auf festen, aber unsichtbaren Boden (unter der Karte). Trifft einer zuerst die RUECKSEITE einer Flaeche oder nach unten gar nichts, ist dort ein Loch.
## godot --headless -s tools/durchsehen.gd   TEIL=0..3 (ein Viertel der Zellen), ORT=x,z (nur diese Zelle), FEIN=3 (Meter), LAUT=1

const Plan := preload("res://stadt/plan.gd")
const WEIT := 90.0
var spiel: Node
var bild := 0
var zellen: Array = []
var netze := {}              # Zelle -> [[Kasten, Netz, Ecken]]
var rand_netz: Array = []
var stellen := 0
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
		var ort := OS.get_environment("ORT")
		var i := 0
		for z: Vector2i in Plan.alle():
			i += 1
			if ort != "":
				if ort == "%d,%d" % [z.x, z.y]:
					zellen.append(z)
			elif teil == "" or i % 4 == int(teil):
				zellen.append(z)
			if not spiel.stadt._zellen.has(z):
				if OS.get_environment("NEU") != "" and Plan.viertel(z) == "koloss":
					var n: RefCounted = spiel.stadt._neues_netz()
					spiel.stadt._baue(z, n)
					spiel.stadt._haenge_an(z, n)
				else:
					spiel.stadt._haenge_an(z, spiel.stadt.Gebacken.zelle(z))
		_sammle(spiel.rand, rand_netz)
		for z in spiel.stadt.tueren:
			for e: Array in spiel.stadt.tueren[z]:
				_tuer(e)
		return false
	if bild < 6:
		return false
	var von := Time.get_ticks_msec()
	for z: Vector2i in zellen:
		_zelle(z)
	print("Durchsehen: %d Zellen, %d Stellen, %d Loecher, %d s" % [zellen.size(), stellen, orte.size(), (Time.get_ticks_msec() - von) / 1000])
	var namen := orte.keys()
	namen.sort_custom(func(a, b): return orte[a][0] > orte[b][0])
	for o in namen.slice(0, 400 if OS.get_environment("LAUT") != "" else 30):
		print("  ", o, "  ", orte[o])
	return true


## Haustueren, Dachtueren und Ladentueren sind zu (im Spiel haengt sie kern/haeuser.gd ein, dahinter steht dann das Treppenhaus)
func _tuer(e: Array) -> void:
	if e.size() == 3:
		# Villen und Laeden der Hochhaeuser: Raeume massiv, Tuerblaetter zu
		var L: GDScript = load("res://stadt/laden_innen.gd")
		if not L.HAEUSER.has(e[1]):
			L = load("res://stadt/villa_innen.gd")
		var zu := []
		for r: AABB in L.raeume(e[1], e[2]):
			zu.append([r.get_center(), r.size])
		for q: Array in L.tueren(e[1], e[2]):
			zu.append([q[0] * Vector3(q[1] * 0.5, q[2] * 0.5, -0.07), (q[0].basis * Vector3(q[1], q[2], 0.1)).abs()])
		_zu(e, zu)
		return
	var I := load("res://stadt/innen.gd")
	var alle := [[Vector3(I.LT0 + I.LT_B * 0.5, I.LT_H * 0.5, -0.14), Vector3(I.LT_B, I.LT_H, 0.1)]] if e.size() == 2 else [
		[Vector3(0, -e[1] + I.TUER_H * 0.5, -0.14), Vector3(I.TUER_B * 2.0, I.TUER_H, 0.1)],
		[Vector3(0, (e[2] - 1) * 3.0 + I.DACH + I.DT_H * 0.5, I.HINTEN - 0.1), Vector3(I.DT_B * 2.0, I.DT_H, 0.1)]]
	# das Innere selbst steht nur zur Laufzeit da: hier massiv
	var hoch: float = 4.0 if e.size() == 2 else e[2] * 3.0 + 0.4
	var von := Vector3(0, -0.5, I.LADEN_T) if e.size() == 2 else Vector3(-7.5 if e[3] else -I.X, -e[1] - 0.5, I.TIEF)
	var bis := Vector3(I.LADEN_B, hoch, -0.24) if e.size() == 2 else Vector3(7.5 if e[4] else I.X, hoch, -0.24)
	alle.append([(von + bis) * 0.5, bis - von])
	if e.size() > 2:
		alle.append([Vector3(0, hoch + 1.4, (I.HINTEN - 0.2) * 0.5), Vector3(I.X * 2.0, 2.9, -I.HINTEN - 0.2)])
	_zu(e, alle)


func _zu(e: Array, alle: Array) -> void:
	for a: Array in alle:
		var k := StaticBody3D.new()
		var form := CollisionShape3D.new()
		form.shape = BoxShape3D.new()
		form.shape.size = a[1]
		k.add_child(form)
		k.transform = e[0] * Transform3D(Basis(), a[0])
		spiel.add_child(k)
		var kiste := BoxMesh.new()
		kiste.size = a[1]
		var st := SurfaceTool.new()
		st.append_from(kiste, 0, k.transform)
		var netz := st.commit()
		rand_netz.append([netz.get_aabb().grow(0.1), netz.generate_triangle_mesh(), netz.get_faces()])


func _sammle(knoten: Node, wohin: Array) -> void:
	for g in knoten.get_children():
		if g is MeshInstance3D and g.mesh and g.mesh.get_surface_count() > 0 \
				and (g.visibility_range_end <= 0.0 or g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF):
			var t: TriangleMesh = g.mesh.generate_triangle_mesh()
			if t:
				wohin.append([g.mesh.get_aabb().grow(0.1), t, g.mesh.get_faces()])


func _netze(z: Vector2i) -> Array:
	if not netze.has(z):
		netze[z] = []
		if spiel.stadt._zellen.has(z):
			_sammle(spiel.stadt._zellen[z], netze[z])
	return netze[z]


func _zelle(z: Vector2i) -> void:
	var tm: Array = rand_netz.duplicate()
	for a in [-1, 0, 1]:
		for b in [-1, 0, 1]:
			tm.append_array(_netze(z + Vector2i(a, b)))
	var raum: PhysicsDirectSpaceState3D = spiel.get_world_3d().direct_space_state
	var f := PhysicsPointQueryParameters3D.new()
	f.collision_mask = 1
	var fein := float(OS.get_environment("FEIN")) if OS.get_environment("FEIN") != "" else 5.0
	var zahl := int(Plan.RASTER / fein)
	var hohl: Array[Vector3] = []
	var gut: Array[Vector3] = []
	for i in zahl:
		for k in zahl:
			var p := Vector3(z.x * Plan.RASTER + (i + 0.5) * fein - Plan.RASTER * 0.5, 130.0, z.y * Plan.RASTER + (k + 0.5) * fein - Plan.RASTER * 0.5)
			for lage in 8:
				var h := raum.intersect_ray(PhysicsRayQueryParameters3D.create(p, Vector3(p.x, -12.0, p.z), 1))
				if h.is_empty():
					break
				p.y = h.position.y - 0.4
				if h.normal.y < 0.6:
					continue
				var auge: Vector3 = h.position + Vector3.UP * 1.6
				f.position = auge
				if not raum.intersect_point(f, 1).is_empty() or not raum.intersect_ray(PhysicsRayQueryParameters3D.create(h.position + Vector3.UP * 0.05, auge, 1)).is_empty():
					continue
				stellen += 1
				if not _boden_da(tm, h.position):
					hohl.append(h.position)
					continue
				if _darunter(tm, auge):
					continue
				gut.append(h.position)
				_schau(tm, auge, (i * 7 + k * 3 + lage) * 0.13)
	# kommt man von sichtbarem Boden dorthin?
	for a in hohl:
		if a.y < Plan.WASSER_Y and Plan.im_nassen(a.x, 0.0, a.z):
			continue          # unter Wasser: der Grund ist unsichtbar, das ist erlaubt
		for b in gut:
			if absf(a.y - b.y) > 4.0 or Vector2(a.x - b.x, a.z - b.z).length() > 11.0:
				continue
			var frei := true
			for y: float in [0.5, 1.0, 1.6]:
				frei = frei and raum.intersect_ray(PhysicsRayQueryParameters3D.create(b + Vector3.UP * y, a + Vector3.UP * y, 1)).is_empty()
			if frei:
				_merke("Durchgang", a, "von %s nach %s" % [b.snapped(Vector3.ONE * 0.1), a.snapped(Vector3.ONE * 0.1)], 1000)


func _merke(art: String, wo: Vector3, text: String, wert := 1) -> void:
	var name := "%s bei %s" % [art, wo.snapped(Vector3.ONE * 4.0)]
	if not orte.has(name):
		orte[name] = [0, text]
	orte[name][0] += wert


## Liegt unter den Fuessen etwas Sichtbares?
func _boden_da(tm: Array, p: Vector3) -> bool:
	for d: Vector3 in [Vector3.ZERO, Vector3(0.37, 0, 0.21), Vector3(-0.29, 0, 0.33)]:
		var a := p + d + Vector3.UP * 0.5
		var b := p + d - Vector3.UP * 0.9
		var kasten := AABB(a, Vector3.ZERO).expand(b)
		for t: Array in tm:
			if (t[0] as AABB).intersects(kasten) and not (t[1] as TriangleMesh).intersect_segment(a, b).is_empty():
				return true
	return false


## Ueber dem Kopf zuerst eine Rueckseite: ich bin schon unter der Karte
func _darunter(tm: Array, auge: Vector3) -> bool:
	var h := _erstes(tm, auge, auge + Vector3.UP * 60.0)
	return h[0] < INF and h[2]


func _schau(tm: Array, auge: Vector3, dreh: float) -> void:
	for i in 20:
		var w := TAU * i / 20.0 + dreh
		var neig: float = [-0.45, -0.1, 0.12, -1.1][i % 4]
		var r := Vector3(sin(w) * cos(neig), sin(neig), cos(w) * cos(neig))
		var ziel := auge + r * WEIT
		var e := _erstes(tm, auge, ziel)
		var hinten: bool = e[2]
		if hinten and e[0] < 0.7:
			continue          # Kopf in etwas Kleinem ohne festen Koerper
		var wo: Vector3 = e[1]
		if hinten or e[0] == INF and ziel.y < -12.0 and not Plan.im_nassen(ziel.x, 0.0, ziel.z) and not Plan.im_nassen((auge.x + ziel.x) * 0.5, 0.0, (auge.z + ziel.z) * 0.5):
			_merke("Rueckseite" if hinten else "nichts", wo if hinten else auge, "Auge %s, Punkt %s" % [auge.snapped(Vector3.ONE * 0.1), wo.snapped(Vector3.ONE * 0.1)])


## Was man zuerst sieht: [Abstand, Ort, ist es die Rueckseite?]
func _erstes(tm: Array, auge: Vector3, ziel: Vector3) -> Array:
	var kasten := AABB(auge, Vector3.ZERO).expand(ziel)
	var aus := [INF, ziel, false]
	for t: Array in tm:
		if not (t[0] as AABB).intersects(kasten) or not (t[0] as AABB).intersects_segment(auge, ziel):
			continue
		var h := (t[1] as TriangleMesh).intersect_segment(auge, ziel)
		if h.is_empty():
			continue
		var d := auge.distance_to(h.position)
		if d < aus[0]:
			var e: int = h.face_index * 3
			var ecken: PackedVector3Array = t[2]
			# Vorderseite: Ecken im Uhrzeigersinn
			aus = [d, h.position, (ecken[e + 2] - ecken[e]).cross(ecken[e + 1] - ecken[e]).dot(ziel - auge) > 0.0001]
	return aus
