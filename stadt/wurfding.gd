extends Node3D
## Ein gepackter oder geworfener Gegenstand: fliegt, prallt ab, reisst anderes mit, bleibt liegen.

const Dinge := preload("res://stadt/dinge.gd")
const Plan := preload("res://stadt/plan.gd")
const SCHWERE := 20.0
const HOECHSTENS := 24          # mehr liegen nie herum, das aelteste verschwindet

var art := "kiste"
var farbe := Color.WHITE
var welt: Node3D                # das Spiel
var halb := 0.5
var gehalten := false
var fliegt := false
var _v := Vector3.ZERO
var _dreh := Vector3.ZERO
var _flug := 0.0
var _knall_t := 0.0
var _fest: StaticBody3D


func _ready() -> void:
	add_to_group("wurfding")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var mm := MultiMesh.new()       # als MultiMesh, damit die Farbe je Stueck geht
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = Dinge.netz(art)
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D())
	mm.set_instance_color(0, farbe)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	add_child(mi)
	halb = Dinge.ARTEN[art].gr.y * 0.5
	var alle := get_tree().get_nodes_in_group("wurfding")
	for d in alle:
		if alle.size() <= HOECHSTENS:
			break
		if d != self and not d.gehalten and not d.fliegt:
			d.queue_free()
			break


func gepackt() -> void:
	gehalten = true
	fliegt = false
	if _fest:
		_fest.queue_free()
		_fest = null


func geworfen(v: Vector3) -> void:
	gehalten = false
	fliegt = true
	_flug = 0.0
	_v = v
	if _fest:
		_fest.queue_free()
		_fest = null
	var s := clampf(v.length() / 12.0, 0.1, 1.0) / float(Dinge.ARTEN[art].schwer)
	_dreh = Vector3(randf_range(-8, 8), randf_range(-4, 4), randf_range(-8, 8)) * s


func _physics_process(delta: float) -> void:
	if not fliegt:
		return
	_v.y -= SCHWERE * delta
	_flug += delta
	_knall_t -= delta
	var p := global_position
	var tempo := _v.length()
	var q := p + _v * delta
	var frage := PhysicsRayQueryParameters3D.create(p, q + _v.normalized() * halb, 1 | 8 | 16)
	var h := get_world_3d().direct_space_state.intersect_ray(frage)
	if h.is_empty() and _v.y <= 0.0:         # flach ueber den Boden: auch nach unten schauen
		h = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 0.1, q - Vector3.UP * halb, 1))
	if not h.is_empty():
		_knall(tempo)
		if tempo > 6.0:
			_mitreissen(h.position + h.normal * 0.25)
		if tempo > 7.0 and absf(h.normal.y) < 0.4 and not h.collider.is_in_group("auto"):
			var s := clampf(tempo * float(Dinge.ARTEN[art].schwer) / 36.0, 0.0, 1.0)
			welt.schaden.wurf(h.position, h.normal, s, art == "container" and tempo > 14.0)
		q = h.position + h.normal * (halb + 0.02)
		_v = _v.bounce(h.normal) * (0.68 if art == "ball" else 0.38 if tempo > 5.0 else 0.2)
		_dreh = _dreh * 0.6 + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)) * minf(tempo / 15.0, 1.0)
		if h.collider.is_in_group("auto"):       # verbeult es und rutscht herunter
			if tempo > 5.0:
				var wucht := clampf(tempo * float(Dinge.ARTEN[art].schwer) / 42.0, 0.0, 1.0)
				welt.wracks.getroffen(h.collider, h.position, -h.normal * tempo * 0.5 if art == "container" else -h.normal * 2.0, wucht, art == "container" and tempo > 12.0)
			var weg: Vector3 = q - h.collider.global_position
			weg.y = 0.0
			_v += weg.normalized() * 2.5 + Vector3.UP
		elif h.normal.y > 0.7:
			_v.x *= 0.6
			_v.z *= 0.6
			if tempo < 3.0:
				global_position = q
				_ruhe()
				return
	if p.y >= Plan.WASSER_Y and welt.wasser.im_wasser(q):
		welt.wasser.platsch(q, tempo)
		_v *= 0.25              # im Fluss versinkt es
	var boden := Plan.boden(q.x, q.z, q.y) + halb
	# nie unter die Strasse (nur, wenn wirklich nichts mehr darunter ist: an Haengen stimmt Plan.boden nicht genau)
	if q.y < boden and welt.menschen.strahl(q + Vector3.UP * 0.1, q - Vector3.UP * 12.0, 1).is_empty():
		q.y = boden
		_v.y = absf(_v.y) * 0.3
	if tempo > 6.0:
		welt.menschen.treffe(self, q, 0.75 + halb * 0.6, _v)
	global_position = q
	rotation += _dreh * delta
	if _flug > 9.0:
		_ruhe()


## Liegenbleiben: auf die naechste Seite kippen und fest werden.
func _ruhe() -> void:
	fliegt = false
	_v = Vector3.ZERO
	var gr: Vector3 = Dinge.ARTEN[art].gr
	# welche eigene Achse zeigt am ehesten nach oben?
	var best := 1
	for a in 3:
		if absf(global_basis[a].normalized().y) > absf(global_basis[best].normalized().y):
			best = a
	var ist := global_basis[best].normalized() * signf(global_basis[best].y if global_basis[best].y != 0.0 else 1.0)
	var ziel := Basis(Quaternion(ist, Vector3.UP)) * global_basis.orthonormalized()
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.3, global_position - Vector3.UP * 3.0, 1))
	var ort := global_position
	if not h.is_empty():
		ort.y = h.position.y + gr[best] * 0.5
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "global_position", ort, 0.12)
	tw.tween_property(self, "quaternion", ziel.get_rotation_quaternion(), 0.12)
	tw.chain().tween_callback(_werde_fest)


func _werde_fest() -> void:
	if gehalten or fliegt or _fest:
		return
	_fest = StaticBody3D.new()
	_fest.collision_layer = 16
	_fest.collision_mask = 0
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Dinge.ARTEN[art].gr
	f.shape = b
	_fest.add_child(f)
	add_child(_fest)


func _freie_bahn(a: Vector3, b: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty()


## Was getroffen wird, fliegt mit.
func _mitreissen(ort: Vector3) -> void:
	for d in welt.stadt.dinge_nah(ort, 1.3):
		if not _freie_bahn(ort, d.ort):
			continue               # steht hinter der Wand
		var w: Node3D = welt.stadt.nimm(d, welt)
		w.geworfen(_v * 0.55 + Vector3.UP * 3.0)
	for w in get_tree().get_nodes_in_group("wurfding"):
		if w != self and not w.gehalten and not w.fliegt and w.global_position.distance_to(ort) < 1.3 and _freie_bahn(ort, w.global_position):
			w.geworfen(_v * 0.55 + Vector3.UP * 3.0)


func _knall(tempo: float) -> void:
	if tempo < 2.5 or _knall_t > 0.0:
		return
	_knall_t = 0.09
	var fern := global_position.distance_to(welt.spieler.global_position)
	welt.klang.kurz(Dinge.ARTEN[art].ton, clampf(-18.0 + tempo * 0.8, -18.0, -3.0) - fern * 0.25, randf_range(0.88, 1.12))
	if tempo > 12.0 and fern < 25.0:
		welt.kamera.stoss(0.12 * float(Dinge.ARTEN[art].schwer) * (1.0 - fern / 25.0))
