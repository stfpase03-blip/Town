extends Control
## Die Werkbank: was soll in mein Geraet am Ruecken? Eine Karte je Teil (kern/geraet.gd TEILE), antippen = nehmen.

const ROT := Color(0.62, 0.06, 0.13)
const RAND := Color(1.0, 0.86, 0.6)

var welt: Node3D
var _schrift: Font = ThemeDB.fallback_font
var _bilder := {}
var _los := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	for t in welt.geraet.TEILE:
		_bilder[t] = load("res://ui/bilder/teil_%s.png" % t)
	resized.connect(queue_redraw)


func auf() -> void:
	if visible:
		return
	welt.steuerung.leeren()
	welt.steuerung.visible = false
	visible = true
	_los = 0.25                    # der Finger vom Knopf soll nicht gleich waehlen
	welt.klang.kurz("einrasten", -9.0, 1.25)
	welt.geraet.repariere()
	queue_redraw()


func zu() -> void:
	visible = false
	welt.steuerung.leeren()
	welt.steuerung.visible = true


func _process(delta: float) -> void:
	_los = maxf(0.0, _los - delta)


func _karten() -> Dictionary:
	var namen: Array = welt.geraet.TEILE.keys()
	var b := minf(250.0, size.x * 0.96 / namen.size() - 22.0)
	var h := minf(300.0, size.y - 96.0)
	var aus := {}
	for i in namen.size():
		aus[namen[i]] = Rect2(size.x * 0.5 + (i - namen.size() * 0.5) * (b + 22.0) + 11.0, (size.y - h) * 0.5 + 16.0, b, h)
	return aus


func _schliessen() -> Rect2:
	var r: Rect2 = _karten().values()[-1]
	return Rect2(r.end.x - 30.0, r.position.y - 46.0, 44.0, 44.0)


func _input(ev: InputEvent) -> void:
	if not visible or _los > 0.0 or not (ev is InputEventScreenTouch and ev.pressed):
		return
	get_viewport().set_input_as_handled()
	var k := _karten()
	for t in k:
		if k[t].grow(8.0).has_point(ev.position):
			zu()
			welt.geraet.waehle(t)
			return
	zu()


func _text(mitte: Vector2, text: String, gr: int, farbe: Color, weit: float) -> void:
	var b := _schrift.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x
	while b > weit and gr > 9:
		gr -= 1
		b = _schrift.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x
	draw_string(_schrift, mitte + Vector2(-b * 0.5, gr * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, farbe)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.03, 0.66))
	_text(Vector2(size.x * 0.5, _karten().arme.position.y - 20.0), "Was kommt in dein Gerät?", 22, Color(1, 0.97, 0.92), size.x * 0.7)
	var x := _schliessen()
	draw_line(x.position + Vector2(13, 13), x.end - Vector2(13, 13), RAND, 3.0, true)
	draw_line(x.position + Vector2(31, 13), x.end - Vector2(31, 13), RAND, 3.0, true)
	var k := _karten()
	for t in k:
		var r: Rect2 = k[t]
		var hat: bool = welt.geraet.teil == t
		draw_rect(r, Color(0.12, 0.12, 0.14, 0.94))
		draw_rect(r, RAND if hat else Color(0.45, 0.45, 0.48), false, 3.0 if hat else 1.5)
		var bild: Texture2D = _bilder[t]
		var hoch := r.size.y - 122.0
		var g := bild.get_size() * minf(hoch / bild.get_height(), (r.size.x - 16.0) / bild.get_width())
		draw_texture_rect(bild, Rect2(r.position + Vector2((r.size.x - g.x) * 0.5, 8.0 + (hoch - g.y) * 0.5), g), false)
		var m := r.position + Vector2(r.size.x * 0.5, r.size.y - 102.0)
		_text(m, welt.geraet.TEILE[t].name, 19, Color(1, 0.97, 0.92), r.size.x - 16.0)
		for i in 3:
			_text(m + Vector2(0, 22.0 + i * 16.0), welt.geraet.TEILE[t].text[i], 13, Color(0.82, 0.8, 0.77), r.size.x - 16.0)
		var f := Rect2(r.position + Vector2(0, r.size.y - 27.0), Vector2(r.size.x, 27.0))
		draw_rect(f, Color(0.25, 0.25, 0.27) if hat else ROT)
		_text(f.get_center(), "Hast du schon" if hat else "Nehmen", 15, Color(1, 0.97, 0.92), r.size.x)
