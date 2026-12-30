extends SceneTree
## Laeuft viele schraege Daecher hinauf (ohne Arme, mit Armen langsam und schnell) und meldet, wo es nicht geht.
## godot --headless --fixed-fps 60 -s tools/dach.gd    ZELLE=-4,-2  (sonst Markt)   ZEIG=1: jeden Fehlschlag

var spiel: Node
var bild := 0
var proben: Array = []      # [Start, Richtung, First, Neigung]
var nr := 0
var t := 0
var art := 0
var hoechst := 0.0
var verbaut := 0
var gut := [0, 0, 0]
var schlecht := [0, 0, 0]
const ARTEN := ["zu Fuss", "Arme, halb", "Arme, voll"]


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)
	var z := Vector2i(-3, 0)
	if OS.get_environment("ZELLE") != "":
		var q := OS.get_environment("ZELLE").split(",")
		z = Vector2i(int(q[0]), int(q[1]))
	var Netz := load("res://bau/netz.gd")
	var n = Netz.new()
	n.klein = Netz.new()
	load("res://stadt/block.gd").baue(z, n)
	for d: PackedVector3Array in n.daecher:
		var oben := -INF
		var unten := INF
		for p in d:
			oben = maxf(oben, p.y)
			unten = minf(unten, p.y)
		if oben - unten < 1.4:
			continue
		var first := Vector3.ZERO
		var zahl := 0
		for p in d:
			if p.y > oben - 0.05:
				first += p
				zahl += 1
		first /= zahl
		var rand: Array = []
		for p in d:
			if p.y < unten + 0.05:
				rand.append(p)
		# von der Mitte jeder Traufe (Kante gleichlaufend zum First) hinauf
		var naechst := INF
		var fuss := Vector3.ZERO
		for i in rand.size():
			for j in i:
				var m: Vector3 = (rand[i] + rand[j]) * 0.5
				var w := Vector2(m.x - first.x, m.z - first.z).length()
				var quer := (rand[i] - rand[j] as Vector3).normalized().dot(Vector3(m.x - first.x, 0, m.z - first.z).normalized())
				if absf(quer) < 0.15 and w > 0.8 and w < naechst:
					naechst = w
					fuss = m
		if naechst == INF:
			continue
		var weg := Vector3(first.x - fuss.x, 0, first.z - fuss.z)
		proben.append([fuss.lerp(first, 0.22) + Vector3.UP * 0.4, atan2(weg.x, weg.z), oben, rad_to_deg(atan2(oben - unten, weg.length())), weg.length() * 0.78])
	proben = proben.slice(0, 80)


func _physics_process(_d: float) -> bool:
	bild += 1
	if bild < 10:
		return false
	if nr >= proben.size():
		for i in 3:
			print("Dach %s: %d gut, %d schlecht" % [ARTEN[i], gut[i], schlecht[i]])
		print("nicht gezaehlt (etwas im Weg): ", verbaut)
		return true
	var s = spiel.spieler
	var p: Array = proben[nr]
	if t == 0:
		s.position = p[0]
		s.velocity = Vector3.ZERO
		s.blick = p[1]
		spiel.arme.modus = "frei"
		if spiel.arme.an != (art > 0):
			spiel.steuerung.gedrueckt["arme"] = true
		spiel.kamera.gier = p[1]
		spiel.kamera._neu = true
		spiel.steuerung.stick = Vector2.ZERO
		if nr == 0 and art == 0:
			spiel.stadt.sofort(p[0])
		hoechst = 0.0
		# steht dort etwas anderes im Weg (Nachbarhaus, Schornstein, Gaube, Uhrturm)? Dann zaehlt es nicht.
		var raum: PhysicsDirectSpaceState3D = spiel.get_world_3d().direct_space_state
		var gipfel := Vector3(p[0].x + sin(p[1]) * p[4], p[2], p[0].z + cos(p[1]) * p[4])
		for seite in [-0.45, 0.0, 0.45]:
			var q := Vector3(cos(p[1]), 0.0, -sin(p[1])) * float(seite)
			for hoch in [0.7, 1.4]:
				var o: Vector3 = p[0] + q + Vector3.UP * float(hoch)
				var f := PhysicsRayQueryParameters3D.create(o, gipfel + q + Vector3.UP * float(hoch), 1 | 8)
				f.hit_from_inside = true
				if not raum.intersect_ray(f).is_empty():
					verbaut += 1
					nr += 1
					art = 0
					return false
	if t == 30:
		s.blick = p[1]
		spiel.steuerung.stick = Vector2(0, -[1.0, 0.6, 1.0][art])
	t += 1
	hoechst = maxf(hoechst, s.position.y)
	var da: bool = hoechst > p[2] - 0.9
	if da or t > 190:
		if da:
			gut[art] += 1
		else:
			schlecht[art] += 1
			if OS.get_environment("ZEIG") != "":
				print(ARTEN[art], " Neigung %.0f  fehlt %.1f m  " % [p[3], p[2] - hoechst], s.position, " Start ", p[0], " ", spiel.arme.modus, " boden ", s.is_on_floor(), " wand ", s.is_on_wall())
		t = 0
		art += 1
		if art == 3:
			art = 0
			nr += 1
	return false
