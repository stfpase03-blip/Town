extends SceneTree
## Die Figur im Spiel (Licht und Stadt wie beim Spielen): OUT=ordner xvfb-run godot --rendering-method mobile -s tools/figur_spiel.gd
## KOPF=1: Kopf aus sechs Richtungen. LAUF=1: beim Rennen. Mit --fixed-fps 60 starten.
## ALT=1 zeigt die bisherige Spielfigur zum Vergleich.

const Ich := preload("res://figuren/ich.gd")
# [Name, Winkel um die Figur (0 = von vorne), Hoehe des Blicks, Abstand]
var bilder := [["vorne", 0.0, 0.88, 3.2], ["seite", PI * 0.5, 0.88, 3.2], ["hinten", PI, 0.88, 3.2], ["gesicht", 0.1, 1.55, 0.95]]
var spiel: Node
var cam: Camera3D
var takt := 0
var laeufer: Node3D


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)


func _process(_d: float) -> bool:
	# Nur die Bilder kurz vor der Aufnahme zeichnen (braucht --fixed-fps 60; nicht mit GPU-Partikeln)
	RenderingServer.render_loop_enabled = takt < 3 or (takt >= 40 and (takt - 40) % 12 >= 7)
	if laeufer:
		laeufer.laufe(6.0)
	if takt == 30:
		var sp: Node3D = spiel.spieler
		if OS.get_environment("ALT") == "":
			var alt: Node3D = sp.figur
			var neu := Ich.baue()
			alt.get_parent().add_child(neu)
			neu.position = alt.position
			neu.rotation = alt.rotation
			alt.visible = false
			if OS.get_environment("LAUF") == "":
				sp.figur = neu
			else:                                       # LAUF=1: rennt auf der Stelle
				laeufer = neu
			if OS.get_environment("KOPF") != "":     # gerade Kopfhaltung zum Vergleichen
				neu.anim.active = false
				for sk in neu.find_children("*", "Skeleton3D", true, false):
					sk.reset_bone_poses()
				neu.fuesse.active = false
		for c in spiel.find_children("*", "CanvasLayer", true, false):
			c.visible = false
		if OS.get_environment("KOPF") != "":
			bilder = [["vorne", 0.0, 1.58, 1.05], ["hinten", PI, 1.58, 1.05], ["links", PI * 0.5, 1.58, 1.05], ["rechts", -PI * 0.5, 1.58, 1.05], ["oben", 0.0, 1.62, 0.95, 1.1], ["schraeg", PI * 0.22, 1.58, 1.05]]
		cam = Camera3D.new()
		root.add_child(cam)
		cam.fov = 35.0
		cam.current = true
	if takt < 40:
		takt += 1
		return false
	var i := (takt - 40) / 12
	var t := (takt - 40) % 12
	takt += 1
	if i >= bilder.size():
		return true
	var b: Array = bilder[i]
	var f: Node3D = spiel.spieler.figur
	var vorn := f.global_transform.basis.z.normalized()
	var ziel := f.global_position + Vector3(0, b[2], 0)
	cam.current = true
	var hoch: float = b[4] if b.size() > 4 else (0.02 if OS.get_environment("KOPF") != "" else 0.12)
	cam.position = ziel + (vorn.rotated(Vector3.UP, b[1]) + Vector3(0, hoch, 0)).normalized() * float(b[3]) * sqrt(1.0 + hoch * hoch)
	cam.look_at(ziel)
	if t == 11:
		root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("OUT"), b[0]])
	return false
