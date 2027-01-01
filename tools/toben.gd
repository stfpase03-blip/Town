extends SceneTree
## Haertetest: drueckt SAAT=zahl zufaellig alles (WOHNEN=1, FLUSS=1, ALTSTADT=1, HAFEN=1, KAI=1, SIEDLUNG=1, VILLEN=1, MEER=1, KOLOSS=1, INSEL=1, KASKADE=1: dort) und meldet, wenn die Figur in einem Haus steckt,
## (ANZUG=1: dabei dauernd zwischen Greifarmen und Metallanzug wechseln; ANZUG=riese: mit dem Riesenanzug)
## aus der Stadt faellt oder nicht mehr wegkommt. godot --headless --fixed-fps 60 -s tools/toben.gd

var spiel: Node
var bild := 0
var rng := RandomNumberGenerator.new()
var stick := Vector2.ZERO
var fehler := 0
var drin := 0
var letzter := Vector3.ZERO
var fest_seit := 0
var modi := {}
var weg := 0.0
var vorher := Vector3.ZERO
var arm_us := 0
var groesst := 0


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)
	rng.seed = int(OS.get_environment("SAAT"))


func _melde(was: String) -> void:
	fehler += 1
	if fehler < 12:
		var s = spiel.spieler
		print("  FEHLER bei Bild %d: %s  Ort %s  Modus %s  v %s" % [bild, was, s.position, spiel.arme.modus, s.velocity])


func _process(_d: float) -> bool:
	bild += 1
	if bild < 10:
		return false
	var s = spiel.spieler
	var st = spiel.steuerung
	if bild == 9 + 1 and OS.get_environment("WOHNEN") != "":
		s.position = Vector3(-186.0 + 62.0 - 124.0, 0.3, 40.0)
		spiel.stadt.sofort(s.position)
	if bild == 10 and OS.get_environment("FLUSS") != "":
		s.position = Vector3(372.0 - 46.0, 0.3, 40.0)
		spiel.stadt.sofort(s.position)
	if bild == 10 and OS.get_environment("ALTSTADT") != "":
		s.position = Vector3(-420.0, 0.3, 90.0)
		spiel.stadt.sofort(s.position)
	if bild == 10 and OS.get_environment("HAFEN") != "":
		s.position = Vector3(560.0, 0.3, 20.0 + 124.0 * (rng.seed % 5 - 2))
		spiel.stadt.sofort(s.position)
	if bild == 10 and OS.get_environment("KAI") != "":
		s.position = Vector3(601.0, 0.4, 20.0 + 124.0 * (rng.seed % 5 - 2))
		spiel.stadt.sofort(s.position)
	if bild == 10 and OS.get_environment("SIEDLUNG") != "":
		var P := load("res://stadt/plan.gd")
		var x := 124.0 * (rng.seed % 5 - 2) - 56.0
		var z := 372.0 + 124.0 * (rng.seed % 2) - 52.0
		s.position = Vector3(x, P.hoehe(x, z) + 0.4, z)
		spiel.stadt.sofort(s.position)
	if bild == 10 and OS.get_environment("VILLEN") != "":
		var P := load("res://stadt/plan.gd")
		var x := 124.0 * (rng.seed % 5 - 2) - 52.0
		var z := -372.0 - 124.0 * (rng.seed / 5 % 2) - 9.0
		s.position = Vector3(x, P.hoehe(x, z) + 0.4, z)
		spiel.stadt.sofort(s.position)
	if bild == 10 and OS.get_environment("MEER") != "":
		var P := load("res://stadt/plan.gd")
		s.position = [Vector3(593, 0.6, -400), Vector3(715, 1.2, -385), Vector3(620, -1, -480), Vector3(410, 16.5, -434), Vector3(334, -3, -470), Vector3(496, 23, -482),
			Vector3(593, 0.8, 380), Vector3(625, -1, 500), Vector3(400, 16.5, 434), Vector3(334, -3, 420), Vector3(496, 8, 340), Vector3(496, 23, 480)][rng.seed % 12]
		if s.position.x == 496.0:
			s.position.y = P.hoehe(s.position.x, s.position.z) + 0.6
		spiel.stadt.sofort(s.position)
	if bild == 10 and OS.get_environment("KOLOSS") != "":
		s.position = [Vector3(-434, 0.4, 340), Vector3(-446, 15.5, 436), Vector3(-536, 15.5, 420), Vector3(-350, 15.5, 434), Vector3(-446, 21.5, 512), Vector3(-540, 15.5, 552),
			Vector3(-345, 15.5, 555), Vector3(-500, 21.5, 405), Vector3(-560, 0.4, 328), Vector3(-446, 15.5, 555)][rng.seed % 10]
		spiel.stadt.sofort(s.position)
	if bild == 10 and (OS.get_environment("INSEL") != "" or OS.get_environment("KASKADE") != ""):
		var P := load("res://stadt/plan.gd")
		# KASKADE: Orte sind relativ zur Mitte der Kaskade
		var orte: Array = [Vector2(-622, -500), Vector2(-600, -90), Vector2(-690, -62), Vector2(-620, 150), Vector2(-640, 380), Vector2(-600, 600), Vector2(-420, 640), Vector2(-100, 640), Vector2(200, 645), Vector2(500, 640),
			Vector2(0, -620), Vector2(0, -597), Vector2(180, -640), Vector2(480, -640), Vector2(620, -620), Vector2(640, 620)]
		var o: Vector2 = orte[rng.seed % orte.size()]
		if OS.get_environment("KASKADE") != "":
			o = [Vector2(-60, -12), Vector2(0, -12), Vector2(60, -40), Vector2(-68, -44), Vector2(70, -75), Vector2(-66, -72)][rng.seed % 6] + Vector2(P.KASKADE_X, -P.HUEGEL_Z)
		s.position = Vector3(o.x, P.hang_roh(o.x, o.y) + 3.0, o.y)
		spiel.stadt.sofort(s.position)
	if bild == 10:
		st.gedrueckt["arme"] = true
		vorher = s.position
		letzter = s.position
	if rng.randf() < 0.02:
		stick = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 1.0) if rng.randf() < 0.35 else Vector2(rng.randf_range(-0.3, 0.3), -1)
	st.stick = stick.limit_length(1.0)
	if rng.randf() < 0.012: st.wischen += Vector2(rng.randf_range(-500, 500), rng.randf_range(-120, 120))
	if rng.randf() < 0.02: st.gehalten["sprung"] = true
	if rng.randf() < 0.08: st.gehalten.erase("sprung")
	if rng.randf() < 0.006: st.gedrueckt["ziehen"] = true
	if rng.randf() < 0.012: st.gedrueckt["greifen"] = true
	if rng.randf() < 0.015: st.gedrueckt["schlagen"] = true
	if rng.randf() < 0.0008 or (not spiel.arme.an and rng.randf() < 0.01): st.gedrueckt["arme"] = true
	# ANZUG=1: dauernd umziehen, sonst wie immer
	if OS.get_environment("ANZUG") != "" and (bild == 30 or rng.randf() < 0.0012):
		var neu: String = "anzug" if OS.get_environment("ANZUG") != "riese" else "riese"
		spiel.geraet.waehle(neu if spiel.geraet.teil == "arme" else "arme")
	modi[spiel.arme.modus] = modi.get(spiel.arme.modus, 0) + 1
	var p: Vector3 = s.position
	weg += p.distance_to(vorher)
	if p.distance_to(vorher) > 3.0 and bild > 12:
		_melde("Satz von %.1f m" % p.distance_to(vorher))
	vorher = p
	# steckt die Mitte der Figur in einem Haus?
	var f := PhysicsPointQueryParameters3D.new()
	f.position = p + Vector3.UP * 0.9
	f.collision_mask = 1
	drin = drin + 1 if not spiel.get_world_3d().direct_space_state.intersect_point(f, 1).is_empty() else 0
	if drin == 20:
		_melde("steckt im Haus")
	# an Haengen liegt der gerechnete Boden bis 0,5 m ueber dem sichtbaren
	if p.y < load("res://stadt/plan.gd").boden(p.x, p.z) - 0.6 or not p.is_finite():
		_melde("unter dem Boden")
	# kommt er noch weg?
	if p.distance_to(letzter) > 1.5:
		letzter = p
		fest_seit = 0
	elif stick.length() > 0.6:
		fest_seit += 1
		if fest_seit == 900:
			_melde("kommt seit 15 s nicht weg")
	if bild >= 60 * 150:
		print("Toben %d: %d Fehler, %.0f m Weg, %s, Wurfdinge %d" % [rng.seed, fehler, weg, modi, get_nodes_in_group("wurfding").size()])
		return true
	return false
