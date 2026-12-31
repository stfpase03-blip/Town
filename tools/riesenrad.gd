extends SceneTree
## Riesenrad: einsteigen und eine halbe Runde mitfahren, ohne herauszufallen.
## godot --headless --fixed-fps 60 -s tools/riesenrad.gd

var spiel: Node
var b := 0
var g: Node3D
var hoch := 0.0
var raus := 0


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)


func _process(_d: float) -> bool:
	b += 1
	var s = spiel.spieler
	var r = spiel.riesenrad
	if b == 10:
		spiel.stadt.sofort(Vector3(715, 1, -372))
		s.position = Vector3(728, 1.2, -371)
	if b == 60:
		for k in r._gondeln:
			if g == null or k.position.y < g.position.y:
				g = k
		s.global_position = r.position + g.position + Vector3(0, 0.1 - r.HAENGT, 0)
		s.velocity = Vector3.ZERO
	if b > 90:
		var q: Vector3 = s.global_position - r.position - g.position
		if absf(q.x) > 1.2 or absf(q.z) > 1.0 or absf(q.y + r.HAENGT) > 0.3:
			raus += 1
		hoch = maxf(hoch, s.position.y)
	if b < 60 + 60 * 75:
		return false
	print("%s  Riesenrad: hoechster Punkt %.1f m, Bilder ausserhalb der Gondel %d" % ["gut" if hoch > 30.0 and raus == 0 else "schlecht", hoch, raus])
	quit()
	return true
