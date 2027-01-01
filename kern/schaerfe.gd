extends Node
## Wie fein das Bild ist: Knopf "Bild" oben links (Normal / Scharf / Glatt), gemerkt in user://bild.txt.
## Andere Kantenglaettung = der Grafikchip muss alles neu uebersetzen. Das passiert hinter einem kurzen Ladebild
## (ui/laden.gd, kern/vorwaermen.gd), sonst haengt es danach ueberall. Nicht im Kampf und nicht im Bunker.

const DATEI := "user://bild.txt"
# hoch = so viele Zeilen hat das 3D-Bild hoechstens (iPhone 16: 1179), msaa = glatte Kanten, aa = auch Blaetter und Muster
const STUFEN := [
	{"name": "Normal", "hoch": 900.0, "msaa": Viewport.MSAA_2X, "aa": Viewport.SCREEN_SPACE_AA_DISABLED},
	{"name": "Scharf", "hoch": 4000.0, "msaa": Viewport.MSAA_4X, "aa": Viewport.SCREEN_SPACE_AA_DISABLED},
	{"name": "Glatt", "hoch": 4000.0, "msaa": Viewport.MSAA_4X, "aa": Viewport.SCREEN_SPACE_AA_SMAA},
]

var welt: Node3D
var stufe := 0
var laeuft := false              # gerade hinter dem Ladebild
var _warm := {}                  # Kantenglaettung, die schon uebersetzt ist


## Vor dem Ladebild: was war zuletzt eingestellt?
func erinnere() -> void:
	if FileAccess.file_exists(DATEI):
		stufe = clampi(FileAccess.get_file_as_string(DATEI).to_int(), 0, STUFEN.size() - 1)
	_setze()


func hoch() -> float:
	return STUFEN[stufe].hoch


func geht() -> bool:
	return not laeuft and not welt.bunker.innen and not welt.banden.kampf() and not welt.leben.liegt() and not welt.probe.an


func weiter() -> void:
	if not geht():
		return
	stufe = (stufe + 1) % STUFEN.size()
	var f := FileAccess.open(DATEI, FileAccess.WRITE)
	if f:
		f.store_string(str(stufe))
	_setze()
	welt.regler.anfang()
	if _warm.has(_sorte()):
		return
	laeuft = true
	var l := preload("res://ui/laden.gd").new()
	l.welt = welt
	l.nur_warm = true
	l.fertig.connect(_fertig)
	add_child(l)


func _fertig() -> void:
	laeuft = false
	_warm[_sorte()] = true
	welt._los()


## Nach dem ersten Laden ist die eingestellte Stufe schon uebersetzt.
func geladen() -> void:
	_warm[_sorte()] = true


func _sorte() -> Array:
	return [STUFEN[stufe].msaa, STUFEN[stufe].aa]


func _setze() -> void:
	var s: Dictionary = STUFEN[stufe]
	get_viewport().msaa_3d = s.msaa
	get_viewport().screen_space_aa = s.aa
	welt.steuerung.zeige_bild(s.name)
	welt._fenster()
