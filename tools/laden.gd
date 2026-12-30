extends SceneTree
## Pruefung: weit weg werden die Zellen entfernt, zurueck im Nebenfaden neu gebaut.

var spiel: Node
var bild := 0


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)


func _process(_d: float) -> bool:
	bild += 1
	if bild == 10:
		print("am Start: ", spiel.stadt._zellen.size(), " Zellen")
		spiel.spieler.position = Vector3(2000, 0, 0)
	if bild == 20:
		print("weit weg: ", spiel.stadt._zellen.size())
		spiel.spieler.position = Vector3(-52, 0.2, 47)
	if bild == 600:
		print("zurueck: ", spiel.stadt._zellen.size())
		return true
	return false
