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
var grund := ""            # was den laengsten Haenger der letzten zehn Sekunden gemacht hat (Anzeige)
var steuerung: Control
var _grund_ms := 0.0
var _grund_t := 0
var _aussen := Vector2.ZERO        # Haenger ausserhalb vom Spiel seit dem letzten Fragen: Zahl, ms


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


## d ms fuer "was" am Stueck: war das ein Haenger?
func _pruefe(was: String, d: float) -> float:
	if d > 40.0:
		var t := Time.get_ticks_msec()
		if was == "System":
			_aussen += Vector2(1.0, d)
			if steuerung and t - steuerung.finger_t < 250:
				was = "Tippen"
				if steuerung.finger_us > _t - int(d * 1000.0):
					# vor + nach dem Augenblick, in dem das Spiel vom Finger erfaehrt: davor kann es nichts dafuer
					var nach: float = (_t - steuerung.finger_us) / 1000.0
					was = "Tippen %.0f+%.0f" % [d - nach, nach]
		if d > _grund_ms or t - _grund_t > 10000:
			_grund_ms = d
			_grund_t = t
			grund = was
	elif _grund_ms > 0.0 and Time.get_ticks_msec() - _grund_t > 10000:
		_grund_ms = 0.0
		grund = ""
	return d


## Zahl und Dauer der Haenger, fuer die das Spiel nichts kann (schnelles Tippen, Meldungen, Aufnahme)
func nimm_aussen() -> Vector2:
	var a := _aussen
	_aussen = Vector2.ZERO
	return a


func _physik() -> void:
	_s[5] += 1.0
	if not _in_physik:
		_in_physik = true
		_s[4] += _pruefe("System", _seit())


func _spiel() -> void:
	_s[0 if _in_physik else 4] += _pruefe("Physik" if _in_physik else "System", _seit())
	_in_physik = false


func _malen() -> void:
	if steuerung:
		steuerung.finger_us = 0
	_s[1] += _pruefe("Spiel", _seit())


func _fertig() -> void:
	_s[3] += _pruefe("Grafik", _seit())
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
