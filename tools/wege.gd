extends SceneTree
## Berechnet das Wegenetz der Menschen aus der gebauten Stadt -> stadt/wege.res
## godot --headless -s tools/wege.gd   (nach jeder Aenderung an Gehwegen, Plaetzen, Moebeln, Vierteln)

const Plan := preload("res://stadt/plan.gd")
const Wege := preload("res://stadt/wege.gd")
const Netz := preload("res://bau/netz.gd")
const Block := preload("res://stadt/block.gd")
const Innen := preload("res://stadt/innen.gd")
const FEST := 1 | 8 | 16 | 64

var spiel: Node
var bild := 0
var raum: PhysicsDirectSpaceState3D
var x0 := 0
var z0 := 0
var breit := 0
var tief := 0
var hoch := PackedFloat32Array()     # Bodenhoehe je Meter, -99 = nicht begehbar
var frei := PackedFloat32Array()     # Abstand zum naechsten Hindernis
var plaetze: Array = []


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)


func _process(_d: float) -> bool:
	bild += 1
	if bild == 1:
		_stadt()
	if bild < 5:
		return false
	raum = spiel.get_world_3d().direct_space_state
	_raster()
	_netz()
	return true


func _stadt() -> void:
	spiel.verkehr.ruhe(true)      # fahrende Autos sind keine Hindernisse
	spiel.set_process(false)
	spiel.set_physics_process(false)
	for z in Plan.alle():
		var n: RefCounted = spiel.stadt._neues_netz()
		Block.baue(z, n)
		plaetze += n.plaetze + n.klein.plaetze
		for e: Array in n.tueren:
			_zu(e)
		if spiel.stadt._zellen.has(z):
			continue
		spiel.stadt._haenge_an(z, n)


## Begehbare Haeuser sind fuer die Wege massiv: Leute darin stellt kern/haeuser.gd auf
func _zu(e: Array) -> void:
	var laden: bool = e.size() == 2
	var von := Vector3(0, -0.5, Innen.LADEN_T) if laden else Vector3(-7.5 if e[3] else -Innen.X, -e[1] - 0.5, Innen.TIEF)
	var bis := Vector3(Innen.LADEN_B, 4.0, -0.05) if laden else Vector3(7.5 if e[4] else Innen.X, 6.0, -0.05)
	var k := StaticBody3D.new()
	var f := CollisionShape3D.new()
	f.shape = BoxShape3D.new()
	f.shape.size = bis - von
	f.position = (von + bis) * 0.5
	k.add_child(f)
	k.transform = e[0]
	spiel.add_child(k)


## Fahrbahn einer Strasse? (Zebrastreifen kommen spaeter einzeln dazu)
func _strasse(x: float, z: float) -> bool:
	var half := Plan.FAHRBAHN * 0.5
	var i = _v_strasse(x, z)
	if i != null and absf(x - _mitte(i)) < half + 0.1:
		return true
	var j = _h_strasse(z)
	var spalte := roundi(x / Plan.RASTER)
	if j != null and absf(z - _mitte(j)) < half + 0.1:
		return _hat_h(spalte, j)
	return false


static func _mitte(i: int) -> float:
	return (i - 0.5) * Plan.RASTER


func _v_strasse(x: float, z: float) -> Variant:
	var i := roundi(x / Plan.RASTER + 0.5)
	if absf(z) > Plan.HUEGEL_Z - 1.0:
		if Plan.viertel(Vector2i(i, -3)) == "kaskade" and z < 0.0 and z > -Plan.HUEGEL_Z - Plan.BLOCK:
			return null
		return i if not Plan.viertel(Vector2i(i, clampi(roundi(z / Plan.RASTER), -4, 4))) in ["", "koloss", "kueste"] else null
	# links von Spalte i: nicht in der Altstadt selbst
	return i if Plan.gibt(Vector2i(i, 0)) and Plan.viertel(Vector2i(i, 0)) != "altstadt" else null


func _h_strasse(z: float) -> Variant:
	return roundi(z / Plan.RASTER + 0.5)


func _hat_h(spalte: int, j: int) -> bool:
	if j > Plan.HUEGEL_REIHE or j < -2:
		var v := Plan.viertel(Vector2i(spalte, clampi(j, -4, 4)))
		return v in ["siedlung", "villen", "kaskade"] or v == "schlucht" and Plan.BRUECKEN.has(j)
	var v := Plan.viertel(Vector2i(spalte, clampi(j, -2, 2)))
	if v == "fluss":
		return Plan.BRUECKEN.has(j)
	return not v in ["", "altstadt", "kai", "kueste"]


func _strahl(a: Vector3, b: Vector3, maske := FEST) -> Dictionary:
	return raum.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, maske))


func _im_becken(x: float, z: float) -> bool:
	for p in plaetze:
		if p[0] == "pool":
			var t: Transform3D = p[1]
			if absf(x - t.origin.x) < t.basis.x.length() + 0.8 and absf(z - t.origin.z) < t.basis.z.length() + 0.8:
				return true
	return false


func _raster() -> void:
	var g := Plan.grenze(true)
	x0 = floori(g.position.x)
	z0 = floori(g.position.y)
	breit = ceili(g.size.x)
	tief = ceili(g.size.y)
	hoch.resize(breit * tief)
	hoch.fill(-99.0)
	frei.resize(breit * tief)
	frei.fill(0.0)
	var form := CapsuleShape3D.new()
	form.radius = 0.33
	form.height = 1.6
	var frage := PhysicsShapeQueryParameters3D.new()
	frage.shape = form
	frage.collision_mask = FEST
	for i in breit:
		var x := x0 + i + 0.5
		var oben := 7.0 if Plan.im_nassen(x, 12.0, z0 + tief * 0.5) else 2.6
		for j in tief:
			var z := z0 + j + 0.5
			if not Plan.drin(x, z):
				continue
			if z < -Plan.HUEGEL_Z and _im_becken(x, z):
				continue
			var am := Plan.hoehe(x, z)
			var h := _strahl(Vector3(x, am + oben, z), Vector3(x, am - 4.4, z))
			if not h.is_empty() and am < 0.0 and h.position.y < Plan.WASSER_Y + 0.5:
				continue             # Strand unter Wasser
			if h.is_empty() or h.normal.y < 0.85 or _strasse(x, z) and h.position.y < am + 6.0:
				continue
			if (h.collider as CollisionObject3D).collision_layer & (8 | 16):
				continue             # auf Baenken, Kisten und Tonnen laeuft niemand
			# zwischen den Wellen steht niemand: im Nassen nur auf Festem ueber Wasser
			frage.transform = Transform3D(Basis(), h.position + Vector3.UP * 1.0)
			if raum.intersect_shape(frage, 1).is_empty():
				hoch[i * tief + j] = h.position.y
	# Abstand zum naechsten Hindernis, bis 3 m
	for i in range(1, breit - 1):
		for j in range(1, tief - 1):
			var o := i * tief + j
			if hoch[o] < -90.0:
				continue
			var d := 3.0
			for a in range(-3, 4):
				for b in range(-3, 4):
					var ii := i + a
					var jj := j + b
					if ii < 0 or jj < 0 or ii >= breit or jj >= tief or absf(hoch[ii * tief + jj] - hoch[o]) > 0.35 + 0.35 * (absf(a) + absf(b)):
						d = minf(d, sqrt(a * a + b * b) - 0.5)
			frei[o] = d
	var zahl := 0
	for h in hoch:
		zahl += int(h > -90.0)
	print("begehbar: ", zahl, " m2")


func _kachel(p: Vector3) -> int:
	return floori(p.x - x0) * tief + floori(p.z - z0)


## Kommt man geradeaus von a nach b?
func _gerade(a: Vector3, b: Vector3, zebra: bool) -> bool:
	var l := a.distance_to(b)
	if not zebra:
		for i in range(1, int(l * 2.0)):
			var p := a.lerp(b, i / (l * 2.0))
			var k := _kachel(p)
			if hoch[k] < -90.0 or frei[k] < 0.45 or absf(hoch[k] - p.y) > 0.45:
				return false
	var form := CapsuleShape3D.new()
	form.radius = 0.26
	form.height = 1.4
	var frage := PhysicsShapeQueryParameters3D.new()
	frage.shape = form
	frage.collision_mask = FEST
	frage.transform = Transform3D(Basis(), a + Vector3.UP * (1.12 if absf(a.y - b.y) > 0.05 else 1.0))      # auf Ebenem auch niedrige Stuehle sehen
	frage.motion = b - a
	return raum.cast_motion(frage)[0] >= 1.0


func _netz() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var orte: Array[Vector3] = []
	var gitter := {}          # Vector2i (4 m) -> Punkte
	var kanten: Array = []    # je Punkt {anderer: zebra}
	var setze := func(p: Vector3) -> int:
		orte.append(p)
		kanten.append({})
		(gitter.get_or_add(Vector2i(floori(p.x / 4.0), floori(p.z / 4.0)), []) as Array).append(orte.size() - 1)
		return orte.size() - 1
	var umher := func(p: Vector3, weit: float) -> Array:
		var aus := []
		var r := ceili(weit / 4.0)
		for a in range(-r, r + 1):
			for b in range(-r, r + 1):
				for k in gitter.get(Vector2i(floori(p.x / 4.0) + a, floori(p.z / 4.0) + b), []):
					if orte[k].distance_to(p) < weit:
						aus.append(k)
		return aus
	# Zebrastreifen: je zwei Punkte auf den Gehwegen gegenueber
	var streifen := 0
	var seite := Plan.FAHRBAHN * 0.5 + 1.1
	for i in range(-5, 8):
		for j in range(-5, 6):
			for e in [-1.0, 1.0]:
				var laengs: float = e * (Plan.STRASSE * 0.5 + 1.7)     # knapp hinter der Kreuzung
				var paare := [
					[Vector3(_mitte(i) - seite, 0, _mitte(j) + laengs), Vector3(_mitte(i) + seite, 0, _mitte(j) + laengs), _v_strasse(_mitte(i), _mitte(j) + laengs) != null and Plan.drin(_mitte(i), _mitte(j) + laengs)],
					[Vector3(_mitte(i) + laengs, 0, _mitte(j) - seite), Vector3(_mitte(i) + laengs, 0, _mitte(j) + seite), Plan.drin(_mitte(i) + laengs, _mitte(j)) and _hat_h(i if e > 0.0 else i - 1, j)]]
				for q in paare:
					if not q[2]:
						continue
					var enden := []
					for p: Vector3 in [q[0], q[1]]:
						# kleine Verschiebung, falls dort etwas steht
						for v: Vector3 in [Vector3.ZERO, Vector3(0.5, 0, 0), Vector3(-0.5, 0, 0), Vector3(0, 0, 0.5), Vector3(0, 0, -0.5), Vector3(0.9, 0, 0), Vector3(-0.9, 0, 0), Vector3(0, 0, 0.9), Vector3(0, 0, -0.9)]:
							var w := p + v
							if w.x < x0 or w.z < z0 or w.x >= x0 + breit or w.z >= z0 + tief:
								continue
							var h := hoch[_kachel(w)]
							if h > -90.0:
								enden.append(Vector3(w.x, h, w.z))
								break
					if enden.size() == 2 and absf(enden[0].y - enden[1].y) < 0.5 and _gerade(enden[0], enden[1], true):
						var a: int = setze.call(enden[0])
						var b: int = setze.call(enden[1])
						kanten[a][b] = 1
						kanten[b][a] = 1
						streifen += 1
	# Punkte verteilen: erst wo viel Platz ist, dann die engeren Stellen
	var folge := range(breit * tief)
	folge = folge.filter(func(k): return frei[k] >= 0.45)
	for k in range(folge.size() - 1, 0, -1):
		var t := rng.randi_range(0, k)
		var m: int = folge[k]
		folge[k] = folge[t]
		folge[t] = m
	for stufe in [[2.4, 6.0], [1.4, 4.2], [0.9, 3.4], [0.45, 2.8]]:
		for k: int in folge:
			if frei[k] < stufe[0]:
				continue
			var p := Vector3(x0 + floori(k / float(tief)) + 0.5, hoch[k], z0 + k % tief + 0.5)
			if umher.call(p, stufe[1]).is_empty():
				setze.call(p)
	# Verbindungen: zu nahen Punkten, aber nicht zwei fast in dieselbe Richtung
	for a in orte.size():
		var nahe: Array = umher.call(orte[a], 9.5)
		nahe.sort_custom(func(x, y): return orte[x].distance_squared_to(orte[a]) < orte[y].distance_squared_to(orte[a]))
		var richtungen := []
		for b: int in nahe:
			if b == a or absf(orte[a].y - orte[b].y) > 0.5 * orte[a].distance_to(orte[b]):
				continue
			var r := Vector2(orte[b].x - orte[a].x, orte[b].z - orte[a].z).normalized()
			if richtungen.any(func(q): return q.dot(r) > 0.86):
				continue
			if kanten[a].has(b) or _gerade(orte[a], orte[b], false):
				richtungen.append(r)
				if not kanten[a].has(b):
					kanten[a][b] = 0
					kanten[b][a] = 0
			if richtungen.size() >= 6:
				break
	# nur zusammenhaengende groessere Stuecke behalten
	var teil := PackedInt32Array()
	teil.resize(orte.size())
	teil.fill(-1)
	var groessen := []
	for a in orte.size():
		if teil[a] >= 0:
			continue
		var offen := [a]
		teil[a] = groessen.size()
		var g := 0
		while not offen.is_empty():
			var q: int = offen.pop_back()
			g += 1
			for b in kanten[q]:
				if teil[b] < 0:
					teil[b] = groessen.size()
					offen.append(b)
		groessen.append(g)
	var neu := {}
	var w := Wege.new()
	for a in orte.size():
		if groessen[teil[a]] >= (100 if orte[a].z < -Plan.HUEGEL_Z else 15):     # im Reichenviertel nicht auf Mauern und Hecken
			neu[a] = neu.size()
			w.orte.append(orte[a])
			w.raum.append(clampf(frei[_kachel(orte[a])] - 0.35, 0.0, 2.2))
	for a in orte.size():
		if not neu.has(a):
			continue
		w.ab.append(w.nach.size())
		for b in kanten[a]:
			w.nach.append(neu[b])
			w.zebra.append(kanten[a][b])
	w.ab.append(w.nach.size())
	w.ordne()
	var sortiert := groessen.duplicate()
	sortiert.sort()
	sortiert.reverse()
	print("Punkte ", w.orte.size(), " von ", orte.size(), "  Verbindungen ", w.nach.size() / 2, "  Zebrastreifen ", streifen, "  Stuecke ", sortiert.slice(0, 12))
	_plaetze(w, rng)
	var fehler := ResourceSaver.save(w, "res://stadt/wege.res", ResourceSaver.FLAG_COMPRESS)
	print("gespeichert: ", error_string(fehler), "  ", FileAccess.get_file_as_bytes("res://stadt/wege.res").size() / 1024, " KB")
	if OS.get_environment("KARTE") != "":
		_karte(w)


func _plaetze(w: Resource, rng: RandomNumberGenerator) -> void:
	var zahl := []
	zahl.resize(Wege.ARTEN.size())
	zahl.fill(0)
	var dazu := func(art: int, ort: Vector3, blick: float, weit: float) -> void:
		var n: Array = w.nah(ort, weit, 1)
		if n.is_empty():
			return
		w.platz_art.append(art)
		w.platz_ort.append(ort)
		w.platz_blick.append(blick)
		w.platz_punkt.append(n[0])
		zahl[art] += 1
	for p in plaetze:
		var t: Transform3D = p[1]
		if p[0] in ["becken", "trampolin", "glut"]:
			w.get({"becken": "becken", "trampolin": "trampoline", "glut": "glut"}[p[0]]).append(t.origin)
			continue
		if p[0] in ["pool", "brunnen"]:
			w.get({"pool": "pools", "brunnen": "brunnen"}[p[0]]).append_array([t.origin, Vector3(t.basis.x.length(), 0, t.basis.z.length())])
			continue
		if p[0] == "musik":
			w.musik.append(t.origin)
			continue
		var v := t.basis.z
		# der Boden darunter: manche Moebel stehen 15 cm versetzt
		dazu.call(Wege.ARTEN.find(p[0]), t.origin, atan2(v.x, v.z), 5.0)
	# mit dem Ruecken zur Wand
	for i in w.orte.size():
		if rng.randf() > 0.22:
			continue
		var o: Vector3 = w.orte[i]
		var ab: float = rng.randf() * TAU
		for k in 8:
			var r := Vector3(sin(ab + k * TAU / 8.0), 0, cos(ab + k * TAU / 8.0))
			var h := _strahl(o + Vector3.UP * 1.2, o + Vector3.UP * 1.2 + r * 2.6, 1)
			if h.is_empty() or absf(h.normal.y) > 0.2 or _strahl(o + Vector3.UP * 0.4, o + Vector3.UP * 0.4 + r * 2.8, 1).is_empty():
				continue
			var q: Vector3 = h.position + h.normal * 0.42
			q.y = o.y
			var form := PhysicsShapeQueryParameters3D.new()
			form.shape = CapsuleShape3D.new()
			form.shape.radius = 0.25
			form.shape.height = 1.5
			form.collision_mask = FEST
			form.transform = Transform3D(Basis(), q + Vector3.UP * 0.95)
			if raum.intersect_shape(form, 1).is_empty():
				dazu.call(3, q, atan2(h.normal.x, h.normal.z), 4.0)
			break
	print("Plaetze ", zahl, " ", Wege.ARTEN)


func _karte(w: Resource) -> void:
	var b := Image.create(breit * 2, tief * 2, false, Image.FORMAT_RGB8)
	for i in breit * 2:
		for j in tief * 2:
			b.set_pixel(i, j, Color(0.25, 0.27, 0.3) if hoch[(i / 2) * tief + j / 2] > -90.0 else Color(0.08, 0.08, 0.1))
	for i in w.orte.size():
		for k in range(w.ab[i], w.ab[i + 1]):
			var a: Vector3 = w.orte[i]
			var c: Vector3 = w.orte[w.nach[k]]
			for t in 24:
				var p := a.lerp(c, t / 24.0)
				b.set_pixel(clampi(int((p.x - x0) * 2), 0, breit * 2 - 1), clampi(int((p.z - z0) * 2), 0, tief * 2 - 1), Color(1, 0.8, 0.2) if w.zebra[k] else Color(0.2, 0.75, 0.5))
	for i in w.platz_ort.size():
		var p: Vector3 = w.platz_ort[i]
		b.set_pixel(int((p.x - x0) * 2), int((p.z - z0) * 2), [Color.CYAN, Color.MAGENTA, Color.RED, Color.WHITE][mini(w.platz_art[i], 3)])
	b.save_png(OS.get_environment("KARTE"))
