extends SceneTree
## Malt die Bilder fuer die Karten an der Werkbank (ui/werkbank.gd): meine Figur mit Greifarmen und im Anzug.
## xvfb-run godot --rendering-method mobile --resolution 640x720 --fixed-fps 60 -s tools/werkbank_bilder.gd

var spiel: Node3D
var b := 0


func _initialize() -> void:
	# beim allerersten Mal gibt es die Bilder noch nicht
	for t in ["arme", "anzug", "riese"]:
		if not ResourceLoader.exists("res://ui/bilder/teil_%s.png" % t):
			Image.create(4, 4, false, Image.FORMAT_RGBA8).save_png("res://ui/bilder/teil_%s.png" % t)
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)
	RenderingServer.render_loop_enabled = false      # gezeichnet wird nur kurz vor dem Bild (geht nur mit --fixed-fps)


func _process(_d: float) -> bool:
	b += 1
	if b == 20:
		spiel.geraet.umschalten()
	if b == 110:
		spiel.geraet.waehle("anzug")
	if b == 280:
		spiel.geraet.waehle("riese")
	for t in [[90, "arme"], [260, "anzug"], [560, "riese"]]:
		if b == t[0]:
			_allein(true)
			RenderingServer.render_loop_enabled = true
		if b == t[0] + 8:
			var i := root.get_texture().get_image()
			i.convert(Image.FORMAT_RGBA8)
			i = i.get_region(i.get_used_rect())
			i.resize(roundi(i.get_width() * 300.0 / i.get_height()), 300, Image.INTERPOLATE_LANCZOS)
			i.save_png("res://ui/bilder/teil_%s.png" % t[1])
			print(t[1], i.get_size())
			_allein(false)
			RenderingServer.render_loop_enabled = false
	return b > 570


func _allein(ja: bool) -> void:
	for k in spiel.get_children():
		if k is Node3D and k not in [spiel.spieler, spiel.arme, spiel.himmel] or k is CanvasLayer:
			k.visible = not ja
	root.transparent_bg = true
	spiel.himmel.umwelt.background_mode = Environment.BG_COLOR if ja else Environment.BG_SKY
	spiel.himmel.umwelt.background_color = Color(0, 0, 0, 0)
	spiel.himmel.umwelt.fog_enabled = not ja
	if ja:
		var k := Camera3D.new()
		var p: Vector3 = spiel.spieler.global_position
		spiel.add_child(k)
		k.fov = 30.0
		k.far = 12.0          # keine Schiffe am Horizont
		var w: float = spiel.spieler.blick + (-0.55 if spiel.geraet.teil != "arme" else 0.5)
		var g: float = spiel.geraet.gross()
		k.global_position = p + Vector3(sin(w) * 6.2, 1.5, cos(w) * 6.2) * g
		k.look_at(p + Vector3.UP * 1.2 * g)
		k.make_current()
