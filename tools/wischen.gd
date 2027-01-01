extends SceneTree
## Pruefung: geht Wischen auch, wenn vorher ein Loslassen verloren ging?

var spiel: Node
var bild := 0
var vorher := 0.0
var schlaege := 0


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)


func _tipp(finger: int, ort: Vector2, an: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = ort
	e.pressed = an
	spiel.steuerung._input(e)


func _zieh(finger: int, weg: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = finger
	e.relative = weg
	spiel.steuerung._input(e)


func _process(_d: float) -> bool:
	bild += 1
	var g: Vector2 = spiel.steuerung.size if spiel.steuerung else Vector2.ZERO
	var mitte := Vector2(g.x * 0.65, g.y * 0.4)
	if bild == 10:
		_tipp(1, mitte, true)      # wird nie losgelassen
	if bild == 12:
		vorher = spiel.kamera.gier
		_tipp(2, mitte, true)
		_zieh(2, Vector2(100, 0))
	if bild == 14:
		var a: float = absf(angle_difference(vorher, spiel.kamera.gier))
		print("Wischen nach verlorenem Loslassen: ", "geht" if a > 0.3 else "GEHT NICHT", " (%.2f)" % a)
	# Finger liegt auf "Schlagen": jedes kurze Wischen ist ein neuer Schlag, ohne abzusetzen
	var ort: Vector2 = spiel.steuerung._liste()[2].ort if bild > 1 else Vector2.ZERO
	if bild == 20:
		_tipp(3, ort, true)
		spiel.steuerung.gedrueckt.clear()
	for k in 3:
		if bild == 22 + k * 4:
			for n in 4:
				var e := InputEventScreenDrag.new()
				e.index = 3
				e.position = ort + Vector2(8.0 * (n + 1) * (1 if k % 2 == 0 else -1) + (0.0 if k % 2 == 0 else 32.0), 0)
				spiel.steuerung._input(e)
			schlaege += int(spiel.steuerung.gedrueckt.has("schlagen"))
			spiel.steuerung.gedrueckt.clear()
	if bild == 36:
		print("Wischen auf dem Schlagknopf: ", "geht" if schlaege == 3 and spiel.steuerung.gehalten.has("schlagen") and spiel.steuerung.wischen == Vector2.ZERO else "GEHT NICHT", " (%d)" % schlaege)
		_tipp(3, ort, false)
		print("losgelassen: ", "gut" if spiel.steuerung.gehalten.is_empty() and spiel.steuerung._ruck.is_empty() else "SCHLECHT")
		return true
	return false
