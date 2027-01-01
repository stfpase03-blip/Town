extends SceneTree
## Gaerten im Wohnviertel: Becken platscht und man kommt heraus, Trampolin federt, nirgends haengt man fest.
## godot --headless --fixed-fps 60 -s tools/garten.gd    TEIL=a (Becken, Trampolin) / b (festhaengen), ZELLE=-2,-1, SAAT=1

const Plan := preload("res://stadt/plan.gd")
var spiel: Node
var bild := 0
var orte: Array = []
var nr := 0
var t := 0
var gut := 0
var hoch := 0.0
var toene := {}
var von := Vector3.ZERO
var weit := 0.0


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)
	seed(int(OS.get_environment("SAAT")) if OS.get_environment("SAAT") else 1)


func _physics_process(_d: float) -> bool:
	bild += 1
	if bild < 10:
		return false
	return _mitmachen() if OS.get_environment("TEIL") != "b" else _haengen()


func _hoere() -> void:
	for a in spiel.klang._spieler:
		if a.playing and a.stream:
			var name: String = (a.stream.resource_path + a.stream.resource_name).get_file().get_slice("_", 0)
			toene[name] = true


func _mitmachen() -> bool:
	var w: Resource = spiel.menschen.wege
	if orte.is_empty():
		print(w.becken.size(), " Becken, ", w.trampoline.size(), " Trampoline")
		for i in 5:
			orte.append(["becken", w.becken[i * w.becken.size() / 5]])
			orte.append(["trampolin", w.trampoline[i * w.trampoline.size() / 5]])
	if nr >= orte.size():
		print("Garten: %d gut von %d" % [gut, orte.size()])
		return true
	var s = spiel.spieler
	var o: Vector3 = orte[nr][1]
	if t == 0:
		spiel.stadt.sofort(o)
		spiel.menschen.process_mode = Node.PROCESS_MODE_DISABLED
		s.position = o + Vector3(0, 2.5, 0)
		s.velocity = Vector3.ZERO
		s.hoch = 0.0
		s.am_boden = false
		spiel.steuerung.gedrueckt["arme"] = nr % 4 > 1
		spiel.steuerung.stick = Vector2.ZERO
		toene.clear()
		hoch = 0.0
	t += 1
	_hoere()
	var springt := false
	if orte[nr][0] == "trampolin":
		springt = t > 60 and t < 240
		if t > 90:
			hoch = maxf(hoch, s.position.y - o.y)
	elif t > 100:
		spiel.steuerung.stick = Vector2(0, -1)
		springt = t % 40 < 20
	if springt:
		spiel.steuerung.gehalten["sprung"] = true
	else:
		spiel.steuerung.gehalten.erase("sprung")
	if t >= 300:
		var ok: bool
		if orte[nr][0] == "becken":
			ok = toene.has("platsch") and Vector2(s.position.x - o.x, s.position.z - o.z).length() > 2.3
		else:
			ok = toene.has("federn") and hoch > 2.0 and hoch < 8.0
		gut += int(ok)
		print("  %s  %s %s  %s  hoch %.1f  %s" % ["gut" if ok else "SCHLECHT", orte[nr][0], o, toene.keys(), hoch, s.position - o])
		t = 0
		nr += 1
	return false


## Ueberall hinstellen, wo man stehen koennte (auch unter Tischen, auf Baenken), und in alle Richtungen druecken.
func _haengen() -> bool:
	var s = spiel.spieler
	var raum: PhysicsDirectSpaceState3D = spiel.get_world_3d().direct_space_state
	if orte.is_empty():
		var q := (OS.get_environment("ZELLE") if OS.get_environment("ZELLE") else "-2,-1").split(",")
		var m := Plan.mitte(Vector2i(int(q[0]), int(q[1])))
		spiel.stadt.sofort(m)
		if bild < 14:
			return false
		while orte.size() < 170:
			var p := m + Vector3(randf_range(-49, 49), 12.0, randf_range(-49, 49))
			while true:            # alle Flaechen von oben nach unten
				var h := raum.intersect_ray(PhysicsRayQueryParameters3D.create(p, Vector3(p.x, -1, p.z), 1 | 8 | 16))
				if h.is_empty():
					break
				if h.normal.y > 0.7 and (h.position.y > 0.3 or orte.size() % 4 == 0):
					orte.append(h.position)
				p = h.position - Vector3.UP * 0.3
				if p.y < 0.2:
					break
	if nr >= orte.size():
		print("Nicht festgehangen: %d von %d" % [gut, orte.size()])
		return true
	if t == 0:
		s.position = orte[nr] + Vector3.UP * 0.05
		s.velocity = Vector3.ZERO
		s.hoch = 0.0
		s.am_boden = true
		spiel.steuerung.gedrueckt["arme"] = nr % 2 == 1
		von = s.position
		weit = 0.0
	t += 1
	var w := (t / 45) * TAU / 3.0 + nr
	spiel.steuerung.stick = Vector2(sin(w), cos(w)) if t > 10 else Vector2.ZERO
	weit = maxf(weit, Vector2(s.position.x - von.x, s.position.z - von.z).length())
	if weit > 1.5 or t > 150:
		if weit > 1.0:
			gut += 1
		else:
			print("  FEST bei ", orte[nr], " jetzt ", s.position)
		t = 0
		nr += 1
	return false
