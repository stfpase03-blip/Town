extends SceneTree
## Die Figur im Spiel (Licht und Stadt wie beim Spielen): OUT=ordner xvfb-run godot --rendering-method mobile -s tools/figur_spiel.gd
## ALT=1 zeigt die bisherige Spielfigur zum Vergleich.

const Ich := preload("res://figuren/ich.gd")
# [Name, Winkel um die Figur (0 = von vorne), Hoehe des Blicks, Abstand]
var bilder := [["vorne", 0.0, 0.88, 3.2], ["seite", PI * 0.5, 0.88, 3.2], ["hinten", PI, 0.88, 3.2], ["gesicht", 0.1, 1.55, 0.95]]
var spiel: Node
var cam: Camera3D
var takt := 0


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)


func _process(_d: float) -> bool:
	if takt == 30:
		var sp: Node3D = spiel.spieler
		if OS.get_environment("ALT") == "":
			var alt: Node3D = sp.figur
			var neu := Ich.lade()
			alt.get_parent().add_child(neu)
			neu.transform = alt.transform

			alt.visible = false
			Ich.ruhig(neu)
		for c in spiel.find_children("*", "CanvasLayer", true, false):
			c.visible = false
		cam = Camera3D.new()
		root.add_child(cam)
		cam.fov = 35.0
		cam.current = true
	if takt < 40:
		takt += 1
		return false
	var i := (takt - 40) / 12
	var t := (takt - 40) % 12
	takt += 1
	if i >= bilder.size():
		return true
	var b: Array = bilder[i]
	var f: Node3D = spiel.spieler.figur
	var vorn := f.global_transform.basis.z.normalized()
	var ziel := f.global_position + Vector3(0, b[2], 0)
	cam.current = true
	cam.position = ziel + vorn.rotated(Vector3.UP, b[1]) * float(b[3]) + Vector3(0, 0.12 * float(b[3]), 0)
	cam.look_at(ziel)
	if t == 11:
		root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("OUT"), b[0]])
	return false
