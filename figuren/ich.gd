extends RefCounted
## Die eigene Figur (Aufgabe 4): die Spielfigur mit ihrer Kleidung, dazu sein eigener Kopf,
## Turnschuhe und das Geraet am Ruecken (tools/figur/bauen.py -> modelle/figuren/kopf.glb).

const Figur := preload("res://figuren/figur.gd")
const ICH := {"frau": false, "haar": "", "haarfarbe": "#2a1a10", "bart": false,
	"hemd": "#6e1426", "hose": "#17171a", "schuhe": "#eeece8", "kurz": true, "groesse": 0.94}


static func baue() -> Node3D:
	var f: Node3D = Figur.baue(ICH)
	var sk: Skeleton3D = f.find_children("*", "Skeleton3D", true, false)[0]
	for mi in f.find_children("*", "MeshInstance3D", true, false):
		var mat: Material = mi.get_surface_override_material(0)
		if mat is ShaderMaterial:
			# eigener Shader: Kleidung mit geraden Raendern
			mat.shader = load("res://shader/ich.gdshader")
			mat.set_shader_parameter("hautton", Color.html("#dab6cc"))   # wie der Hals
			mi.mesh = _mit_ruhelage(mi.mesh)
		else:
			mi.visible = false   # alte Augen und Brauen
	var kopf: Node3D = (load("res://modelle/figuren/kopf.glb") as PackedScene).instantiate()
	for mi in kopf.find_children("*", "MeshInstance3D", true, false):
		mi.get_parent().remove_child(mi)
		mi.owner = null
		sk.add_child(mi)
		mi.skeleton = NodePath("..")
		if mi.name == "Kopf":
			# matt, und die Haare schwingen mit
			var haar := ShaderMaterial.new()
			haar.shader = load("res://shader/haar.gdshader")
			haar.set_shader_parameter("bild", (mi.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture)
			mi.set_surface_override_material(0, haar)
			var feder := preload("res://figuren/haar.gd").new()
			feder.material = haar
			feder.kopf = sk
			f.add_child(feder)
	kopf.free()
	return f


static var _netz: ArrayMesh


## Gibt jedem Eckpunkt seinen Ort in Ruhehaltung mit (CUSTOM0), daran schneidet der Shader die Kleidung.
static func _mit_ruhelage(alt: Mesh) -> ArrayMesh:
	if _netz == null:
		_netz = ArrayMesh.new()
		for i in alt.get_surface_count():
			var a := alt.surface_get_arrays(i)
			var ort := PackedFloat32Array()
			for p: Vector3 in a[Mesh.ARRAY_VERTEX]:
				ort.append_array([p.x, p.y, p.z])
			a[Mesh.ARRAY_CUSTOM0] = ort
			var art: int = Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
			art |= (alt as ArrayMesh).surface_get_format(i) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
			_netz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, art)
			_netz.surface_set_material(i, alt.surface_get_material(i))
	return _netz
