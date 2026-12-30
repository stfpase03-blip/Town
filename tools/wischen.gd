extends SceneTree
## Pruefung: geht Wischen auch, wenn vorher ein Loslassen verloren ging?

var spiel: Node
var bild := 0
var vorher := 0.0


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
		return true
	return false
