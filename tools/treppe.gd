extends SceneTree
## Pruefung: Kommt die Figur zu Fuss die Bahnhofstreppe hoch auf den Bahnsteig?

var spiel: Node
var bild := 0


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)


func _process(_d: float) -> bool:
	bild += 1
	var s = spiel.spieler
	if bild == 5:
		# unten vor der Treppe, Blick nach +x
		s.position = Vector3(-37.0, 0.2, -62.0 + 8.6)
		s.velocity = Vector3.ZERO
		spiel.kamera.gier = PI * 0.5
		spiel.kamera._neu = true
	if bild > 10:
		spiel.steuerung.stick = Vector2(0, -1)
		spiel.kamera.gier = PI * 0.5
	if bild % 30 == 0:
		print("Ort ", s.position)
	if s.position.y > 7.3 and s.position.x > -20.0:
		print("Treppe: geht, oben bei ", s.position)
		return true
	if bild > 600:
		print("Treppe: GEHT NICHT, ", s.position)
		return true
	return false
