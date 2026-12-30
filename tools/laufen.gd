extends SceneTree
## Pruefung: laeuft ein Stueck durch die Stadt (ueber Bordsteine, in die Gasse, gegen die Sperre).

var spiel: Node
var bild := 0
var weg := [[PI, 240], [PI * 0.5, 120], [0.0, 200], [-PI * 0.5, 1400]]
var teil := 0
var seit := 0


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)


func _process(_d: float) -> bool:
	bild += 1
	seit += 1
	if bild < 30:
		return false
	var w: float = weg[teil][0]
	var k: Camera3D = spiel.kamera
	k.gier = w
	spiel.steuerung.stick = Vector2(0, -1)
	if seit >= weg[teil][1]:
		print("Teil ", teil, ": Ort ", spiel.spieler.position, "  Tempo %.1f" % spiel.spieler.tempo_jetzt)
		teil += 1
		seit = 0
	return teil >= weg.size()
