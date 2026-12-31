extends Node3D
## Laedt die Zellen um die Figur herum: gebaut wird im Nebenfaden, angehaengt
## in kleinen Schritten. Weit entfernte Zellen werden wieder entfernt.
## Solange die Karte klein genug ist (GANZ), wird am Anfang alles geladen (ui/laden.gd) und bleibt da:
## Nachladen beim Spielen ruckelt. Fernes wird dann nur unsichtbar.

const Plan := preload("res://stadt/plan.gd")
const Block := preload("res://stadt/block.gd")
const Netz := preload("res://bau/netz.gd")
const Material_ := preload("res://bau/material.gd")
const Baum := preload("res://stadt/baum.gd")
const Dinge := preload("res://stadt/dinge.gd")
const Gebacken := preload("res://stadt/gebacken.gd")
const Wurfding := preload("res://stadt/wurfding.gd")

const NAH := 460.0      # bis hier wird geladen (Abstand zur Zellenmitte)
const SOFORT := 210.0   # beim Start gleich, der Rest kommt im Nebenfaden nach
const GANZ := 124        # bis zu so vielen Zellen bleibt die ganze Stadt im Speicher
const WEG := 520.0      # ab hier wieder entfernt
const KLEIN_WEIT := 115.0   # greifbare Dinge bis zu diesem Abstand (Mitte der Zelle)
const MITTEL_WEIT := 75.0   # Gartenmoebel und Aehnliches
const TEIL_WEIT := 48.0     # Kleinteile (in Feldern): so weit ueber den Rand des Stuecks hinaus

## Sparstufen der grossen Formen, siehe netz.gd fern_waehlen()
const FERN := [[0.3, 0.14], [0.75, 0.3], [1.6, 0.6]]

var _zellen := {}       # Vector2i -> Node3D
var _dinge := {}        # Vector2i -> Liste der greifbaren Dinge (stadt/dinge.gd)
var ampeln := {}        # Vector2i -> Lampen der Ampeln (kern/verkehr.gd)
var ampeln_neu := false
var tueren := {}        # Vector2i -> Haustueren (kern/haeuser.gd)
var flaechen := {}      # Vector2i -> Hauswaende und Scheiben (kern/schaden.gd)
var _auftraege := {}    # Vector2i -> {id, netz}
var _alles := false     # ganze Stadt geladen
var versteckt := false  # im Bunker: nichts von der Stadt zeichnen (kern/bunker.gd)
var _baustelle := {}    # die Zelle, die gerade angehaengt wird


func _soll(z: Vector2i, pos: Vector3, weit: float) -> bool:
	var m := Plan.mitte(z)
	return Vector2(m.x - pos.x, m.z - pos.z).length() < weit


## Am Anfang: alles in der Naehe sofort bauen (alle Faeden gleichzeitig).
func sofort(pos: Vector3) -> void:
	var neu := {}
	for z in Plan.alle():
		if _soll(z, pos, SOFORT) and not _zellen.has(z):
			if Gebacken.hat(z):
				_haenge_an(z, Gebacken.zelle(z))
				continue
			var n := _neues_netz()
			neu[z] = [n, WorkerThreadPool.add_task(_baue.bind(z, n), true)]
	for z in neu:
		WorkerThreadPool.wait_for_task_completion(neu[z][1])
		_haenge_an(z, neu[z][0])


## Ein Netz fuer die grossen Formen, eines fuer Kleinteile (nur nah sichtbar, ohne Schatten).
func _neues_netz() -> RefCounted:
	var n := Netz.new()
	n.klein = Netz.new()
	n.mittel = Netz.new()
	n.mittel.klein = n.klein
	return n


## Im Nebenfaden: fertige Zelle lesen.
static func _lies(z: Vector2i, n: RefCounted) -> void:
	var g := Gebacken.zelle(z)
	for paar in [[n, g], [n.klein, g.klein]]:
		paar[0].teile = paar[1].teile
		for l in Gebacken.LISTEN:
			paar[0].set(l, paar[1].get(l))
	n.mittel.teile = g.mittel.teile


## Im Nebenfaden: rechnen und in Felder teilen.
static func _baue(z: Vector2i, n: RefCounted) -> void:
	Block.baue(z, n)
	var m := Plan.mitte(z)
	n.felder(m, 2, Plan.RASTER)
	for t in n.teile:
		t.schatten_waehlen(0.6)
		t.fern_waehlen(FERN)
	if not n.mittel.leer():
		n.mittel.felder(m, 4, Plan.RASTER)
		for t in n.mittel.teile:
			t.schatten_waehlen(0.8)
	if n.klein.teile.is_empty():
		n.klein.felder(m, 3 if n.mittel.leer() else 5, Plan.RASTER)


## Ladebild: baut die ganze Stadt mit mehreren Faeden. Gibt zurueck, wie weit es ist (1 = fertig).
func lade(pos: Vector3) -> float:
	var alle := Plan.alle()
	if alle.size() > GANZ:
		sofort(pos)
		return 1.0
	var ab := Time.get_ticks_usec()
	# fertig gerechnete Zellen nur lesen (tools/backen.gd): auf dem iPhone viel schneller als bauen
	for z in alle:
		if not _zellen.has(z) and Gebacken.hat(z):
			_haenge_an(z, Gebacken.zelle(z))
			if Time.get_ticks_usec() - ab > 40000:
				return minf(float(_zellen.size()) / alle.size(), 0.99)
	for z in _auftraege.keys():
		var a: Dictionary = _auftraege[z]
		if WorkerThreadPool.is_task_completed(a.id):
			WorkerThreadPool.wait_for_task_completion(a.id)
			_auftraege.erase(z)
			_haenge_an(z, a.netz)
			if Time.get_ticks_usec() - ab > 25000:
				break
	# nicht alles gleichzeitig: jede angefangene Zelle braucht viel Speicher
	var frei := clampi(OS.get_processor_count() - 1, 2, 5) - _auftraege.size()
	for z in alle:
		if frei <= 0:
			break
		if not _zellen.has(z) and not _auftraege.has(z):
			var n := _neues_netz()
			_auftraege[z] = {"netz": n, "id": WorkerThreadPool.add_task(_baue.bind(z, n), true)}
			frei -= 1
	if _zellen.size() >= alle.size():
		_alles = true
		for z in _zellen:
			_zellen[z].visible = _soll(z, pos, NAH)
		return 1.0
	return float(_zellen.size()) / alle.size()


func verstecke(ja: bool, pos: Vector3) -> void:
	versteckt = ja
	for z in _zellen:
		_zellen[z].visible = not ja and _soll(z, pos, NAH)


func schritt(pos: Vector3) -> void:
	if versteckt:
		return
	if _alles:
		for z in _zellen:
			var k: Node3D = _zellen[z]
			if k.visible != _soll(z, pos, WEG if k.visible else NAH):
				k.visible = not k.visible
				break            # je Bild nur eine
		return
	# immer nur eine Zelle berechnen (die naechste zuerst): mehr Faeden nehmen dem Bild die Kerne weg
	if _auftraege.size() < 1:
		var beste := Vector2i.ZERO
		var nah := NAH
		for z in Plan.alle():
			if not _zellen.has(z) and not _auftraege.has(z):
				var m := Plan.mitte(z)
				var d := Vector2(m.x - pos.x, m.z - pos.z).length()
				if d < nah:
					nah = d
					beste = z
		if nah < NAH:
			var n := _neues_netz()
			var tun := _lies.bind(beste, n) if Gebacken.hat(beste) else _baue.bind(beste, n)
			_auftraege[beste] = {"netz": n, "id": WorkerThreadPool.add_task(tun)}
	for z in _zellen.keys():
		if not _soll(z, pos, WEG):
			(_zellen[z] as Node).queue_free()
			_zellen.erase(z)
			_dinge.erase(z)
			ampeln.erase(z)
			flaechen.erase(z)
			tueren.erase(z)
			ampeln_neu = true
			break                # je Bild nur eine
	# eine angefangene Zelle in kleinen Schritten fertig machen, hoechstens 2 ms je Bild
	if _baustelle.is_empty():
		for z in _auftraege.keys():
			var a: Dictionary = _auftraege[z]
			if WorkerThreadPool.is_task_completed(a.id):
				WorkerThreadPool.wait_for_task_completion(a.id)
				a.fertig = true
				_baustelle = {"z": z, "netz": a.netz, "knoten": Node3D.new(), "nr": 0}
				_baustelle.schritte = _schritte(z, a.netz, _baustelle.knoten)
				break
		return
	var b := _baustelle
	var ab := Time.get_ticks_usec()
	while b.nr < b.schritte.size():
		(b.schritte[b.nr] as Callable).call()
		b.nr += 1
		if Time.get_ticks_usec() - ab > 2000:
			break
	if b.nr >= b.schritte.size():
		_auftraege.erase(b.z)
		_baustelle = {}


## Alles auf einmal (nur beim Start).
func _haenge_an(z: Vector2i, n: RefCounted) -> void:
	for s: Callable in _schritte(z, n, Node3D.new()):
		s.call()


## Eine Zelle entsteht in vielen kleinen Schritten - sonst ruckelt es beim Nachladen.
func _schritte(z: Vector2i, n: RefCounted, knoten: Node3D) -> Array:
	knoten.name = "Zelle_%d_%d" % [z.x, z.y]
	var aus: Array = []
	for t in (n.teile if not n.teile.is_empty() else [n]):
		aus.append(_gross.bind(t, knoten))
	for t in n.mittel.teile:
		aus.append(_gross.bind(t, knoten, MITTEL_WEIT))
	for t in (n.klein.teile if not n.klein.teile.is_empty() else [n.klein]):
		aus.append(_fein.bind(t, knoten))
	# Ebenen: 1 = Haeuser und Boden, 8 = Schmales (Masten), 16 = Niedriges (die Arme tragen mich
	# darueber), 32 = Balkone und Feuerleitern (nur fuer das Klettern)
	var schmal: Array = n.duenn + n.klein.duenn
	for e in [[n.kisten, 1], [schmal.filter(func(k): return k[1].y > 1.2), 8], [schmal.filter(func(k): return k[1].y <= 1.2), 16], [n.huelle, 32]]:
		for i in range(0, e[0].size(), 90):
			aus.append(func(): knoten.add_child(_festkoerper(e[0].slice(i, i + 90), e[1])))
	if not n.balkone.is_empty():
		aus.append(func(): knoten.add_child(_balkone(n.balkone)))
	if not n.daecher.is_empty():
		aus.append(func(): knoten.add_child(_daecher(n.daecher)))
	var dinge: Array = []
	aus.append(func(): dinge.append_array(Dinge.stelle(n.dinge + n.klein.dinge, knoten, KLEIN_WEIT)))
	aus.append(func():
		for mm in Baum.kronen(n.baeume + n.klein.baeume):
			knoten.add_child(mm))
	aus.append(func():
		add_child(knoten)
		_dinge[z] = dinge
		ampeln[z] = n.ampeln + n.klein.ampeln
		ampeln_neu = true
		tueren[z] = n.tueren
		flaechen[z] = n.flaechen + n.klein.flaechen
		_zellen[z] = knoten)
	return aus


func _gross(t: RefCounted, knoten: Node3D, weit := 0.0) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = t if t is ArrayMesh else t.netz(Material_.welt)
	if weit > 0.0:
		mi.visibility_range_end = weit + mi.mesh.get_aabb().size.length() * 0.5
	knoten.add_child(mi)


func _fein(t: RefCounted, knoten: Node3D) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = t if t is ArrayMesh else t.netz(Material_.welt)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = TEIL_WEIT + mi.mesh.get_aabb().size.length() * 0.5
	knoten.add_child(mi)


static func _festkoerper(kisten: Array, ebene: int) -> StaticBody3D:
	var fest := StaticBody3D.new()
	fest.collision_layer = ebene
	fest.collision_mask = 0
	for k in kisten:
		var form := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = k[1]
		form.shape = b
		form.position = k[0]
		form.rotation = Vector3(0, k[2], k[3] if k.size() > 3 else 0.0)
		fest.add_child(form)
	return fest


## Alle Balkone einer Zelle als ein Koerper (Ebene 1)
static func _balkone(ecken: PackedVector3Array) -> StaticBody3D:
	var fest := StaticBody3D.new()
	fest.collision_mask = 0
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(ecken)
	var form := CollisionShape3D.new()
	form.shape = s
	fest.add_child(form)
	return fest


static func _daecher(liste: Array) -> StaticBody3D:
	var fest := StaticBody3D.new()
	fest.collision_mask = 0
	for ecken: PackedVector3Array in liste:
		var form := CollisionShape3D.new()
		var s := ConvexPolygonShape3D.new()
		s.points = ecken
		form.shape = s
		fest.add_child(form)
	return fest


## Greifbare Dinge im Umkreis.
func dinge_nah(p: Vector3, weit: float) -> Array:
	var aus: Array = []
	for z in _dinge:
		var m := Plan.mitte(z)
		if absf(m.x - p.x) > Plan.RASTER + weit or absf(m.z - p.z) > Plan.RASTER + weit:
			continue
		for d in _dinge[z]:
			if d.art != "" and (d.ort as Vector3).distance_squared_to(p) < weit * weit:
				aus.append(d)
	return aus


## Nimmt ein Ding aus der Stadt und macht einen eigenen Gegenstand daraus.
func nimm(d: Dictionary, welt: Node3D) -> Node3D:
	var w := Wurfding.new()
	w.art = d.art
	w.farbe = d.farbe
	w.welt = welt
	d.art = ""
	d.mm.set_instance_transform(d.nr, Transform3D(Basis().scaled(Vector3.ONE * 0.0001), d.ort))
	d.form.set_deferred("disabled", true)
	add_child(w)
	w.global_transform = d.lage
	return w


func _exit_tree() -> void:
	if not _baustelle.is_empty():
		_baustelle.knoten.free()
	for a in _auftraege.values():
		if not a.has("fertig"):
			WorkerThreadPool.wait_for_task_completion(a.id)
	_auftraege.clear()
