extends RefCounted
## Die eigene Figur (Aufgabe 4): die Spielfigur mit ihrer Kleidung, dazu sein eigener Kopf,
## Turnschuhe und das Geraet am Ruecken (tools/figur/bauen.py -> modelle/figuren/kopf.glb).

const Figur := preload("res://figuren/figur.gd")
const ICH := {"frau": false, "haar": "", "haarfarbe": "#2a1a10", "bart": false,
	"hemd": "#6e1426", "hose": "#17171a", "schuhe": "#eeece8", "kurz": true, "groesse": 1.06}
const WEITER := {"upperarm_": 0.045, "thigh_": 0.018}   # Meter
const KOPF := 0.95


## Fertig, mit Muskeln.
static func baue() -> Node3D:
	var f := roh()
	var sk: Skeleton3D = f.find_children("*", "Skeleton3D", true, false)[0]
	for mi in sk.find_children("*", "MeshInstance3D", true, false):
		if mi.visible and mi.name in ["SuperHero_Male", "Kopf", "Geraet", "Einfassung", "Schuhe"]:
			_kraeftig(mi)
	# breitere Schultern und Huefte: die Gelenke ruecken nach aussen (keine Bewegung verschiebt sie)
	for k in WEITER:
		for s in ["l", "r"]:
			var i := sk.find_bone(k + s)
			sk.set_bone_pose_position(i, sk.get_bone_rest(i).origin * (1.0 + WEITER[k] / sk.get_bone_rest(i).origin.length()))
	sk.set_bone_pose_scale(sk.find_bone("Head"), Vector3.ONE * KOPF)
	return f


## Ohne Muskeln, wie frueher (daraus rechnet tools/figur/muskeln.gd).
static func roh() -> Node3D:
	var f: Node3D = Figur.baue(ICH)
	var sk: Skeleton3D = f.find_children("*", "Skeleton3D", true, false)[0]
	for mi in f.find_children("*", "MeshInstance3D", true, false):
		var mat: Material = mi.get_surface_override_material(0)
		if mat is ShaderMaterial:
			# eigener Shader: Kleidung mit geraden Raendern
			mat.shader = load("res://shader/ich.gdshader")
			mat.set_shader_parameter("hautton", Color.html("#dab6cc"))   # wie der Hals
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


const NETZE := "res://modelle/figuren/ich_netz.res"      # Muskeln: aus tools/figur/muskeln.gd
static var _netze := {}


## Tauscht das Netz gegen das mit den Muskeln. Beim Koerper steht die alte Ruhelage in CUSTOM0
## (daran schneidet der Shader die Kleidung), in COLOR die Furchen zwischen den Muskeln.
static func _kraeftig(mi: MeshInstance3D) -> void:
	var name := String(mi.name)
	if not _netze.has(name):
		var alle: Dictionary = (load(NETZE) as Resource).get_meta("netze")
		var m := ArrayMesh.new()
		for i in alle[name].size():
			var a: Array = alle[name][i]
			var art := 0
			if a[Mesh.ARRAY_CUSTOM0] != null:
				art = Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
			art |= (mi.mesh as ArrayMesh).surface_get_format(i) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, art)
			m.surface_set_material(i, mi.mesh.surface_get_material(i))
		_netze[name] = m
	mi.mesh = _netze[name]
