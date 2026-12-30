extends CharacterBody3D
## Die eigene Figur: laufen, rennen, springen, von den Greifarmen getragen werden (figuren/greifarme.gd).

const Ich := preload("res://figuren/ich.gd")
const Plan := preload("res://stadt/plan.gd")

var figur: Node3D
var blick := 0.0
var am_boden := true
var tempo_jetzt := 0.0
var _wende := 0.0           # Zeit seit Beginn einer scharfen Kehre, 0 = keine
var _wende_v := 0.0
var _los_v := 0.0           # Tempo beim Loslassen
var _neige := 0.0
var _form: CollisionShape3D
var arme: Node3D            # die Greifarme
var getragen := 0.0         # > 0: die Arme tragen mich in diesem Tempo
var decke := INF            # Hoehe der Decke ueber mir (Bruecke), sonst INF
var hoch := 0.0             # so hoch heben sie mich
var tempo_vor := 0.0        # Tempo vor einem Aufprall
var _frei_ort := Vector3.INF   # hier war zuletzt sicher Platz
var _drin := 0                 # so viele Schritte stecke ich schon in etwas Festem
var _seite := 1.0           # an welcher Seite an Masten vorbei


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 8 | 16 | 64   # Ebenen siehe stadt/stadt.gd
	floor_max_angle = deg_to_rad(52)
	floor_snap_length = 0.35
	_form = CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.32
	c.height = 1.72
	_form.shape = c
	_form.position.y = 0.87
	add_child(_form)
	figur = Ich.baue()
	add_child(figur)


## Sicherheitsnetz: steckt die Mitte der Figur kurz in einem Haus, geht es zurueck an die letzte freie Stelle.
func befreien() -> void:
	var frage := PhysicsPointQueryParameters3D.new()
	frage.position = global_position + Vector3.UP * 0.9
	frage.collision_mask = 1
	if get_world_3d().direct_space_state.intersect_point(frage, 1).is_empty():
		_drin = 0
		_frei_ort = global_position
		return
	_drin += 1
	if _drin >= 9 and _frei_ort.is_finite() and _frei_ort.distance_to(global_position) < 12.0:
		_drin = 0
		global_position = _frei_ort
		arme.loslassen()


## richtung: gewuenschte Bewegung in Weltkoordinaten, Laenge 0..1 = wie weit der Stick ausgelenkt ist
func schritt(delta: float, richtung: Vector3, springen: bool) -> void:
	var m := minf(richtung.length(), 1.0)
	# stufenlos: Gehen -> Joggen -> Sprinten bei vollem Ausschlag
	var tempo := 0.0
	if m > 0.0:
		tempo = lerpf(0.7, 1.6, m / 0.4) if m < 0.4 else (lerpf(1.6, 3.6, (m - 0.4) / 0.38) if m < 0.78 else lerpf(3.6, 6.6, clampf((m - 0.78) / 0.2, 0.0, 1.0)))
	if getragen > 0.0 and m > 0.0:
		tempo = getragen
	if position.y + hoch < Plan.WASSER_Y - 0.4 and Plan.im_fluss(position.x):
		tempo *= 0.45       # durchs Wasser waten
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
			var zu := (30.0 if getragen > 0.0 else 11.0) if soll > v_alt else (26.0 if v_alt > 7.0 else 16.0)
			neu = move_toward(v_alt, soll, delta * (zu if am_boden else (9.0 if soll > v_alt else 2.0)))
			_los_v = 0.0
		else:
			# loslassen: in 0,15 bis 0,25 s stehen, je nach Tempo
			_los_v = maxf(_los_v, v_alt)
			var zug := _los_v / clampf(0.13 + _los_v * 0.017, 0.15, 0.36)
			neu = move_toward(v_alt, 0.0, delta * maxf(8.0, zug) * (1.0 if am_boden else 0.3))
			if neu <= 0.01:
				_los_v = 0.0
	# Hineinlehnen in Kurven, beim Anhalten leicht zurueck
	var rate := angle_difference(dreh_alt, blick) / maxf(delta, 0.001)
	_neige = lerpf(_neige, clampf(-rate * neu * 0.012, -0.14, 0.14) if _wende <= 0.0 else 0.0, minf(1.0, delta * 10.0))
	figur.rotation.z = _neige
	figur.rotation.x = lerpf(figur.rotation.x, 0.2 * minf(1.0, neu / 14.0) if getragen > 0.0 and hoch > 0.3 else -0.1 if _los_v > 1.5 or (_wende > 0.0 and _wende < 0.12) else 0.0, minf(1.0, delta * 14.0))
	var waag := Vector3(sin(blick), 0, cos(blick)) * neu
	velocity.x = waag.x
	velocity.z = waag.z
	var kraft: bool = arme != null and arme.draussen()
	# mit den Armen: Knopf halten = hoeher und weiter
	velocity.y -= (12.0 if kraft and springen and velocity.y > 0.0 else 20.0) * delta
	if springen and am_boden:
		velocity.y = 10.5 if kraft else 6.2
		if kraft:
			if m > 0.3:
				waag = Vector3(sin(blick), 0, cos(blick)) * maxf(neu * 1.2, 9.0)
				velocity.x = waag.x
				velocity.z = waag.z
			arme.abgesprungen()
	# Sturz: die Arme fangen mich kurz vor dem Boden ab
	var fall := velocity.y
	velocity.y = maxf(velocity.y, -30.0)
	if kraft and velocity.y < -6.0:
		velocity.y = maxf(velocity.y, -6.0 - arme.boden_abstand() * 5.5)
	if getragen > 0.0 and neu > 4.0 and am_boden:
		var weiche := _ausweichen(neu)
		velocity.x += weiche.x
		velocity.z += weiche.z
	var waagrecht := Vector3(velocity.x, 0, velocity.z) * delta
	tempo_vor = neu
	# Niedriges (Baenke, Tonnen, Zaeune) stoert nicht, solange mich die Arme darueber tragen
	var frei_oben := hoch > 0.5 or (kraft and not am_boden)
	if frei_oben:
		collision_mask &= ~16
	elif not collision_mask & 16 and not _steckt():
		collision_mask |= 16
	var war_oben := not am_boden
	move_and_slide()
	# kleine Stufen hochsteigen (Bordsteine): nur wenn ich wirklich dagegenlaufe
	# und dahinter ein Tritt ist - sonst rutsche ich an Hauswaenden hoch
	if am_boden and is_on_wall() and waagrecht.length() > 0.005 and richtung.length() > 0.2 \
			and get_wall_normal().dot(richtung.normalized()) < -0.5:
		var t := global_transform
		var stufe := Vector3(0, 0.42, 0)
		if not test_move(t, stufe):
			t.origin += stufe
			var vor := richtung.normalized() * 0.34
			if not test_move(t, vor):
				t.origin += vor
				var unten := KinematicCollision3D.new()
				if test_move(t, -stufe, unten) and stufe.y + unten.get_travel().y > 0.02:
					position += stufe + vor * 0.5
					velocity.y = 0.0
	am_boden = is_on_floor()
	if am_boden and war_oben and fall < -5.0 and arme != null:
		arme.gelandet(-fall)
	var tief := Plan.boden(position.x)
	if position.y <= tief and velocity.y <= 0.0:
		position.y = tief
		velocity.y = 0.0
		am_boden = true
	var v := Vector2(velocity.x, velocity.z).length()
	tempo_jetzt = v
	figur.rotation.y = blick
	var platz := _platz_oben() if kraft else 9.0
	var soll_hoch := minf(1.15, platz) if getragen > 0.0 and v > 3.0 else 0.0
	hoch = move_toward(hoch, soll_hoch, delta * (9.0 if soll_hoch < hoch and getragen > 0.0 else 5.0))
	figur.position.y = hoch
	if not am_boden and kraft and velocity.length() > 9.0:
		figur.zustand("x/fliegt")
	elif not am_boden and (velocity.y > 1.0 or velocity.y < -4.0):
		figur.zustand("springen")
	elif hoch > 0.3:
		figur.zustand("x/getragen", 0.6 + v * 0.07)
	else:
		figur.laufe(v)


## Steckt die Figur noch in etwas Niedrigem? (Dann bleibt es durchlaessig, bis sie draussen ist.)
## So hoch duerfen mich die Arme heben, ohne dass Kopf und Arme in einer Decke stecken (Bruecken).
func _platz_oben() -> float:
	var raum := get_world_3d().direct_space_state
	var frei := 9.0
	var vor := Vector3(velocity.x, 0, velocity.z)
	var quer := Vector3(-vor.z, 0, vor.x).normalized() * 0.4
	for w: Vector3 in [Vector3.ZERO, vor * 0.12, vor * 0.25, quer, -quer]:
		var von := position + w + Vector3.UP * 0.9
		var h := raum.intersect_ray(PhysicsRayQueryParameters3D.create(von, von + Vector3.UP * 2.6, 1, [get_rid()]))
		if not h.is_empty() and h.normal.y < -0.3:
			frei = minf(frei, h.position.y - position.y)
	decke = position.y + frei if frei < 9.0 else INF
	return clampf(frei - 2.05, 0.0, 9.0)


func _steckt() -> bool:
	var frage := PhysicsShapeQueryParameters3D.new()
	frage.shape = _form.shape
	frage.transform = _form.global_transform
	frage.collision_mask = 16
	return not get_world_3d().direct_space_state.intersect_shape(frage, 1).is_empty()


## Auf den Armen rennend: rechtzeitig seitlich an Masten und Baeumen vorbei.
func _ausweichen(v: float) -> Vector3:
	var vorn := Vector3(sin(blick), 0, cos(blick))
	var quer := Vector3(cos(blick), 0, -sin(blick))
	var raum := get_world_3d().direct_space_state
	var trifft := []
	for s in [-0.5, 0.0, 0.5]:
		var von: Vector3 = global_position + Vector3.UP * 0.9 + quer * float(s)
		trifft.append(not raum.intersect_ray(PhysicsRayQueryParameters3D.create(von, von + vorn * maxf(2.0, v * 0.38), 8)).is_empty())
	if not (trifft[0] or trifft[1] or trifft[2]):
		return Vector3.ZERO
	if trifft[0] != trifft[2]:
		_seite = 1.0 if trifft[0] else -1.0
	# nicht in eine Hauswand hinein
	var p := global_position + Vector3.UP * 0.9
	if not raum.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + quer * _seite * 1.0, 1 | 8)).is_empty():
		_seite = -_seite
	return quer * _seite * v * 0.45
