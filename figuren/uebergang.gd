extends SkeletonModifier3D
## Weicher Uebergang vom letzten Bild einer Einzelbewegung (Schlag) in das naechste Bild.

const DAUER := 0.2

var _alt: Array[Quaternion] = []
var _ort := Vector3.ZERO
var _rest := 0.0
var _becken := -1


func beginne() -> void:
	var sk := get_skeleton()
	_becken = sk.find_bone("pelvis")
	_alt.clear()
	for i in sk.get_bone_count():
		_alt.append(sk.get_bone_pose_rotation(i))
	_ort = sk.get_bone_pose_position(_becken)
	_rest = DAUER
	active = true


func _process_modification_with_delta(delta: float) -> void:
	_rest -= delta
	if _rest <= 0.0:
		active = false
		return
	var u := smoothstep(0.0, 1.0, _rest / DAUER)
	var sk := get_skeleton()
	for i in _alt.size():
		sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(_alt[i], u))
	sk.set_bone_pose_position(_becken, sk.get_bone_pose_position(_becken).lerp(_ort, u))
