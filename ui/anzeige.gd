extends Label
## Klein oben in der Mitte: Bilder pro Sekunde und laengster Haenger.

const Messung := preload("res://kern/messung.gd")

var messung := Messung.new()
var _takt := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_theme_font_size_override("font_size", 14)
	add_theme_color_override("font_color", Color(1, 1, 1))
	add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	add_theme_constant_override("outline_size", 5)


func _notification(was: int) -> void:
	# die Pause im Hintergrund ist kein Haenger
	if was == NOTIFICATION_APPLICATION_RESUMED or was == NOTIFICATION_APPLICATION_FOCUS_IN:
		messung.neu()


func _process(delta: float) -> void:
	messung.bild()
	_takt -= delta
	if _takt <= 0.0:
		_takt = 0.5
		text = "%d Bilder/s\nHänger %.0f ms (seit Start %.0f)" % [Engine.get_frames_per_second(), messung.jetzt, messung.schlimmst]
