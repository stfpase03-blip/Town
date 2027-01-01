extends Node
## Freie Sicht: Masten, Baumstaemme, Kisten und Bordwaende zwischen Kamera und Figur loesen sich in
## feine Punkte auf. Nur die Stuecke der Stadt, in denen gerade etwas im Weg steht, bekommen dafuer
## kurz ein eigenes Material - "discard" im grossen Material wuerde auf dem iPhone ueberall Tempo kosten.
## Autos und aehnlich Grosses dicht vor der Kamera oder auf der Blicklinie werden als Ganzes durchsichtig (_plaetze).

const Material_ := preload("res://bau/material.gd")
const DICK := 0.45           # so weit neben der Blicklinie zaehlt etwas als im Weg
const DICHT := 1.5           # so nah an der Kamera verdeckt etwas das Bild
const EBENEN := 8 | 16 | 32  # Schmales, Niedriges, Vorspruenge

var welt: Node3D
var stoff: ShaderMaterial
var staerke := 0.0           # 0 = alles normal, 1 = frei
var _stuecke := {}           # GeometryInstance3D -> Sekunden, die es noch frei bleibt
var _frage := PhysicsShapeQueryParameters3D.new()
var _form := CapsuleShape3D.new()
var _vorwaermen := 30
var _plaetze: Array = []     # bis zu vier Kaesten: {"k": Koerper, "form": Nummer, "w": wie durchsichtig, "da": Sekunden}
var _kugel := PhysicsShapeQueryParameters3D.new()
var _mitte := PhysicsShapeQueryParameters3D.new()
var _gemerkt := {}           # Koerper einer Zelle -> {Form: Ergebnis von _kasten}
var _auto_shader: Shader
var _stoff_auto: ShaderMaterial      # wie stoff, fuer Autos im Verkehr
var _autos := {}             # GeometryInstance3D oder WagenBild -> Sekunden
var _takt := 0


func _ready() -> void:
	Material_.laden()
	stoff = ShaderMaterial.new()
	var s := Shader.new()
	s.code = (Material_.welt.shader as Shader).code.replace("shader_type spatial;", "shader_type spatial;\n#define DURCHBLICK")
	stoff.shader = s
	stoff.set_shader_parameter("tex", Material_.welt.get_shader_parameter("tex"))
	_stoff_auto = stoff.duplicate()
	_auto_shader = Shader.new()
	_auto_shader.code = (preload("res://shader/auto.gdshader") as Shader).code.replace("shader_type spatial;", "shader_type spatial;\n#define DURCHBLICK")
	_kugel.shape = SphereShape3D.new()
	_kugel.shape.radius = DICHT
	_kugel.collision_mask = 1 | 16
	_mitte.shape = SphereShape3D.new()
	_mitte.shape.radius = 1.0
	_mitte.collision_mask = 1 | 16
	_form.radius = DICK
	_frage.shape = _form
	_frage.collision_mask = EBENEN


var _rest := 0.0
var _letztes := -1


func _physics_process(delta: float) -> void:
	# nur fuer das Bild: bei zwei Physikschritten reicht einer
	_rest += delta
	if Engine.get_process_frames() == _letztes:
		return
	_letztes = Engine.get_process_frames()
	delta = _rest
	_rest = 0.0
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
			if zelle == null:
				_platz(h)
			if zelle:
				im_weg = true
				_merke(zelle, kasten)
	_takt += 1
	if _takt % 3 == 0:
		_kugel.transform = Transform3D(Basis(), kam - welt.kamera.global_transform.basis.z * (DICHT - 0.3))
		for h in welt.get_world_3d().direct_space_state.intersect_shape(_kugel, 8):
			_platz(h)
	_zeige_plaetze(delta)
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


## Ein Kasten steht im Bild: einen der vier Plaetze geben. Nur was so gross wie ein Auto ist, keine Haeuser, kein Boden.
func _platz(h: Dictionary) -> void:
	var k := h.collider as CollisionObject3D
	if k == null or k == welt.spieler or not (k.is_in_group("auto") or _zelle(k)):
		return
	for p in _plaetze:
		if p.k == k and p.form == h.shape:
			for q in _plaetze:
				if q.k == k and (q.form == p.form or q.get("mit", -1) == p.form or p.get("mit", -1) == q.form):
					q.da = 0.35
			return
	if _plaetze.size() >= 4:
		return
	var e := _kasten(k, h.shape)
	if e.is_empty():
		return
	_plaetze.append({"k": k, "form": h.shape, "halb": e.halb, "lage": e.lage, "w": 0.0, "da": 0.35})
	# ein Auto besteht aus Unterteil und Kabine: immer beide
	_mitte.transform = k.global_transform * e.lage
	for h2 in welt.get_world_3d().direct_space_state.intersect_shape(_mitte, 8):
		if h2.collider != k or h2.shape == h.shape or _plaetze.size() >= 4:
			continue
		var e2 := _kasten(k, h2.shape)
		if e2.is_empty() or absf(e2.halb.x - e.halb.x) > 0.2:
			continue
		var d: Vector3 = e2.lage.origin - e.lage.origin
		if absf(d.y) > 0.2 and absf(d.y) < 1.3 and Vector2(d.x, d.z).length() < 1.0:
			_plaetze.append({"k": k, "form": h2.shape, "halb": e2.halb, "lage": e2.lage, "w": 0.0, "da": 0.35, "mit": h.shape})
			return


## Halbe Groesse und Lage im Koerper, leer: nicht so gross wie ein Auto. Gemerkt je Zelle, denn dort
## hat ein Koerper hunderte Formen und das Suchen (shape_find_owner) geht alle durch.
func _kasten(k: CollisionObject3D, nr: int) -> Dictionary:
	var fest := not k.is_in_group("auto")
	var id := k.get_instance_id()
	if fest and _gemerkt.has(id) and _gemerkt[id].has(nr):
		return _gemerkt[id][nr]
	var e := {}
	var o := k.shape_find_owner(nr)
	var form := k.shape_owner_get_shape(o, nr - k.shape_owner_get_shape_index(o, 0)) as BoxShape3D
	if form:
		var lang := maxf(form.size.x, form.size.z)
		# Festes in der Stadt nur, wenn es genau die Masse eines Autos hat (Kram.auto, Auto.parke: Unterteil, Kabine),
		# sonst loest sich eine Mauer auf und man schaut ins Haus
		var b := form.size.x
		var auto := not fest or form.size.z > 4.0 and (absf(b - 1.8) < 0.01 or absf(b - 1.85) < 0.01) \
			or absf(form.size.z - 1.9) < 0.01 and (absf(b - 1.55) < 0.01 or absf(b - 1.5) < 0.01)
		if auto and lang <= 7.0 and lang >= 1.2 and form.size.y <= 3.0 and form.size.y >= 0.3:
			e = {"halb": form.size * 0.5, "lage": k.shape_owner_get_transform(o)}
	if fest:
		if not _gemerkt.has(id):
			if _gemerkt.size() > 40:
				_gemerkt.clear()
			_gemerkt[id] = {}
		_gemerkt[id][nr] = e
	return e


func _zeige_plaetze(delta: float) -> void:
	if _plaetze.is_empty() and _autos.is_empty():
		return
	var lage: Array[Projection] = []
	var halb := PackedVector4Array()          # nur Schrottautos der Stadt
	var halb_auto := PackedVector4Array()     # nur fahrende und lose Autos: sonst loest sich die Wand daneben mit auf
	for i in range(_plaetze.size() - 1, -1, -1):
		var p: Dictionary = _plaetze[i]
		p.da -= delta
		if not is_instance_valid(p.k) or not p.k.is_inside_tree():
			_plaetze.remove_at(i)
			continue
		p.w = move_toward(p.w, 1.0 if p.da > 0.0 else 0.0, delta * 5.0)
		if p.w <= 0.0 and p.da <= 0.0:
			_plaetze.remove_at(i)
			continue
		var t: Transform3D = p.k.global_transform * p.lage
		lage.append(Projection(t.affine_inverse()))
		var ist_auto: bool = p.k.is_in_group("auto")
		var mass := Vector4(p.halb.x, p.halb.y, p.halb.z, p.w)
		halb.append(Vector4.ZERO if ist_auto else mass)
		halb_auto.append(mass if ist_auto else Vector4.ZERO)
		if ist_auto:
			_auto(p.k)
		elif _takt % 10 == 0 or p.w < 0.2:
			_merke(_zelle(p.k), t * AABB(-p.halb, p.halb * 2.0))
	while lage.size() < 4:
		lage.append(Projection.IDENTITY)
		halb.append(Vector4.ZERO)
		halb_auto.append(Vector4.ZERO)
	stoff.set_shader_parameter("sicht_kasten", lage)
	stoff.set_shader_parameter("sicht_halb", halb)
	_stoff_auto.set_shader_parameter("sicht_kasten", lage)
	_stoff_auto.set_shader_parameter("sicht_halb", halb_auto)
	for a in _autos.keys():
		if not is_instance_valid(a):
			_autos.erase(a)
			continue
		_autos[a] -= delta
		var aus: bool = _autos[a] <= 0.0
		if a is GeometryInstance3D:
			a.material_override = null if aus else _stoff_auto
		else:
			a.mat.shader = preload("res://shader/auto.gdshader") if aus else _auto_shader
			a.mat.set_shader_parameter("sicht_kasten", lage)
			a.mat.set_shader_parameter("sicht_halb", halb_auto)
		if aus:
			_autos.erase(a)


## Das Bild eines Autos: im Verkehr ein Netz, lose ein WagenBild (stadt/wagen_bild.gd)
func _auto(k: Node) -> void:
	if "bild" in k and k.bild:
		_autos[k.bild] = 0.3
		return
	for c in k.get_children():
		if c is MeshInstance3D and c.visible:
			_autos[c] = 0.3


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
