extends "res://tools/knall.gd"
## Liegen Autoteile und Koerperteile nach dem Knall wirklich still? (sonst flimmert es auf dem iPhone)
## godot --headless --fixed-fps 60 -s tools/zittern.gd   (SAAT=1…)

var _lage := {}
var _zittert := {}


func _initialize() -> void:
	seed(int(OS.get_environment("SAAT")) + 77)
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)
	schritte = [[_liegen, 900]]


func _alle() -> Array:
	return spiel.wracks.truemmer._teile + spiel.fetzen._teile.map(func(t): return t.k)


func _liegen(b: int) -> void:
	if b == 0:
		_hin(HIER, PI)
		_arme(false)
	if b == 30:
		auto = _wagen(HIER + Vector3(-9, 0.8, -9))
		_einer(6.0)
	if b == 60:
		wer.verlasse_platz()
		wer.global_position = HIER + Vector3(-3, 0, -5)
		wer.platzen(Vector3(4, 2, 1), 0.7)
	if b == 90:
		spiel.explosion.zuende(auto, true)
	if b == 330:                       # vier Sekunden spaeter muss alles liegen
		_lage = {}
	if b > 330:
		for k: RigidBody3D in _alle():
			var t := k.global_transform
			if _lage.has(k):
				var weg: float = t.origin.distance_to(_lage[k].origin) + t.basis.z.distance_to(_lage[k].basis.z) * 0.3 + t.basis.x.distance_to(_lage[k].basis.x) * 0.3
				if weg > 0.0002:
					_zittert[k] = _zittert.get(k, 0) + 1
					if _zittert[k] % 60 == 59 and OS.get_environment("LAUT") == "1":
						print("    ", b, " ", k.get_child(0).shape.size, " Ort ", t.origin, " v ", k.linear_velocity, " dreh ", k.angular_velocity)
			_lage[k] = t
	if b == 899:
		var n := _alle().size()
		var tief: int = _alle().filter(func(k): return k.global_position.y < 0.02).size()
		_pruef("keins im Boden", tief == 0, tief)
		var lange: int = _zittert.values().filter(func(z): return z > 60).size()
		_pruef("Teile liegen still", spiel.fetzen._teile.size() > 5 and n > 12 and lange == 0, "%d Teile, %d zittern laenger, Bilder in Bewegung: %s" % [n, lange, _zittert.values()])
