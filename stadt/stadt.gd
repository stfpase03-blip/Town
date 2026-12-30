extends Node3D
## Laedt die Zellen um die Figur herum: gebaut wird im Nebenfaden, angehaengt
## hoechstens eine Zelle je Bild. Weit entfernte Zellen werden wieder entfernt.

const Plan := preload("res://stadt/plan.gd")
const Block := preload("res://stadt/block.gd")
const Netz := preload("res://bau/netz.gd")
const Material_ := preload("res://bau/material.gd")

const NAH := 420.0      # bis hier wird geladen (Abstand zur Zellenmitte)
const WEG := 520.0      # ab hier wieder entfernt
const KLEIN_WEIT := 220.0   # Kleinteile bis zu diesem Abstand (Mitte der Zelle)

var _zellen := {}       # Vector2i -> Node3D
var _auftraege := {}    # Vector2i -> {id, netz}


func _soll(z: Vector2i, pos: Vector3, weit: float) -> bool:
	var m := Plan.mitte(z)
	return Vector2(m.x - pos.x, m.z - pos.z).length() < weit


## Am Anfang: alles in der Naehe sofort bauen.
func sofort(pos: Vector3) -> void:
	for z in Plan.alle():
		if _soll(z, pos, NAH) and not _zellen.has(z):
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
	for z in _auftraege.keys():
		var a: Dictionary = _auftraege[z]
		if WorkerThreadPool.is_task_completed(a.id):
			WorkerThreadPool.wait_for_task_completion(a.id)
			_auftraege.erase(z)
			_haenge_an(z, a.netz)
			return    # nur eine je Bild


func _haenge_an(z: Vector2i, n: RefCounted) -> void:
	var knoten := Node3D.new()
	knoten.name = "Zelle_%d_%d" % [z.x, z.y]
	var mi := MeshInstance3D.new()
	mi.mesh = n.netz(Material_.welt)
	knoten.add_child(mi)
	var fein := MeshInstance3D.new()
	fein.mesh = n.klein.netz(Material_.welt)
	fein.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fein.visibility_range_end = KLEIN_WEIT
	knoten.add_child(fein)
	var fest := StaticBody3D.new()
	fest.collision_layer = 1
	fest.collision_mask = 0
	for k in n.kisten:
		var form := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = k[1]
		form.shape = b
		form.position = k[0]
		form.rotation.y = k[2]
		fest.add_child(form)
	knoten.add_child(fest)
	add_child(knoten)
	_zellen[z] = knoten


func _exit_tree() -> void:
	for a in _auftraege.values():
		WorkerThreadPool.wait_for_task_completion(a.id)
	_auftraege.clear()
