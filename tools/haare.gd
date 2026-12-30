extends SceneTree
## Pruefung: wippen die Haare? Rennt und springt, zeigt den Kopf von der Seite und den groessten Ausschlag.
## OUT=ordner xvfb-run godot --fixed-fps 60 --rendering-method mobile -s tools/haare.gd

var spiel: Node
var cam: Camera3D
var takt := 0
const BILDER := {30: "steht", 100: "rennt", 126: "springt", 140: "faellt", 148: "landet", 200: "haelt"}


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)


func _process(_d: float) -> bool:
	takt += 1
	var nah := false
	for b in BILDER:
		nah = nah or (takt > b - 4 and takt <= b)
	RenderingServer.render_loop_enabled = takt < 3 or nah     # braucht --fixed-fps 60
	if takt == 3:
		cam = Camera3D.new()
		root.add_child(cam)
		cam.fov = 30.0
	var sp: Node3D = spiel.spieler
	spiel.steuerung.stick = Vector2(0, -1) if takt > 40 and takt < 185 else Vector2.ZERO
	if takt == 118:
		spiel.steuerung.gehalten["sprung"] = true
	if takt == 122:
		spiel.steuerung.gehalten.clear()
	if cam:
		cam.current = true
		var ziel: Vector3 = sp.get_global_transform_interpolated().origin + Vector3(0, 1.45, 0)
		cam.global_position = ziel + sp.figur.global_basis.x * 1.5 + sp.figur.global_basis.z * 0.5
		cam.look_at(ziel)
	if BILDER.has(takt):
		var f: Node = sp.figur.find_children("*", "", false, false).filter(func(k): return k.get("STEIF") != null)[0]
		print(BILDER[takt], "  Haare: ", (f._aus as Vector3).length() * 100.0, " cm ", f._aus)
		if DisplayServer.get_name() != "headless":
			root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("OUT"), BILDER[takt]])
	return takt > 205
