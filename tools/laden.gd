extends SceneTree
## Pruefung: das Ladebild baut die ganze Stadt, danach wird beim Rennen nichts mehr nachgeladen.
## LADEBILD=1 godot --headless --fixed-fps 60 -s tools/laden.gd

const Plan := preload("res://stadt/plan.gd")

var spiel: Node
var bild := 0
var los := 0
var alt := 0
var nach := 0
var zeiten: Array = []
var ab := 0


func _initialize() -> void:
	OS.set_environment("LADEBILD", "1")
	ab = Time.get_ticks_msec()
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)


func _process(_d: float) -> bool:
	bild += 1
	var jetzt := Time.get_ticks_usec()
	if los == 0:
		if spiel.find_children("*", "CanvasLayer", false, false).size() > 1:
			return false
		los = bild
		print("Laden: ", (Time.get_ticks_msec() - ab) / 1000.0, " s, Zellen ", spiel.stadt._zellen.size(), " von ", Plan.alle().size(), ", Pause ", paused)
	if bild > los + 5:
		zeiten.append((jetzt - alt) / 1000.0)
	alt = jetzt
	if bild == los + 30:
		spiel.steuerung.gedrueckt["arme"] = true
	spiel.steuerung.stick = Vector2(0, -1) if bild > los + 40 else Vector2.ZERO
	nach += int(not spiel.stadt._auftraege.is_empty())
	# quer durch die Stadt springen: ueberall muss sofort fester Boden und Sichtbares sein
	if bild == los + 1500:
		spiel.spieler.position = Plan.mitte(Plan.alle()[0]) + Vector3(-62, 1, 0)
	if bild == los + 1600:
		var z := Plan.alle()[0]
		print("gut  " if spiel.stadt._zellen[z].visible else "SCHLECHT  ", "nahe Zelle sichtbar, ", spiel.stadt._zellen.values().filter(func(k): return k.visible).size(), " sichtbar")
		zeiten.sort()
		print("gut  " if nach == 0 else "SCHLECHT  ", "nichts nachgeladen; Bild ms: Mitte ", zeiten[zeiten.size() / 2], ", 99 % ", zeiten[int(zeiten.size() * 0.99)], ", laengstes ", zeiten[-1])
		return true
	return false
