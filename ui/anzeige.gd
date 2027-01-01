extends Label
## Klein oben in der Mitte: Bilder pro Sekunde und laengster Haenger.

const Messung := preload("res://kern/messung.gd")

const Vorwaermen := preload("res://kern/vorwaermen.gd")

var vorher := 0           # so viel war nach dem Laden schon uebersetzt
var messung := Messung.new()
var _takt := 0.0
var regler: Node
var zeiten: Node = preload("res://kern/zeiten.gd").new()


func _ready() -> void:
	add_child(zeiten)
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
		# Was ein Bild im Schnitt braucht (kern/zeiten.gd). Warten viel bei wenig Bildern = Grafikchip bremst.
		# Neu = was der Grafikchip seit dem Laden noch uebersetzen musste (soll 0 sein, sonst fehlt etwas in
		# kern/vorwaermen.gd). Sparen = Bild groeber / weniger Menschen (kern/regler.gd).
		zeiten.nimm()
		text = "%d Bilder/s\nHänger %.0f ms%s (seit Start %.0f)  Neu %d  Sparen %d/%d  Schärfe %d\nPhysik %.1f (%.1f×)  Spiel %.1f  Zeichnen %.1f  Warten %.1f  Rest %.1f" % [Engine.get_frames_per_second(), messung.jetzt, " " + zeiten.grund if zeiten.grund != "" else "", messung.schlimmst,
			Vorwaermen.zahl() - vorher, regler.scharf if regler else 0, regler.leute if regler else 0,
			roundi(DisplayServer.window_get_size().y * get_viewport().scaling_3d_scale),
			zeiten.physik, zeiten.schritte, zeiten.spiel, zeiten.zeichnen, zeiten.warten, zeiten.rest]
