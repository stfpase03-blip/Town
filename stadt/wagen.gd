extends RigidBody3D
## Ein loses Auto: aus dem Verkehr gegriffen, geworfen oder umgestossen. Rollt und ueberschlaegt sich mit echter
## Physik, verbeult dort, wo es aufprallt, und wird fest, sobald es liegt. Verwaltung: kern/wracks.gd

const Auto := preload("res://stadt/auto.gd")
const Bild := preload("res://stadt/wagen_bild.gd")
const SP := 0.55                   # Hoehe des Schwerpunkts ueber den Raedern
const SCHWER := 1.5                # beim Werfen

var welt: Node3D
var art := "limousine"
var bild: Node3D
var gehalten := false
var lang := 2.2
var _v_alt := Vector3.ZERO
var _treffer: Array = []           # [Ort, Richtung, Tempo, Gegner]
var _seit := 0.0                   # Zeit seit dem letzten Schaden
var _still := 0.0
var _nass := false


func baue(b: Node3D, a: String) -> void:
	art = a
	bild = b
	var m: Dictionary = Auto.ARTEN[a]
	lang = m.lang
	add_to_group("auto")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	collision_layer = 16
	collision_mask = 1 | 8 | 16
	mass = 1.2
	gravity_scale = 2.0            # wie alles andere hier: 20 m/s2
	continuous_cd = true
	can_sleep = true
	contact_monitor = true
	max_contacts_reported = 6
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3.ZERO
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = 0.55
	physics_material_override.bounce = 0.12
	var hoch: float = m.hoch
	var formen := [[Vector3(0, hoch * 0.5, 0), Vector3(1.8, hoch, lang * 2.0)]] if a == "lieferwagen" else [
		[Vector3(0, 0.49, 0), Vector3(1.8, 0.94 * (1.15 if a == "gelaende" else 1.0), lang * 2.0 - 0.05)],
		[Vector3(0, hoch * 0.5 + 0.2, 0.0 if a == "pritsche" else -0.5), Vector3(1.5, hoch - 0.4, 1.3 if a == "pritsche" else 2.0)]]
	for t in formen:
		var f := CollisionShape3D.new()
		f.shape = BoxShape3D.new()
		f.shape.size = t[1]
		f.position = t[0] - Vector3(0, SP, 0)
		add_child(f)
	add_child(bild)
	bild.transform = Transform3D(Basis(), Vector3(0, -SP, 0))


## Groesse fuer die Greifarme
func gr() -> Vector3:
	return Vector3(1.86, 1.3, lang * 2.0)


## halbe Ausdehnung in eine Richtung
func halb_in(r: Vector3) -> float:
	var b := global_basis
	return absf(b.x.dot(r)) * 0.9 + absf(b.y.dot(r)) * 0.75 + absf(b.z.dot(r)) * lang


func gepackt() -> void:
	gehalten = true
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	collision_layer = 0
	collision_mask = 0


func geworfen(v: Vector3) -> void:
	gehalten = false
	collision_layer = 16
	collision_mask = 1 | 8 | 16
	var dreh := Vector3.UP.cross(v).normalized() * randf_range(0.8, 2.4) + Vector3(0, randf_range(-1.6, 1.6), 0) + global_basis.z * randf_range(-1.8, 1.8)
	wecke(v, dreh * clampf(v.length() / 14.0, 0.0, 1.2))


## Aus dem Liegen (oder dem Verkehr) in Bewegung.
func wecke(v: Vector3, dreh := Vector3.ZERO) -> void:
	freeze = false
	sleeping = false
	linear_velocity = v
	angular_velocity = dreh
	_v_alt = v
	_still = 0.0
	_seit = 0.0


func _integrate_forces(st: PhysicsDirectBodyState3D) -> void:
	var v := st.linear_velocity
	var zahl := st.get_contact_count()
	if zahl > 0:
		var ruck := v - _v_alt - st.total_gravity * st.step
		var stark := ruck.length()
		if stark > 2.6 and _treffer.size() < 4:
			# die zwei Beruehrungen, die am weitesten auseinanderliegen
			var a := st.get_contact_local_position(0)
			var b := a
			var gegner: Object = null
			for i in zahl:
				var p := st.get_contact_local_position(i)
				if p.distance_squared_to(a) > b.distance_squared_to(a):
					b = p
				var g := st.get_contact_collider_object(i)
				if g != null and g is Node and g.is_in_group("auto"):
					gegner = g
			_treffer.append([a, ruck / stark, stark, gegner, _v_alt])
			if a.distance_to(b) > 0.9:
				_treffer.append([b, ruck / stark, stark * 0.8, null, _v_alt])
		var auf := global_basis.y.y
		if auf > 0.8:
			# steht auf den Raedern: rollt laengs, rutscht nicht quer
			var laengs := global_basis.z
			var quer := global_basis.x
			v -= quer * v.dot(quer) * minf(1.0, 5.0 * st.step) + laengs * v.dot(laengs) * minf(1.0, 0.8 * st.step)
			st.linear_velocity = v
		physics_material_override.friction = 0.12 if auf > 0.8 else 0.6
	_v_alt = v


func _physics_process(delta: float) -> void:
	if gehalten or freeze:
		return
	_seit += delta
	for t in _treffer:
		_aufprall(t)
	_treffer.clear()
	var v := linear_velocity
	var tempo := v.length()
	var p := global_position
	if welt.wasser.im_wasser(p):
		if not _nass:
			_nass = true
			welt.wasser.platsch(p, 22.0)
			welt.klang.kurz("platsch", -4.0 - p.distance_to(welt.spieler.global_position) * 0.2, 0.7)
		linear_damp = 2.5
		angular_damp = 2.5
	if tempo > 4.0:
		for z in [-1.4, 0.0, 1.4]:
			welt.menschen.treffe(self, global_transform * Vector3(0, 0, z), 1.25, v)
	if bild.raeder.size() == 4 and global_basis.y.y > 0.8 and tempo > 0.5:
		for r in bild.raeder:
			if r != null:
				r.rotation.x += v.dot(global_basis.z) * delta / Auto.RAD
	_still = _still + delta if tempo < 0.35 and angular_velocity.length() < 0.4 else 0.0
	if _still > 0.5 or sleeping:
		freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		freeze = true


func _aufprall(t: Array) -> void:
	var stark: float = t[2]
	var s := clampf((stark - 2.0) / 12.0, 0.04, 1.0)
	verbeule(t[0], t[1], s, t[4])
	if stark > 6.0:
		for d in welt.stadt.dinge_nah(t[0], 1.6).slice(0, 3):
			if not welt.menschen.strahl(t[0] + t[1].normalized() * 0.3, d.ort, 1).is_empty():
				continue               # hinter der Wand
			welt.stadt.nimm(d, welt).geworfen(t[4] * 0.5 + Vector3.UP * 3.0)
	if t[3] == null and stark > 3.5 and absf(t[1].y) < 0.6:
		# gegen ein Haus: Scheiben springen, mit Wucht auch die Mauer
		var hin := -Vector3(t[1].x, 0, t[1].z).normalized()
		var h: Dictionary = welt.menschen.strahl(t[0] - hin * 0.8, t[0] + hin * 0.7, 1)
		if not h.is_empty():
			welt.schaden.wurf(h.position + Vector3.UP * 0.3, h.normal, clampf((stark - 2.0) / 16.0, 0.1, 1.0), stark > 7.0)
	if t[3] != null and is_instance_valid(t[3]) and stark > 3.5:
		welt.wracks.angestossen(t[3], t[0], t[4])


## Schaden an einem Ort der Welt; r = wohin es eingedrueckt wird.
func verbeule(ort: Vector3, r: Vector3, s: float, v := Vector3.ZERO) -> void:
	var inv := bild.global_transform.affine_inverse()
	var neu: Array = bild.treffer(inv * ort, inv.basis * r, s)
	welt.wracks.folgen(neu, ort, s, v)
