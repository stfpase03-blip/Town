extends Node3D
## Setzt alles zusammen: Himmel, Stadt, Figur, Kamera, Bedienung.

const Plan := preload("res://stadt/plan.gd")
const Netz := preload("res://bau/netz.gd")
const Material_ := preload("res://bau/material.gd")

const BILDHOEHE := 900.0     # 3D-Bild wird hoechstens so hoch gerechnet (spart Leistung)

var stadt: Node3D
var spieler: CharacterBody3D
var klang: Node
var kamera: Camera3D
var steuerung: Control
var anzeige: Label


func _ready() -> void:
	# Takt gibt der Bildschirm vor (iPhone 16: 60). Eine eigene Grenze daneben
	# laesst einzelne Bilder doppelt stehen.
	Engine.max_fps = 0
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Material_.laden()
	add_child(preload("res://kern/himmel.gd").new())

	stadt = preload("res://stadt/stadt.gd").new()
	add_child(stadt)
	_rand()

	spieler = preload("res://spieler/spieler.gd").new()
	spieler.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	# Start: auf dem Gehweg an der mittleren Kreuzung, Blick die Strasse hinunter
	var h := Plan.BLOCK * 0.5
	spieler.position = Vector3(-h - 2.2, Plan.KANTE, h - 3.0)
	spieler.blick = PI
	add_child(spieler)
	spieler.figur.rotation.y = PI
	stadt.sofort(spieler.position)

	kamera = preload("res://spieler/kamera.gd").new()
	add_child(kamera)
	kamera.gier = PI

	var ebene := CanvasLayer.new()
	add_child(ebene)
	steuerung = preload("res://ui/steuerung.gd").new()
	ebene.add_child(steuerung)
	anzeige = preload("res://ui/anzeige.gd").new()
	ebene.add_child(anzeige)
	klang = preload("res://kern/klang.gd").new()
	add_child(klang)

	get_viewport().size_changed.connect(_fenster)
	_fenster()
	_kamera(0.016)


func _rand() -> void:
	var n := Netz.new()
	n.klein = Netz.new()
	preload("res://stadt/rand.gd").baue(n)
	for mm in preload("res://stadt/baum.gd").kronen(n.baeume):
		mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mm)
	var mi := MeshInstance3D.new()
	mi.mesh = n.netz(Material_.welt)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var fest := StaticBody3D.new()
	fest.collision_mask = 0
	for k in n.kisten:
		var form := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = k[1]
		form.shape = b
		form.position = k[0]
		fest.add_child(form)
	# der Boden selbst: eine Ebene bei y = 0
	var ebene := CollisionShape3D.new()
	ebene.shape = WorldBoundaryShape3D.new()
	fest.add_child(ebene)
	add_child(fest)


func _fenster() -> void:
	var hoch := float(DisplayServer.window_get_size().y)
	get_viewport().scaling_3d_scale = clampf(BILDHOEHE / maxf(hoch, 1.0), 0.6, 1.0)


func _physics_process(delta: float) -> void:
	var r: Vector2 = steuerung.richtung()
	var richtung: Vector3 = kamera.vorwaerts() * r.y + kamera.rechts() * r.x
	var sprung: bool = steuerung.gehalten.has("sprung") or Input.is_physical_key_pressed(KEY_SPACE)
	spieler.schritt(delta, richtung, sprung)
	klang.schritt(delta, Vector2(spieler.velocity.x, spieler.velocity.z).length(), spieler.am_boden)


func _process(delta: float) -> void:
	kamera.drehe(steuerung.wischen)
	steuerung.wischen = Vector2.ZERO
	_kamera(delta)
	stadt.schritt(spieler.position)
	# oben in der Mitte: nicht unter der Xogot-Leiste oder der Kamera-Insel
	anzeige.position = Vector2((steuerung.size.x - anzeige.size.x) * 0.5, 6.0)


func _kamera(delta: float) -> void:
	kamera.folge(delta, spieler.get_global_transform_interpolated().origin + Vector3(0, 1.55, 0),
		[spieler.get_rid()], Vector3(spieler.velocity.x, 0, spieler.velocity.z))
