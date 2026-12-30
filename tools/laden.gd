extends SceneTree
## Pruefung: weit weg werden die Zellen entfernt, zurueck im Nebenfaden neu gebaut.

var leer := 0        # so viele Bilder lang nichts mehr zu bauen
var spiel: Node
var bild := 0
var los := 0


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
	# echte Zeit: der Nebenfaden baut unabhaengig von den Bildern
	if bild == 21:
		los = Time.get_ticks_msec()
	leer = leer + 1 if spiel.stadt._auftraege.is_empty() else 0
	if bild > 21 and (leer > 20 or Time.get_ticks_msec() - los > 40000):
		print("zurueck: ", spiel.stadt._zellen.size(), " Zellen nach ", (Time.get_ticks_msec() - los) / 1000.0, " s")
		return true
	return false
