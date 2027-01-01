extends SkeletonModifier3D
## Haltung im Riesenanzug (figuren/riese.gd): Faeuste geballt, Arme weiter vom Koerper weg, damit nichts durch die Platten geht.
## Laeuft vor figuren/wucht.gd (die oeffnet die rechte Hand zum Packen und fuehrt die Arme).

const ABSTAND := 0.30            # so weit stehen die Oberarme ab (Bogenmass)

var wie := 0.0                   # 0..1, waechst mit dem Anzug
var _finger := {}
var _arm := {}


func beginne(sk: Skeleton3D) -> void:
	name = "RieseHaltung"
	sk.add_child(self)
	active = false
	for s in ["l", "r"]:
		var t := func(n: String) -> Transform3D: return sk.get_bone_global_rest(sk.find_bone(n + "_" + s))
		var lang: Vector3 = (t.call("middle_01").origin - t.call("hand").origin).normalized()
		var quer: Vector3 = (t.call("pinky_01").origin - t.call("index_01").origin).normalized()
		var flaeche := lang.cross(quer).normalized()
		flaeche *= signf(flaeche.dot(t.call("thumb_03").origin - t.call("index_01").origin))
		var achse := lang.cross(flaeche)
		for f: String in ["index", "middle", "ring", "pinky", "thumb"]:
			for i in 3:
				var b := sk.find_bone("%s_0%d_%s" % [f, i + 1, s])
				var a: Vector3 = sk.get_bone_global_rest(b).basis.orthonormalized().inverse() * achse
				_finger[b] = sk.get_bone_rest(b).basis.get_rotation_quaternion() * Quaternion(a.normalized(), [0.25, 0.35, 0.5][i] if f == "thumb" else [1.15, 1.45, 1.0][i])
		_arm[s] = [sk.find_bone("upperarm_" + s), sk.find_bone("lowerarm_" + s)]


func _process_modification_with_delta(_dt: float) -> void:
	var sk := get_skeleton()
	for b: int in _finger:
		sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b).slerp(_finger[b], wie))
	# der Rumpf gibt vor, wo aussen ist
	var rumpf := sk.get_bone_global_pose(sk.find_bone("spine_03"))
	for s: String in _arm:
		var o: int = _arm[s][0]
		var p := sk.get_bone_global_pose(o)
		var r := (sk.get_bone_global_pose(_arm[s][1]).origin - p.origin).normalized()
		var aussen := (p.origin - rumpf.origin).slide(r)
		if aussen.length() < 0.02:
			continue
		# haengt er, geht er nach aussen; ausgestreckt bleibt er, wie er ist
		var dreh := ABSTAND * wie * clampf(aussen.normalized().dot((p.origin - rumpf.origin).normalized()), 0.0, 1.0)
		var neu := Basis(r.cross(aussen).normalized(), dreh) * p.basis.orthonormalized()
		var eltern := sk.get_bone_global_pose(sk.get_bone_parent(o)).basis.orthonormalized()
		sk.set_bone_pose_rotation(o, (eltern.inverse() * neu).get_rotation_quaternion())
