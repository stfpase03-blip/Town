extends SceneTree
## Sucht Spalte, durch die die Sonne in hohle Haeuser scheint (gibt helle, flackernde Striche im Schatten):
## Blick aus der Sonne, alle Rueckseiten sind rosa. Braucht einen Bildschirm:
## xvfb-run godot --rendering-method mobile --fixed-fps 60 --resolution 1500x1500 -s tools/sonnenleck.gd
## VON=x,z BIS=x,z (Gebiet, Meter) GROSS=150 (Kachel) OUT=ordner (Bilder der Treffer)

var spiel: Node
var cam: Camera3D
var bild := -30
var orte: Array[Vector3] = []
var treffer := 0
const SONNE := Vector3(0.45, 0.75, 0.55)


func _paar(name: String, sonst: Vector2) -> Vector2:
	var f := OS.get_environment(name).split_floats(",")
	return Vector2(f[0], f[1]) if f.size() == 2 else sonst


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)
	var g := float(OS.get_environment("GROSS")) if OS.get_environment("GROSS") else 150.0
	var von := _paar("VON", Vector2(-660, -660))
	var bis := _paar("BIS", Vector2(760, 660))
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = g
	cam.far = 1500.0
	root.add_child(cam)
	var x := von.x + g * 0.5
	while x < bis.x + g * 0.5:
		var z := von.y + g * 0.5
		while z < bis.y + g * 0.6:
			orte.append(Vector3(x, 10.0, z))
			z += g * 1.25          # schraeg von oben: am Boden deckt das Bild mehr ab
		x += g * 0.95


func _process(_d: float) -> bool:
	bild += 1
	if bild == -20:
		spiel.stadt.sofort(orte[0])
	RenderingServer.render_loop_enabled = bild >= 0       # geht nur mit --fixed-fps
	if bild == -2:
		var s := Shader.new()
		s.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled;\nvoid fragment() { ALBEDO = FRONT_FACING ? vec3(0.1) + 0.2 * NORMAL.y : vec3(1.0, 0.0, 1.0); }"
		(load("res://bau/material.gd").welt as ShaderMaterial).shader = s
		root.mesh_lod_threshold = 0.0
		spiel.himmel.umwelt.fog_enabled = false
		spiel.himmel.umwelt.adjustment_enabled = false
		spiel.menschen.visible = false
		spiel.haeuser.visible = false
		for k in spiel.get_children():
			if k is CanvasLayer:
				k.visible = false
	if bild < 0:
		return false
	var i := bild / 4
	if i >= orte.size():
		print("Sonnenleck: ", orte.size(), " Kacheln, Stellen: ", treffer)
		return true
	cam.current = true
	cam.position = orte[i] + SONNE.normalized() * 700.0
	cam.look_at(orte[i])
	if bild % 4 == 0:
		spiel.spieler.position = orte[i] + Vector3(0, 60, 0)
		spiel.stadt.sofort(orte[i])
	if bild % 4 == 3:
		_werte(root.get_texture().get_image(), orte[i])
	return false


## rosa Felder von 8 x 8 Bildpunkten
func _werte(b: Image, ort: Vector3) -> void:
	var felder := {}
	b.convert(Image.FORMAT_RGB8)
	var d := b.get_data()
	var w := b.get_width()
	for y in b.get_height():
		for x in w:
			var q := (y * w + x) * 3
			if d[q] > 180 and d[q + 1] < 70 and d[q + 2] > 180:
				var f := Vector2i(x / 24, y / 24)
				felder[f] = int(felder.get(f, 0)) + 1
	var liste := []
	for f in felder:
		if felder[f] >= 12:
			liste.append([felder[f], f])
	if liste.is_empty():
		return
	liste.sort_custom(func(a, c): return a[0] > c[0])
	treffer += liste.size()
	print("Kachel ", ort, ": ", liste.size(), " Felder")
	var schon: Array = []
	for e in liste:
		var p := Vector2(e[1].x * 24 + 12, e[1].y * 24 + 12)
		if schon.any(func(s): return s.distance_to(p) < 150.0) or schon.size() > 7:
			continue
		schon.append(p)
		var o := cam.project_ray_origin(p)
		var r := cam.project_ray_normal(p)
		var t := PhysicsRayQueryParameters3D.create(o, o + r * 1400.0, 1 | 8 | 16 | 32)
		var h := root.world_3d.direct_space_state.intersect_ray(t)
		print("    ", e[0], " Punkte bei Bild ", p, "  ungefaehr ", h.get("position", Vector3.ZERO).snappedf(0.1))
	if OS.get_environment("OUT"):
		b.save_png("%s/leck_%d_%d.png" % [OS.get_environment("OUT"), ort.x, ort.z])
