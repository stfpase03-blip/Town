extends SceneTree
## Dauerprobe der Menschen: laufen sie durch Baenke, Baeume, Zaeune, Waende? MINUTEN (2), ORT=0..33, SAAT, LAUT=1.
## godot --headless --fixed-fps 60 -s tools/menschen_dauer.gd

const ORTE := [Vector3(-52.2, 0.2, 47), Vector3(-175, 0.2, 53), Vector3(-425, 0.1, 40), Vector3(-392, 0.1, 5), Vector3(552, 0.2, 100), Vector3(332, -3.3, 20), Vector3(196, 0.2, 196), Vector3(-300, 0.2, -196),
	Vector3(-130, 8, 360), Vector3(10, 23, 480), Vector3(150, 6, 372),
	Vector3(-190, 8, -360), Vector3(20, 23, -470), Vector3(150, 8, -345),
	Vector3(610, 1, -350), Vector3(715, 1, -372), Vector3(410, 9, -390), Vector3(594, 1, -500), Vector3(593, 1, 470), Vector3(418, 9, 380), Vector3(496, 24, 500),
	Vector3(-434, 16, 400), Vector3(-446, 16, 500), Vector3(-350, 16, 440), Vector3(-540, 16, 440), Vector3(-446, 1, 340),
	Vector3(-602, 1, -90), Vector3(-622, 1, -480), Vector3(60, 1, -628), Vector3(480, 1, -628), Vector3(-400, 1, 628), Vector3(180, 1, 628), Vector3(-460, 1, -326), Vector3(-430, 16, -400)]
var spiel: Node
var b := 0
var lang := 2.0
var frage := PhysicsShapeQueryParameters3D.new()
var gemessen := 0
var drin := 0
var faelle := 0
var zuletzt := {}        # Mensch -> Bild, in dem er zuletzt in etwas steckte
var dauer := {}
var lange := 0
var weg := 0.0
var alt := {}
var steht := {}          # Mensch -> [Ort, seit wann]
var klebt := 0
var laut := OS.get_environment("LAUT") != ""


func _initialize() -> void:
	seed(int(OS.get_environment("SAAT")) + 1)
	if OS.get_environment("MINUTEN") != "": lang = float(OS.get_environment("MINUTEN"))
	frage.shape = CapsuleShape3D.new()
	frage.shape.radius = 0.12
	frage.shape.height = 1.2
	frage.collision_mask = 1 | 8 | 16
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)


func _process(_d: float) -> bool:
	b += 1
	var L = spiel.menschen
	L.regeln = false
	if b == 1:
		var o: Vector3 = ORTE[int(OS.get_environment("ORT")) % ORTE.size()]
		spiel.spieler.position = o
		spiel.kamera.gier = PI
		spiel.kamera._neu = true
		spiel.stadt.sofort(o)
	if b < 10: return false
	if b % 6 == 0:
		var raum: PhysicsDirectSpaceState3D = spiel.get_world_3d().direct_space_state
		for m in L.liste:
			if not m.was in ["geht", "flieht"] or m.weit > 75.0 or m.get("_auf") != null and m._auf.is_finite():      # steht gerade von der Bank auf
				alt.erase(m)
				steht.erase(m)
				continue
			if alt.has(m) and alt[m].distance_to(m.position) < 3.0:
				weg += alt[m].distance_to(m.position)
			alt[m] = m.position
			# haengt er irgendwo fest?
			if not steht.has(m) or steht[m][0].distance_to(m.position) > 0.6 or m._warte > 0.0:
				steht[m] = [m.position, b]
			elif b - steht[m][1] == 300 or b - steht[m][1] in range(301, 306):
				klebt += 1
				if laut: print("KLEBT ", m.position.snapped(Vector3.ONE * 0.1), " ziel ", m._ziel_ort.snapped(Vector3.ONE * 0.1), " von ", m._von, " auto ", m._auto_t)
			frage.transform.origin = m.position + Vector3.UP * 0.95
			gemessen += 1
			var h := raum.intersect_shape(frage, 1)
			if h.is_empty():
				continue
			if h[0].collider.is_in_group("auto"):
				continue
			drin += 1
			if b - zuletzt.get(m, -99) > 30:
				faelle += 1
				dauer[m] = b
				if laut:
					var form: Node3D = h[0].collider.shape_owner_get_owner(h[0].collider.shape_find_owner(h[0].shape))
					print("DRIN b", b, " ", m.was, " ", m.position.snapped(Vector3.ONE * 0.1), " von ", m._von, " seit ", snappedf(m._seit, 0.1), " ziel ", m._ziel_ort.snapped(Vector3.ONE * 0.1), " in Ebene ", h[0].collider.collision_layer, " ", form.global_position.snapped(Vector3.ONE * 0.1), " ", form.shape.size if form.shape is BoxShape3D else "")
			elif b - dauer[m] > 90:
				lange += 1
				dauer[m] = b + 99999
			zuletzt[m] = b
	if b >= lang * 3600:
		print("Dauer Ort %s Saat %s: %.0f m gelaufen, in etwas drin %d von %d (%.2f %%), Faelle %d, davon lange %d, klebt fest %d" % [OS.get_environment("ORT"), OS.get_environment("SAAT"), weg, drin, gemessen, 100.0 * drin / maxi(1, gemessen), faelle, lange, klebt])
		return true
	return false
