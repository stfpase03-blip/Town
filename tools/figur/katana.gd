extends SceneTree
## Rechnet die Bewegungen fuer das Katana (figuren/katana.gd) und die Spur der Klinge -> modelle/figuren/katana.res
## Je Zeitpunkt steht hier nur: wo der Griff ist, wohin die Klinge zeigt, wie Koerper und Fuesse stehen. Die Arme
## werden darauf ausgerechnet. Nur die rechte Hand haelt das Schwert (sein Wunsch), die linke schwingt mit.
## godot --headless -s tools/figur/katana.gd        Richtungen: +z vorn, -x ist seine rechte Seite, Meter

const Ich := preload("res://figuren/ich.gd")
const ZIEL := "res://modelle/figuren/katana.res"
const BILDER := 30.0
const LAENGE := [0.07, 0.94]    # Klinge: Anfang und Spitze ab der rechten Hand

# Grundstellung (Klinge schraeg vorn): g = Griff, k = Klinge, f = linke Faust, d = Rumpf gedreht, n = nach vorn geneigt,
# b = Becken (x, hoch, z), y = Becken gedreht, l / r = Fuesse (x, z), kopf = Blick nach vorn ausgleichen
const WACHT := {"g": Vector3(-0.24, 1.06, 0.30), "k": Vector3(0.16, 0.58, 0.80), "f": Vector3(0.30, 1.03, 0.14), "d": -0.16, "n": 0.08, "y": -0.16, "b": Vector3(0, 0.905, -0.03),
	"l": Vector2(0.13, 0.17), "r": Vector2(-0.15, -0.20)}
# Zeit, weich = wie es dorthin geht ("" gleichmaessig, "aus" bremst ab, "an" wird schneller, "weich" beides), Stellung (Rest wie WACHT)
const HIEBE := {
	# breiter Hieb: weit von rechts nach links, alle vor mir
	"breit": {"trifft": 0.35, "spur": [0.28, 0.45], "t": [
		[0.0, "", {}],
		[0.16, "aus", {"g": Vector3(-0.42, 1.30, 0.12), "f": Vector3(0.10, 1.26, 0.40), "k": Vector3(-0.55, 0.45, -0.60), "d": -0.62, "n": 0.05, "y": -0.45, "b": Vector3(-0.03, 0.88, -0.07), "l": Vector2(0.14, 0.20)}],
		[0.27, "weich", {"g": Vector3(-0.50, 1.34, -0.06), "f": Vector3(0.06, 1.28, 0.42), "k": Vector3(-0.42, 0.30, -0.85), "d": -0.78, "n": 0.06, "y": -0.52, "b": Vector3(-0.04, 0.86, -0.08), "l": Vector2(0.14, 0.24)}],
		[0.33, "an", {"g": Vector3(-0.42, 1.24, 0.34), "f": Vector3(0.28, 1.20, 0.34), "k": Vector3(-0.85, 0.06, 0.50), "d": -0.25, "n": 0.16, "y": -0.15, "b": Vector3(0.0, 0.82, 0.02), "l": Vector2(0.15, 0.34)}],
		[0.37, "", {"g": Vector3(-0.08, 1.18, 0.54), "f": Vector3(0.44, 1.15, 0.12), "k": Vector3(0.05, -0.02, 1.0), "d": 0.25, "n": 0.20, "y": 0.12, "b": Vector3(0.03, 0.81, 0.06), "l": Vector2(0.16, 0.36)}],
		[0.42, "", {"g": Vector3(0.22, 1.16, 0.46), "f": Vector3(0.48, 1.10, -0.16), "k": Vector3(0.95, -0.05, 0.25), "d": 0.66, "n": 0.20, "y": 0.34, "b": Vector3(0.05, 0.81, 0.08), "l": Vector2(0.16, 0.36)}],
		[0.50, "aus", {"g": Vector3(0.32, 1.18, 0.34), "f": Vector3(0.46, 1.08, -0.30), "k": Vector3(0.72, 0.02, -0.66), "d": 0.86, "n": 0.19, "y": 0.42, "b": Vector3(0.05, 0.81, 0.08), "l": Vector2(0.16, 0.36)}],
		[0.66, "weich", {"g": Vector3(0.32, 1.19, 0.33), "f": Vector3(0.46, 1.06, -0.29), "k": Vector3(0.68, 0.06, -0.72), "d": 0.88, "n": 0.17, "y": 0.42, "b": Vector3(0.05, 0.82, 0.07), "l": Vector2(0.16, 0.36)}],
		[0.84, "weich", {"g": Vector3(0.02, 1.10, 0.40), "f": Vector3(0.38, 1.04, -0.02), "k": Vector3(0.45, 0.55, 0.60), "d": 0.20, "n": 0.13, "y": 0.10, "b": Vector3(0.02, 0.87, 0.01), "l": Vector2(0.14, 0.24)}],
		[1.0, "weich", {}]]},
	# schwerer Hieb von oben: langsam, mit dem ganzen Gewicht auf einen
	"oben": {"trifft": 0.45, "spur": [0.37, 0.53], "t": [
		[0.0, "", {}],
		[0.20, "aus", {"g": Vector3(-0.26, 1.74, 0.14), "f": Vector3(0.20, 1.32, 0.38), "k": Vector3(0.0, 0.80, -0.55), "d": -0.10, "n": -0.10, "y": -0.10, "b": Vector3(0, 0.93, -0.06), "l": Vector2(0.13, 0.14)}],
		[0.35, "weich", {"g": Vector3(-0.24, 1.86, -0.04), "f": Vector3(0.16, 1.38, 0.42), "k": Vector3(0.05, 0.25, -0.97), "d": -0.06, "n": -0.20, "y": -0.08, "b": Vector3(0, 0.94, -0.08), "l": Vector2(0.13, 0.16)}],
		[0.41, "an", {"g": Vector3(-0.20, 1.82, 0.26), "f": Vector3(0.24, 1.28, 0.36), "k": Vector3(0.0, 0.95, 0.20), "d": 0.0, "n": 0.05, "y": 0.0, "b": Vector3(0, 0.87, 0.03), "l": Vector2(0.14, 0.36)}],
		[0.45, "", {"g": Vector3(-0.14, 1.42, 0.60), "f": Vector3(0.38, 1.10, 0.16), "k": Vector3(0.0, 0.35, 0.94), "d": 0.05, "n": 0.28, "y": 0.03, "b": Vector3(0, 0.79, 0.12), "l": Vector2(0.14, 0.44)}],
		[0.51, "", {"g": Vector3(-0.06, 0.94, 0.58), "f": Vector3(0.44, 0.98, -0.06), "k": Vector3(0.03, -0.55, 0.83), "d": 0.08, "n": 0.48, "y": 0.05, "b": Vector3(0, 0.71, 0.14), "l": Vector2(0.14, 0.44)}],
		[0.58, "aus", {"g": Vector3(-0.02, 0.84, 0.54), "f": Vector3(0.46, 1.00, -0.16), "k": Vector3(0.05, -0.62, 0.78), "d": 0.09, "n": 0.55, "y": 0.05, "b": Vector3(0, 0.68, 0.14), "l": Vector2(0.14, 0.44)}],
		[0.76, "weich", {"g": Vector3(-0.02, 0.85, 0.54), "f": Vector3(0.46, 0.99, -0.15), "k": Vector3(0.05, -0.58, 0.81), "d": 0.08, "n": 0.52, "y": 0.05, "b": Vector3(0, 0.69, 0.13), "l": Vector2(0.14, 0.44)}],
		[0.95, "weich", {"g": Vector3(-0.16, 1.00, 0.42), "f": Vector3(0.36, 1.00, 0.02), "k": Vector3(0.06, 0.25, 0.95), "d": -0.10, "n": 0.24, "y": -0.08, "b": Vector3(0, 0.84, 0.03), "l": Vector2(0.13, 0.28)}],
		[1.1, "weich", {}]]},
	# Sturmschnitt: tief ducken, nach vorn schiessen, von rechts unten nach links oben durchziehen
	"sturm": {"trifft": 0.30, "spur": [0.30, 0.49], "t": [
		[0.0, "", {}],
		[0.16, "aus", {"g": Vector3(-0.44, 0.96, -0.10), "f": Vector3(0.10, 1.12, 0.38), "k": Vector3(-0.28, -0.12, -0.95), "d": -0.62, "n": 0.38, "y": -0.42, "b": Vector3(-0.02, 0.76, -0.06), "l": Vector2(0.15, 0.26), "r": Vector2(-0.16, -0.30)}],
		[0.22, "weich", {"g": Vector3(-0.48, 0.96, -0.18), "f": Vector3(0.06, 1.12, 0.48), "k": Vector3(-0.25, -0.10, -0.96), "d": -0.70, "n": 0.48, "y": -0.45, "b": Vector3(-0.02, 0.72, -0.02), "l": Vector2(0.15, 0.32), "r": Vector2(-0.16, -0.38)}],
		[0.32, "weich", {"g": Vector3(-0.50, 0.90, 0.04), "f": Vector3(0.12, 1.08, 0.50), "k": Vector3(-0.60, -0.22, -0.70), "d": -0.55, "n": 0.52, "y": -0.35, "b": Vector3(0.0, 0.71, 0.05), "l": Vector2(0.15, 0.42), "r": Vector2(-0.16, -0.46)}],
		[0.38, "an", {"g": Vector3(-0.28, 0.98, 0.52), "f": Vector3(0.34, 1.02, 0.28), "k": Vector3(-0.55, -0.22, 0.80), "d": -0.10, "n": 0.40, "y": -0.05, "b": Vector3(0.03, 0.74, 0.08), "l": Vector2(0.16, 0.44), "r": Vector2(-0.16, -0.46)}],
		[0.42, "", {"g": Vector3(0.02, 1.28, 0.60), "f": Vector3(0.48, 1.02, 0.02), "k": Vector3(0.35, 0.30, 0.88), "d": 0.35, "n": 0.24, "y": 0.20, "b": Vector3(0.05, 0.79, 0.10), "l": Vector2(0.16, 0.44), "r": Vector2(-0.16, -0.44)}],
		[0.47, "", {"g": Vector3(0.24, 1.56, 0.42), "f": Vector3(0.50, 1.02, -0.22), "k": Vector3(0.72, 0.68, 0.10), "d": 0.68, "n": 0.08, "y": 0.36, "b": Vector3(0.06, 0.82, 0.10), "l": Vector2(0.16, 0.42), "r": Vector2(-0.16, -0.40)}],
		[0.55, "aus", {"g": Vector3(0.28, 1.66, 0.30), "f": Vector3(0.46, 1.02, -0.32), "k": Vector3(0.55, 0.70, -0.45), "d": 0.84, "n": 0.02, "y": 0.42, "b": Vector3(0.06, 0.83, 0.09), "l": Vector2(0.16, 0.40), "r": Vector2(-0.16, -0.36)}],
		[0.70, "weich", {"g": Vector3(0.28, 1.64, 0.30), "f": Vector3(0.46, 1.02, -0.30), "k": Vector3(0.55, 0.70, -0.45), "d": 0.80, "n": 0.03, "y": 0.40, "b": Vector3(0.05, 0.84, 0.07), "l": Vector2(0.16, 0.38), "r": Vector2(-0.16, -0.34)}],
		[0.88, "weich", {"g": Vector3(0.00, 1.24, 0.42), "f": Vector3(0.38, 1.02, -0.02), "k": Vector3(0.35, 0.80, 0.45), "d": 0.18, "n": 0.08, "y": 0.10, "b": Vector3(0.02, 0.88, 0.01), "l": Vector2(0.14, 0.26), "r": Vector2(-0.15, -0.26)}],
		[1.02, "weich", {}]]},
}

var f: Node3D
var sk: Skeleton3D
var grund: Animation
var faust: Animation
var hand := {}              # Seite -> [Handgelenk -> Griffmitte und Achsen in Ruhe]
var schlimm := 0.0


func _initialize() -> void:
	f = Ich.baue()
	root.add_child(f)
	f._zusatz()
	sk = f.find_children("*", "Skeleton3D", true, false)[0]
	grund = f.anim.get_animation("x/schlag1")
	faust = f.anim.get_animation("x/schlag1")
	for s in ["l", "r"]:
		var h := _ruhe("hand_" + s)
		var x: Vector3 = _ruhe("middle_01_" + s).origin - h.origin
		var daumen: Vector3 = (_ruhe("index_01_" + s).origin - _ruhe("pinky_01_" + s).origin).normalized()
		var flaeche := x.cross(daumen).normalized()
		flaeche *= signf(flaeche.dot(_ruhe("thumb_03_" + s).origin - _ruhe("index_01_" + s).origin))
		var z := x.slide(daumen).normalized()
		hand[s] = {"h": h, "achsen": Basis(daumen.cross(z), daumen, z), "griff": x * 0.80 + flaeche * 0.035}
	var lib := AnimationLibrary.new()
	var spuren := {}
	for name: String in HIEBE:
		var h: Dictionary = HIEBE[name]
		var a := Animation.new()
		a.length = h.t[-1][0]
		var spur := {}
		var ort := a.add_track(Animation.TYPE_POSITION_3D)
		a.track_set_path(ort, NodePath("Armature/Skeleton3D:pelvis"))
		var n := roundi(a.length * BILDER)
		schlimm = 0.0
		for i in n + 1:
			var t := a.length * i / n
			_stelle(_wann(h.t, t))
			a.position_track_insert_key(ort, t, sk.get_bone_pose_position(sk.find_bone("pelvis")))
			for b in sk.get_bone_count():
				var k := sk.get_bone_name(b)
				if k in ["root", "Head"] and k == "root":
					continue
				if not spur.has(k):
					spur[k] = a.add_track(Animation.TYPE_ROTATION_3D)
					a.track_set_path(spur[k], NodePath("Armature/Skeleton3D:" + k))
				a.rotation_track_insert_key(spur[k], t, sk.get_bone_pose_rotation(b))
		lib.add_animation("schlag_k_" + name, a)
		spuren[name] = {"netz": _band(h), "von": h.spur[0], "bis": h.spur[1], "trifft": h.trifft}
		print(name, "  %.2f s, Hand neben dem Griff hoechstens %.3f m" % [a.length, schlimm])
	lib.set_meta("spuren", spuren)
	# Haltungen der Arme, wenn ich nicht zuschlage: stehen (rechts haengend), rennen (Klinge nach hinten), Wacht
	var arme := {}
	schlimm = 0.0
	arme.steht = _arm({"g": Vector3(-0.37, 0.87, 0.10), "k": Vector3(-0.12, -0.42, 0.90), "d": 0.0, "n": 0.0, "y": 0.0, "b": Vector3(0, 0.945, -0.043)}, ["r"])
	arme.rennt = _arm({"g": Vector3(-0.47, 0.98, -0.24), "k": Vector3(-0.38, -0.72, -0.58), "d": 0.0, "n": 0.0, "y": 0.0, "b": Vector3(0, 0.945, -0.043)}, ["r"])
	arme.wacht = _arm(WACHT, ["r"])
	print("Haltungen, daneben %.3f m" % schlimm)
	lib.set_meta("arme", arme)
	# wie das Schwert in der rechten Hand liegt
	var h: Dictionary = hand.r
	lib.set_meta("griff", h.h.affine_inverse() * Transform3D(h.achsen, h.h.origin + h.griff))
	print("Gespeichert: ", ResourceSaver.save(lib, ZIEL, ResourceSaver.FLAG_COMPRESS))
	quit()


func _ruhe(k: String) -> Transform3D:
	return sk.get_bone_global_rest(sk.find_bone(k))


func _wann(tasten: Array, t: float) -> Dictionary:
	var i := 1
	while i < tasten.size() - 1 and tasten[i][0] < t:
		i += 1
	var a := WACHT.merged(tasten[i - 1][2], true)
	var b := WACHT.merged(tasten[i][2], true)
	var u: float = clampf((t - tasten[i - 1][0]) / (tasten[i][0] - tasten[i - 1][0]), 0.0, 1.0)
	match tasten[i][1]:
		"aus": u = 1.0 - pow(1.0 - u, 2.2)
		"an": u = pow(u, 1.8)
		"weich": u = smoothstep(0.0, 1.0, u)
	var aus := {}
	for k: String in a:
		if k == "k":
			var v: Vector3 = a.k.normalized()
			aus.k = v.slerp(b.k.normalized(), u)
		elif k == "g":
			# um die Schultern herum, nicht quer durch die Brust
			var m := Vector3(0, 1.40, -0.02)
			var p: Vector3 = a.g - m
			var q: Vector3 = b.g - m
			aus.g = m + p.normalized().slerp(q.normalized(), u) * lerpf(p.length(), q.length(), u)
		else:
			aus[k] = lerp(a[k], b[k], u)
	return aus


func _global(b: int) -> Transform3D:
	var t := Transform3D()
	while b >= 0:
		t = sk.get_bone_pose(b) * t
		b = sk.get_bone_parent(b)
	return t


func _ort(k: String) -> Vector3:
	return _global(sk.find_bone(k)).origin


func _setze(k: String, neu: Basis) -> void:
	var b := sk.find_bone(k)
	sk.set_bone_pose_rotation(b, (_global(sk.get_bone_parent(b)).basis.orthonormalized().inverse() * neu.orthonormalized()).get_rotation_quaternion())


func _dreh(k: String, achse: Vector3, w: float) -> void:
	_setze(k, Basis(achse.normalized(), w) * _global(sk.find_bone(k)).basis.orthonormalized())


func _ziele(k: String, kind: String, wohin: Vector3) -> void:
	var o := _ort(k)
	_setze(k, Basis(Quaternion((_ort(kind) - o).normalized(), (wohin - o).normalized())) * _global(sk.find_bone(k)).basis.orthonormalized())


## Zwei Knochen so beugen, dass das Ende bei ziel ist. Zurueck: wie weit es daneben liegt
func _beuge(k: Array, ziel: Vector3, knick: Vector3) -> float:
	var o := _ort(k[0])
	var l1 := o.distance_to(_ort(k[1]))
	var l2 := _ort(k[1]).distance_to(_ort(k[2]))
	var w := ziel - o
	var d := clampf(w.length(), absf(l1 - l2) + 0.001, l1 + l2 - 0.002)
	var r := w.normalized()
	var quer := knick.slide(r).normalized()
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	_ziele(k[0], k[1], o + r * x + quer * sqrt(maxf(0.0, l1 * l1 - x * x)))
	_ziele(k[1], k[2], o + r * d)
	return w.length() - d


func _stelle(p: Dictionary) -> void:
	for i in sk.get_bone_count():
		sk.set_bone_pose_rotation(i, sk.get_bone_rest(i).basis.get_rotation_quaternion())
	for t in faust.get_track_count():
		var n := str(faust.track_get_path(t).get_concatenated_subnames())
		if faust.track_get_type(t) == Animation.TYPE_ROTATION_3D and ["index", "middle", "ring", "pinky", "thumb"].any(func(x): return n.begins_with(x)):
			sk.set_bone_pose_rotation(sk.find_bone(n), faust.rotation_track_interpolate(t, 0.0))
	var becken := sk.find_bone("pelvis")
	sk.set_bone_pose_position(becken, _global(sk.get_bone_parent(becken)).affine_inverse() * p.b)
	_dreh("pelvis", Vector3.UP, p.y)
	_dreh("pelvis", Vector3.RIGHT, p.n * 0.25)
	for k in ["spine_01", "spine_02", "spine_03"]:
		_dreh(k, Vector3.UP, (p.d - p.y) / 3.0)
		_dreh(k, Basis(Vector3.UP, p.d * 0.5) * Vector3.RIGHT, p.n * 0.75 / 3.0)
	# der Blick bleibt beim Gegner
	_dreh("neck_01", Vector3.UP, -p.d * 0.35)
	_dreh("Head", Vector3.UP, -p.d * 0.45)
	_dreh("Head", Vector3.RIGHT, -p.n * 0.7)
	for s in [["l", 1.0], ["r", -1.0]]:
		if not p.has("l"):
			break
		var ziel := Vector3(p[s[0]].x, _ruhe("foot_" + s[0]).origin.y, p[s[0]].y - 0.06)
		var aussen := Basis(Vector3.UP, s[1] * (0.15 if s[0] == "l" else 0.75) * (1.0 if p[s[0]].y < 0.1 else 0.6))
		_beuge(["thigh_" + s[0], "calf_" + s[0], "foot_" + s[0]], ziel, aussen * Vector3(0, 0.1, 1) + Vector3(0.15 * s[1], 0, 0))
		_setze("foot_" + s[0], aussen * _ruhe("foot_" + s[0]).basis)
	var k: Vector3 = p.k.normalized()
	_hand("r", p.g, k, -1.0)
	if p.has("f"):
		_beuge(["upperarm_l", "lowerarm_l", "hand_l"], p.f, Vector3(0.75, -0.8, -0.35))


## Hand so an den Griff, dass der Daumen zur Klinge zeigt und die Finger quer herum greifen.
func _hand(s: String, griff: Vector3, k: Vector3, seite: float) -> void:
	var h: Dictionary = hand[s]
	var schulter := "clavicle_" + s
	# die Schulter geht ein Stueck mit
	var zu := griff - _ort("upperarm_" + s)
	_dreh(schulter, Vector3.UP.cross(zu) if false else Vector3.UP, clampf(-seite * 0.35 * (zu.z + 0.1) * 2.0, -0.4, 0.4))
	if zu.y > 0.1:
		_dreh(schulter, Vector3.BACK, seite * minf(0.35, zu.y))
	var gelenk := griff
	var arm := ["upperarm_" + s, "lowerarm_" + s, "hand_" + s]
	var lage := Basis()
	var fehlt := 0.0
	for i in 6:
		var r := (griff - _ort("lowerarm_" + s)).normalized() if i else (griff - _ort(arm[0])).normalized()
		var z := r.slide(k)
		z = z.normalized() if z.length() > 0.05 else Vector3.DOWN.slide(k).normalized()
		lage = Basis(k.cross(z), k, z)
		var dreh: Basis = lage * (h.achsen as Basis).inverse()
		gelenk = griff - dreh * h.griff
		fehlt = _beuge(arm, gelenk, Vector3(seite * 0.75, -0.8, -0.25))
	schlimm = maxf(schlimm, fehlt)
	var soll: Basis = lage * (h.achsen as Basis).inverse() * (h.h as Transform3D).basis.orthonormalized()
	# Haelfte der Drehung macht der Unterarm
	var achse := (_ort(arm[2]) - _ort(arm[1])).normalized()
	var ist := _global(sk.find_bone(arm[2])).basis.orthonormalized()
	var q := Quaternion((soll * ist.inverse()).orthonormalized())
	var um := 2.0 * atan2(Vector3(q.x, q.y, q.z).dot(achse), q.w)
	_dreh(arm[1], achse, wrapf(um, -PI, PI) * 0.55)
	_setze(arm[2], soll)


func _arm(p: Dictionary, seiten: Array) -> Dictionary:
	_stelle(p)
	var aus := {}
	for b in sk.get_bone_count():
		var n := sk.get_bone_name(b)
		if seiten.any(func(s): return n.ends_with("_" + s)) and not ["thigh", "calf", "foot", "ball"].any(func(x): return n.begins_with(x)):
			aus[n] = sk.get_bone_pose_rotation(b)
	return aus


## Die Flaeche, die die Klinge ueberstreicht (im Skelett). UV: x = Zeit 0..1, y = 0 am Griff, 1 an der Spitze
func _band(h: Dictionary) -> ArrayMesh:
	var n := 40
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in n + 1:
		var p := _wann(h.t, lerpf(h.spur[0], h.spur[1], float(i) / n))
		for j in 4:
			v.append(p.g + p.k.normalized() * lerpf(0.30, LAENGE[1], j / 3.0))
			uv.append(Vector2(float(i) / n, j / 3.0))
			if i > 0 and j > 0:
				var e := i * 4 + j
				idx.append_array([e, e - 1, e - 4, e - 1, e - 5, e - 4])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
