extends SceneTree
## Die offenen Garagen mit Faessern: vom Dach und von nebenan nicht zu greifen, vom Tor aus schon.
## Getragen stoesst nichts durch Decke oder Wand, losgelassen bleibt es auf meiner Seite.
## godot --headless --fixed-fps 60 -s tools/greifen_garage.gd   (OUT=ordner: Bilder)

const Plan := preload("res://stadt/plan.gd")
var spiel: Node
var b := -30
var faesser: Array = []
var nr := -1
var gut := 0
var schlecht := 0
var hoechst := 0.0
var wand := 0
var ort := Vector3.ZERO
var vor := Vector3.ZERO


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)


func _strahl(p: Vector3, q: Vector3) -> Dictionary:
	return spiel.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, q, 1))


func _hin(p: Vector3, blick_auf: Vector3) -> void:
	var w := blick_auf - p
	var gier := atan2(w.x, w.z)
	spiel.spieler.position = p
	spiel.spieler.velocity = Vector3.ZERO
	spiel.spieler.blick = gier
	spiel.spieler.reset_physics_interpolation()
	spiel.kamera.gier = gier
	spiel.kamera.neigung = 0.35
	spiel.kamera._neu = true


func _pruef(was: String, ok: bool, wert: Variant = "") -> void:
	print("  ", "gut     " if ok else "SCHLECHT", "  ", was, "  ", wert)
	if ok: gut += 1
	else: schlecht += 1


func _ist_fass(d: Dictionary) -> bool:
	return not d.is_empty() and d.has("ort") and (d.ort as Vector3).distance_to(ort) < 0.5


func _bild(name: String) -> void:
	if OS.get_environment("OUT") == "":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%d_%s.png" % [OS.get_environment("OUT"), nr, name])


func _process(_d: float) -> bool:
	b += 1
	if b == -28:
		spiel.menschen.ruhe(true)
		spiel.verkehr.ruhe(true)
		spiel.stadt.sofort(Plan.BUNKER)
	if b < 0:
		return false
	if OS.get_environment("OUT") != "":
		RenderingServer.render_loop_enabled = b in range(24, 33) or b in range(152, 161)
	if b == 0:
		if nr < 0:
			for z in spiel.stadt._dinge:
				for d in spiel.stadt._dinge[z]:
					if d.art == "fass" and d.ort.z > 300.0 and not _strahl(d.ort, d.ort + Vector3.UP * 3.0).is_empty():
						faesser.append(d.ort)
			print("Faesser unter Decken: ", faesser.size())
		nr += 1
		if nr >= mini(3, faesser.size()):
			print("Garagen: ", gut, " gut, ", schlecht, " schlecht")
			return true
		ort = faesser[nr]
		hoechst = 0.0
		wand = 0
		# wo ist das offene Tor?
		vor = Vector3.ZERO
		for i in 16:
			var r := Vector3(sin(i * TAU / 16), 0, cos(i * TAU / 16))
			if _strahl(ort, ort + r * 7.0).is_empty():
				vor = r
		if not spiel.arme.an:
			spiel.steuerung.gedrueckt["arme"] = true
		_hin(ort + Vector3(0.5, 2.6, 0.3), ort)
	if b == 30:
		_pruef("auf dem Dach", spiel.spieler.position.y > ort.y + 1.8, spiel.spieler.position)
		_pruef("vom Dach nicht zu greifen", not _ist_fass(spiel.arme._suche()))
		_bild("dach")
		_hin(ort + Vector3(0.5, 2.6, 0.3) + vor * 1.0, ort)
	if b == 50:
		_pruef("auch nicht von der Dachmitte", not _ist_fass(spiel.arme._suche()))
		_hin(ort + vor * 2.6 - Vector3.UP * 0.3, ort)
	if b == 70:
		_pruef("vom Tor aus schon", _ist_fass(spiel.arme._suche()), spiel.spieler.position - ort)
		if OS.get_environment("LAUT") != "":
			print(spiel.arme._suche(), " erreichbar ", spiel.arme.erreichbar(ort), " Kamera ", spiel.kamera.gier, " vor ", vor)
			for y in [0.9, 1.65]:
				var a: Vector3 = spiel.spieler.global_position + Vector3.UP * float(y)
				var h: Dictionary = spiel.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, ort, 59))
				print(h, h.collider.collision_layer if h else 0)
		spiel.arme.greif_knopf()
	if b == 72:
		_pruef("gepackt", spiel.arme.traegt != null)
	if b > 120 and b < 160 and spiel.arme.traegt:
		var t: Vector3 = spiel.arme.traegt.global_position
		hoechst = maxf(hoechst, t.y + 0.45)
		if not _strahl(spiel.spieler.global_position + Vector3.UP * 1.2, t).is_empty():
			wand += 1
	if b == 158:
		_bild("tragen")
	if b == 160:
		_pruef("getragen unter der Decke", hoechst < ort.y - 0.45 + 2.36, "%.2f ueber dem Boden" % (hoechst - ort.y + 0.45))
		_pruef("nie hinter der Wand", wand == 0, wand)
		spiel.arme.lass_los()
	if b == 240:
		b = -1
	return false
