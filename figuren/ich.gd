extends RefCounted
## Die eigene Figur (Aufgabe 4): die Spielfigur mit ihrer Kleidung, dazu Schminke, Locken und
## das Geraet am Ruecken (tools/figur/bauen.py -> modelle/figuren/kopf.glb und kopf_haut.jpg).

const Figur := preload("res://figuren/figur.gd")
const ICH := {"frau": false, "haar": "", "haarfarbe": "#2a1a10", "bart": false,
	"hemd": "#6e1426", "hose": "#17171a", "schuhe": "#eeece8", "kurz": true, "groesse": 0.94}


static func baue() -> Node3D:
	var f: Node3D = Figur.baue(ICH)
	var sk: Skeleton3D = f.find_children("*", "Skeleton3D", true, false)[0]
	for mi in f.find_children("*", "MeshInstance3D", true, false):
		var mat: Material = mi.get_surface_override_material(0)
		if mat is ShaderMaterial:
			mat.set_shader_parameter("haut", load("res://modelle/figuren/kopf_haut.jpg"))
	var kopf: Node3D = (load("res://modelle/figuren/kopf.glb") as PackedScene).instantiate()
	for mi in kopf.find_children("*", "MeshInstance3D", true, false):
		mi.get_parent().remove_child(mi)
		mi.owner = null
		sk.add_child(mi)
		mi.skeleton = NodePath("..")
		if mi.name == "Haare":
			# ohne Glanzlicht, sonst leuchten die Spitzen weiss
			var haar: BaseMaterial3D = mi.mesh.surface_get_material(0).duplicate()
			haar.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			mi.set_surface_override_material(0, haar)
	kopf.free()
	return f
