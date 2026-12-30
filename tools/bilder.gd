extends SceneTree
## Bilder zum Ansehen: OUT=ordner xvfb-run godot --rendering-method mobile -s tools/bilder.gd

var spiel: Node
var bild := 0
# [Ort, Blickrichtung, Neigung]
var stellen := [
	[Vector3(-52.2, 0.15, 47.0), PI, 0.2],
	[Vector3(-52.2, 0.15, 47.0), PI, -0.6],
	[Vector3(0.0, 0.0, 40.0), PI, 0.05],
	[Vector3(-62.0, 0.0, 62.0), PI * 0.75, 0.0],
	[Vector3(-40.0, 0.15, -51.0), PI * 0.5, 0.35],
	[Vector3(-60.0, 0.0, 22.0), PI * 0.5, 0.05],
	[Vector3(-52.0, 170.0, 62.0), PI * 0.75, 0.9],
	[Vector3(-52.2, 0.15, -20.0), PI, -0.05],
	[Vector3(-33.0, 7.6, -57.0), PI * 0.5, 0.25],
	[Vector3(-178.0, 0.15, 30.0), -PI * 0.65, 0.15],
	[Vector3(-190.0, 0.15, 10.0), PI, 0.55],
	[Vector3(334.0, -3.3, 20.0), PI, 0.05],
	[Vector3(-342.0, 0.1, 62.0), PI * 0.5, -0.15],
	[Vector3(-402.0, 0.1, 38.0), -PI * 0.5, -0.1],
	[Vector3(-425.0, 0.1, 40.0), PI, -0.1],
	[Vector3(-400.0, 30.0, 120.0), -PI * 0.6, 0.3],
	[Vector3(328.0, 0.2, 30.0), 0.2, 0.15],
	[Vector3(360.0, 60.0, -250.0), 0.0, 0.35],
]


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)


func _process(_d: float) -> bool:
	var i := bild / 40
	var t := bild % 40
	bild += 1
	if i >= stellen.size():
		return true
	if t == 0:
		spiel.spieler.position = stellen[i][0]
		spiel.spieler.velocity = Vector3.ZERO
		spiel.spieler.blick = stellen[i][1]
		spiel.spieler.reset_physics_interpolation()
		spiel.kamera.gier = stellen[i][1]
		spiel.kamera.neigung = stellen[i][2]
		spiel.kamera._neu = true
	if t == 39:
		root.get_texture().get_image().save_png(OS.get_environment("OUT") + "/bild%d.png" % i)
		print("Bild %d: Dreiecke %d  Aufrufe %d" % [i, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	return false
