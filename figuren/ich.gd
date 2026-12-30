extends RefCounted
## Die eigene Figur (Aufgabe 4): modelle/figuren/held.glb, gebaut mit tools/figur/bauen.py.

const Posen := preload("res://figuren/posen.gd")


static func lade() -> Node3D:
	var m: Node3D = (load("res://modelle/figuren/held.glb") as PackedScene).instantiate()
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		if mi.name == "Haare" or mi.name == "Schuhe":
			# ohne Glanzlicht: sonst leuchten Haarspitzen weiss und die Schuhe grau
			for i in mi.mesh.get_surface_count():
				var mat: BaseMaterial3D = mi.mesh.surface_get_material(i).duplicate()
				mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
				mat.metallic = 0.0
				mi.set_surface_override_material(i, mat)
	return m


## Ruhige, gerade Haltung: Ruhelage mit haengenden Armen.
static func ruhig(m: Node3D) -> void:
	var anim: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
	anim.active = false
	var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
	sk.reset_bone_poses()
	var basis := Basis()
	var k: Node = sk
	while k != m and k is Node3D:
		basis = (k as Node3D).transform.basis * basis
		k = k.get_parent()
	var zu := basis.orthonormalized().inverse()
	for s in [["l", 1.0], ["r", -1.0]]:
		var o := sk.get_bone_global_pose(sk.find_bone("upperarm_" + s[0])).origin
		var h := sk.get_bone_global_pose(sk.find_bone("hand_" + s[0])).origin
		var lang := o.distance_to(h)
		var ziel: Vector3 = o + (zu * Vector3(0.17 * s[1], -1.0, 0.04)).normalized() * lang * 0.995
		Posen._greife(sk, "upperarm_" + s[0], "lowerarm_" + s[0], "hand_" + s[0], ziel, zu * Vector3(0.5 * s[1], -0.1, -1.0))
		# Handflaeche zum Bein
		var hb := sk.find_bone("lowerarm_" + s[0])
		var p := sk.get_bone_global_pose(hb)
		var achse: Vector3 = (sk.get_bone_global_pose(sk.find_bone("hand_" + s[0])).origin - p.origin).normalized()
		var eltern := sk.get_bone_global_pose(sk.get_bone_parent(hb)).basis.orthonormalized()
		var neu := Basis(achse, 0.25 * float(s[1])) * p.basis.orthonormalized()
		sk.set_bone_pose_rotation(hb, (eltern.inverse() * neu).get_rotation_quaternion())
		for f in ["index", "middle", "ring", "pinky"]:
			for n in ["_01_", "_02_", "_03_"]:
				var b := sk.find_bone(f + n + s[0])
				sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b) * Quaternion(Vector3.RIGHT, 0.22))
