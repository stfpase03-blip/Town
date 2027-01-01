extends Node3D
## Zerplatzte Koerper: Kopf, Rumpf, Arme und Beine einzeln (Netze aus figuren/teile.gd), dazu Fleischbrocken
## (alle zusammen EIN MultiMesh) und roter Dunst. Aufgerufen aus figuren/mensch.gd.

const Plan := preload("res://stadt/plan.gd")
const Ruhe := preload("res://kern/ruhe.gd")
const TEILE := 26                  # mehr liegen nie herum, das aelteste verschwindet
const BROCKEN := 72
const HALTEN := 90.0
const ZU := {"kopf": ["Head"], "unterarm_l": ["lowerarm_l"], "unterarm_r": ["lowerarm_r"], "unterbein_l": ["calf_l"], "unterbein_r": ["calf_r"]}

var welt: Node3D
var _netze := {}                   # "mann"/"frau" -> Resource
var _teile: Array = []             # {k, t, laut}
var _mm: MultiMesh
var _brocken: Array = []           # {ort, v, dreh, achse, gr, t, liegt}
var _naechster := 0
var _dunst: Array = []
var _d_nr := 0
var _ton_t := 0.0
var _warten: Array = []            # [Mensch, Stoss, Kraft]: je Bild zerplatzt nur einer
var _dran := false


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for art in ["mann", "frau"]:
		_netze[art] = load("res://modelle/figuren/teile_%s.res" % art).netze
	# Brocken: krumme kleine Kugel
	var kugel := SphereMesh.new()
	kugel.radius = 0.5
	kugel.height = 1.0
	kugel.radial_segments = 7
	kugel.rings = 4
	var a := kugel.get_mesh_arrays()
	var ecken: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in ecken.size():
		var e := ecken[i]
		ecken[i] = e * (1.0 + 0.35 * sin(e.x * 11.0 + e.y * 7.0) * cos(e.z * 9.0 - e.y * 5.0))
	a[Mesh.ARRAY_VERTEX] = ecken
	var netz := ArrayMesh.new()
	netz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.3
	netz.surface_set_material(0, mat)
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = netz
	_mm.instance_count = BROCKEN
	_mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-5000, -50, -5000), Vector3(10000, 400, 10000))
	add_child(mi)
	for i in 2:
		var p := preload("res://stadt/truemmer.gd").rauch()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 0.95
		p.amount = 9
		p.lifetime = 0.75
		p.spread = 180.0
		p.gravity = Vector3(0, -3.0, 0)
		p.initial_velocity_min = 0.6
		p.initial_velocity_max = 2.4
		var f := Gradient.new()
		f.set_color(0, Color(0.30, 0.012, 0.014, 0.85))
		f.set_color(1, Color(0.22, 0.01, 0.012, 0.0))
		p.color_ramp = f
		add_child(p)
		_dunst.append(p)
	# einmal unter der Strasse zeichnen: beim ersten Mal hakt dann nichts
	var unten: Vector3 = welt.spieler.position - Vector3.UP * 4.0
	_neu(unten, Vector3.ZERO, 0.02)
	_brocken[0].liegt = true
	_dunst[0].global_position = unten
	_dunst[0].restart()
	for art in _netze:
		var probe := MeshInstance3D.new()
		probe.mesh = _netze[art].Head
		add_child(probe)
		probe.global_position = unten
		get_tree().create_timer(0.5, false).timeout.connect(probe.queue_free)


func leere() -> void:
	for t in _teile:
		t.k.queue_free()
	_teile.clear()
	_warten.clear()
	_brocken.clear()
	_mm.visible_instance_count = 0
	_naechster = 0


# ---------------------------------------------------------------- Zerplatzen und Abreissen

## Darf jetzt einer platzen? Sonst kommt er in den naechsten Bildern dran (viele auf einmal wuerden haken).
func gleich(m: Node3D, stoss: Vector3, kraft: float) -> bool:
	if not _dran:
		_dran = true
		return true
	if not _warten.any(func(w): return w[0] == m):
		_warten.append([m, stoss, kraft])
	return false


## Alles fliegt auseinander. m = Mensch, stoss = Richtung und Wucht (m/s), kraft 0..1
func koerper(m: Node3D, stoss: Vector3, kraft: float) -> void:
	var mitte: Vector3 = m.mitte()
	var weg := {}
	for n in m.ab:
		weg[ZU[n][0]] = true
	if m.metall and m.metall.art == "beine":
		for n in ["thigh_l", "thigh_r", "calf_l", "calf_r"]:
			weg[n] = true
		for i in 3:
			if m.metall.uebrig() > i:
				m.bande.fallen("spinnenbein", mitte, Vector3(randf_range(-1, 1), 0.3, randf_range(-1, 1)), 4.0)
	elif m.metall and m.metall.art in ["klingen", "sprung"]:
		var k := "unterarm" if m.metall.art == "klingen" else "unterbein"
		for s in ["_l", "_r"]:
			if not m.ab.has(k + s):
				weg[ZU[k + s][0]] = true
				m.bande.fallen("klinge" if k == "unterarm" else "sprungbein", mitte, Vector3(randf_range(-1, 1), 0.3, randf_range(-1, 1)), 4.0)
	elif m.metall and not m.ab.has("unterarm_r"):
		weg["lowerarm_r"] = true
		m.bande.fallen("kettenhand" if m.metall.art == "kette" else "metallarm", mitte, stoss.normalized(), 3.0)
	var mat: ShaderMaterial = m.figur.koerper.duplicate()
	mat.set_shader_parameter("blut", 1.0)
	for name: String in _netze[m.figur._art]:
		if not weg.has(name):
			_teil(m, name, mat, stoss, mitte, kraft)
	for i in 13 + int(kraft * 9.0):
		var r := Vector3(randf_range(-1, 1), randf_range(0.1, 1.3), randf_range(-1, 1))
		_neu(mitte + r * 0.18, stoss * randf_range(0.15, 0.6) + r * randf_range(2.0, 5.0 + kraft * 5.0), randf_range(0.05, 0.13))
	var d: CPUParticles3D = _dunst[_d_nr]
	_d_nr = (_d_nr + 1) % _dunst.size()
	d.global_position = mitte
	d.direction = (stoss.normalized() + Vector3.UP * 0.4).normalized()
	d.restart()
	for i in 3:
		welt.blut.spritze(mitte, Vector3(randf_range(-1, 1), 0.6, randf_range(-1, 1)), 0.9)
	for i in 2:
		welt.blut.treffer(mitte + Vector3.UP * 0.2, Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) + stoss.normalized(), 1.0)
	var h: Dictionary = welt.menschen.strahl(mitte + Vector3.UP * 0.3, mitte - Vector3.UP * 2.5, 1)
	if not h.is_empty():
		welt.blut.fleck(h.position, h.normal, 2.6, "spritzer")
		welt.blut.fleck(h.position + Vector3(0.2, 0, 0.1), h.normal, 1.5, "lache", 3.0)


## Ein Teil reisst ab: "kopf", "unterarm_l" ...
func abgerissen(m: Node3D, was: String, stoss: Vector3) -> void:
	var mat: ShaderMaterial = m.figur.koerper.duplicate()
	mat.set_shader_parameter("blut", 0.8)
	for name: String in ZU[was]:
		_teil(m, name, mat, stoss, m.mitte(), 0.3)
	for i in 4:
		_neu(m.mitte(), stoss * 0.3 + Vector3(randf_range(-2, 2), randf_range(1, 4), randf_range(-2, 2)), randf_range(0.03, 0.07))


## Ein Kopf unter meinem Schuh: kein Teil fliegt, nur Brocken und Dunst.
func zermalmt(ort: Vector3) -> void:
	for i in 9:
		_neu(ort, Vector3(randf_range(-3, 3), randf_range(0.8, 3.5), randf_range(-3, 3)), randf_range(0.03, 0.08))
	var d: CPUParticles3D = _dunst[_d_nr]
	_d_nr = (_d_nr + 1) % _dunst.size()
	d.global_position = ort
	d.direction = Vector3.UP
	d.restart()
	welt.blut.treffer(ort + Vector3.UP * 0.15, Vector3.ZERO, 1.0)
	var h: Dictionary = welt.menschen.strahl(ort + Vector3.UP * 0.3, ort - Vector3.UP * 0.9, 1)
	if not h.is_empty():
		welt.blut.fleck(h.position, h.normal, 1.4, "spritzer")


## Zaehne, Hautfetzen bei einem schweren Treffer
func splitter(ort: Vector3, r: Vector3, zahl: int) -> void:
	for i in zahl:
		_neu(ort, r * randf_range(0.3, 0.8) + Vector3(randf_range(-1, 1), randf_range(1, 3), randf_range(-1, 1)), randf_range(0.014, 0.03))


func _teil(m: Node3D, name: String, mat: ShaderMaterial, stoss: Vector3, mitte: Vector3, kraft: float) -> void:
	var sk: Skeleton3D = m.skelett()
	var b := sk.find_bone(name)
	var stell := Transform3D()
	var i := b
	while i >= 0:
		stell = sk.get_bone_pose(i) * stell
		i = sk.get_bone_parent(i)
	var lage := sk.global_transform * Transform3D(stell.basis.orthonormalized() * sk.get_bone_global_rest(b).basis.orthonormalized().inverse(), stell.origin)
	var gr := lage.basis.get_scale()
	var netz: ArrayMesh = _netze[m.figur._art][name]
	var kasten := netz.get_aabb()
	var k := RigidBody3D.new()
	k.collision_layer = 0
	k.collision_mask = 1 | 8 | 16
	k.gravity_scale = 2.0
	k.mass = 0.05
	k.angular_damp = 1.2
	k.physics_material_override = PhysicsMaterial.new()
	k.physics_material_override.friction = 0.9
	k.physics_material_override.bounce = 0.12
	var f := CollisionShape3D.new()
	f.shape = BoxShape3D.new()
	var gross := kasten.size * gr
	# schmal: Beine und Arme fallen um und bleiben nicht aufrecht stehen
	f.shape.size = (gross * (0.8 if name in ["Head", "spine_03", "pelvis"] else 0.45)).max(Vector3.ONE * 0.06)
	if not name in ["Head", "spine_03", "pelvis"]:
		f.shape.size[gross.max_axis_index()] = gross[gross.max_axis_index()] * 0.85
	k.add_child(f)
	var mi := MeshInstance3D.new()
	mi.mesh = netz
	mi.set_surface_override_material(0, mat)
	mi.visibility_range_end = 70.0
	mi.lod_bias = 0.5
	mi.transform = Transform3D(Basis().scaled(gr), -kasten.get_center() * gr)
	k.add_child(mi)
	if name == "Head":
		# Haare, Augen, Bart kommen mit (dieselben Netze, im Stand gebaut)
		var gelenk := sk.get_bone_global_rest(b).origin
		for h: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
			if h.visible and not h.name.to_lower().begins_with("superhero"):
				var c := MeshInstance3D.new()
				c.mesh = h.mesh
				c.set_surface_override_material(0, h.get_active_material(0))
				c.position = -gelenk
				c.visibility_range_end = 25.0
				c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.add_child(c)
	add_child(k)
	k.global_transform = Transform3D(lage.basis.orthonormalized(), lage * kasten.get_center())
	var weg := (k.global_position - mitte).normalized()
	k.linear_velocity = (stoss * randf_range(0.35, 0.7) + weg * randf_range(1.5, 3.5 + kraft * 5.0) + Vector3.UP * randf_range(1.0, 3.0 + kraft * 3.5)).limit_length(26.0)
	k.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
	_teile.append({"k": k, "t": 0.0, "v": k.linear_velocity, "spur": 0.0})
	if _teile.size() > TEILE:
		_teile.pop_front().k.queue_free()


# ---------------------------------------------------------------- Brocken

func _neu(ort: Vector3, v: Vector3, gr: float) -> void:
	var i := _naechster
	_naechster = (_naechster + 1) % BROCKEN
	# einer von vier ist laenglich (Gedaerme), manche sind Knochensplitter
	var art := randf()
	var form := Vector3(randf_range(0.7, 1.3), randf_range(0.5, 0.9), randf_range(0.7, 1.3)) * gr
	var farbe := Color(0.42, 0.03, 0.035).lerp(Color(0.2, 0.01, 0.015), randf())
	if art < 0.22:
		form = Vector3(0.3, 0.3, 2.6) * gr
		farbe = Color(0.55, 0.2, 0.18)
	elif art < 0.36:
		form = Vector3(0.22, 0.22, 1.3) * gr
		farbe = Color(0.85, 0.76, 0.62)
	var e := {"ort": ort, "v": v, "dreh": Vector3(randf(), randf(), randf()) * TAU, "gr": form, "t": 0.0, "liegt": false, "n": Vector3.UP}
	if i < _brocken.size():
		_brocken[i] = e
	else:
		_brocken.append(e)
	_mm.visible_instance_count = _brocken.size()
	_mm.set_instance_color(i, farbe)
	_male(i)


func _male(i: int) -> void:
	var e: Dictionary = _brocken[i]
	var g: Vector3 = e.gr * (1.0 - smoothstep(HALTEN - 6.0, HALTEN, e.t)) + Vector3.ONE * 0.0001
	_mm.set_instance_transform(i, Transform3D(Basis.from_euler(e.dreh).scaled_local(g), e.ort))


var _rest := 0.0
var _letztes := -1


func _physics_process(delta: float) -> void:
	# bei zwei Physikschritten in einem Bild reicht einer
	_rest += delta
	if Engine.get_process_frames() == _letztes:
		return
	_letztes = Engine.get_process_frames()
	delta = _rest
	_rest = 0.0
	_ton_t -= delta
	_dran = false
	if not _warten.is_empty():
		var w: Array = _warten.pop_front()
		if is_instance_valid(w[0]) and w[0].was == "tot":
			w[0].platzen(w[1], w[2])
	for i in _brocken.size():
		var e: Dictionary = _brocken[i]
		e.t += delta
		if e.liegt:
			if e.t > HALTEN - 6.0 and e.t < HALTEN + 0.2:
				_male(i)
			continue
		e.v.y -= 20.0 * delta
		var q: Vector3 = e.ort + e.v * delta
		var h: Dictionary = welt.menschen.strahl(e.ort, q + e.v.normalized() * 0.03, 1)
		if h.is_empty():
			e.ort = q
			e.dreh += Vector3(9.0, 5.0, 7.0) * delta
			if q.y < Plan.WASSER_Y - 0.3 or e.t > 8.0:
				e.liegt = true
				e.t = maxf(e.t, HALTEN - 6.0) if q.y < Plan.WASSER_Y else e.t
		else:
			if e.t > 0.1 and e.v.length() > 5.0:
				welt.blut.fleck(h.position, h.normal, randf_range(0.22, 0.5), "spritzer")
				_klatsch(h.position, -13.0)
			e.ort = h.position + h.normal * e.gr.y * 0.35
			if h.normal.y > 0.6:
				e.v = Vector3(e.v.x * 0.35, absf(e.v.y) * 0.18, e.v.z * 0.35)
				if e.v.length() < 1.0:
					e.liegt = true
					e.dreh = Vector3(0, e.dreh.y, 0)
			else:
				e.v = e.v.slide(h.normal) * 0.25        # rutscht die Wand herunter
		_male(i)
	var ich: Vector3 = welt.spieler.global_position
	for t in _teile.duplicate():
		t.t += delta
		var k: RigidBody3D = t.k
		if t.t > HALTEN or k.global_position.distance_to(ich) > 110.0 or k.global_position.y < -40.0:
			_teile.erase(t)
			k.queue_free()
			continue
		if k.freeze:
			# lag es auf einem Auto, das jetzt weg ist, faellt es weiter
			if t.get("auf", false) and fmod(t.t, 0.5) < delta and not _auf_auto(k):
				t.auf = false
				Ruhe.los(k)
			continue
		var ruck: float = (k.linear_velocity - t.v).length()
		t.v = k.linear_velocity
		t.spur -= delta
		if ruck > 4.0 and t.t > 0.08 and t.spur <= 0.0:
			t.spur = 0.25
			var h: Dictionary = welt.menschen.strahl(k.global_position + Vector3.UP * 0.2, k.global_position - Vector3.UP * 0.7, 1)
			if not h.is_empty():
				welt.blut.fleck(h.position, h.normal, randf_range(0.5, 0.9), "spritzer")
			_klatsch(k.global_position, -8.0)
		if Ruhe.pruefe(k, delta):
			t.auf = _auf_auto(k)
		elif k.global_position.y < Plan.WASSER_Y - 0.2 and welt.wasser.im_wasser(k.global_position):
			k.gravity_scale = 0.15
			k.linear_damp = 3.0


func _auf_auto(k: RigidBody3D) -> bool:
	return not welt.menschen.strahl(k.global_position, k.global_position - Vector3.UP * 0.5, 16).is_empty()


func _klatsch(ort: Vector3, laut: float) -> void:
	if _ton_t <= 0.0:
		_ton_t = 0.07
		welt.menschen.ton("fetzen", ort, laut)


static var _stumpfnetz: ArrayMesh


## Fleisch und Knochen an der Stelle, wo etwas abgerissen ist (zeigt nach +y).
static func stumpf() -> ArrayMesh:
	if _stumpfnetz == null:
		var st := SurfaceTool.new()
		var kugel := SphereMesh.new()
		kugel.radius = 0.058
		kugel.height = 0.07
		kugel.radial_segments = 9
		kugel.rings = 4
		var rohr := CylinderMesh.new()
		rohr.top_radius = 0.012
		rohr.bottom_radius = 0.019
		rohr.height = 0.09
		rohr.radial_segments = 6
		rohr.rings = 0
		for t in [[kugel, Vector3.ZERO, Color(0.33, 0.02, 0.025)], [rohr, Vector3.UP * 0.055, Color(0.82, 0.73, 0.58)]]:
			var a: Array = t[0].get_mesh_arrays()
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			st.begin(Mesh.PRIMITIVE_TRIANGLES) if t[0] == kugel else null
			for i in idx:
				st.set_color(t[2])
				st.set_normal(a[Mesh.ARRAY_NORMAL][i])
				st.add_vertex(a[Mesh.ARRAY_VERTEX][i] + t[1])
		_stumpfnetz = st.commit()
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 0.35
		_stumpfnetz.surface_set_material(0, mat)
	return _stumpfnetz
