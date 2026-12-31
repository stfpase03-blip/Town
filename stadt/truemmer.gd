extends Node3D
## Abgefallene Autoteile, Glassplitter und Rauch.

const TEILE := 14                  # mehr liegen nie herum

var _teile: Array = []
var _glas: Array = []
var _naechster := 0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i in 4:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 0.95
		p.amount = 22
		p.lifetime = 1.1
		p.direction = Vector3.UP
		p.spread = 75.0
		p.gravity = Vector3(0, -16, 0)
		p.initial_velocity_min = 1.5
		p.initial_velocity_max = 6.0
		p.angular_velocity_min = -500.0
		p.angular_velocity_max = 500.0
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.4
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.4
		var m := BoxMesh.new()
		m.size = Vector3(0.06, 0.05, 0.012)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.75, 0.88, 0.9)
		mat.roughness = 0.15
		m.material = mat
		p.mesh = m
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		_glas.append(p)


func glas(ort: Vector3) -> void:
	var p: CPUParticles3D = _glas[_naechster]
	_naechster = (_naechster + 1) % _glas.size()
	p.global_position = ort
	p.restart()


## Ein abgefallenes Teil fliegt weg und bleibt liegen.
func teil(mi: MeshInstance3D, v: Vector3) -> void:
	var lage: Transform3D = mi.get_meta("lage")
	var kasten := mi.mesh.get_aabb()
	var k := RigidBody3D.new()
	k.collision_layer = 0
	k.collision_mask = 1
	k.gravity_scale = 2.0
	k.mass = 0.05
	var f := CollisionShape3D.new()
	f.shape = BoxShape3D.new()
	f.shape.size = kasten.size.max(Vector3.ONE * 0.08)
	k.add_child(f)
	k.add_child(mi)
	mi.transform = Transform3D(Basis(), -kasten.get_center())
	add_child(k)
	k.global_transform = Transform3D(lage.basis.orthonormalized(), lage * kasten.get_center())
	k.linear_velocity = v.limit_length(12.0) * 0.6 + Vector3(randf_range(-2, 2), randf_range(2, 4.5), randf_range(-2, 2))
	k.angular_velocity = Vector3(randf_range(-7, 7), randf_range(-7, 7), randf_range(-7, 7))
	_teile.append(k)
	if _teile.size() > TEILE:
		_teile.pop_front().queue_free()


func leere() -> void:
	for t in _teile:
		t.queue_free()
	_teile.clear()


## Was weit weg liegt, verschwindet.
func raeume(p: Vector3) -> void:
	for t in _teile.duplicate():
		if t.global_position.distance_to(p) > 110.0:
			_teile.erase(t)
			t.queue_free()


static var _rauchnetz: QuadMesh


static func rauch() -> CPUParticles3D:
	if _rauchnetz == null:
		var verlauf := Gradient.new()
		verlauf.set_color(0, Color(1, 1, 1, 0.55))
		verlauf.set_color(1, Color(1, 1, 1, 0.0))
		var bild := GradientTexture2D.new()
		bild.gradient = verlauf
		bild.width = 64
		bild.height = 64
		bild.fill = GradientTexture2D.FILL_RADIAL
		bild.fill_from = Vector2(0.5, 0.5)
		bild.fill_to = Vector2(1.0, 0.5)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.vertex_color_use_as_albedo = true
		mat.albedo_texture = bild
		# dicht vor der Kamera durchsichtig: sonst fuellt ein Woelkchen das ganze Bild
		mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		mat.distance_fade_min_distance = 2.0
		mat.distance_fade_max_distance = 7.0
		_rauchnetz = QuadMesh.new()
		_rauchnetz.size = Vector2(1.1, 1.1)
		_rauchnetz.material = mat
	var p := CPUParticles3D.new()
	p.mesh = _rauchnetz
	p.amount = 7
	p.lifetime = 2.6
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 14.0
	p.gravity = Vector3(0.25, 0.5, 0.1)
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.1
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.3
	var gross := Curve.new()
	gross.max_value = 2.0
	gross.add_point(Vector2(0, 0.45))
	gross.add_point(Vector2(1, 2.0))
	p.scale_amount_curve = gross
	var farbe := Gradient.new()
	farbe.set_color(0, Color(0.32, 0.32, 0.33, 0.8))
	farbe.set_color(1, Color(0.6, 0.6, 0.62, 0.0))
	p.color_ramp = farbe
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_range_end = 90.0
	return p
