extends SceneTree
## Pruefung des Verkehrs. TEIL=a: Fahrbahnen frei? b: laeuft er (Unfaelle, Rot, Stau, Zebrastreifen)?
## c: bremst vor mir, auf dem Dach mitfahren, mit den Armen darueber. Leer = alles
## godot --headless --fixed-fps 60 -s tools/verkehr.gd   (OUT=ordner mit Bildschirm: Bilder)

const Plan := preload("res://stadt/plan.gd")
const Block := preload("res://stadt/block.gd")
var spiel: Node
var bild := -5
var schritte: Array = []
var nr := 0
var seit := 0
var gut := 0
var schlecht := 0
var merk := {}
var foto := ""
var warte := 0
var fotos := 0


func _initialize() -> void:
	seed(int(OS.get_environment("SAAT")) + 1)
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)
	var teil := OS.get_environment("TEIL")
	if teil in ["", "a"]: schritte.append([_frei, 10])
	if teil in ["", "b"]:
		for o in [Vector3(-52.2, 0.2, 47), Vector3(-175, 0.2, 47), Vector3(547, 0.2, 47)]:
			schritte.append([_laeuft.bind(o), 3600])
	if teil in ["", "c"]: schritte += [[_bremst, 420], [_dach, 420], [_darueber, 160], [_erwischt, 240], [_seitlich, 240], [_wurf, 420]]


func _pruef(was: String, ok: bool, wert: Variant = "") -> void:
	print("  ", "gut     " if ok else "SCHLECHT", "  ", was, "  ", wert)
	if ok: gut += 1
	else: schlecht += 1


func _hin(p: Vector3, gier: float) -> void:
	var s = spiel.spieler
	s.position = p
	s.velocity = Vector3.ZERO
	s.blick = gier
	s.reset_physics_interpolation()
	spiel.kamera.gier = gier
	spiel.kamera.neigung = 0.15
	spiel.kamera._neu = true
	spiel.stadt.sofort(p)


## Steht irgendwo in der Stadt etwas auf den Fahrspuren oder in den Boegen?
func _frei(b: int) -> void:
	if b == 0:
		spiel.set_process(false)
		spiel.verkehr.ruhe(true)
		for z in Plan.alle():
			if not spiel.stadt._zellen.has(z):
				var n: RefCounted = spiel.stadt._neues_netz()
				Block.baue(z, n)
				spiel.stadt._haenge_an(z, n)
	if b != 8:
		return
	var V = spiel.verkehr
	var frage := PhysicsShapeQueryParameters3D.new()
	frage.shape = BoxShape3D.new()
	frage.shape.size = Vector3(1.9, 1.5, 4.6)
	frage.collision_mask = 1 | 8 | 16
	var raum: PhysicsDirectSpaceState3D = spiel.get_world_3d().direct_space_state
	var strassen := 0
	var im_weg := {}
	var loch := 0
	for i in range(-6, 9):
		for j in range(-5, 6):
			var kn := Vector2i(i, j)
			for r in 4:
				if not Plan.strasse(kn, r):
					continue
				strassen += 1
				for l in 2:
					var punkte := []
					for s in range(9, 116, 2):
						punkte.append([V._ort(kn, r, l, s), V.RICHTUNG[r]])
					var k: Vector2i = kn + V.SCHRITT[r]
					for nach in 4:
						if nach == posmod(r + 2, 4) or not Plan.strasse(k, nach):
							continue
						var p0: Vector3 = V._ort(kn, r, l, 115.0)
						var p2: Vector3 = V._ort(k, nach, l, 9.0)
						var p1: Vector3 = (p0 + p2) * 0.5 if nach == r else p0 + V.RICHTUNG[r] * (p2 - p0).dot(V.RICHTUNG[r])
						for t in 9:
							var u := t / 8.0
							punkte.append([p0 * (1 - u) * (1 - u) + p1 * 2 * u * (1 - u) + p2 * u * u, ((p1 - p0) * (1 - u) + (p2 - p1) * u).normalized()])
					for p in punkte:
						# am Huegel mit der Steigung kippen
						var steil: float = Plan.hang(p[0].x + p[1].x, p[0].z + p[1].z) - Plan.hang(p[0].x - p[1].x, p[0].z - p[1].z)
						frage.transform = Transform3D(Basis(Vector3.UP, atan2(p[1].x, p[1].z)) * Basis(Vector3.RIGHT, -atan(steil * 0.5)), p[0] + Vector3.UP * 1.0)
						if not raum.intersect_shape(frage, 1).is_empty():
							im_weg[Vector3i(p[0])] = r
						if raum.intersect_ray(PhysicsRayQueryParameters3D.create(p[0] + Vector3.UP, p[0] - Vector3.UP * 0.3, 1)).is_empty():
							loch += 1
	print("    ", im_weg.keys().slice(0, 12))
	_pruef("Fahrspuren frei", im_weg.is_empty(), "%d Stellen, %d Strassen" % [im_weg.size(), strassen])
	_pruef("ueberall Boden", loch == 0, loch)
	spiel.verkehr.ruhe(false)
	spiel.set_process(true)


func _laeuft(b: int, o: Vector3) -> void:
	var V = spiel.verkehr
	if b == 0:
		_hin(o, PI)
		for e in V.autos: V._stelle(e, true)
		merk = {"weg": 0.0, "beruehrt": 0, "rot": 0, "alt": {}, "arten": {}, "lang": 0.0, "mensch": 0, "quer": 0, "gebogen": 0}
	if b == 120: _foto("strasse")
	if b == 900: _foto("strasse")
	for e in V.autos:
		merk.weg += e.v / 60.0
		merk.lang = maxf(merk.lang, e.steht)
		merk.gebogen += int(e.kurve and e.nach != e.r and e.u < 0.02)
		var a = merk.alt.get(e.k)
		if a != null and Plan.hat_ampel(e.kn + V.SCHRITT[e.r]) and not e.kurve and a[0] == e.kn and a[1] == e.r and a[2] < 124 - 16.1 - e.lang and e.s >= 124 - 16.1 - e.lang:
			if V.ampel(e.kn + V.SCHRITT[e.r], e.r % 2) == 0:
				merk.rot += 1
				print("      ROT b%d v%.1f nach%d r%d uhr%.1f steht%.0f" % [b, e.v, e.nach, e.r, fposmod(V._uhr(e.kn + V.SCHRITT[e.r]) - (e.r % 2) * V.HALB, V.HALB * 2), e.steht])
		merk.alt[e.k] = [e.kn, e.r, e.s]
	if b % 600 == 599:
		for q in V.autos:
			if q.steht > 18: print("      STAU b%d kn%s r%d l%d s%.0f nach%d kurve%s frei%s steht%.0f ziel%.1f %s" % [b, q.kn, q.r, q.l, q.s, q.nach, q.kurve, q.frei, q.steht, q.ziel_v, q.ort])
	spiel.banden._friede = 1e9          # keine Streife: wer kaempft, liegt auch ohne Auto
	if b % 10 == 0:
		for i in V.autos.size():
			for j in i:
				var x = V.autos[i]
				var y = V.autos[j]
				if x.ort.distance_to(y.ort) < 1.9 or (x.ort.distance_to(y.ort) < 3.9 and absf((x.ort - y.ort).dot(x.h)) > 2.0 and x.h.dot(y.h) > 0.9 and absf((x.ort - y.ort).dot(V.rechts(x.h))) < 1.0):
					merk.beruehrt += 1
					if merk.beruehrt < 6 or merk.beruehrt % 25 == 0:
						for q in [x, y]: print("      b%d kn%s r%d l%d s%.0f nach%d v%.1f kurve%s u%.2f frei%s steht%.0f geist%.1f %s" % [b, q.kn, q.r, q.l, q.s, q.nach, q.v, q.kurve, q.u, q.frei, q.steht, q.geist, q.ort])
		for m in spiel.menschen.liste:
			if m.was == "geht" and m._zebra.is_finite(): merk.quer += 1
			if m.was in ["fliegt", "liegt"]: merk.mensch += 1
	if b == 3599:
		_pruef("Autos da", V.autos.size() >= 18, V.autos.size())
		_pruef("Verkehr fliesst", merk.weg / V.autos.size() > 120.0, "%.0f m je Auto in 60 s, abgebogen %d" % [merk.weg / V.autos.size(), merk.gebogen])
		_pruef("keine Zusammenstoesse", merk.beruehrt == 0, merk.beruehrt)
		_pruef("keiner faehrt bei Rot", merk.rot == 0, merk.rot)
		_pruef("kein Dauerstau", merk.lang < 40.0, "%.0f s" % merk.lang)
		_pruef("Menschen werden nicht angefahren", merk.mensch == 0, "%d (gewartet am Zebrastreifen: %d)" % [merk.mensch, merk.quer])


## Ein Auto allein auf der langen Strasse, faehrt nach -z auf der inneren Spur.
func _ein_auto(z: float) -> Dictionary:
	var V = spiel.verkehr
	V.feste_zahl = 1
	while V.autos.size() > 1:
		V.autos.pop_back().k.queue_free()
	var e: Dictionary = V.autos[0]
	e.merge({"kn": Vector2i(0, 1), "r": 2, "l": 0, "s": 62.0 - z, "kurve": false, "frei": false, "v": 10.0, "will": 10.0, "nach": 2, "steht": 0.0}, true)
	V._setze(e, V._ort(e.kn, 2, 0, e.s), Vector3(0, 0, -1))
	return e


func _bremst(b: int) -> void:
	if b == 0:
		for m in spiel.menschen.liste: m._frisch(); m.position.x += 400
		spiel.menschen.set_process(false)
		_hin(Vector3(-62.0 + 1.9, 0.05, 0), PI)
		merk.e = _ein_auto(45.0)
		merk.nah = 99.0
	var p: Vector3 = spiel.spieler.position
	merk.nah = minf(merk.nah, merk.e.ort.z - p.z)
	if b == 400:
		_foto("bremst")
		_pruef("haelt vor mir", merk.e.v < 0.1 and merk.nah > 2.8, "Abstand %.1f, Tempo %.2f, will %.2f" % [merk.nah - merk.e.lang, merk.e.v, merk.e.ziel_v])


func _dach(b: int) -> void:
	if b == 0:
		_hin(Vector3(-62.0 + 1.9, 3.0, 40.0), PI)
		merk.e = _ein_auto(40.0)
		merk.e.v = 0.0
		merk.e.will = 0.0
	if b == 40: merk.oben = spiel.spieler.position.y
	if b == 41: merk.e.will = 9.0
	if b == 200: _foto("dach")
	if b == 260:
		var d := Vector2(spiel.spieler.position.x - merk.e.ort.x, spiel.spieler.position.z - merk.e.ort.z).length()
		_pruef("steht auf dem Dach", merk.oben > 1.2, "%.2f" % merk.oben)
		_pruef("faehrt mit", d < 1.6 and merk.e.ort.z < 25.0, "Abstand %.2f, Auto bei z %.0f, Hoehe %.2f" % [d, merk.e.ort.z, spiel.spieler.position.y])


func _darueber(b: int) -> void:
	if b == 0:
		_hin(Vector3(-62.0 + 1.9, 0.05, 45), PI)
		if not spiel.arme.an: spiel.steuerung.gedrueckt["arme"] = true
		merk.e = _ein_auto(25.0)
		merk.e.v = 0.0
		merk.e.will = 0.0
		merk.tief = 9.0
	if b > 30: spiel.steuerung.stick = Vector2(0, -1)
	if absf(spiel.spieler.position.z - merk.e.ort.z) < 1.2:
		merk.tief = minf(merk.tief, spiel.spieler.position.y + spiel.spieler.hoch)
		if not merk.has("b"):
			merk.b = 1
			_foto("darueber")
	if b == 159:
		spiel.steuerung.stick = Vector2.ZERO
		_pruef("mit den Armen ueber das Auto", merk.tief > 1.35 and merk.tief < 5.0 and spiel.spieler.position.z < 15.0, "%.2f" % merk.tief)


## Ich falle dicht vor ein schnelles Auto: es wirft mich zur Seite, ich stecke nicht darin.
func _erwischt(b: int) -> void:
	if b == 0:
		if spiel.arme.an: spiel.steuerung.gedrueckt["arme"] = true
	if b == 40:
		_hin(Vector3(-62.0 + 1.9, 0.05, 20), PI)
		merk.e = _ein_auto(24.0)
		merk.hoch = 0.0
	if b > 40: merk.hoch = maxf(merk.hoch, spiel.spieler.position.y)
	if b == 239:
		var w: Vector3 = spiel.spieler.position - merk.e.ort
		var drin: bool = absf(w.x) < 0.9 and absf(w.z) < merk.e.lang and w.y < 0.9
		_pruef("angefahren", merk.hoch > 0.3 and not drin, "Hoehe %.2f, Lage %s" % [merk.hoch, w])


func _seitlich(b: int) -> void:
	if b == 0:
		_hin(Vector3(-62.0 + 5.5, 0.05, 20), -PI * 0.5)
		merk.e = _ein_auto(20.0)
		merk.e.v = 0.0
		merk.e.will = 0.0
		merk.min = 99.0
	spiel.steuerung.stick = Vector2(0, -1) if b > 10 and b < 60 else Vector2.ZERO
	if b < 60: merk.min = minf(merk.min, spiel.spieler.position.x - merk.e.ort.x)
	if b == 60: _pruef("laeuft nicht ins Auto hinein", merk.min > 0.9 and merk.min < 1.6, "%.2f" % merk.min)


func _wurf(b: int) -> void:
	if b == 0:
		_hin(Vector3(-50.0, 0.2, 20), -PI * 0.5)
		merk.e = _ein_auto(20.0)
		merk.e.v = 0.0
		merk.e.will = 0.0
		merk.m = spiel.menschen.liste[0]
		merk.m.position = merk.e.ort + Vector3(3.0, 0.3, 0)
		merk.m.schlag(Vector3(-7, 4, 0), true)
		spiel.menschen.set_process(true)
	if b == 400:
		var w: Vector3 = merk.m.position - merk.e.ort
		_pruef("Mensch liegt nicht im Auto", absf(w.x) > 0.9 or absf(w.z) > merk.e.lang or w.y > 1.2, "%s %s" % [w, merk.m.was])


func _foto(name: String) -> void:
	foto = "%02d_%s" % [fotos, name]
	fotos += 1


func _process(_d: float) -> bool:
	bild += 1
	spiel.menschen.regeln = false
	if foto != "" and OS.get_environment("OUT") != "" and DisplayServer.get_name() != "headless":
		RenderingServer.render_loop_enabled = true
		warte += 1
		if warte >= 4:
			root.get_texture().get_image().save_png(OS.get_environment("OUT") + "/" + foto + ".png")
			foto = ""
			warte = 0
	else:
		foto = ""
		RenderingServer.render_loop_enabled = false
	if bild < 0:
		return false
	if nr >= schritte.size():
		print("Verkehr/Autos: ", gut, " gut, ", schlecht, " schlecht")
		return true
	(schritte[nr][0] as Callable).call(seit)
	seit += 1
	if seit >= schritte[nr][1]:
		seit = 0
		nr += 1
	return false
