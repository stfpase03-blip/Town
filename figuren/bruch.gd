extends SkeletonModifier3D
## Gebrochene Knochen bei Lebenden: der Arm haengt schlaff herunter und knickt falsch, das Schienbein steht schief.
## Laeuft nach der Animation, nur bei Verletzten. "brueche": arm_l, arm_r, bein_l, bein_r

var brueche := {}
var aufrecht := true               # steht oder geht (sonst nur der Knick)
var haelt := true                  # die gesunde Hand haelt den kaputten Arm
var zeit := 0.0


func _process_modification_with_delta(delta: float) -> void:
	zeit += delta
	var sk := get_skeleton()
	for s: String in ["l", "r"]:
		var x := 1.0 if s == "l" else -1.0
		if brueche.has("arm_" + s):
			if aufrecht:
				var w := sin(zeit * 4.3) * 0.1
				_ziele(sk, "upperarm_" + s, "lowerarm_" + s, Vector3(x * 0.16, -1.0, 0.04 + w * 0.5))
				_ziele(sk, "lowerarm_" + s, "hand_" + s, Vector3(x * 0.55, -0.8, -0.25 + w))
				var a := "r" if s == "l" else "l"
				if haelt and not brueche.has("arm_" + a):
					_ziele(sk, "upperarm_" + a, "lowerarm_" + a, Vector3(-x * 0.22, -0.85, 0.5))
					_ziele(sk, "lowerarm_" + a, "hand_" + a, Vector3(x * 0.88, 0.12, 0.42))
			else:
				_dreh(sk, "lowerarm_" + s, Vector3.BACK, x * 0.8)
		if brueche.has("bein_" + s):
			_dreh(sk, "calf_" + s, Vector3.BACK, x * (0.3 if aufrecht else 0.6))
			_dreh(sk, "foot_" + s, Vector3.UP, x * 0.7)


func _ziele(sk: Skeleton3D, name: String, kind: String, hin: Vector3) -> void:
	var b := sk.find_bone(name)
	var t := sk.get_bone_global_pose(b)
	var ist := (sk.get_bone_global_pose(sk.find_bone(kind)).origin - t.origin).normalized()
	_setze(sk, b, Basis(Quaternion(ist, hin.normalized())) * t.basis.orthonormalized())


## achse im Koerper des Unterschenkels bzw. Unterarms (Achsen wie im Stand)
func _dreh(sk: Skeleton3D, name: String, achse: Vector3, winkel: float) -> void:
	var b := sk.find_bone(name)
	var t := sk.get_bone_global_pose(b).basis.orthonormalized()
	var ruhe := sk.get_bone_global_rest(b).basis.orthonormalized()
	_setze(sk, b, t * ruhe.inverse() * Basis(achse, winkel) * ruhe)


func _setze(sk: Skeleton3D, b: int, neu: Basis) -> void:
	var eltern := sk.get_bone_global_pose(sk.get_bone_parent(b)).basis.orthonormalized()
	sk.set_bone_pose_rotation(b, (eltern.inverse() * neu).get_rotation_quaternion())
