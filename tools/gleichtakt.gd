extends SceneTree
## Kommt das Spiel aus der 30-Bilder-Falle heraus? Stellt einen Bildschirm mit 60 Hz nach (ohne --fixed-fps starten):
## PHYSIK und SPIEL = ms je Schritt und je Bild, nach 2 s ein Haenger von 60 ms. Mit und ohne kern/gleichtakt.gd.

class Last extends Node:
	var p := 5.0
	var s := 7.0
	var t0 := 0
	var haenger := 0.0
	var zeiten := []
	var spielzeit := 0.0
	static func arbeite(ms: float) -> void:
		var bis := Time.get_ticks_usec() + int(ms * 1000.0)
		while Time.get_ticks_usec() < bis:
			pass
	func _physics_process(d: float) -> void:
		spielzeit += d
		arbeite(p)
	func _process(_d: float) -> void:
		arbeite(s + haenger)
		haenger = 0.0
	func fertig() -> void:
		# auf den naechsten Takt des Bildschirms warten
		var t := Time.get_ticks_usec()
		if t0 == 0:
			t0 = t
		var n := ceili((t - t0) / 16666.7)
		while Time.get_ticks_usec() < t0 + int(n * 16666.7):
			pass
		zeiten.append(Time.get_ticks_usec())

var last: Node
var takt: Node
var lauf := 0
var bilder := [0, 0]
var tempo := [0.0, 0.0]
var start := 0
var gestoert := false


func _initialize() -> void:
	last = Last.new()
	last.p = float(OS.get_environment("PHYSIK")) if OS.get_environment("PHYSIK") else 5.0
	last.s = float(OS.get_environment("SPIEL")) if OS.get_environment("SPIEL") else 7.0
	root.add_child(last)
	takt = load("res://kern/gleichtakt.gd").new()
	takt.an = false
	root.add_child(takt)
	# erst nach gleichtakt.gd: das Warten auf den Bildschirm zaehlt auf dem iPhone auch nicht zum Bild
	takt.ready.connect(func(): RenderingServer.frame_post_draw.connect(last.fertig))
	_neu()


func _neu() -> void:
	start = Time.get_ticks_msec()
	gestoert = false
	last.spielzeit = 0.0


func _process(_d: float) -> bool:
	var t := Time.get_ticks_msec() - start
	if t > 2000 and not gestoert:
		gestoert = true
		last.haenger = 60.0
		bilder[lauf] = last.zeiten.size()
		last.spielzeit = 0.0
	if t > 8000:
		bilder[lauf] = last.zeiten.size() - bilder[lauf]
		tempo[lauf] = last.spielzeit / 6.0
		print("%s: %.0f Bilder/s nach dem Haenger, Spieltempo %.0f %%" % [["ohne", "mit"][lauf], bilder[lauf] / 6.0, tempo[lauf] * 100.0])
		lauf += 1
		if lauf == 2:
			return true
		takt.an = true
		_neu()
	return false
