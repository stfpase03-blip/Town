extends Node
## Wohin geht die Zeit eines Bildes? Echte Mittelwerte, damit man auf dem iPhone sieht, wer bremst:
## physik (alle Schritte zusammen), spiel, zeichnen = Prozessor; warten = auf Grafikchip und Bildschirm; rest = System.
## Bei vollen 60 Bildern ist "warten" die freie Zeit (viel = gut), bei wenig Bildern heisst viel warten: Grafikchip zu langsam.

var physik := 0.0
var spiel := 0.0
var zeichnen := 0.0
var warten := 0.0
var rest := 0.0
var schritte := 0.0        # Physikschritte je Bild

var _bild: RID
var _n := 0
var _s := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _t := 0
var _in_physik := false


func _ready() -> void:
	_bild = get_viewport().get_viewport_rid()
	get_tree().physics_frame.connect(_physik)
	get_tree().process_frame.connect(_spiel)
	RenderingServer.frame_pre_draw.connect(_malen)
	RenderingServer.frame_post_draw.connect(_fertig)


func _seit() -> float:
	var t := Time.get_ticks_usec()
	var d := (t - _t) / 1000.0 if _t > 0 else 0.0
	_t = t
	return minf(d, 250.0)


func _physik() -> void:
	_s[5] += 1.0
	if not _in_physik:
		_in_physik = true
		_s[4] += _seit()


func _spiel() -> void:
	_s[0 if _in_physik else 4] += _seit()
	_in_physik = false


func _malen() -> void:
	_s[1] += _seit()


func _fertig() -> void:
	_s[3] += _seit()
	_n += 1


## Mittel der Bilder seit dem letzten Aufruf (jede halbe Sekunde von der Anzeige)
func nimm() -> void:
	if _n == 0:
		return
	physik = _s[0] / _n
	spiel = _s[1] / _n
	# nur hier fragen, nicht in jedem Bild: die Antwort kann auf den Grafikfaden warten
	zeichnen = minf(_s[3] / _n, RenderingServer.get_frame_setup_time_cpu() + RenderingServer.viewport_get_measured_render_time_cpu(_bild))
	warten = _s[3] / _n - zeichnen
	rest = _s[4] / _n
	schritte = _s[5] / _n
	_s.fill(0.0)
	_n = 0


func prozessor() -> float:
	return physik + spiel + zeichnen
