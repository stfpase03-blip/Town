extends CanvasLayer
## Ladebild am Anfang: baut die ganze Stadt, bevor es losgeht. Danach muss beim Spielen nichts mehr
## nachgeladen werden (das hat geruckelt). Am Ende laeuft das Spiel kurz verdeckt mit, damit der
## Grafikchip alles schon einmal gezeichnet hat.

signal fertig

const MITLAUFEN := 45          # so viele Bilder verdeckt mitspielen

var welt: Node3D
var _balken: ColorRect
var _bilder := 0
var _breit := 420.0


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	var grund := ColorRect.new()
	grund.color = Color(0.09, 0.12, 0.17)
	grund.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(grund)
	var mitte := CenterContainer.new()
	mitte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(mitte)
	var kasten := VBoxContainer.new()
	kasten.add_theme_constant_override("separation", 16)
	mitte.add_child(kasten)
	var text := Label.new()
	text.text = "Die Stadt wird gebaut …"
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.add_theme_font_size_override("font_size", 26)
	kasten.add_child(text)
	var rinne := ColorRect.new()
	rinne.color = Color(1, 1, 1, 0.14)
	rinne.custom_minimum_size = Vector2(_breit, 10)
	kasten.add_child(rinne)
	_balken = ColorRect.new()
	_balken.color = Color(0.93, 0.78, 0.5)
	_balken.size = Vector2(0, 10)
	rinne.add_child(_balken)
	get_viewport().disable_3d = true        # solange nichts zeichnen: laedt schneller
	get_tree().paused = true


func _process(_delta: float) -> void:
	if get_tree().paused:
		var teil: float = welt.stadt.lade(welt.spieler.position)
		_balken.size.x = _breit * teil * 0.96
		if teil >= 1.0:
			get_viewport().disable_3d = false
			get_tree().paused = false
		return
	_bilder += 1
	if _bilder >= MITLAUFEN:
		fertig.emit()
		queue_free()
