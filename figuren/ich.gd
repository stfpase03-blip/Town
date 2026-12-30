extends RefCounted
## Die eigene Figur (Aufgabe 4): modelle/figuren/ich.glb, gebaut mit tools/figur/bauen.py.


static func lade() -> Node3D:
	var m: Node3D = (load("res://modelle/figuren/ich.glb") as PackedScene).instantiate()
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		if mi.name == "Haare" or mi.name == "Schuhe":
			# ohne Glanzlicht: sonst leuchten Haarspitzen weiss und die Schuhe grau
			for i in mi.mesh.get_surface_count():
				var mat: BaseMaterial3D = mi.mesh.surface_get_material(i).duplicate()
				mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
				mat.metallic = 0.0
				mi.set_surface_override_material(i, mat)
	return m
