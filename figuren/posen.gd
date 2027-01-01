extends RefCounted
## Zusaetzliche Bewegungen, aus der Stand-Haltung berechnet: Schlaege, Treffer, Hinfallen.
## Dazu Gehen/Joggen/Sprinten auf gleiche Laenge und gleichen Schritt gebracht (fuer das Mischen).

const LOKO := ["stehen", "gehen", "laufen", "sprinten"]

static var _kampf := {}   # Koerper -> urspruengliche Ruhehaltung (breiter Stand)
static var _cache := {}   # "mann"/"frau" -> {lib, v: [Tempo je Stufe], lang: [Dauer]}


static func hole(art: String, modell: Node3D) -> Dictionary:
	if _cache.has(art):
		return _cache[art]
	var anim: AnimationPlayer = modell.find_children("*", "AnimationPlayer", true, false)[0]
	var sk: Skeleton3D = modell.find_children("*", "Skeleton3D", true, false)[0]
	var basis := Basis()
	var k: Node = sk
	while k != modell and k is Node3D:
		basis = (k as Node3D).transform.basis * basis
		k = k.get_parent()
	var zu_sk := basis.orthonormalized().inverse()      # Figur-Richtung -> Skelett
	ruhig(art, modell)
	var kampf: Animation = _kampf[art]                  # breiter Stand, Grundlage der Schlaege
	var lib := AnimationLibrary.new()
	var tempo: Array = [0.0]
	var lang: Array = [anim.get_animation("stehen").length]
	var grund_hoehe := _fuss_hoehe(sk, kampf, 0.0, zu_sk)
	for i in LOKO.size():
		var a: Animation = anim.get_animation(LOKO[i])
		var versatz := 0.0
		if i > 0:
			var m := _schrittmass(sk, a, zu_sk)
			versatz = m[1]
			# gemessener Schrittweg; beim Joggen/Sprinten fehlt ihm die Flugphase
			tempo.append(maxf(m[0] * basis.get_scale().y / a.length, [0.0, 1.1, 3.1, 5.6][i]))
			lang.append(a.length)
		var n := _normiert(a, versatz)
		if i > 0:
			_erde(sk, n, grund_hoehe, zu_sk, 1.0 if i == 1 else 0.85)
		lib.add_animation("g_" + LOKO[i], n)
	var grund := kampf
	var faust := anim.get_animation("fahren")
	var pfad := ""
	for t in grund.get_track_count():
		var s := str(grund.track_get_path(t))
		if s.contains(":pelvis"):
			pfad = s.get_slice(":", 0)
	var bauer := _Bauer.new(sk, grund, faust, zu_sk, pfad)
	_schlaege(bauer, lib)
	_getragen(bauer, lib)
	_lungern(bauer, lib)
	var aus := {"lib": lib, "v": tempo, "lang": lang}
	_cache[art] = aus
	return aus


## Ruhig stehen: in den mitgelieferten Bewegungen stehen die Fuesse wie mitten im Schritt. Hier kommen
## sie flach unter die Huefte, der Oberkoerper (Atmen, Arme) bleibt. Einmal je Koerper, vor dem ersten Abspielen.
static func ruhig(art: String, modell: Node3D) -> void:
	if _kampf.has(art):
		return
	var anim: AnimationPlayer = modell.find_children("*", "AnimationPlayer", true, false)[0]
	var sk: Skeleton3D = modell.find_children("*", "Skeleton3D", true, false)[0]
	_kampf[art] = anim.get_animation("stehen").duplicate(true)
	for name in ["stehen", "reden", "arme_verschraenkt", "telefonieren"]:
		_stelle(sk, anim.get_animation(name), 0.13 if name == "stehen" else 0.0)


static func _stelle(sk: Skeleton3D, a: Animation, arme: float) -> void:
	# das Skelett schaut nach +z, y ist oben, x links
	var schritte := maxi(2, int(a.length * 12.0))
	var werte := {}
	var becken := sk.find_bone("pelvis")
	var brust := sk.find_bone("spine_01")
	var ruhe := sk.get_bone_global_rest(becken)
	for k in schritte + 1:
		var zeit: float = a.length * k / schritte
		_setze(sk, a, zeit)
		var oben := _kette(sk, brust).basis.orthonormalized()
		# Huefte gerade und fast aufrecht, nur ganz leicht mitschwingen
		var alt := _kette(sk, becken).origin
		var ort := Vector3(alt.x * 0.6, ruhe.origin.y - 0.012 + (alt.y - _hoehe(sk, a, becken)) * 0.5, ruhe.origin.z)
		var eltern := _kette(sk, sk.get_bone_parent(becken))
		sk.set_bone_pose_position(becken, eltern.affine_inverse() * ort)
		sk.set_bone_pose_rotation(becken, (eltern.basis.orthonormalized().inverse() * ruhe.basis.orthonormalized()).get_rotation_quaternion())
		_drehe_auf(sk, brust, oben)
		werte.get_or_add("_ort", []).append([zeit, sk.get_bone_pose_position(becken)])
		for s in [["l", 1.0], ["r", -1.0]]:
			var fuss := sk.find_bone("foot_" + s[0])
			var stand := sk.get_bone_global_rest(fuss)
			var aussen := Basis(Vector3.UP, 0.2 * s[1])        # Spitzen leicht nach aussen
			var ziel := Vector3(0.125 * s[1], stand.origin.y, stand.origin.z + 0.03 * s[1])
			_bein(sk, s[0], ziel, aussen * Vector3(0, 0, 1))
			_drehe_auf(sk, fuss, aussen * stand.basis.orthonormalized())
			var ballen := sk.find_bone("ball_" + s[0])
			sk.set_bone_pose_rotation(ballen, sk.get_bone_rest(ballen).basis.get_rotation_quaternion())
			for name in ["thigh_", "calf_", "foot_", "ball_"]:
				werte.get_or_add(name + s[0], []).append([zeit, sk.get_bone_pose_rotation(sk.find_bone(name + s[0]))])
			if arme > 0.0:                 # Arme locker naeher an den Koerper
				var arm := sk.find_bone("upperarm_" + s[0])
				_drehe_auf(sk, arm, Basis(Vector3.BACK, -arme * s[1]) * _kette(sk, arm).basis.orthonormalized())
				werte.get_or_add("upperarm_" + s[0], []).append([zeit, sk.get_bone_pose_rotation(arm)])
		for name in ["pelvis", "spine_01"]:
			werte.get_or_add(name, []).append([zeit, sk.get_bone_pose_rotation(sk.find_bone(name))])
	sk.reset_bone_poses()
	for t in a.get_track_count():
		var name := str(a.track_get_path(t).get_concatenated_subnames())
		var dreht := a.track_get_type(t) == Animation.TYPE_ROTATION_3D
		if a.track_get_type(t) == Animation.TYPE_POSITION_3D and name == "pelvis":
			name = "_ort"
		elif not dreht:
			continue
		if werte.has(name):
			while a.track_get_key_count(t) > 0:
				a.track_remove_key(t, 0)
			for w in werte[name]:
				if dreht:
					a.rotation_track_insert_key(t, w[0], w[1])
				else:
					a.position_track_insert_key(t, w[0], w[1])


## Hoehe des Beckens am Anfang der Bewegung (Bezug fuer das Atmen)
static func _hoehe(sk: Skeleton3D, a: Animation, becken: int) -> float:
	for t in a.get_track_count():
		if a.track_get_type(t) == Animation.TYPE_POSITION_3D and str(a.track_get_path(t)).ends_with(":pelvis"):
			return (_kette(sk, sk.get_bone_parent(becken)) * a.position_track_interpolate(t, 0.0)).y
	return sk.get_bone_global_rest(becken).origin.y


## Stellung eines Knochens, selbst gerechnet: ausserhalb der Welt liefert das Skelett veraltete Werte.
static func _kette(sk: Skeleton3D, b: int) -> Transform3D:
	var t := Transform3D()
	while b >= 0:
		t = sk.get_bone_pose(b) * t
		b = sk.get_bone_parent(b)
	return t


static func _drehe_auf(sk: Skeleton3D, b: int, ziel: Basis) -> void:
	var eltern := _kette(sk, sk.get_bone_parent(b)).basis.orthonormalized()
	sk.set_bone_pose_rotation(b, (eltern.inverse() * ziel).get_rotation_quaternion())


## Bein aus der Grundstellung so beugen, dass der Knoechel am Ziel liegt; das Knie zeigt nach "vorn".
static func _bein(sk: Skeleton3D, s: String, ziel: Vector3, vorn: Vector3) -> void:
	var namen := ["thigh_" + s, "calf_" + s, "foot_" + s]
	var k: Array = namen.map(func(n): return sk.find_bone(n))
	for i in 2:
		sk.set_bone_pose_rotation(k[i], sk.get_bone_rest(k[i]).basis.get_rotation_quaternion())
	var huefte := _kette(sk, k[0]).origin
	var knie := _kette(sk, k[1]).origin
	var l1 := huefte.distance_to(knie)
	var l2 := knie.distance_to(_kette(sk, k[2]).origin)
	var d := clampf(huefte.distance_to(ziel), absf(l1 - l2) + 0.001, (l1 + l2) * 0.9995)
	var r := (ziel - huefte).normalized()
	# erst das ganze Bein nach vorn/aussen drehen, dann Ober- und Unterschenkel richten
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var neu := huefte + r * x + vorn.slide(r).normalized() * sqrt(maxf(0.0, l1 * l1 - x * x))
	for p in [[k[0], k[1], neu], [k[1], k[2], huefte + r * d]]:
		var t := _kette(sk, p[0])
		var ist := (_kette(sk, p[1]).origin - t.origin).normalized()
		_drehe_auf(sk, p[0], Basis(Quaternion(ist, (p[2] - t.origin).normalized())) * t.basis.orthonormalized())


static func _setze(sk: Skeleton3D, a: Animation, zeit: float) -> void:
	for t in a.get_track_count():
		var knochen := sk.find_bone(str(a.track_get_path(t).get_concatenated_subnames()))
		if knochen < 0:
			continue
		if a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			sk.set_bone_pose_rotation(knochen, a.rotation_track_interpolate(t, zeit))
		elif a.track_get_type(t) == Animation.TYPE_POSITION_3D:
			sk.set_bone_pose_position(knochen, a.position_track_interpolate(t, zeit))


## Fahrhaltung auf dem Roller: Huefte auf die Bank, Fuesse aufs Trittbrett, Haende an den Lenker.
## Alle Punkte in Figur-Koordinaten (+z vorn, +x links).
static func reiten(modell: Node3D, huefte: Vector3, fuss: Vector3, hand: Vector3) -> Animation:
	var anim: AnimationPlayer = modell.find_children("*", "AnimationPlayer", true, false)[0]
	var sk: Skeleton3D = modell.find_children("*", "Skeleton3D", true, false)[0]
	var t := Transform3D()
	var k: Node = sk
	while k != null and k != modell.get_parent() and k is Node3D:
		t = (k as Node3D).transform * t
		k = k.get_parent()
	var zu_sk := t.basis.orthonormalized().inverse()
	var grund := anim.get_animation("stehen")
	var pfad := ""
	for i in grund.get_track_count():
		var s := str(grund.track_get_path(i))
		if s.contains(":pelvis"):
			pfad = s.get_slice(":", 0)
	var b := _Bauer.new(sk, grund, anim.get_animation("fahren"), zu_sk, pfad)
	b.haltung({"neig": 0.32, "kopf": -0.25})
	var inv := t.affine_inverse()
	var becken := sk.find_bone("pelvis")
	var eltern := sk.get_bone_global_pose(sk.get_bone_parent(becken))
	sk.set_bone_pose_position(becken, eltern.affine_inverse() * (inv * huefte))
	for s in [["l", 1.0], ["r", -1.0]]:
		var x := Vector3(s[1], 1, 1)
		_greife(sk, "thigh_" + s[0], "calf_" + s[0], "foot_" + s[0], inv * (fuss * x), zu_sk * Vector3(0.12 * s[1], 0.3, 1.0))
		_greife(sk, "upperarm_" + s[0], "lowerarm_" + s[0], "hand_" + s[0], inv * (hand * x), zu_sk * Vector3(0.8 * s[1], -0.6, -0.2))
		# Fuss flach halten
		var f := sk.find_bone("foot_" + s[0])
		var p := sk.get_bone_global_pose(sk.get_bone_parent(f)).basis.orthonormalized()
		sk.set_bone_pose_rotation(f, (p.inverse() * sk.get_bone_global_rest(f).basis.orthonormalized()).get_rotation_quaternion())
	var a := Animation.new()
	a.length = 1.0
	a.loop_mode = Animation.LOOP_LINEAR
	for i in sk.get_bone_count():
		var u := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(u, NodePath(pfad + ":" + sk.get_bone_name(i)))
		a.rotation_track_insert_key(u, 0.0, sk.get_bone_pose_rotation(i))
	var o := a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(o, NodePath(pfad + ":pelvis"))
	a.position_track_insert_key(o, 0.0, sk.get_bone_pose_position(becken))
	sk.reset_bone_poses()
	return a


## Zwei Knochen (Bein oder Arm) so beugen, dass das Ende am Ziel liegt; "knick" zeigt, wohin Knie/Ellbogen zeigen.
static func _greife(sk: Skeleton3D, ober: String, unter: String, ende: String, ziel: Vector3, knick: Vector3) -> void:
	var a := sk.find_bone(ober)
	var b := sk.find_bone(unter)
	var c := sk.find_bone(ende)
	var start := sk.get_bone_global_pose(a).origin
	var l1 := start.distance_to(sk.get_bone_global_pose(b).origin)
	var l2 := sk.get_bone_global_pose(b).origin.distance_to(sk.get_bone_global_pose(c).origin)
	var weg := ziel - start
	var d := clampf(weg.length(), absf(l1 - l2) + 0.001, l1 + l2 - 0.001)
	var r := weg.normalized()
	var quer := (knick - r * knick.dot(r)).normalized()
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var knie := start + r * x + quer * sqrt(maxf(0.0, l1 * l1 - x * x))
	_richte(sk, a, b, knie)
	_richte(sk, b, c, start + r * d)


static func _richte(sk: Skeleton3D, knochen: int, kind: int, punkt: Vector3) -> void:
	var von := sk.get_bone_global_pose(knochen)
	var ist := (sk.get_bone_global_pose(kind).origin - von.origin).normalized()
	var neu := Basis(Quaternion(ist, (punkt - von.origin).normalized())) * von.basis.orthonormalized()
	var eltern := sk.get_bone_global_pose(sk.get_bone_parent(knochen)).basis.orthonormalized()
	sk.set_bone_pose_rotation(knochen, (eltern.inverse() * neu).get_rotation_quaternion())


## Hoehe des tiefsten Fusspunkts in dieser Haltung (im Skelett)
static func _fuss_hoehe(sk: Skeleton3D, a: Animation, zeit: float, zu_sk: Basis) -> float:
	_setze(sk, a, zeit)
	var oben := (zu_sk * Vector3.UP).normalized()
	var tief := 1e9
	for name in ["foot_l", "foot_r", "ball_l", "ball_r"]:
		var k := sk.find_bone(name)
		if k >= 0:
			# Knoechel und Ballen stehen verschieden hoch: Ballen bekommt den Unterschied dazu
			var ruhe := sk.get_bone_global_rest(k).origin.dot(oben)
			var sohle := sk.get_bone_global_rest(sk.find_bone("foot_l")).origin.dot(oben)
			tief = minf(tief, sk.get_bone_global_pose(k).origin.dot(oben) + sohle - ruhe)
	sk.reset_bone_poses()
	return tief


## Die Lauf-Bewegungen heben weit ab. Becken so weit senken, dass ein Fuss am Boden bleibt
## (anteil 1 = ganz, sonst bleibt ein kleiner Sprung uebrig).
static func _erde(sk: Skeleton3D, a: Animation, boden: float, zu_sk: Basis, anteil: float) -> void:
	var becken := sk.find_bone("pelvis")
	var spur := -1
	for t in a.get_track_count():
		if a.track_get_type(t) == Animation.TYPE_POSITION_3D and str(a.track_get_path(t)).ends_with(":pelvis"):
			spur = t
	if spur < 0:
		return
	var oben := (zu_sk * Vector3.UP).normalized()
	var eltern := sk.get_bone_parent(becken)
	var ab: Array = []
	for i in a.track_get_key_count(spur):
		var zeit := a.track_get_key_time(spur, i)
		var zu_hoch := _fuss_hoehe(sk, a, zeit, zu_sk) - boden
		_setze(sk, a, zeit)
		var lokal := sk.get_bone_global_pose(eltern).basis.inverse() * (oben * (-zu_hoch * anteil))
		sk.reset_bone_poses()
		ab.append(lokal)
	for i in ab.size():
		a.track_set_key_value(spur, i, a.track_get_key_value(spur, i) + ab[i])


## [Schrittweg je Durchlauf in Metern, Zeitpunkt "linker Fuss vorn" als Anteil]
static func _schrittmass(sk: Skeleton3D, a: Animation, zu_sk: Basis) -> Array:
	var fuss := sk.find_bone("foot_l")
	var vorn := zu_sk * Vector3(0, 0, 1)
	var min_z := 1e9
	var max_z := -1e9
	var wann := 0.0
	for i in 32:
		_setze(sk, a, a.length * i / 32.0)
		var z := sk.get_bone_global_pose(fuss).origin.dot(vorn)
		min_z = minf(min_z, z)
		if z > max_z:
			max_z = z
			wann = i / 32.0
	sk.reset_bone_poses()
	return [(max_z - min_z) * 2.0, wann]


## Kopie mit Dauer 1 s, Beginn bei "linker Fuss vorn"
static func _normiert(a: Animation, versatz: float) -> Animation:
	var n := Animation.new()
	n.length = 1.0
	n.loop_mode = Animation.LOOP_LINEAR
	for t in a.get_track_count():
		var art := a.track_get_type(t)
		if art != Animation.TYPE_ROTATION_3D and art != Animation.TYPE_POSITION_3D:
			continue
		var u := n.add_track(art)
		n.track_set_path(u, a.track_get_path(t))
		for i in 33:
			var zeit := fposmod(i / 32.0 + versatz, 1.0) * a.length
			if art == Animation.TYPE_ROTATION_3D:
				n.rotation_track_insert_key(u, i / 32.0, a.rotation_track_interpolate(t, zeit))
			else:
				n.position_track_insert_key(u, i / 32.0, a.position_track_interpolate(t, zeit))
	return n


class _Bauer:
	var sk: Skeleton3D
	var grund: Animation
	var faust: Animation
	var zu_sk: Basis
	var pfad: String
	const KNOCHEN := ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head", "clavicle_l", "upperarm_l", "lowerarm_l", "hand_l", "clavicle_r", "upperarm_r", "lowerarm_r", "hand_r", "thigh_l", "calf_l", "thigh_r", "calf_r"]

	func _init(s: Skeleton3D, g: Animation, f: Animation, z: Basis, p: String) -> void:
		sk = s
		grund = g
		faust = f
		zu_sk = z
		pfad = p

	var _koerper := Basis()       # im Liegen gelten die Richtungen am Koerper

	func _stellung(b: int) -> Transform3D:
		# immer selbst rechnen, nie get_bone_global_pose: je nachdem, ob das Skelett schon lebt, liefert es alte oder
		# neue Werte (Liegende steckten dadurch mit den Beinen im Boden)
		var t := Transform3D()
		while b >= 0:
			t = sk.get_bone_pose(b) * t
			b = sk.get_bone_parent(b)
		return t

	func _ort(name: String) -> Vector3:
		return _stellung(sk.find_bone(name)).origin

	func _dreh_um(name: String, achse: Vector3, winkel: float) -> void:
		var b := sk.find_bone(name)
		if b < 0:
			return
		var eltern := _stellung(sk.get_bone_parent(b)).basis.orthonormalized()
		var neu := Basis(achse.normalized(), winkel) * _stellung(b).basis.orthonormalized()
		sk.set_bone_pose_rotation(b, (eltern.inverse() * neu).get_rotation_quaternion())

	## Wohin die Handflaeche zeigt (der Daumen liegt auf ihrer Seite)
	func _flaeche(s: String) -> Vector3:
		var h := _ort("hand_" + s)
		var n := (_ort("middle_01_" + s) - h).cross(_ort("pinky_01_" + s) - _ort("index_01_" + s)).normalized()
		return n * signf(n.dot(_ort("thumb_03_" + s) - _ort("index_01_" + s)))

	## Hand gerade am Unterarm, Handflaeche nach "flaeche" gedreht, Finger zur Faust
	func _faust(s: String, flaeche: Vector3) -> void:
		var arm := (_ort("hand_" + s) - _ort("lowerarm_" + s)).normalized()
		_ziele("hand_" + s, "middle_01_" + s, zu_sk.inverse() * arm)
		var ist := _flaeche(s).slide(arm).normalized()
		var soll := (zu_sk * flaeche).slide(arm).normalized()
		var w := ist.signed_angle_to(soll, arm)
		_dreh_um("lowerarm_" + s, arm, w * 0.6)
		_dreh_um("hand_" + s, arm, w * 0.4)
		for finger in ["index", "middle", "ring", "pinky"]:
			for i in 3:
				var n := _flaeche(s)
				var lang := (_ort("middle_01_" + s) - _ort("hand_" + s)).normalized()
				_dreh_um("%s_0%d_%s" % [finger, i + 1, s], lang.cross(n), [1.35, 1.65, 1.0][i])
		# Daumen quer vor die Finger
		var lang2 := (_ort("middle_01_" + s) - _ort("hand_" + s)).normalized()
		var innen := _flaeche(s)
		var klein := (_ort("pinky_01_" + s) - _ort("index_01_" + s)).normalized()
		var zurueck := zu_sk.inverse()
		_ziele("thumb_01_" + s, "thumb_02_" + s, zurueck * (lang2 * 0.8 + innen * 0.75))
		_ziele("thumb_02_" + s, "thumb_03_" + s, zurueck * (lang2 * 0.35 + innen * 0.45 + klein * 0.8))
		_dreh_um("thumb_03_" + s, innen.cross(klein), 0.35)

	func _dreh(name: String, achse: Vector3, winkel: float) -> void:
		var b := sk.find_bone(name)
		var eltern := _stellung(sk.get_bone_parent(b)).basis.orthonormalized()
		var neu := Basis((zu_sk * achse).normalized(), winkel) * _stellung(b).basis.orthonormalized()
		sk.set_bone_pose_rotation(b, (eltern.inverse() * neu).get_rotation_quaternion())

	func _ziele(name: String, kind: String, richtung: Vector3) -> void:
		var b := sk.find_bone(name)
		var c := sk.find_bone(kind)
		var ist := (_stellung(c).origin - _stellung(b).origin).normalized()
		var soll := (zu_sk * richtung).normalized()
		var eltern := _stellung(sk.get_bone_parent(b)).basis.orthonormalized()
		var neu := Basis(Quaternion(ist, soll)) * _stellung(b).basis.orthonormalized()
		sk.set_bone_pose_rotation(b, (eltern.inverse() * neu).get_rotation_quaternion())

	## p: {dreh: Rumpfdrehung, neig: nach vorn, al: [Oberarm, Unterarm], ar: [...], fall: 0..1, kopf, beine}
	func haltung(p: Dictionary) -> Dictionary:
		sk.reset_bone_poses()
		for t in grund.get_track_count():
			var k := sk.find_bone(str(grund.track_get_path(t).get_concatenated_subnames()))
			if k < 0:
				continue
			if grund.track_get_type(t) == Animation.TYPE_ROTATION_3D:
				sk.set_bone_pose_rotation(k, grund.rotation_track_interpolate(t, 0.0))
			elif grund.track_get_type(t) == Animation.TYPE_POSITION_3D:
				sk.set_bone_pose_position(k, grund.position_track_interpolate(t, 0.0))
		# Faeuste: Finger wie am Lenkrad
		for t in faust.get_track_count():
			var n := str(faust.track_get_path(t).get_concatenated_subnames())
			if faust.track_get_type(t) == Animation.TYPE_ROTATION_3D and (n.begins_with("index") or n.begins_with("middle") or n.begins_with("ring") or n.begins_with("pinky") or n.begins_with("thumb")):
				var k := sk.find_bone(n)
				if k >= 0:
					sk.set_bone_pose_rotation(k, faust.rotation_track_interpolate(t, 0.0))
		_koerper = Basis()
		var fall: float = p.get("fall", 0.0)      # > 0 auf den Ruecken, < 0 auf den Bauch
		var tief: float = p.get("tief", 0.0)      # in die Hocke
		if tief > 0.0:
			var t := sk.find_bone("pelvis")
			var o := _stellung(t).origin
			var neu := o - (zu_sk * Vector3.UP) * o.dot(zu_sk * Vector3.UP) * tief
			sk.set_bone_pose_position(t, _stellung(sk.get_bone_parent(t)).affine_inverse() * neu)
		if p.has("sitz"):
			# Becken genau hierhin (y ueber dem Boden, Einheit = Beckenhoehe im Stand)
			var t := sk.find_bone("pelvis")
			var h := (zu_sk * Vector3.UP).dot(sk.get_bone_global_rest(t).origin)
			sk.set_bone_pose_position(t, _stellung(sk.get_bone_parent(t)).affine_inverse() * (zu_sk * (p.sitz as Vector3) * h))
			_dreh("pelvis", Vector3.RIGHT, p.get("becken", 0.0))
		if fall != 0.0:
			var pb := sk.find_bone("pelvis")
			_dreh("pelvis", Vector3.RIGHT, -fall * 1.52)
			var ort := _stellung(pb).origin
			var hoehe := ort.dot(zu_sk * Vector3.UP)
			var ziel := ort - (zu_sk * Vector3.UP) * (hoehe - hoehe * 0.14) * absf(fall) - (zu_sk * Vector3(0, 0, 1)) * hoehe * 0.45 * fall
			sk.set_bone_pose_position(pb, _stellung(sk.get_bone_parent(pb)).affine_inverse() * ziel)
		for n in ["spine_01", "spine_02", "spine_03"]:
			_dreh(n, Vector3.UP, p.get("dreh", 0.0) / 3.0)
			_dreh(n, Vector3.RIGHT, p.get("neig", 0.0) / 3.0)
		if p.has("dreh_kopf"):
			_dreh("Head", Vector3.UP, p.dreh_kopf)       # Blick bleibt beim Gegner
		_dreh("Head", Vector3.RIGHT, p.get("kopf", 0.0))
		if not p.has("welt"):
			_koerper = Basis(Vector3.RIGHT, -fall * 1.52)
		for s in ["l", "r"]:
			if p.has("s" + s):
				_dreh("clavicle_" + s, Vector3.UP, p["s" + s])
			var arm: Array = p.get("a" + s, [])
			if arm.size() == 2:
				_ziele("upperarm_" + s, "lowerarm_" + s, _koerper * (arm[0] as Vector3))
				_ziele("lowerarm_" + s, "hand_" + s, _koerper * (arm[1] as Vector3))
			if p.has("f" + s):
				_faust(s, p["f" + s])
			var bein: Array = p.get("b" + s, [])
			if bein.size() == 2:
				_ziele("thigh_" + s, "calf_" + s, _koerper * (bein[0] as Vector3))
				_ziele("calf_" + s, "foot_" + s, _koerper * (bein[1] as Vector3))
		if p.has("fuss"):
			_fuesse(p.fuss, p.get("knie", 0.35))
		var aus := {}
		for k in sk.get_bone_count():
			aus[sk.get_bone_name(k)] = sk.get_bone_pose_rotation(k)
		aus["_ort"] = sk.get_bone_pose_position(sk.find_bone("pelvis"))
		return aus

	## Fuesse flach auf den Boden bei [links, rechts] (Einheit = Beckenhoehe), die Knie zeigen nach vorn und aussen
	func _fuesse(orte: Array, aussen: float) -> void:
		var h := (zu_sk * Vector3.UP).dot(sk.get_bone_global_rest(sk.find_bone("pelvis")).origin)
		for i in 2:
			var s: String = ["l", "r"][i]
			var fuss := sk.find_bone("foot_" + s)
			var hoch := (zu_sk * Vector3.UP).dot(sk.get_bone_global_rest(fuss).origin)
			var ziel: Vector3 = zu_sk * ((orte[i] as Vector3) * h + Vector3.UP * hoch)
			var start := _ort("thigh_" + s)
			var l1 := start.distance_to(_ort("calf_" + s))
			var l2 := _ort("calf_" + s).distance_to(_ort("foot_" + s))
			var weg := ziel - start
			var d := clampf(weg.length(), absf(l1 - l2) + 0.001, l1 + l2 - 0.001)
			var r := weg.normalized()
			var knick := zu_sk * Vector3(aussen * (1.0 - 2.0 * i), 0.5, 1.0)
			var quer := (knick - r * knick.dot(r)).normalized()
			var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
			var knie := r * x + quer * sqrt(maxf(0.0, l1 * l1 - x * x))
			var zurueck := zu_sk.inverse()
			_ziele("thigh_" + s, "calf_" + s, zurueck * knie)
			_ziele("calf_" + s, "foot_" + s, zurueck * (r * d - knie))
			var dreh := Basis(zu_sk * Vector3.UP, aussen * 0.55 * (1.0 - 2.0 * i))
			var eltern := _stellung(sk.get_bone_parent(fuss)).basis.orthonormalized()
			sk.set_bone_pose_rotation(fuss, (eltern.inverse() * dreh * sk.get_bone_global_rest(fuss).basis.orthonormalized()).get_rotation_quaternion())

	func animation(tasten: Array) -> Animation:
		var a := Animation.new()
		a.length = tasten[-1][0]
		var spur := {}
		var ort := a.add_track(Animation.TYPE_POSITION_3D)
		a.track_set_path(ort, NodePath(pfad + ":pelvis"))
		for t in tasten:
			var h: Dictionary = haltung(t[1])
			for n in h:
				if n == "_ort":
					a.position_track_insert_key(ort, t[0], h[n])
					continue
				if not spur.has(n):
					spur[n] = a.add_track(Animation.TYPE_ROTATION_3D)
					a.track_set_path(spur[n], NodePath(pfad + ":" + n))
				a.rotation_track_insert_key(spur[n], t[0], h[n])
		sk.reset_bone_poses()
		return a


## Haltungen, waehrend die Greifarme mich tragen: rennen, an der Wand haengen, fliegen.
static func _getragen(b: _Bauer, lib: AnimationLibrary) -> void:
	var trag := {"neig": 0.16, "kopf": -0.1, "al": [Vector3(0.42, -0.85, -0.15), Vector3(0.15, -0.85, 0.35)], "ar": [Vector3(-0.42, -0.85, -0.15), Vector3(-0.15, -0.85, 0.35)],
		"bl": [Vector3(0.1, -1, 0.30), Vector3(0.02, -0.85, -0.6)], "br": [Vector3(-0.1, -1, 0.05), Vector3(-0.02, -0.8, -0.75)]}
	var trag2 := {"neig": 0.2, "kopf": -0.14, "al": [Vector3(0.48, -0.82, -0.22), Vector3(0.2, -0.85, 0.28)], "ar": [Vector3(-0.38, -0.88, -0.08), Vector3(-0.12, -0.85, 0.42)],
		"bl": [Vector3(0.1, -1, 0.12), Vector3(0.02, -0.82, -0.7)], "br": [Vector3(-0.1, -1, 0.24), Vector3(-0.02, -0.86, -0.6)]}
	# an der Wand: der Koerper haengt ruhig am Geraet, nur ein Hauch Atmen
	var haengt := {"neig": 0.06, "kopf": -0.22, "al": [Vector3(0.3, -0.95, 0.02), Vector3(0.1, -0.95, 0.25)], "ar": [Vector3(-0.3, -0.95, 0.02), Vector3(-0.1, -0.95, 0.25)],
		"bl": [Vector3(0.09, -1, 0.2), Vector3(0.02, -0.95, -0.28)], "br": [Vector3(-0.09, -1, 0.08), Vector3(-0.02, -0.92, -0.38)]}
	var haengt2 := haengt.duplicate()
	haengt2.merge({"neig": 0.075, "al": [Vector3(0.32, -0.94, 0.01), Vector3(0.1, -0.95, 0.27)], "ar": [Vector3(-0.32, -0.94, 0.01), Vector3(-0.1, -0.95, 0.27)]}, true)
	var fliegt := {"neig": 0.3, "kopf": -0.3, "al": [Vector3(0.75, -0.4, -0.45), Vector3(0.5, -0.6, -0.3)], "ar": [Vector3(-0.75, -0.4, -0.45), Vector3(-0.5, -0.6, -0.3)],
		"bl": [Vector3(0.1, -0.8, 0.65), Vector3(0.0, -0.75, -0.75)], "br": [Vector3(-0.1, -1, -0.25), Vector3(0.0, -0.7, -0.75)]}
	var fliegt2 := fliegt.duplicate()
	fliegt2.merge({"al": [Vector3(0.8, -0.25, -0.4), Vector3(0.6, -0.45, -0.3)], "ar": [Vector3(-0.8, -0.25, -0.4), Vector3(-0.6, -0.45, -0.3)]}, true)
	for e in [["getragen", trag, trag2, 0.8], ["haengt", haengt, haengt2, 1.8], ["fliegt", fliegt, fliegt2, 0.7]]:
		var a := b.animation([[0.0, e[1]], [e[3], e[2]], [e[3] * 2.0, e[1]]])
		a.loop_mode = Animation.LOOP_LINEAR
		lib.add_animation(e[0], a)


## Herumlungern im Armenviertel (stadt/siedlung.gd): hocken, an der Wand kauern, sich am Feuer waermen,
## weggetreten vornueber haengen, trinken, rauchen, daliegen. Alle laufen im Kreis.
static func _lungern(b: _Bauer, lib: AnimationLibrary) -> void:
	var mach := func(name: String, grund_: Dictionary, tasten: Array) -> void:
		var reihe := []
		for t in tasten:
			var d := grund_.duplicate()
			d.merge(t[1], true)
			reihe.append([t[0], d])
		var a := b.animation(reihe)
		a.loop_mode = Animation.LOOP_LINEAR
		lib.add_animation(name, a)
	# tief in der Hocke, Fuesse flach, Arme auf den Knien
	var hock := {"sitz": Vector3(0, 0.34, -0.20), "fuss": [Vector3(0.24, 0, 0.06), Vector3(-0.24, 0, 0.06)], "knie": 0.55, "neig": 0.62, "kopf": -0.35,
		"al": [Vector3(0.42, -0.42, 0.8), Vector3(-0.25, -0.35, 0.9)], "ar": [Vector3(-0.42, -0.42, 0.8), Vector3(0.25, -0.35, 0.9)]}
	mach.call("hocken", hock, [[0.0, {}], [1.6, {"neig": 0.68, "kopf": -0.3, "dreh_kopf": 0.35}], [3.2, {"dreh_kopf": 0.3}], [4.6, {"neig": 0.58, "dreh_kopf": -0.4, "kopf": -0.42}], [6.4, {}]])
	mach.call("hocken_rauchen", hock, [[0.0, {}], [1.8, {"neig": 0.66}], [2.5, {"kopf": -0.42, "ar": [Vector3(-0.35, -0.62, 0.7), Vector3(0.36, 0.86, 0.35)]}],
		[3.6, {"kopf": -0.45, "ar": [Vector3(-0.35, -0.62, 0.7), Vector3(0.36, 0.86, 0.35)]}], [4.3, {"kopf": -0.6}], [6.0, {}]])
	# mit dem Ruecken an der Wand, Knie angezogen, der Kopf sinkt immer wieder herunter
	var kauer := {"sitz": Vector3(0, 0.135, -0.02), "becken": -0.12, "fuss": [Vector3(0.14, 0, 0.58), Vector3(-0.15, 0, 0.50)], "knie": 0.15, "neig": 0.24, "kopf": 0.35,
		"al": [Vector3(0.2, -0.45, 0.85), Vector3(-0.45, -0.1, 0.8)], "ar": [Vector3(-0.2, -0.45, 0.85), Vector3(0.35, -0.3, 0.8)]}
	mach.call("kauern", kauer, [[0.0, {}], [2.4, {"neig": 0.42, "kopf": 0.75, "dreh_kopf": 0.12}], [4.6, {"neig": 0.46, "kopf": 0.85, "dreh_kopf": 0.15}], [5.0, {"neig": 0.3, "kopf": 0.1}], [6.6, {"kopf": 0.25, "dreh_kopf": -0.3}], [8.0, {}]])
	mach.call("kauern_weg", kauer.merged({"neig": 0.05, "kopf": -0.35, "dreh_kopf": 0.35, "fuss": [Vector3(0.12, 0, 0.92), Vector3(-0.2, 0, 0.55)],
		"al": [Vector3(0.45, -0.95, 0.15), Vector3(0.3, -0.75, 0.5)], "ar": [Vector3(-0.3, -0.5, 0.75), Vector3(0.2, -0.5, 0.8)]}, true), [[0.0, {}], [3.0, {"kopf": -0.42, "neig": 0.09}], [6.0, {}]])
	# Haende ueber das Feuer
	var warm := {"sitz": Vector3(0, 0.96, -0.03), "fuss": [Vector3(0.13, 0, 0.04), Vector3(-0.13, 0, -0.03)], "neig": 0.2, "kopf": 0.12,
		"al": [Vector3(0.16, -0.72, 0.62), Vector3(-0.05, 0.05, 1)], "ar": [Vector3(-0.16, -0.72, 0.62), Vector3(0.05, 0.05, 1)]}
	var reib := [Vector3(0.2, -0.8, 0.55), Vector3(-0.42, 0.12, 0.9)]
	var reib_r := [Vector3(-0.2, -0.8, 0.55), Vector3(0.42, 0.18, 0.9)]
	mach.call("feuer", warm, [[0.0, {}], [1.6, {"neig": 0.24, "dreh_kopf": 0.3}], [2.0, {"al": reib, "ar": reib_r}], [2.3, {"al": reib_r.map(func(v): return v * Vector3(-1, 0.96, 1)), "ar": reib.map(func(v): return v * Vector3(-1, 0.96, 1))}],
		[2.6, {"al": reib, "ar": reib_r}], [2.9, {"al": reib_r.map(func(v): return v * Vector3(-1, 0.96, 1)), "ar": reib.map(func(v): return v * Vector3(-1, 0.96, 1))}], [3.6, {"dreh_kopf": -0.2}], [5.2, {}]])
	# weggetreten: steht, haengt vornueber, die Arme baumeln, faellt aber nie um
	var haeng := {"sitz": Vector3(0, 0.90, -0.14), "becken": 0.35, "fuss": [Vector3(0.14, 0, 0.06), Vector3(-0.14, 0, -0.06)], "neig": 1.0, "kopf": 0.5,
		"al": [Vector3(0.08, -1, 0.12), Vector3(0.0, -1, 0.1)], "ar": [Vector3(-0.08, -1, 0.05), Vector3(0.0, -1, 0.12)]}
	mach.call("gebeugt", haeng, [[0.0, {}], [2.2, {"sitz": Vector3(0.02, 0.87, -0.17), "neig": 1.22, "al": [Vector3(0.1, -1, 0.0), Vector3(0, -1, 0.05)]}], [4.0, {"sitz": Vector3(0.03, 0.85, -0.18), "neig": 1.3, "dreh": 0.12}],
		[4.7, {"sitz": Vector3(-0.01, 0.91, -0.12), "neig": 0.85, "kopf": 0.3}], [7.0, {}]])
	var flasche := {"sitz": Vector3(0.01, 0.97, 0), "fuss": [Vector3(0.14, 0, 0.05), Vector3(-0.14, 0, -0.02)], "kopf": 0.05,
		"al": [Vector3(0.18, -1, -0.05), Vector3(0.05, -0.95, 0.3)], "ar": [Vector3(-0.2, -0.95, 0.1), Vector3(0.1, -0.35, 0.9)]}
	var an := [Vector3(-0.42, -0.35, 0.72), Vector3(0.5, 0.72, -0.1)]
	mach.call("trinken", flasche, [[0.0, {}], [1.8, {"sitz": Vector3(-0.03, 0.965, 0.01), "neig": 0.12, "dreh_kopf": 0.3}], [2.6, {"kopf": -0.4, "neig": -0.12, "ar": an}], [4.0, {"kopf": -0.5, "neig": -0.18, "ar": an, "sitz": Vector3(0.02, 0.965, -0.03)}],
		[4.8, {"kopf": 0.2, "neig": 0.15}], [6.8, {}]])
	mach.call("rauchen", flasche.merged({"al": [Vector3(0.12, -0.95, 0.12), Vector3(-0.75, -0.05, 0.55)], "ar": [Vector3(-0.15, -0.95, 0.25), Vector3(-0.1, 0.1, 0.9)]}, true),
		[[0.0, {}], [1.6, {"dreh_kopf": 0.35}], [2.4, {"ar": [Vector3(-0.22, -0.7, 0.6), Vector3(0.34, 0.92, 0.05)]}], [3.4, {"kopf": -0.05, "ar": [Vector3(-0.22, -0.7, 0.6), Vector3(0.34, 0.92, 0.05)]}], [4.0, {"kopf": -0.25}], [5.6, {"dreh_kopf": -0.3}], [7.0, {}]])
	# Reichenviertel: Glas in der Hand und plaudern, tanzen (122 Schlaege je Minute wie die Musik), sonnen
	var glas := flasche.merged({"al": [Vector3(0.25, -0.95, -0.12), Vector3(-0.35, -0.75, 0.5)], "ar": [Vector3(-0.2, -0.95, 0.2), Vector3(0.12, 0.42, 0.9)]}, true)
	mach.call("sekt", glas, [[0.0, {}], [1.4, {"dreh_kopf": 0.3, "sitz": Vector3(-0.03, 0.965, 0)}], [2.4, {"kopf": -0.12, "al": [Vector3(0.3, -0.8, 0.4), Vector3(0.35, 0.35, 0.85)]}], [3.2, {"dreh_kopf": -0.15, "al": [Vector3(0.3, -0.8, 0.4), Vector3(0.1, 0.5, 0.85)]}],
		[4.4, {"kopf": -0.22, "ar": [Vector3(-0.4, -0.5, 0.7), Vector3(0.45, 0.75, 0.05)]}], [5.2, {"kopf": -0.25, "ar": [Vector3(-0.4, -0.5, 0.7), Vector3(0.45, 0.75, 0.05)]}], [6.4, {"sitz": Vector3(0.03, 0.965, 0)}], [7.4, {}]])
	var tanz := {"sitz": Vector3(0, 0.95, 0), "fuss": [Vector3(0.2, 0, 0.02), Vector3(-0.2, 0, 0.02)], "neig": 0.06,
		"al": [Vector3(0.55, -0.35, 0.6), Vector3(0.05, 0.9, 0.35)], "ar": [Vector3(-0.55, -0.35, 0.6), Vector3(-0.05, 0.9, 0.35)]}
	var takt := 60.0 / 122.0
	var hoch := {"al": [Vector3(0.45, 0.35, 0.6), Vector3(0.1, 1, 0.15)], "ar": [Vector3(-0.55, -0.45, 0.5), Vector3(-0.1, 0.75, 0.6)]}
	var hoch2 := {"ar": [Vector3(-0.45, 0.35, 0.6), Vector3(-0.1, 1, 0.15)], "al": [Vector3(0.55, -0.45, 0.5), Vector3(0.1, 0.75, 0.6)]}
	var schritte := []
	for i in 9:
		var s := 1.0 if i % 2 else -1.0
		schritte.append([i * takt, {"sitz": Vector3(0.07 * s, 0.88, -0.02), "dreh": 0.22 * s, "kopf": 0.12, "dreh_kopf": -0.15 * s}.merged(hoch if i % 8 < 4 else hoch2)])
		if i < 8:
			schritte.append([(i + 0.5) * takt, {"kopf": -0.05}.merged(hoch if i % 8 < 4 else hoch2)])
	mach.call("tanzen", tanz, schritte)
	mach.call("sonnen", {"fall": 1.0, "kopf": 0.12, "al": [Vector3(0.75, 0.6, 0.12), Vector3(-0.8, 0.35, 0.05)], "ar": [Vector3(-0.35, -0.95, 0.05), Vector3(0.25, -0.75, 0.3)],
		"bl": [Vector3(0.06, -1, 0.0), Vector3(0.0, -1, 0.0)], "br": [Vector3(-0.1, -0.75, 0.6), Vector3(-0.02, -0.75, -0.65)]}, [[0.0, {}], [2.5, {"kopf": 0.18}], [5.0, {}]])
	mach.call("liegen", {"fall": 1.0, "kopf": 0.2, "al": [Vector3(0.7, -0.6, 0.1), Vector3(-0.75, -0.2, 0.45)], "ar": [Vector3(-0.75, 0.65, 0.0), Vector3(0.35, 0.95, 0.05)],
		"bl": [Vector3(0.15, -0.8, 0.65), Vector3(0.0, -0.7, -0.75)], "br": [Vector3(-0.15, -1, 0.02), Vector3(-0.05, -1, -0.02)]}, [[0.0, {}], [2.0, {"kopf": 0.26}], [4.0, {}]])


# Richtungen: +z nach vorn, -x ist die rechte Seite der Figur
static func _schlaege(b: _Bauer, lib: AnimationLibrary) -> void:
	var deck_l := [Vector3(0.22, -0.85, 0.35), Vector3(-0.2, 0.72, 0.6)]
	var deck_r := [Vector3(-0.22, -0.85, 0.35), Vector3(0.2, 0.72, 0.6)]
	var deck := {"al": deck_l, "ar": deck_r, "neig": 0.08, "bl": [Vector3(0.06, -1, 0.18), Vector3(0, -1, -0.04)], "br": [Vector3(-0.1, -1, -0.16), Vector3(0, -1, -0.2)]}
	var mit := func(extra: Dictionary) -> Dictionary:
		var d := deck.duplicate()
		d.merge(extra, true)
		return d
	# --- Faustschlaege: Linksausleger, Faeuste vor dem Kinn. fl/fr = wohin die Handflaeche zeigt
	var hut := {"neig": 0.12, "dreh": -0.28, "dreh_kopf": 0.24, "kopf": 0.06,
		"al": [Vector3(0.10, -0.80, 0.60), Vector3(-0.22, 0.72, 0.66)], "ar": [Vector3(-0.20, -0.82, 0.54), Vector3(0.20, 0.76, 0.66)],
		"fl": Vector3(-1, 0, -0.35), "fr": Vector3(1, 0, -0.35),
		"bl": [Vector3(0.08, -1, 0.30), Vector3(0.02, -1, -0.10)], "br": [Vector3(-0.12, -1, -0.12), Vector3(-0.02, -1, -0.38)]}
	var box := func(extra: Dictionary) -> Dictionary:
		var d := hut.duplicate()
		d.merge(extra, true)
		return d
	# links gerade
	var gerade: Dictionary = box.call({"dreh": -0.62, "dreh_kopf": 0.55, "neig": 0.18, "sl": -0.22, "al": [Vector3(-0.06, 0.04, 1), Vector3(-0.10, 0.05, 1)], "fl": Vector3(0, -1, 0)})
	lib.add_animation("schlag1", b.animation([[0.0, hut],
		[0.06, box.call({"dreh": -0.15, "dreh_kopf": 0.12, "al": [Vector3(0.16, -0.82, 0.42), Vector3(-0.15, 0.62, 0.76)]})],
		[0.11, box.call({"dreh": -0.42, "dreh_kopf": 0.38, "al": [Vector3(0.10, -0.35, 0.93), Vector3(-0.12, 0.36, 0.92)], "fl": Vector3(-0.7, -0.7, 0)})],
		[0.15, gerade], [0.21, gerade],
		[0.29, box.call({"dreh": -0.42, "al": [Vector3(0.10, -0.50, 0.86), Vector3(-0.15, 0.45, 0.88)], "fl": Vector3(-0.7, -0.7, 0)})], [0.40, hut]]))
	# rechts gerade, Huefte und Schulter gehen mit
	var quer: Dictionary = box.call({"dreh": 0.62, "dreh_kopf": -0.55, "neig": 0.26, "sr": 0.22, "ar": [Vector3(0.08, 0.02, 1), Vector3(0.10, 0.05, 1)], "fr": Vector3(0, -1, 0),
		"br": [Vector3(-0.10, -1, -0.20), Vector3(-0.02, -0.85, -0.60)]})
	lib.add_animation("schlag2", b.animation([[0.0, hut],
		[0.07, box.call({"dreh": -0.45, "dreh_kopf": 0.4, "ar": [Vector3(-0.30, -0.90, 0.10), Vector3(0.18, 0.62, 0.76)]})],
		[0.13, box.call({"dreh": 0.15, "dreh_kopf": -0.12, "neig": 0.2, "ar": [Vector3(-0.14, -0.40, 0.90), Vector3(0.14, 0.34, 0.92)], "fr": Vector3(0.7, -0.7, 0)})],
		[0.17, quer], [0.24, quer],
		[0.33, box.call({"dreh": 0.1, "dreh_kopf": -0.08, "ar": [Vector3(-0.15, -0.60, 0.78), Vector3(0.18, 0.55, 0.82)], "fr": Vector3(0.7, -0.7, 0)})], [0.44, hut]]))
	# linker Haken: Ellbogen hoch, der ganze Koerper dreht
	lib.add_animation("schlag3", b.animation([[0.0, hut],
		[0.11, box.call({"dreh": 0.42, "dreh_kopf": -0.38, "al": [Vector3(0.66, -0.62, 0.42), Vector3(0.10, 0.45, 0.88)], "fl": Vector3(-1, -0.2, 0)})],
		[0.17, box.call({"dreh": -0.10, "dreh_kopf": 0.08, "neig": 0.18, "al": [Vector3(0.88, -0.12, 0.46), Vector3(-0.25, 0.10, 0.96)], "fl": Vector3(-0.6, -0.8, 0)})],
		[0.22, box.call({"dreh": -0.60, "dreh_kopf": 0.52, "neig": 0.2, "al": [Vector3(0.55, 0.0, 0.84), Vector3(-0.86, 0.10, 0.50)], "fl": Vector3(0, -1, -0.2)})],
		[0.30, box.call({"dreh": -0.85, "dreh_kopf": 0.70, "neig": 0.2, "al": [Vector3(0.20, -0.05, 0.98), Vector3(-0.92, 0.08, 0.36)], "fl": Vector3(0, -1, -0.2)})],
		[0.42, box.call({"dreh": -0.5, "dreh_kopf": 0.42, "al": [Vector3(0.16, -0.60, 0.78), Vector3(-0.40, 0.60, 0.70)], "fl": Vector3(-0.7, -0.5, -0.3)})], [0.56, hut]]))
	# Tritt geradeaus in den Bauch: Knie hoch, Bein strecken, Oberkoerper zurueck
	var knie_hoch: Dictionary = box.call({"dreh": -0.1, "dreh_kopf": 0.08, "neig": -0.05, "br": [Vector3(-0.06, -0.15, 1), Vector3(0, -0.95, 0.1)], "bl": [Vector3(0.06, -1, 0.05), Vector3(0.02, -1, -0.16)]})
	var tritt: Dictionary = box.call({"dreh": 0.25, "dreh_kopf": -0.2, "neig": -0.38, "kopf": 0.3, "br": [Vector3(-0.03, 0.08, 1), Vector3(0, 0.02, 1)], "bl": [Vector3(0.06, -1, -0.10), Vector3(0.02, -1, -0.16)],
		"al": [Vector3(0.55, -0.72, 0.2), Vector3(0.0, 0.3, 0.95)], "ar": [Vector3(-0.5, -0.75, -0.25), Vector3(-0.1, -0.1, 0.95)]})
	lib.add_animation("schlag_tritt", b.animation([[0.0, hut], [0.13, knie_hoch], [0.21, tritt], [0.31, tritt], [0.43, knie_hoch], [0.62, hut]]))
	# Von oben auf einen Liegenden treten
	var fuss_hoch: Dictionary = box.call({"dreh": 0.0, "dreh_kopf": 0.0, "neig": 0.25, "kopf": 0.35, "br": [Vector3(-0.08, 0.15, 1), Vector3(0, -0.9, -0.35)], "bl": [Vector3(0.06, -1, 0.05), Vector3(0.02, -1, -0.14)],
		"al": [Vector3(0.7, -0.6, 0.1), Vector3(0.3, 0.1, 0.9)], "ar": [Vector3(-0.7, -0.55, 0.0), Vector3(-0.3, 0.2, 0.9)]})
	var fuss_drauf: Dictionary = box.call({"dreh": 0.1, "dreh_kopf": -0.1, "neig": 0.48, "kopf": 0.3, "tief": 0.05, "br": [Vector3(-0.05, -0.82, 0.62), Vector3(0, -1, 0.02)], "bl": [Vector3(0.06, -1, 0.16), Vector3(0.02, -0.9, -0.42)],
		"al": [Vector3(0.6, -0.75, -0.2), Vector3(0.2, -0.3, 0.9)], "ar": [Vector3(-0.6, -0.75, -0.25), Vector3(-0.2, -0.3, 0.9)]})
	lib.add_animation("schlag_stampf", b.animation([[0.0, hut], [0.18, fuss_hoch], [0.24, fuss_hoch], [0.31, fuss_drauf], [0.44, fuss_drauf], [0.66, hut]]))
	# Kontern: den Arm abfangen, ueber den eigenen brechen, nachsetzen
	var fang: Dictionary = box.call({"dreh": -0.35, "dreh_kopf": 0.3, "neig": 0.05, "al": [Vector3(0.05, -0.25, 1), Vector3(-0.2, 0.25, 0.95)], "ar": [Vector3(-0.1, -0.35, 0.95), Vector3(0.25, 0.4, 0.9)], "fl": Vector3(-1, 0, 0), "fr": Vector3(1, 0, 0)})
	var bruch: Dictionary = box.call({"dreh": 0.55, "dreh_kopf": -0.4, "neig": 0.42, "al": [Vector3(0.0, -0.75, 0.7), Vector3(-0.35, -0.2, 0.9)], "ar": [Vector3(-0.15, 0.1, 1), Vector3(0.55, -0.45, 0.7)], "fl": Vector3(-1, 0, 0), "fr": Vector3(1, 0, 0),
		"br": [Vector3(-0.1, -0.9, 0.35), Vector3(0, -1, -0.15)], "bl": [Vector3(0.1, -1, -0.15), Vector3(0.02, -0.9, -0.5)]})
	lib.add_animation("schlag_konter", b.animation([[0.0, hut], [0.09, fang], [0.17, fang], [0.25, bruch], [0.40, bruch], [0.62, hut]]))
	# Blocken: Unterarme vor dem Gesicht. Ausholen: sieht man lange vorher.
	lib.add_animation("block", b.animation([[0.0, hut], [0.06, box.call({"dreh": 0.0, "dreh_kopf": 0.0, "neig": 0.05, "kopf": 0.25, "al": [Vector3(0.12, -0.45, 0.85), Vector3(-0.3, 0.95, 0.1)], "ar": [Vector3(-0.12, -0.45, 0.85), Vector3(0.3, 0.95, 0.1)]})],
		[0.26, box.call({"dreh": 0.0, "dreh_kopf": 0.0, "neig": -0.05, "kopf": 0.25, "al": [Vector3(0.12, -0.5, 0.8), Vector3(-0.3, 0.95, 0.05)], "ar": [Vector3(-0.12, -0.5, 0.8), Vector3(0.3, 0.95, 0.05)]})], [0.45, hut]]))
	var hol_aus: Dictionary = box.call({"dreh": -0.95, "dreh_kopf": 0.85, "neig": 0.02, "ar": [Vector3(-0.72, -0.25, -0.65), Vector3(-0.1, 0.75, 0.55)], "al": [Vector3(0.2, -0.45, 0.88), Vector3(-0.05, 0.45, 0.9)],
		"bl": [Vector3(0.08, -1, 0.38), Vector3(0.02, -1, -0.10)], "br": [Vector3(-0.12, -1, -0.22), Vector3(-0.02, -0.9, -0.45)]})
	lib.add_animation("ausholen", b.animation([[0.0, hut], [0.16, hol_aus], [0.5, hol_aus]]))
	# Zupacken: Arme weit auf, dann um mich herum; festhalten (drueckt und zerrt). Kettenhand: rechter Arm zielt.
	var offen: Dictionary = box.call({"dreh": 0.0, "dreh_kopf": 0.0, "neig": 0.22, "al": [Vector3(0.85, -0.25, 0.5), Vector3(0.1, 0.1, 1)], "ar": [Vector3(-0.85, -0.25, 0.5), Vector3(-0.1, 0.1, 1)], "fl": Vector3(-1, 0, 0), "fr": Vector3(1, 0, 0)})
	var zu: Dictionary = box.call({"dreh": 0.0, "dreh_kopf": 0.0, "neig": 0.3, "kopf": -0.1, "sl": -0.15, "sr": 0.15, "al": [Vector3(0.3, -0.18, 0.95), Vector3(-0.75, 0.0, 0.65)], "ar": [Vector3(-0.3, -0.3, 0.92), Vector3(0.75, -0.08, 0.65)], "fl": Vector3(0, 0, -1), "fr": Vector3(0, 0, -1)})
	lib.add_animation("greift", b.animation([[0.0, hut], [0.16, offen], [0.6, offen]]))
	lib.add_animation("packen", b.animation([[0.0, offen], [0.2, zu], [0.5, zu], [0.7, hut]]))
	var haelt := b.animation([[0.0, zu], [0.22, box.call({"dreh": 0.22, "dreh_kopf": -0.1, "neig": 0.16, "sl": -0.15, "sr": 0.15, "al": [Vector3(0.3, -0.18, 0.95), Vector3(-0.75, 0.0, 0.65)], "ar": [Vector3(-0.3, -0.3, 0.92), Vector3(0.75, -0.08, 0.65)], "fl": Vector3(0, 0, -1), "fr": Vector3(0, 0, -1)})], [0.45, zu]])
	haelt.loop_mode = Animation.LOOP_LINEAR
	lib.add_animation("haelt", haelt)
	var zielt: Dictionary = box.call({"dreh": 0.5, "dreh_kopf": -0.44, "neig": 0.06, "sr": 0.12, "ar": [Vector3(-0.08, -0.06, 1), Vector3(0.0, 0.02, 1)], "fr": Vector3(0, -1, 0), "al": [Vector3(0.1, -0.6, 0.75), Vector3(-0.7, 0.25, 0.65)]})
	lib.add_animation("kette_zielt", b.animation([[0.0, hut], [0.28, zielt], [3.5, zielt]]))
	# --- Schlaeger (figuren/schlaeger.gd): wachsam stehen, Keule oder Rohr von oben, Messerstich, Flasche werfen
	var deckung := b.animation([[0.0, hut], [0.45, box.call({"neig": 0.17, "dreh": -0.2, "dreh_kopf": 0.17, "al": [Vector3(0.12, -0.84, 0.55), Vector3(-0.2, 0.66, 0.72)]})], [0.9, hut]])
	deckung.loop_mode = Animation.LOOP_LINEAR
	lib.add_animation("deckung", deckung)
	var weit_aus: Dictionary = box.call({"dreh": -0.55, "dreh_kopf": 0.5, "neig": -0.1, "ar": [Vector3(-0.72, 0.5, -0.1), Vector3(0.05, 0.9, -0.45)], "fr": Vector3(1, 0, 0)})
	var unten: Dictionary = box.call({"dreh": 0.55, "dreh_kopf": -0.45, "neig": 0.5, "ar": [Vector3(0.0, -0.42, 0.9), Vector3(0.3, -0.72, 0.62)], "fr": Vector3(1, 0, -0.1), "br": [Vector3(-0.10, -1, -0.20), Vector3(-0.02, -0.85, -0.60)]})
	lib.add_animation("hieb", b.animation([[0.0, hut], [0.24, weit_aus], [0.36, weit_aus],
		[0.42, box.call({"dreh": 0.1, "neig": 0.2, "ar": [Vector3(-0.25, 0.25, 0.92), Vector3(0.1, 0.55, 0.8)], "fr": Vector3(1, 0, 0)})], [0.48, unten], [0.62, unten], [0.95, hut]]))
	var stich: Dictionary = box.call({"dreh": 0.5, "dreh_kopf": -0.42, "neig": 0.28, "sr": 0.2, "ar": [Vector3(-0.02, -0.4, 0.95), Vector3(0.08, -0.05, 1)], "fr": Vector3(0.3, 1, 0), "br": [Vector3(-0.10, -1, -0.20), Vector3(-0.02, -0.85, -0.60)]})
	lib.add_animation("stich", b.animation([[0.0, hut], [0.16, box.call({"dreh": -0.5, "dreh_kopf": 0.42, "ar": [Vector3(-0.35, -0.8, -0.45), Vector3(0.05, -0.15, 1)], "fr": Vector3(0.5, 0.8, 0)})],
		[0.27, stich], [0.36, stich], [0.6, hut]]))
	var los: Dictionary = box.call({"dreh": 0.55, "dreh_kopf": -0.48, "neig": 0.42, "ar": [Vector3(0.0, 0.15, 1), Vector3(0.1, -0.15, 1)], "fr": Vector3(0, -1, 0), "br": [Vector3(-0.10, -1, -0.20), Vector3(-0.02, -0.85, -0.60)]})
	lib.add_animation("wurf", b.animation([[0.0, hut], [0.22, box.call({"dreh": -0.6, "dreh_kopf": 0.54, "neig": -0.18, "ar": [Vector3(-0.7, 0.45, -0.35), Vector3(-0.1, 0.8, -0.6)], "fr": Vector3(0.3, 0, 1)})],
		[0.31, box.call({"dreh": 0.0, "neig": 0.05, "ar": [Vector3(-0.4, 0.6, 0.45), Vector3(0.0, 0.8, 0.4)], "fr": Vector3(0.3, 0, 1)})], [0.37, los], [0.47, los], [0.75, hut]]))
	lib.add_animation("getroffen", b.animation([[0.0, deck], [0.08, mit.call({"neig": -0.38, "kopf": -0.45, "dreh": 0.3, "al": [Vector3(0.7, -0.6, 0.0), Vector3(0.3, -0.2, 0.8)], "ar": [Vector3(-0.7, -0.6, 0.0), Vector3(-0.3, -0.2, 0.8)]})], [0.45, deck]]))
	lib.add_animation("getroffen_2", b.animation([[0.0, deck], [0.08, mit.call({"neig": -0.05, "kopf": -0.1, "dreh": -0.95, "al": [Vector3(0.5, -0.8, -0.2), Vector3(0.2, -0.5, 0.8)], "ar": [Vector3(-0.8, -0.4, 0.3), Vector3(-0.4, -0.1, 0.8)], "bl": [Vector3(0.2, -1, 0.3), Vector3(0, -1, -0.1)]})], [0.2, mit.call({"neig": 0.1, "dreh": -0.7, "kopf": 0.3})], [0.48, deck]]))
	lib.add_animation("getroffen_3", b.animation([[0.0, deck], [0.09, mit.call({"neig": 0.85, "kopf": 0.1, "tief": 0.12, "al": [Vector3(0.1, -0.9, 0.35), Vector3(-0.75, -0.2, 0.5)], "ar": [Vector3(-0.1, -0.9, 0.35), Vector3(0.75, -0.2, 0.5)], "bl": [Vector3(0.1, -0.85, 0.5), Vector3(0, -0.9, -0.45)], "br": [Vector3(-0.1, -0.9, 0.25), Vector3(0, -0.85, -0.55)]})], [0.3, mit.call({"neig": 0.65, "kopf": 0.0, "tief": 0.08})], [0.5, deck]]))
	# im Liegen gelten die Richtungen am Koerper: -y zu den Fuessen, +z zum Himmel
	var liegt := {"fall": 1.0, "kopf": 0.15, "al": [Vector3(0.8, 0.45, -0.1), Vector3(0.7, -0.3, -0.05)], "ar": [Vector3(-0.6, 0.7, -0.1), Vector3(-0.3, 1, -0.05)], "bl": [Vector3(0.2, -1, 0.04), Vector3(0.05, -1, -0.05)], "br": [Vector3(-0.25, -1, 0.3), Vector3(-0.05, -1, -0.35)]}
	lib.add_animation("umfallen", b.animation([[0.0, deck], [0.16, mit.call({"fall": 0.2, "neig": -0.4, "kopf": -0.4})], [0.48, liegt], [0.6, liegt]]))


	# --- nach einem Zusammenstoss
	var steh := {}
	var liegt_vor := {"fall": -1.0, "kopf": -0.35, "al": [Vector3(0.8, 0.5, 0.06), Vector3(0.15, 1, 0.08)], "ar": [Vector3(-0.85, -0.3, 0.05), Vector3(-0.45, -0.85, 0.06)], "bl": [Vector3(0.15, -1, -0.05), Vector3(0.05, -1, -0.05)], "br": [Vector3(-0.25, -1, -0.05), Vector3(0.0, -1, -0.1)]}
	lib.add_animation("umfallen_vor", b.animation([[0.0, steh], [0.16, {"fall": -0.2, "neig": 0.4, "al": [Vector3(0.3, -0.5, 0.8), Vector3(0, 0, 1)], "ar": [Vector3(-0.3, -0.5, 0.8), Vector3(0, 0, 1)]}], [0.46, liegt_vor], [0.6, liegt_vor]]))
	# Stolpern und auf der Haube abstuetzen
	var stuetz := {"neig": 0.62, "kopf": -0.35, "tief": 0.05, "al": [Vector3(0.15, -0.55, 0.85), Vector3(0.0, -0.45, 0.9)], "ar": [Vector3(-0.15, -0.55, 0.85), Vector3(0.0, -0.45, 0.9)],
		"bl": [Vector3(0.05, -1, 0.3), Vector3(0, -1, -0.15)], "br": [Vector3(-0.05, -1, -0.3), Vector3(0, -1, -0.25)]}
	lib.add_animation("stolpern", b.animation([[0.0, steh], [0.12, {"neig": -0.3, "kopf": -0.3, "br": [Vector3(-0.05, -1, -0.4), Vector3(0, -1, -0.2)]}], [0.36, stuetz], [1.1, stuetz],
		[1.45, {"neig": 0.1, "al": [Vector3(0.3, -0.9, 0.1), Vector3(0, -0.7, 0.6)], "ar": [Vector3(-0.3, -0.5, 0.5), Vector3(0.2, 0.3, 0.9)]}], [1.8, steh]]))
	var sitzt := {"tief": 0.62, "neig": 0.25, "kopf": 0.1, "al": [Vector3(0.4, -0.8, -0.4), Vector3(0.1, -1, -0.1)], "ar": [Vector3(-0.3, -0.6, 0.6), Vector3(0.0, -0.3, 1)],
		"bl": [Vector3(0.2, -0.1, 1), Vector3(0.0, -0.9, 0.35)], "br": [Vector3(-0.2, 0.55, 0.85), Vector3(0.0, -1, 0.05)]}
	var kniet := {"tief": 0.45, "neig": 0.45, "al": [Vector3(0.2, -0.8, 0.45), Vector3(0.0, -1, 0.3)], "ar": [Vector3(-0.2, -0.8, 0.55), Vector3(0.1, -0.7, 0.6)],
		"bl": [Vector3(0.1, -0.35, 1), Vector3(0.0, -1, -0.15)], "br": [Vector3(-0.05, -1, 0.1), Vector3(0.0, -0.1, -1)]}
	var hocke := {"tief": 0.28, "neig": 0.55, "kopf": -0.25, "al": [Vector3(0.2, -0.9, 0.3), Vector3(0.0, -0.8, 0.5)], "ar": [Vector3(-0.2, -0.9, 0.3), Vector3(0.0, -0.8, 0.5)],
		"bl": [Vector3(0.1, -0.7, 0.7), Vector3(0.0, -0.85, -0.55)], "br": [Vector3(-0.1, -0.85, 0.5), Vector3(0.0, -0.8, -0.6)]}
	lib.add_animation("aufstehen_ruecken", b.animation([[0.0, liegt], [0.55, sitzt], [1.05, kniet], [1.55, hocke], [2.1, steh]]))
	var stuetzt_boden := {"welt": true, "fall": -0.72, "kopf": -0.5, "al": [Vector3(0.25, -1, 0.1), Vector3(0.0, -1, 0.2)], "ar": [Vector3(-0.25, -1, 0.1), Vector3(0.0, -1, 0.2)],
		"bl": [Vector3(0.1, -0.72, 0.75), Vector3(0, 0.0, -1)], "br": [Vector3(-0.1, -0.78, 0.6), Vector3(0, 0.02, -1)]}
	lib.add_animation("aufstehen_bauch", b.animation([[0.0, liegt_vor], [0.55, stuetzt_boden], [1.05, kniet], [1.55, hocke], [2.1, steh]]))
	var hink_a := {"neig": 0.22, "kopf": 0.06, "dreh": 0.1, "tief": 0.05, "al": [Vector3(0.3, -0.92, 0.1), Vector3(0.1, -0.9, 0.35)], "ar": [Vector3(-0.22, -0.93, 0.18), Vector3(0.12, -0.9, 0.32)],
		"bl": [Vector3(0.05, -1, 0.36), Vector3(0, -1, -0.06)], "br": [Vector3(-0.08, -1, -0.16), Vector3(-0.02, -1, -0.5)]}
	var hink_b := {"neig": 0.32, "kopf": -0.04, "dreh": -0.08, "tief": 0.02, "al": [Vector3(0.45, -0.85, -0.12), Vector3(0.2, -0.95, 0.2)], "ar": [Vector3(-0.22, -0.92, 0.26), Vector3(0.12, -0.9, 0.4)],
		"bl": [Vector3(0.05, -1, -0.2), Vector3(0, -1, -0.32)], "br": [Vector3(-0.05, -1, 0.14), Vector3(0.0, -1, -0.14)]}
	var hinken := b.animation([[0.0, hink_a], [0.45, hink_b], [0.95, hink_a]])
	hinken.loop_mode = Animation.LOOP_LINEAR
	lib.add_animation("hinken", hinken)
	# dasselbe mit dem linken Bein
	var anders := func(h: Dictionary) -> Dictionary:
		var d := {}
		for k: String in h:
			var w: Variant = h[k]
			if k.length() == 2 and k[1] in ["l", "r"]:
				d[k[0] + ("r" if k[1] == "l" else "l")] = w.map(func(q): return q * Vector3(-1, 1, 1))
			else:
				d[k] = -w if k == "dreh" else w
		return d
	var hinken_l := b.animation([[0.0, anders.call(hink_a)], [0.45, anders.call(hink_b)], [0.95, anders.call(hink_a)]])
	hinken_l.loop_mode = Animation.LOOP_LINEAR
	lib.add_animation("hinken_l", hinken_l)
	# Schwerverletzte ziehen sich mit den Armen ueber den Boden
	var kr_a := {"fall": -1.0, "neig": -0.3, "kopf": -0.45, "al": [Vector3(0.45, 0.85, 0.16), Vector3(-0.1, 0.95, 0.16)], "ar": [Vector3(-0.85, -0.1, 0.12), Vector3(-0.1, 0.9, 0.18)],
		"bl": [Vector3(0.12, -1, 0.0), Vector3(0.05, -1, 0.0)], "br": [Vector3(-0.35, -0.9, 0.05), Vector3(0.0, -1, 0.0)]}
	var kr_b := anders.call(kr_a) as Dictionary
	kr_b.merge({"bl": [Vector3(0.18, -1, 0.0), Vector3(0.02, -1, 0.0)], "br": [Vector3(-0.15, -1, 0.0), Vector3(0.0, -1, 0.0)], "dreh": 0.12}, true)
	var kriechen := b.animation([[0.0, kr_a], [0.9, kr_b], [1.8, kr_a]])
	kriechen.loop_mode = Animation.LOOP_LINEAR
	lib.add_animation("kriechen", kriechen)
	# gepackt oder in der Luft: mit Armen und Beinen zappeln
	var z1 := {"neig": 0.25, "kopf": -0.3, "al": [Vector3(0.9, 0.35, 0.3), Vector3(0.4, 0.7, 0.5)], "ar": [Vector3(-0.8, -0.2, 0.5), Vector3(-0.5, 0.4, 0.8)],
		"bl": [Vector3(0.15, -0.7, 0.7), Vector3(0.05, -0.8, -0.6)], "br": [Vector3(-0.15, -1, -0.35), Vector3(0.0, -0.7, -0.7)]}
	var z2 := {"neig": 0.1, "kopf": -0.1, "dreh": 0.25, "al": [Vector3(0.8, -0.2, 0.5), Vector3(0.5, 0.4, 0.8)], "ar": [Vector3(-0.9, 0.4, 0.2), Vector3(-0.4, 0.75, 0.4)],
		"bl": [Vector3(0.15, -1, -0.35), Vector3(0.0, -0.7, -0.7)], "br": [Vector3(-0.15, -0.7, 0.7), Vector3(-0.05, -0.8, -0.6)]}
	var zappelt := b.animation([[0.0, z1], [0.24, z2], [0.48, z1]])
	zappelt.loop_mode = Animation.LOOP_LINEAR
	lib.add_animation("zappelt", zappelt)
	# am Hals gepackt (figuren/wucht.gd): Kopf im Nacken, beide Haende an meinem Unterarm, die Beine strampeln
	var g1 := {"neig": -0.10, "kopf": -0.32, "al": [Vector3(0.50, -0.62, 0.58), Vector3(-0.62, 0.76, 0.20)], "ar": [Vector3(-0.50, -0.52, 0.66), Vector3(0.58, 0.74, 0.28)],
		"bl": [Vector3(0.14, -0.90, 0.38), Vector3(0.05, -0.85, -0.50)], "br": [Vector3(-0.12, -1, -0.22), Vector3(-0.02, -0.80, -0.60)]}
	var g2 := g1.duplicate()
	g2.merge({"neig": -0.06, "kopf": -0.26, "dreh": 0.08, "al": [Vector3(0.58, -0.56, 0.58), Vector3(-0.66, 0.72, 0.18)],
		"bl": [Vector3(0.12, -1, -0.22), Vector3(0.02, -0.80, -0.60)], "br": [Vector3(-0.14, -0.90, 0.38), Vector3(-0.05, -0.85, -0.50)]}, true)
	var am_hals := b.animation([[0.0, g1], [0.27, g2], [0.54, g1]])
	am_hals.loop_mode = Animation.LOOP_LINEAR
	lib.add_animation("am_hals", am_hals)
	# Kopf einziehen, wenn die Greifarme mich ueber ihn heben
	var duck := {"tief": 0.42, "neig": 0.75, "kopf": 0.3, "al": [Vector3(0.45, 0.2, 0.8), Vector3(-0.5, 0.8, -0.1)], "ar": [Vector3(-0.45, 0.2, 0.8), Vector3(0.5, 0.8, -0.1)],
		"bl": [Vector3(0.12, -0.35, 0.95), Vector3(0.0, -0.85, -0.6)], "br": [Vector3(-0.12, -0.55, 0.8), Vector3(0.0, -0.7, -0.75)]}
	var ducken := b.animation([[0.0, duck], [0.5, duck]])
	ducken.loop_mode = Animation.LOOP_LINEAR
	lib.add_animation("ducken", ducken)
	# Handy hochhalten
	var film := {"kopf": -0.05, "al": [Vector3(0.15, -0.45, 0.9), Vector3(-0.45, 0.55, 0.65)], "ar": [Vector3(-0.15, -0.45, 0.9), Vector3(0.45, 0.55, 0.65)]}
	var filmen := b.animation([[0.0, film], [1.0, film]])
	filmen.loop_mode = Animation.LOOP_LINEAR
	lib.add_animation("filmen", filmen)
	# Verbrecher: Haende hoch, mit ausgestreckten Armen zielen, gefesselt sitzen
	var hoch := {"kopf": 0.15, "al": [Vector3(0.85, 0.15, 0.1), Vector3(0.05, 1, 0.15)], "ar": [Vector3(-0.85, 0.15, 0.1), Vector3(-0.05, 1, 0.15)]}
	var ergeben := b.animation([[0.0, hoch], [1.0, hoch]])
	ergeben.loop_mode = Animation.LOOP_LINEAR
	lib.add_animation("ergeben", ergeben)
	var ziel := {"neig": 0.05, "al": [Vector3(-0.1, -0.05, 1), Vector3(-0.35, 0.02, 1)], "ar": [Vector3(-0.05, -0.02, 1), Vector3(0.02, 0.02, 1)]}
	var zielen := b.animation([[0.0, ziel], [1.0, ziel]])
	zielen.loop_mode = Animation.LOOP_LINEAR
	lib.add_animation("zielen", zielen)
