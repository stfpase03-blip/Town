extends Label
## Klein oben in der Mitte: Bilder pro Sekunde und laengster Haenger.

const Messung := preload("res://kern/messung.gd")

var messung := Messung.new()
var _takt := 0.0
var regler: Node


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_theme_font_size_override("font_size", 14)
	add_theme_color_override("font_color", Color(1, 1, 1))
	add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	add_theme_constant_override("outline_size", 5)


func _notification(was: int) -> void:
	# die Pause im Hintergrund ist kein Haenger
	if was in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_WM_WINDOW_FOCUS_IN]:
		messung.neu()


func _process(delta: float) -> void:
	messung.bild()
	_takt -= delta
	if _takt <= 0.0:
		_takt = 0.5
		# Rechnen = Zeit des Prozessors je Bild; ist die klein und es ruckelt trotzdem, liegt es an der Grafik
		var rechnen := (Performance.get_monitor(Performance.TIME_PROCESS) + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0
		# Zeichnen = Prozessor fuer die Grafik, Grafik = der Grafikchip selbst
		var bild := get_viewport().get_viewport_rid()
		text = "%d Bilder/s\nHänger %.0f ms (seit Start %.0f)\nRechnen %.0f, Zeichnen %.0f, Grafik %.0f ms, Stufe %d" % [Engine.get_frames_per_second(), messung.jetzt, messung.schlimmst, rechnen,
			RenderingServer.viewport_get_measured_render_time_cpu(bild), RenderingServer.viewport_get_measured_render_time_gpu(bild), regler.stufe if regler else 0]
