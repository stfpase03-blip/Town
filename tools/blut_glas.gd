extends "res://tools/schaden.gd"
## Flimmert Blut auf einer kaputten Scheibe oder uebereinander? Kleben Flammen am getragenen Auto?
## Mit Bildschirm: OUT=ordner (Bilder a0..a7 mit leicht wechselndem Blick: das Muster muss gleich bleiben).
## Ohne: godot --headless --fixed-fps 60 -s tools/blut_glas.gd  prueft nur die Flammen.

const FENSTER := Vector3(-50.0, 11.6, 39.5)
var auto: Node3D
var _weg: Array = []


func _initialize() -> void:
	seed(5)
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)
	schritte = [[_tragen, 260]]
	if OS.get_environment("OUT") != "":
		schritte = [[_blick, 125], [_tragen, 260]] if OS.get_environment("TEIL") != "b" else [[_tragen, 260]]


func _blick(b: int) -> void:
	if b == 0:
		_hin(Vector3(-58, 0.2, 39.5), PI)
	if b == 20:
		spiel.schaden.leere()
		spiel.schaden.wurf(FENSTER, Vector3.LEFT, 0.8, false)
		seed(9)
		for i in 5:
			spiel.blut.fleck(FENSTER + Vector3(0, randf_range(-0.4, 0.4), randf_range(-0.5, 0.5)), Vector3.LEFT, 0.9, "spritzer")
		spiel.schaden.boden(Vector3(-60, 0, 36), 0.7)
		for i in 5:
			spiel.blut.fleck(Vector3(-60 + randf_range(-0.6, 0.6), 0.02, 36 + randf_range(-0.6, 0.6)), Vector3.UP, 1.3, "spritzer")
	if b >= 40 and b < 120 and b % 10 == 0:
		var i := (b - 40) / 10
		if i < 4:
			_zu(FENSTER, Vector3(-14.0 - i * 0.07, -4.0, 5.0 + i * 0.05))
		else:
			_zu(Vector3(-60, 0, 36), Vector3(-9.0 - i * 0.07, 4.0, 5.0 + i * 0.05))
	if b >= 40 and b < 120 and b % 10 == 5:
		_foto("a%d" % ((b - 45) / 10))


func _tragen(b: int) -> void:
	if b == 0:
		if nah:
			nah.current = false
			spiel.kamera.current = true
		_hin(Vector3(-62, 0.2, 20), float(OS.get_environment("RICHTUNG")) if OS.has_environment("RICHTUNG") else 0.0)
		_arme(true)
		auto = spiel.wracks.loese(spiel.verkehr.autos[0])
		auto.global_position = Vector3(-60, 0.8, 14)
	if b == 1:
		merk.auge = Auge.new()
		merk.auge.test = self
		spiel.add_child(merk.auge)
	if b == 30:
		auto.wecke(Vector3.ZERO)
		auto.gepackt()
		spiel.arme.traegt = auto
		spiel.explosion.zuende(auto)
		spiel.explosion._brand[0].knallt = 1e9
	if b >= 60 and b < 255:
		spiel.steuerung.stick = Vector2(sin(b * 0.05) * 0.35, -1)
	if OS.get_environment("LAUT") == "1" and _weg.size() > 2 and (_weg[-1][1] - 2.0 * _weg[-2][1] + _weg[-3][1]).length() > 0.05:
		print("    ", b, " ", _weg[-1][1] - _weg[-2][1], " ich ", spiel.spieler.global_position, " Auto ", _weg[-1][1])
	if b in [120, 124, 128, 132]:
		_foto("t%d" % b)
	if b == 259:
		var schlimm := 0.0
		var ruck := 0.0
		var hin := 0
		for i in range(2, _weg.size()):
			schlimm = maxf(schlimm, _weg[i][0])
			var v1: Vector3 = _weg[i - 1][1] - _weg[i - 2][1]
			var v2: Vector3 = _weg[i][1] - _weg[i - 1][1]
			ruck = maxf(ruck, (v2 - v1).length())
			hin += int(v1.dot(v2) < 0.0 and (v2 - v1).length() > 0.01)
		_pruef("Flammen kleben am getragenen Auto", schlimm < 0.02, "groesster Abstand %.3f m" % schlimm)
		_pruef("getragenes Auto laeuft ruhig", hin < 4 and ruck < 0.25, "%d mal hin und her, groesster Ruck %.3f m, Weg %.1f m, zwischen den Bildern verschoben %.3f m" % [hin, ruck, _weg[0][1].distance_to(_weg[-1][1]), merk.auge.schub])


## Schaut nach allen anderen hin: genau so wird gezeichnet. (Die Pruefung selbst laeuft vor allen anderen.)
class Auge extends Node:
	var test: SceneTree
	var schub := 0.0
	var _alt := Vector3.INF

	func _ready() -> void:
		process_priority = 100

	func _process(_d: float) -> void:
		var w: Node3D = test.auto
		if test.seit < 90 or not is_instance_valid(w) or not w.gehalten:
			return
		var ex: Node3D = test.spiel.explosion
		var e: Dictionary = ex._brand[0]
		var soll: Vector3 = w.bild.global_transform * Vector3(0, 0.95, ex.Auto.ARTEN[w.art].lang * 0.62) - Vector3.UP * 0.25
		test._weg.append([ex._feuer[e.nr].global_position.distance_to(soll), w.global_position])
		_alt = w.global_position
		_nachher.call_deferred()

	func _nachher() -> void:
		await get_tree().physics_frame
		await get_tree().process_frame
		if is_instance_valid(test.auto):
			schub = maxf(schub, test.auto.global_position.distance_to(_alt))
