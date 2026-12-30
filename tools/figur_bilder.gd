extends SceneTree
## Studio-Bilder der eigenen Figur: OUT=ordner xvfb-run godot --rendering-method mobile -s tools/figur_bilder.gd

const Posen := preload("res://figuren/posen.gd")
const Ich := preload("res://figuren/ich.gd")
# [Name, Groesse, Winkel der Kamera (0 = von vorne), Blickziel, Abstand, Oeffnung]
var bilder := [
	["vorne", Vector2i(900, 1400), 0.0, Vector3(0, 0.88, 0), 4.3, 25.0],
	["seite", Vector2i(900, 1400), PI * 0.5, Vector3(0, 0.88, 0), 4.3, 25.0],
	["hinten", Vector2i(900, 1400), PI, Vector3(0, 0.88, 0), 4.3, 25.0],
	["gesicht", Vector2i(1200, 1400), 0.06, Vector3(0, 1.575, 0.02), 1.05, 21.0],
	["geraet", Vector2i(1000, 1000), PI - 0.45, Vector3(0, 1.28, -0.1), 1.15, 27.0],
	["schraeg", Vector2i(900, 1400), 0.6, Vector3(0, 0.88, 0), 4.3, 25.0],
]
var cam: Camera3D
var figur: Node3D
var takt := 0


func _initialize() -> void:
	var welt := Node3D.new()
	root.add_child(welt)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.34, 0.35, 0.37)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	var himmel := Sky.new()
	var pm := ProceduralSkyMaterial.new()
	pm.sky_top_color = Color(0.75, 0.78, 0.84)
	pm.sky_horizon_color = Color(0.62, 0.62, 0.62)
	pm.ground_horizon_color = Color(0.45, 0.43, 0.41)
	pm.ground_bottom_color = Color(0.22, 0.21, 0.2)
	himmel.sky_material = pm
	env.sky = himmel
	env.ambient_light_energy = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	welt.add_child(we)
	for l in [[Vector3(-0.75, 0.6, 0), 1.25, Color(1.0, 0.95, 0.88), true], [Vector3(-0.3, -1.1, 0), 0.35, Color(0.8, 0.86, 1.0), false], [Vector3(-0.5, 3.4, 0), 0.8, Color(1.0, 0.96, 0.92), false]]:
		var d := DirectionalLight3D.new()
		d.rotation = l[0]
		d.light_energy = l[1]
		d.light_color = l[2]
		d.shadow_enabled = l[3]
		d.directional_shadow_max_distance = 8.0
		d.shadow_blur = 1.5
		welt.add_child(d)
	var boden := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(30, 30)
	boden.mesh = pl
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.36, 0.36, 0.37)
	bm.roughness = 1.0
	boden.material_override = bm
	welt.add_child(boden)
	figur = Ich.lade()
	welt.add_child(figur)
	cam = Camera3D.new()
	welt.add_child(cam)
	cam.current = true
	root.msaa_3d = Viewport.MSAA_4X


## Ruhige, gerade Haltung: Ruhelage mit haengenden Armen.
func ruhig(m: Node3D) -> void:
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


func _process(_d: float) -> bool:
	if takt == 0:
		ruhig(figur)
	var i := takt / 6
	var t := takt % 6
	takt += 1
	if i >= bilder.size():
		return true
	var b: Array = bilder[i]
	var nur := OS.get_environment("NUR")
	if nur != "" and not nur.split(",").has(b[0]):
		takt += 6 - 1
		return false
	if t == 0:
		root.size = b[1]
		cam.fov = b[5]
		var ziel: Vector3 = b[3]
		var w: float = b[2]
		cam.position = ziel + Vector3(sin(w), 0.0, cos(w)) * float(b[4]) + Vector3(0, 0.03 * float(b[4]), 0)
		cam.look_at(ziel)
	if t == 5:
		root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("OUT"), b[0]])
	return false
