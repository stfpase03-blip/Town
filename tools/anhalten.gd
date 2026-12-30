extends SceneTree
## Haelt mitten in jeder Bank, Kiste, Tonne ... an und faellt darauf: danach darf die Figur in nichts stecken.
## godot --headless --fixed-fps 60 -s tools/anhalten.gd    ZELLE=-2,0 (sonst Markt)

var spiel: Node
var bild := 0
var orte: Array = []
var nr := 0
var t := 0
var art := 0
var gut := [0, 0]
var schlecht := [0, 0]


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)
	var z := Vector2i(-3, 1)
	if OS.get_environment("ZELLE") != "":
		var q := OS.get_environment("ZELLE").split(",")
		z = Vector2i(int(q[0]), int(q[1]))
	var Netz := load("res://bau/netz.gd")
	var n = Netz.new()
	n.klein = Netz.new()
	load("res://stadt/block.gd").baue(z, n)
	for k in n.duenn + n.klein.duenn:
		if k[1].y <= 1.2:
			orte.append(k[0] - Vector3.UP * k[1].y * 0.5)
	for d in n.dinge + n.klein.dinge:
		orte.append((d[1] as Transform3D).origin - Vector3.UP * 0.35)
	var alle := orte.size()
	var schritt := maxi(1, alle / 90)
	orte = range(0, alle, schritt).map(func(i): return orte[i])
	print(alle, " Dinge, geprueft ", orte.size())


func _physics_process(_d: float) -> bool:
	bild += 1
	if bild < 10:
		return false
	if nr >= orte.size():
		print("Anhalten mittendrin: %d gut, %d schlecht" % [gut[0], schlecht[0]])
		print("Von oben darauf: %d gut, %d schlecht" % [gut[1], schlecht[1]])
		return true
	var s = spiel.spieler
	if t == 0:
		if nr == 0 and art == 0:
			spiel.stadt.sofort(orte[0])
			spiel.steuerung.gedrueckt["arme"] = true
		s.position = orte[nr] + (Vector3.UP * 0.03 if art == 0 else Vector3.UP * 3.0)
		s.velocity = Vector3.ZERO
		s.hoch = 1.15 if art == 0 else 0.0
		s.am_boden = art == 0
		s.collision_mask &= ~16
		s._raus = Vector3.INF
		spiel.arme.modus = "frei"
		spiel.steuerung.stick = Vector2.ZERO
	t += 1
	if t > 80:
		var f := PhysicsShapeQueryParameters3D.new()
		var c := CapsuleShape3D.new()
		c.radius = 0.26
		c.height = 1.5
		f.shape = c
		f.transform = Transform3D(Basis(), s.position + Vector3.UP * 0.92)
		f.collision_mask = 1 | 8 | 16
		if s.is_on_floor() and spiel.get_world_3d().direct_space_state.intersect_shape(f, 1).is_empty():
			gut[art] += 1
		else:
			schlecht[art] += 1
			print("  steckt: ", ["anhalten", "von oben"][art], "  Ding ", orte[nr], "  Figur ", s.position, " boden ", s.is_on_floor())
		t = 0
		art += 1
		if art == 2:
			art = 0
			nr += 1
	return false
