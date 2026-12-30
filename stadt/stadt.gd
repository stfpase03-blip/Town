extends Node3D
## Laedt die Zellen um die Figur herum: gebaut wird im Nebenfaden, angehaengt
## hoechstens eine Zelle je Bild. Weit entfernte Zellen werden wieder entfernt.

const Plan := preload("res://stadt/plan.gd")
const Block := preload("res://stadt/block.gd")
const Netz := preload("res://bau/netz.gd")
const Material_ := preload("res://bau/material.gd")
const Baum := preload("res://stadt/baum.gd")
const Dinge := preload("res://stadt/dinge.gd")
const Wurfding := preload("res://stadt/wurfding.gd")

const NAH := 460.0      # bis hier wird geladen (Abstand zur Zellenmitte)
const SOFORT := 210.0   # beim Start gleich, der Rest kommt im Nebenfaden nach
const WEG := 520.0      # ab hier wieder entfernt
const SCHRITTE := 4
const BAUM_WEIT := 230.0
const KLEIN_WEIT := 115.0   # Kleinteile bis zu diesem Abstand (Mitte der Zelle)
const TEIL_WEIT := 48.0     # Kleinteile in Stuecken (Altstadt): so weit ueber den Rand des Stuecks hinaus

var _zellen := {}       # Vector2i -> Node3D
var _dinge := {}        # Vector2i -> Liste der greifbaren Dinge (stadt/dinge.gd)
var ampeln := {}        # Vector2i -> Lampen der Ampeln (kern/verkehr.gd)
var ampeln_neu := false
var _auftraege := {}    # Vector2i -> {id, netz}
var _baustelle := {}    # die Zelle, die gerade angehaengt wird


func _soll(z: Vector2i, pos: Vector3, weit: float) -> bool:
	var m := Plan.mitte(z)
	return Vector2(m.x - pos.x, m.z - pos.z).length() < weit


## Am Anfang: alles in der Naehe sofort bauen.
func sofort(pos: Vector3) -> void:
	for z in Plan.alle():
		if _soll(z, pos, SOFORT) and not _zellen.has(z):
			var n := _neues_netz()
			Block.baue(z, n)
			_haenge_an(z, n)


## Ein Netz fuer die grossen Formen, eines fuer Kleinteile (nur nah sichtbar, ohne Schatten).
func _neues_netz() -> RefCounted:
	var n := Netz.new()
	n.klein = Netz.new()
	return n


func schritt(pos: Vector3) -> void:
	for z in Plan.alle():
		if not _zellen.has(z) and not _auftraege.has(z) and _soll(z, pos, NAH):
			var n := _neues_netz()
			_auftraege[z] = {"netz": n, "id": WorkerThreadPool.add_task(Block.baue.bind(z, n))}
	for z in _zellen.keys():
		if not _soll(z, pos, WEG):
			(_zellen[z] as Node).queue_free()
			_zellen.erase(z)
			_dinge.erase(z)
			ampeln.erase(z)
			ampeln_neu = true
	# eine angefangene Zelle erst fertig machen, immer nur ein Schritt je Bild
	if not _baustelle.is_empty():
		var b := _baustelle
		_teil(b.nr, b.z, b.netz, b.knoten)
		b.nr += 1
		if b.nr >= SCHRITTE:
			_auftraege.erase(b.z)
			_baustelle = {}
		return
	for z in _auftraege.keys():
		var a: Dictionary = _auftraege[z]
		if WorkerThreadPool.is_task_completed(a.id):
			WorkerThreadPool.wait_for_task_completion(a.id)
			a.fertig = true
			_baustelle = {"z": z, "netz": a.netz, "knoten": Node3D.new(), "nr": 0}
			return


## Alles auf einmal (nur beim Start).
func _haenge_an(z: Vector2i, n: RefCounted) -> void:
	var knoten := Node3D.new()
	for s in SCHRITTE:
		_teil(s, z, n, knoten)


## Eine Zelle entsteht in kleinen Schritten, einer je Bild - sonst ruckelt es beim Nachladen.
func _teil(nr: int, z: Vector2i, n: RefCounted, knoten: Node3D) -> void:
	match nr:
		0:
			knoten.name = "Zelle_%d_%d" % [z.x, z.y]
			var mi := MeshInstance3D.new()
			mi.mesh = n.netz(Material_.welt)
			knoten.add_child(mi)
		1:
			var geteilt: bool = not n.klein.teile.is_empty()
			for t in (n.klein.teile if geteilt else [n.klein]):
				var fein := MeshInstance3D.new()
				fein.mesh = t.netz(Material_.welt)
				fein.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				fein.visibility_range_end = KLEIN_WEIT
				if geteilt:
					fein.visibility_range_end = TEIL_WEIT + fein.mesh.get_aabb().size.length() * 0.5
				knoten.add_child(fein)
		2:
			knoten.add_child(_festkoerper(n.kisten, 1))
			# Ebenen: 1 = Haeuser und Boden, 8 = Schmales (Masten), 16 = Niedriges (die Arme tragen mich
			# darueber), 32 = Balkone und Feuerleitern (nur fuer das Klettern)
			var schmal: Array = n.duenn + n.klein.duenn
			knoten.add_child(_festkoerper(schmal.filter(func(k): return k[1].y > 1.2), 8))
			knoten.add_child(_festkoerper(schmal.filter(func(k): return k[1].y <= 1.2), 16))
			if not n.huelle.is_empty():
				knoten.add_child(_festkoerper(n.huelle, 32))
			if not n.daecher.is_empty():
				knoten.add_child(_daecher(n.daecher))
		3:
			var dinge: Array = Dinge.stelle(n.dinge + n.klein.dinge, knoten, KLEIN_WEIT)
			for mm in Baum.kronen(n.baeume + n.klein.baeume):
				mm.visibility_range_end = BAUM_WEIT
				knoten.add_child(mm)
			add_child(knoten)
			_dinge[z] = dinge
			ampeln[z] = n.ampeln + n.klein.ampeln
			ampeln_neu = true
			_zellen[z] = knoten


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
