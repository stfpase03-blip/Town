extends RefCounted
## Kleine lose Teile (Autoteile, Koerperteile) kommen in der Physik oft nie zur Ruhe: sie zittern in jedem
## Bild oder kreiseln halb im Boden, das flimmert. Wer nicht mehr vom Fleck kommt, wird hier festgehalten
## und, wenn er im Boden steckt, sanft flach darauf gelegt.

const RUHIG := 0.3                 # so lange kaum bewegt = liegt
const KREISELT := 0.6              # so lange am selben Fleck, dreht sich aber noch


## Jeden Physikschritt fragen; true = liegt jetzt fest. "ruhe": [Lage, Zeit still, Ort, Zeit am Fleck]
static func pruefe(k: RigidBody3D, delta: float) -> bool:
	if k.freeze:
		return true
	var t := k.global_transform
	var m: Array = k.get_meta("ruhe", [t, 0.0, t.origin, 0.0])
	m[1] += delta
	m[3] += delta
	if t.origin.distance_to(m[0].origin) > 0.03 or t.basis.x.distance_to(m[0].basis.x) + t.basis.z.distance_to(m[0].basis.z) > 0.15:
		m[0] = t
		m[1] = 0.0
	if t.origin.distance_to(m[2]) > 0.13:
		m[2] = t.origin
		m[3] = 0.0
	k.set_meta("ruhe", m)
	if m[1] < RUHIG and m[3] < KREISELT and not k.sleeping:
		return false
	k.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	k.freeze = true
	_hinlegen(k, m[1] < RUHIG and not k.sleeping)
	return true


## Steckt es im Boden oder stand es noch auf der Kante: duennste Seite nach unten, obendrauf.
static func _hinlegen(k: RigidBody3D, kreiselt: bool) -> void:
	var t := k.global_transform
	var q := PhysicsRayQueryParameters3D.create(t.origin + Vector3.UP * 0.5, t.origin - Vector3.UP * 0.8, k.collision_mask)
	var h := k.get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty() or h.normal.y < 0.5:
		return
	var gross: Vector3 = (k.get_child(0) as CollisionShape3D).shape.size
	var i := gross.min_axis_index()
	var hoch: float = (t.origin - h.position).dot(h.normal)
	if not kreiselt and hoch > gross[i] * 0.4:
		return
	var achse: Vector3 = t.basis[i]
	var n: Vector3 = h.normal
	if achse.dot(n) < 0.0:
		n = -n
	var dreh := Quaternion(achse.normalized(), n)
	var ziel := Transform3D(Basis(dreh) * t.basis, h.position + h.normal * (gross[i] * 0.5 + 0.01))
	k.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_property(k, "global_transform", ziel, 0.15)


## Wieder lose, z. B. weil das Auto darunter weg ist.
static func los(k: RigidBody3D) -> void:
	k.remove_meta("ruhe")
	k.freeze = false
	k.sleeping = false
