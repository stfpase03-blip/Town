extends Node
## Freie Sicht: Masten, Baumstaemme, Kisten und Bordwaende zwischen Kamera und Figur loesen sich in
## feine Punkte auf. Nur die Stuecke der Stadt, in denen gerade etwas im Weg steht, bekommen dafuer
## kurz ein eigenes Material - "discard" im grossen Material wuerde auf dem iPhone ueberall Tempo kosten.

const Material_ := preload("res://bau/material.gd")
const DICK := 0.45           # so weit neben der Blicklinie zaehlt etwas als im Weg
const EBENEN := 8 | 16 | 32  # Schmales, Niedriges, Vorspruenge

var welt: Node3D
var stoff: ShaderMaterial
var staerke := 0.0           # 0 = alles normal, 1 = frei
var _stuecke := {}           # GeometryInstance3D -> Sekunden, die es noch frei bleibt
var _frage := PhysicsShapeQueryParameters3D.new()
var _form := CapsuleShape3D.new()
var _vorwaermen := 30


func _ready() -> void:
	Material_.laden()
	stoff = ShaderMaterial.new()
	var s := Shader.new()
	s.code = (Material_.welt.shader as Shader).code.replace("shader_type spatial;", "shader_type spatial;\n#define DURCHBLICK")
	stoff.shader = s
	stoff.set_shader_parameter("tex", Material_.welt.get_shader_parameter("tex"))
	_form.radius = DICK
	_frage.shape = _form
	_frage.collision_mask = EBENEN


func _physics_process(delta: float) -> void:
	var kam: Vector3 = welt.kamera.global_position
	var kopf: Vector3 = welt.kamera.kopf() - Vector3.UP * 0.45      # Brust: auch die Beine sollen frei sein
	var fuss: float = welt.spieler.global_position.y
	var strecke := kopf - kam
	var lang := strecke.length() - 0.7      # was direkt an mir steht, bleibt
	var im_weg := false
	if lang > 0.3:
		var hoch := strecke.normalized()
		var quer := hoch.cross(Vector3.UP if absf(hoch.y) < 0.95 else Vector3.RIGHT).normalized()
		_form.height = lang + DICK
		_frage.transform = Transform3D(Basis(quer, hoch, quer.cross(hoch)), kam + hoch * lang * 0.5)
		var kasten := AABB(kam, Vector3.ZERO).expand(kam + hoch * lang).grow(DICK)
		for h in welt.get_world_3d().direct_space_state.intersect_shape(_frage, 12):
			var zelle := _zelle(h.collider)
			if zelle:
				im_weg = true
				_merke(zelle, kasten)
	if _vorwaermen > 0:
		# hinter dem Ladebild einmal zeichnen, sonst haengt es beim ersten Mast
		_vorwaermen -= 1
		for z in welt.stadt.get_children():
			if z is Node3D and String(z.name).begins_with("Zelle_"):
				_merke(z, AABB(kam, Vector3.ZERO).grow(45.0))     # auch Kisten und Tonnen (andere Sorte)
	staerke = move_toward(staerke, 1.0 if im_weg else 0.0, delta * (7.0 if im_weg else 4.0))
	stoff.set_shader_parameter("ich", Vector4(kopf.x, kopf.y, kopf.z, fuss + 0.3))
	stoff.set_shader_parameter("frei", staerke)
	for g in _stuecke.keys():
		if not is_instance_valid(g):
			_stuecke.erase(g)
			continue
		_stuecke[g] -= delta
		if _stuecke[g] <= 0.0:
			(g as GeometryInstance3D).material_override = null
			_stuecke.erase(g)


## Die Zelle der Stadt, zu der ein Koerper gehoert (null: Auto, fliegendes Ding …)
func _zelle(k: Object) -> Node:
	var n := k as Node
	while n and n.get_parent() != welt.stadt:
		n = n.get_parent()
	return n if n and String(n.name).begins_with("Zelle_") else null


func _merke(zelle: Node, kasten: AABB) -> void:
	for g in zelle.get_children():
		if not (g is MeshInstance3D or g is MultiMeshInstance3D) or not g.visible:
			continue
		if not _stuecke.has(g):
			var m: Mesh = g.mesh if g is MeshInstance3D else g.multimesh.mesh
			if m == null or m.get_surface_count() == 0 or m.surface_get_material(0) != Material_.welt:
				continue
			if not (g.global_transform * (g as GeometryInstance3D).get_aabb()).intersects(kasten):
				continue
			(g as GeometryInstance3D).material_override = stoff
		_stuecke[g] = 0.6
