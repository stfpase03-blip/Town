extends SceneTree
## Sind alle Balkone, Laubengaenge, Vordaecher und Feuerleitern der Stadt fest? Jede Huelle (Ebene 32) braucht etwas Festes.
## Danach steht die Figur auf jedem ZAHL-ten Balkon: faellt sie durch? Kommt sie ohne Arme durch die Bruestung, mit Armen gut hinaus?
## godot --headless --fixed-fps 60 -s tools/balkone.gd   TEIL=0..3, ZAHL=60, SPUR=Nummer, NEU=1 (nur Koloss, frisch gebaut)

const Plan := preload("res://stadt/plan.gd")
var spiel: Node
var bild := 0
var orte: Array = []         # [Ort auf dem Boden, Richtung hinaus]
var nr := -1
var t := 0
var lose := {}
var geprueft := 0
var fehler := {}
var start := Vector3.ZERO
var gut_arme := 0
var kiste := false


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)


func _strahl(a: Vector3, b: Vector3, maske: int) -> Dictionary:
	return spiel.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, maske))


func _physics_process(_d: float) -> bool:
	bild += 1
	if bild == 2:
		spiel.verkehr.ruhe(true)
		spiel.menschen.ruhe(true)
		var neu := OS.get_environment("NEU") != ""
		for z: Vector2i in Plan.alle():
			if spiel.stadt._zellen.has(z):
				continue
			if neu:
				if Plan.viertel(z) != "koloss":
					continue
				var n: RefCounted = spiel.stadt._neues_netz()
				spiel.stadt._baue(z, n)
				spiel.stadt._haenge_an(z, n)
			else:
				spiel.stadt._haenge_an(z, spiel.stadt.Gebacken.zelle(z))
	if bild == 6:
		_sammle()
		print("Huellen: %d geprueft, %d Stellen nicht fest" % [geprueft, lose.size()])
		for o in lose.keys().slice(0, 40):
			print("  nicht fest ", o, " ", lose[o])
	if bild < 8:
		return false
	return _probiere()


func _sammle() -> void:
	var alle: Array = []
	var teil := OS.get_environment("TEIL")
	var i := 0
	for z: Vector2i in Plan.alle():
		i += 1
		if teil != "" and i % 4 != int(teil) or not spiel.stadt._zellen.has(z):
			continue
		for k in spiel.stadt._zellen[z].get_children():
			if not k is StaticBody3D or k.collision_layer != 32:
				continue
			for f: CollisionShape3D in k.get_children():
				var gr: Vector3 = (f.shape as BoxShape3D).size
				var b := f.global_transform
				geprueft += 1
				var fest := false
				for u: float in [-0.35, 0.0, 0.3]:
					for v: float in [-0.25, 0.0, 0.25]:
						var m: Vector3 = b * Vector3(gr.x * u, 0, gr.z * v)
						var h := _strahl(m + Vector3.UP * (gr.y * 0.5 + 0.05), m - Vector3.UP * (gr.y * 0.5 + 0.15), 1 | 8 | 16)
						fest = fest or not h.is_empty()
				if not fest:
					lose[b.origin.snapped(Vector3.ONE * 0.1)] = "%s Zelle %s" % [gr.snapped(Vector3.ONE * 0.01), z]
				elif gr.y > 1.05 and gr.y < 1.35 and gr.z < 2.2 and gr.x > 1.4:
					# nach welcher Seite geht es hinaus?
					var m: Vector3 = b * Vector3(gr.x * 0.2, 0, 0)
					var h := _strahl(m, m - Vector3.UP * 1.0, 1)
					if not h.is_empty() and h.normal.y > 0.7:
						var raus := b.basis.z
						if _strahl(m + Vector3.UP * 1.2, m + Vector3.UP * 1.2 - raus * 2.0, 1).is_empty():
							raus = -raus
						# (zugebaute Balkone und Kisten sind voll: dort kann man nicht stehen)
						if _strahl(m + Vector3.UP * 0.7, m + Vector3.UP * 0.7 + raus * 3.0, 1).is_empty() and not spiel.spieler._steckt(h.position + Vector3.UP * 0.7, 1):
							alle.append([h.position, raus])
	var zahl := int(OS.get_environment("ZAHL")) if OS.get_environment("ZAHL") != "" else 60
	for q in mini(zahl, alle.size()):
		orte.append(alle[q * alle.size() / mini(zahl, alle.size())])
	print("Balkone zum Betreten: %d, probiert: %d" % [alle.size(), orte.size()])


func _merke(was: String) -> void:
	fehler["%s bei %s" % [was, start.snapped(Vector3.ONE * 0.1)]] = true


## je Balkon 200 Bilder: fallen lassen, ohne Arme gegen die Bruestung, dann mit Armen hinaus
func _probiere() -> bool:
	var sp: CharacterBody3D = spiel.spieler
	var arme: Node3D = sp.arme
	if nr < 0 or t >= 200:
		nr += 1
		t = 0
		if nr >= orte.size():
			print("Balkone: %d probiert, %d mit Armen draussen, Fehler: %d" % [orte.size(), gut_arme, fehler.size()])
			for f in fehler.keys().slice(0, 40):
				print("  ", f)
			quit()
			return true
		start = orte[nr][0]
		if arme.an:
			arme.umschalten()
		arme.modus = "frei"
		sp.global_position = start + Vector3.UP * 0.7
		sp.velocity = Vector3.ZERO
		sp.spitze = start.y
	var raus: Vector3 = orte[nr][1]
	t += 1
	var p := sp.global_position
	spiel.set_physics_process(false)
	if OS.get_environment("SPUR") == str(nr) and t % 10 == 0:
		print(t, " ", (p - start).dot(raus), " ", p.y - start.y, " ", arme.modus, " Wand ", sp.is_on_wall(), " vorn ", [0.3, 0.6, 0.9, 1.2, 1.45, 2.0].map(func(h): var q := _strahl(Vector3(p.x, start.y + h, p.z), Vector3(p.x, start.y + h, p.z) + raus * 1.3, 25); return -1.0 if q.is_empty() else snappedf((q.position - p).dot(raus), 0.01)), " unten ", snappedf(p.y - _strahl(p + Vector3.UP * 0.4, p - Vector3.UP * 9, 25).get("position", p).y, 0.01), " oben ", snappedf(_strahl(p + Vector3.UP * 0.9, p + Vector3.UP * 9, 1).get("position", p).y - start.y, 0.01), " am_boden ", sp.am_boden, " auf ", arme._auf_balkon(p))
	if t <= 100:
		sp.schritt(1.0 / 60.0, raus if t > 30 else Vector3.ZERO, false)
		if t == 30:
			kiste = p.y > start.y + 0.3
		if t == 30 and p.y < start.y - 0.25:
			_merke("faellt durch (%.1f m)" % (start.y - p.y))
			t = 200
		# (von einer Kiste auf dem Balkon darf er ueber die Bruestung steigen)
		if t == 100 and p.y < start.y - 0.3 and not kiste:
			_merke("ohne Arme durch die Bruestung")
			t = 200
	else:
		if t == 101:
			if not arme.an:
				arme.umschalten()
			arme.aus = 1.0
		if arme.modus == "frei":
			sp.schritt(1.0 / 60.0, raus, false)
			arme.pruefe_wand(raus)
		else:
			arme.bewege(1.0 / 60.0, Vector2.ZERO, false)
		arme.takt(1.0 / 60.0, 1.0)
		if t == 200:
			if (p - start).dot(raus) > 1.0:
				gut_arme += 1
			else:
				_merke("%d: mit Armen nicht hinaus (%s, %.1f hinaus, %.1f hoch, Wand %s, Boden %s, auf %s)" % [nr, arme.modus, (p - start).dot(raus), p.y - start.y, sp.get_wall_normal() if sp.is_on_wall() else "-", sp.am_boden, arme._auf_balkon(p)])
	return false
