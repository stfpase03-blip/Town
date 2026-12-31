extends Node3D
## Das Riesenrad auf der Seebruecke (feste Beine: stadt/strand.gd). Dreht sich langsam, man kann in die Gondeln
## steigen und mitfahren. Bewegt sich nur, wenn ich in der Naehe bin.

const Netz := preload("res://bau/netz.gd")
const Material_ := preload("res://bau/material.gd")
const Strand := preload("res://stadt/strand.gd")

const R := Strand.RAD_R
const ZAHL := 10
const TEMPO := 0.045          # Bogenmass je Sekunde: eine Runde in etwa 2 min 20
const WEIT := 520.0
const HAENGT := 2.35          # so weit liegt der Gondelboden unter der Aufhaengung

var welt: Node3D
var winkel := 0.0
var _rad: MeshInstance3D
var _gondeln: Array = []      # AnimatableBody3D


func _ready() -> void:
	Material_.laden()
	position = Strand.RAD
	var n := Netz.new()
	var weiss := Color(0.95, 0.95, 0.94)
	for s in [-1.45, 1.45]:
		for r in [R, R - 1.6]:
			var p := []
			for i in 31:
				p.append(Vector3(cos(TAU * i / 30.0) * r, sin(TAU * i / 30.0) * r, s))
			n.schlauch(p, 0.15 if r == R else 0.09, weiss, Netz.LACK, 5)
		for i in ZAHL * 2:
			var w := TAU * i / (ZAHL * 2)
			var d := Vector3(cos(w), sin(w), 0)
			n.schlauch([d * 0.4 + Vector3(0, 0, s), d * R + Vector3(0, 0, s)], 0.085 if i % 2 == 0 else 0.05, Color.html(Strand.BUNT[i % 6]) if i % 2 == 0 else weiss, Netz.LACK, 4)
			n.kugel(d * (R + 0.25) + Vector3(0, 0, s), Vector3(0.16, 0.16, 0.16), Color(1.0, 0.85, 0.5), Netz.GLATT, Netz.LEUCHT, 6, 4)
	for i in ZAHL:
		var w := TAU * i / ZAHL
		n.schlauch([Vector3(cos(w) * R, sin(w) * R, -1.5), Vector3(cos(w) * R, sin(w) * R, 1.5)], 0.1, Color(0.4, 0.42, 0.45), Netz.METALL, 5)
	_rad = MeshInstance3D.new()
	_rad.mesh = n.netz(Material_.welt)
	_rad.visibility_range_end = 900.0
	add_child(_rad)
	for i in ZAHL:
		_gondeln.append(_gondel(Color.html(Strand.BUNT[i % 6]).lerp(Color.from_hsv(i / float(ZAHL), 0.6, 0.85), 0.5)))
	_stelle()


func _gondel(f: Color) -> AnimatableBody3D:
	var k := AnimatableBody3D.new()
	k.sync_to_physics = false
	k.collision_mask = 0
	k.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	var n := Netz.new()
	var weiss := Color(0.95, 0.95, 0.94)
	var y := -HAENGT
	# Boden, Bruestung (vorn und hinten offen), Dach auf zwei Bogen
	n.kiste(Vector3(0, y - 0.06, 0), Vector3(2.5, 0.12, 2.0), f.darkened(0.2), Netz.BRETTER, Netz.MATT, 0.0)
	for s in [-1.0, 1.0]:
		n.kiste(Vector3(s * 1.21, y + 0.45, 0), Vector3(0.08, 0.9, 2.0), f, Netz.GLATT, Netz.LACK, 0.0)
		n.kiste(Vector3(s * 0.95, y + 0.22, 0), Vector3(0.45, 0.44, 1.8), weiss, Netz.BRETTER, Netz.MATT, 0.0)
		n.kiste(Vector3(s * 1.21, y + 1.4, 0), Vector3(0.07, 1.0, 0.07), weiss, Netz.GLATT, Netz.MATT, 0.0)
		n.schlauch([Vector3(s * 1.21, y + 1.85, 0), Vector3(0, 0.0, 0)], 0.05, weiss, Netz.MATT, 5)
	n.rolle(Vector3(0, y + 2.02, 0), 1.6, 0.12, 0.4, f, Netz.STOFF, Netz.MATT, 10)
	var mi := MeshInstance3D.new()
	mi.mesh = n.netz(Material_.welt)
	mi.visibility_range_end = 900.0
	k.add_child(mi)
	for b in [[Vector3(0, y - 0.1, 0), Vector3(2.5, 0.2, 2.0)], [Vector3(-1.21, y + 0.45, 0), Vector3(0.1, 0.9, 2.0)], [Vector3(1.21, y + 0.45, 0), Vector3(0.1, 0.9, 2.0)], [Vector3(0, y + 2.3, 0), Vector3(2.0, 0.3, 1.8)]]:
		var form := CollisionShape3D.new()
		form.shape = BoxShape3D.new()
		form.shape.size = b[1]
		form.position = b[0]
		k.add_child(form)
	add_child(k)
	return k


func _stelle() -> void:
	_rad.rotation.z = winkel
	for i in ZAHL:
		var w := winkel + TAU * i / ZAHL
		_gondeln[i].position = Vector3(cos(w) * R, sin(w) * R, 0)


func _physics_process(delta: float) -> void:
	if welt == null or welt.spieler == null:
		return
	var sp: CharacterBody3D = welt.spieler
	var p := sp.global_position - position
	visible = not welt.bunker.innen
	if p.length_squared() > WEIT * WEIT:
		return
	# stehe ich in einer Gondel? Dann faehrt sie mich mit
	var mit: Node3D = null
	if p.length_squared() < 700.0 and not welt.arme.steuert() and sp.am_boden:
		for g in _gondeln:
			var q: Vector3 = p - g.position
			if absf(q.x) < 1.35 and absf(q.z) < 1.15 and absf(q.y + HAENGT) < 0.5:
				mit = g
	var alt := mit.position if mit else Vector3.ZERO
	winkel = fmod(winkel + TEMPO * delta, TAU)
	_stelle()
	if mit:
		sp.position += mit.position - alt
		sp.spitze = sp.position.y
