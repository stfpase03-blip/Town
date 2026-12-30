extends CharacterBody3D
## Die eigene Figur: laufen, rennen, springen. (Aus Trailerpark, ohne Schlagen und Arme.)

const Figur := preload("res://figuren/figur.gd")

const ICH := {"frau": false, "haar": "Haar_Scheitel", "haarfarbe": "#4a2f1c", "bart": false, "hemd": "#d8702c", "hose": "#2f3f66", "schuhe": "#e8e4dc", "kurz": true}

var figur: Node3D
var blick := 0.0
var am_boden := true
var tempo_jetzt := 0.0
var _wende := 0.0           # Zeit seit Beginn einer scharfen Kehre, 0 = keine
var _wende_v := 0.0
var _los_v := 0.0           # Tempo beim Loslassen
var _neige := 0.0
var _form: CollisionShape3D


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 8
	floor_max_angle = deg_to_rad(52)
	floor_snap_length = 0.35
	_form = CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.32
	c.height = 1.72
	_form.shape = c
	_form.position.y = 0.87
	add_child(_form)
	figur = Figur.baue(ICH)
	add_child(figur)


## richtung: gewuenschte Bewegung in Weltkoordinaten, Laenge 0..1 = wie weit der Stick ausgelenkt ist
func schritt(delta: float, richtung: Vector3, springen: bool) -> void:
	var m := minf(richtung.length(), 1.0)
	# stufenlos: Gehen -> Joggen -> Sprinten bei vollem Ausschlag
	var tempo := 0.0
	if m > 0.0:
		tempo = lerpf(0.7, 1.6, m / 0.4) if m < 0.4 else (lerpf(1.6, 3.6, (m - 0.4) / 0.38) if m < 0.78 else lerpf(3.6, 6.6, clampf((m - 0.78) / 0.2, 0.0, 1.0)))
	# Das Tempo wirkt immer dorthin, wohin die Figur schaut - so gleitet sie nie seitwaerts.
	var v_alt := Vector2(velocity.x, velocity.z).length()
	var neu := v_alt
	var will := atan2(richtung.x, richtung.z) if m > 0.05 else blick
	var kehr := angle_difference(blick, will)
	var dreh_alt := blick
	var lenkt := m > 0.05
	if lenkt and _wende <= 0.0 and absf(kehr) > deg_to_rad(120.0) and v_alt > 1.0 and am_boden:
		_wende = 0.001
		_wende_v = v_alt
	if _wende > 0.0:
		# kurz abbremsen, Fuss aufsetzen, umdrehen, neu loslaufen (0,35 s)
		_wende += delta
		if _wende < 0.12:
			neu = move_toward(v_alt, 0.0, delta * _wende_v / 0.11)
		elif lenkt:
			blick = rotate_toward(blick, will, delta * PI / 0.1)
			neu = move_toward(v_alt, tempo, delta * 30.0) if absf(kehr) < 1.0 else 0.0
		if _wende >= 0.35 or (not lenkt and _wende >= 0.12):
			_wende = 0.0
		_los_v = 0.0
	else:
		if lenkt:
			blick = lerp_angle(blick, will, minf(1.0, delta * (18.0 if v_alt < 1.0 else 11.0)))
		if m > 0.0 and tempo > 0.0:
			# aus dem Stand erst hindrehen, dann losgehen
			var soll := tempo if absf(kehr) < 1.4 or v_alt > 1.0 else 0.0
			neu = move_toward(v_alt, soll, delta * ((11.0 if soll > v_alt else 16.0) if am_boden else 5.0))
			_los_v = 0.0
		else:
			# loslassen: in 0,15 bis 0,25 s stehen, je nach Tempo
			_los_v = maxf(_los_v, v_alt)
			var zug := _los_v / clampf(0.13 + _los_v * 0.017, 0.15, 0.24)
			neu = move_toward(v_alt, 0.0, delta * maxf(8.0, zug) * (1.0 if am_boden else 0.3))
			if neu <= 0.01:
				_los_v = 0.0
	# Hineinlehnen in Kurven, beim Anhalten leicht zurueck
	var rate := angle_difference(dreh_alt, blick) / maxf(delta, 0.001)
	_neige = lerpf(_neige, clampf(-rate * neu * 0.012, -0.14, 0.14) if _wende <= 0.0 else 0.0, minf(1.0, delta * 10.0))
	figur.rotation.z = _neige
	figur.rotation.x = lerpf(figur.rotation.x, -0.1 if _los_v > 1.5 or (_wende > 0.0 and _wende < 0.12) else 0.0, minf(1.0, delta * 14.0))
	var waag := Vector3(sin(blick), 0, cos(blick)) * neu
	velocity.x = waag.x
	velocity.z = waag.z
	velocity.y -= 20.0 * delta
	if springen and am_boden:
		velocity.y = 6.2
	var waagrecht := Vector3(velocity.x, 0, velocity.z) * delta
	move_and_slide()
	# kleine Stufen hochsteigen (Bordsteine): nur wenn ich wirklich dagegenlaufe
	# und dahinter ein Tritt ist - sonst rutsche ich an Hauswaenden hoch
	if am_boden and is_on_wall() and waagrecht.length() > 0.005 and richtung.length() > 0.2 \
			and get_wall_normal().dot(richtung.normalized()) < -0.5:
		var t := global_transform
		var hoch := Vector3(0, 0.42, 0)
		if not test_move(t, hoch):
			t.origin += hoch
			var vor := richtung.normalized() * 0.34
			if not test_move(t, vor):
				t.origin += vor
				var unten := KinematicCollision3D.new()
				if test_move(t, -hoch, unten) and hoch.y + unten.get_travel().y > 0.02:
					position += hoch + vor * 0.5
					velocity.y = 0.0
	am_boden = is_on_floor()
	if position.y <= 0.0 and velocity.y <= 0.0:
		position.y = 0.0
		velocity.y = 0.0
		am_boden = true
	var v := Vector2(velocity.x, velocity.z).length()
	tempo_jetzt = v
	figur.rotation.y = blick
	if not am_boden and (velocity.y > 1.0 or velocity.y < -4.0):
		figur.spiele("springen", 1.0)
	else:
		figur.laufe(v)
