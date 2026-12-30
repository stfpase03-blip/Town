extends Node
## Haelt das Spiel fluessig: wird es zaeh, rechnet es das Bild etwas groeber und stellt weniger Menschen
## und Autos auf. Zurueck geht es langsam, und nie dauernd hin und her (das war selbst ein Ruckeln).

# [Schaerfe des 3D-Bilds, Menschen]; die Autos folgen der Zahl der Menschen
const STUFEN := [[1.0, 40], [0.86, 40], [0.86, 30], [0.74, 30], [0.74, 22], [0.64, 16]]

var welt: Node3D
var stufe := 0
var _t := -4.0            # Laden nicht mitzaehlen
var _schlecht := 0
var _gut := 0
var _warte := 15          # so viele gute Sekunden bis zum Versuch, eine Stufe zurueckzugehen
var _seit := 0            # Sekunden seit dem letzten Versuch
var _ruhe := 0


func _notification(was: int) -> void:
	if was == NOTIFICATION_APPLICATION_RESUMED or was == NOTIFICATION_APPLICATION_FOCUS_IN:
		_t = -3.0


## Nach dem Laden frisch anfangen.
func anfang() -> void:
	_schlecht = 0
	_gut = 0
	_t = -3.0
	if stufe != 0:
		_setze(0)


func _process(delta: float) -> void:
	_t += minf(delta, 0.2)
	if _t < 1.0:
		return
	_t = 0.0
	if welt.menschen.regeln and not welt.probe.an:
		sekunde(Engine.get_frames_per_second())


func sekunde(bilder: float) -> void:
	_seit += 1
	_ruhe = maxi(0, _ruhe - 1)
	if bilder < 52.0:
		_gut = 0
		_schlecht += 1
		if _schlecht >= 2 and _ruhe == 0 and stufe < STUFEN.size() - 1:
			if _seit < 40:
				_warte = mini(_warte * 2, 400)       # zu frueh zurueckgegangen: naechstes Mal laenger warten
			_setze(stufe + 1)
	elif bilder >= 57.0:
		_schlecht = 0
		_gut += 1
		if _gut >= _warte and stufe > 0:
			_seit = 0
			_setze(stufe - 1)
	else:
		_schlecht = 0


func _setze(s: int) -> void:
	stufe = s
	_gut = 0
	_schlecht = 0
	_ruhe = 3
	welt.menschen.soll = STUFEN[s][1]
	welt._fenster()
