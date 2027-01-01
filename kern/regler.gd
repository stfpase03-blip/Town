extends Node
## Haelt das Spiel fluessig. Wird es zaeh, spart es dort, wo es klemmt (kern/zeiten.gd): rechnet der Prozessor zu
## lange, gibt es weniger Menschen und Autos; kommt der Grafikchip nicht nach, wird das Bild etwas groeber.
## Zurueck geht es langsam, und nie dauernd hin und her (das war selbst ein Ruckeln).

const SCHARF := [1.0, 0.86, 0.74, 0.64]      # Schaerfe des 3D-Bilds
const LEUTE := [40, 30, 22, 16]              # Menschen; die Autos folgen dieser Zahl
const WARTET := 4.0                          # ms: wartet das Spiel weniger, ist der Grafikchip nicht schuld: dann hilft ein groeberes Bild nicht
const ZU_VIEL := 13.5                        # ms: mehr Prozessor je Bild geht bei 60 Bildern nicht

var scharf := 0
var leute := 0
var welt: Node3D
var stufe := 0             # beides zusammen
var _zuletzt: Array = []    # was zuletzt gespart wurde ("scharf" / "leute"), in dieser Reihenfolge zurueck
var _t := -4.0            # Laden nicht mitzaehlen
var _schlecht := 0
var _gut := 0
var _warte := 15          # so viele gute Sekunden bis zum Versuch, eine Stufe zurueckzugehen
var _seit := 0            # Sekunden seit dem letzten Versuch
var _ruhe := 0
var _letzte: Array = []   # Bilder der letzten sechs Sekunden
var _probe := 0           # so viele Sekunden noch beobachten, ob das groebere Bild hilft
var _probe_vor := 0.0
var _probe_sum := 0.0
var _fein_aus := 0        # so lange nicht mehr probieren
var _versucht := false     # gerade wieder mehr gezeigt?


func _notification(was: int) -> void:
	if was == NOTIFICATION_APPLICATION_RESUMED or was == NOTIFICATION_APPLICATION_FOCUS_IN:
		_t = -3.0


## Nach dem Laden frisch anfangen.
func anfang() -> void:
	_letzte.clear()
	_probe = 0
	_fein_aus = 0
	_schlecht = 0
	_gut = 0
	_t = -3.0
	if stufe != 0:
		_zuletzt.clear()
		scharf = 0
		leute = 0
		_setze()


func _process(delta: float) -> void:
	_t += minf(delta, 0.2)
	if _t < 1.0:
		return
	_t = 0.0
	welt.menschen.sparen = stufe >= 2 or welt.banden.kampf()       # im Kampf sieht keiner, wie Ferne gehen
	if welt.menschen.regeln and not welt.probe.an:
		var z: Node = welt.anzeige.zeiten
		sekunde(ohne_aussen(Engine.get_frames_per_second(), z.nimm_aussen()), z.prozessor(), z.warten)


## Bilder je Sekunde ohne einzelne Haenger, fuer die das Spiel nichts kann (Tippen): ein groeberes Bild hilft da
## nicht, und das Umschalten ruckelt selbst. Sind es viele, ist es doch der Grafikchip: dann zaehlen sie mit.
static func ohne_aussen(bilder: float, aussen: Vector2) -> float:
	if aussen.x < 1.0 or aussen.x > 8.0 or aussen.y > 800.0:
		return bilder
	return clampf((bilder - aussen.x) / (1.0 - aussen.y / 1000.0), bilder, 60.0)


func sekunde(bilder: float, prozessor: float, warten: float) -> void:
	_seit += 1
	_ruhe = maxi(0, _ruhe - 1)
	# ein einzelner langer Aussetzer (Aufnahme starten, Nachricht) ist kein Grund zu sparen
	var langsam: float = welt.anzeige.messung.letzte()
	if langsam > 300.0:
		return
	# hat das groebere Bild geholfen? Wenn nicht, war es nicht der Grafikchip: zurueck und nicht wieder versuchen
	if _probe > 0:
		_probe -= 1
		_probe_sum += bilder if _probe < 4 else 0.0
		if _probe == 0 and _probe_sum / 4.0 < _probe_vor + 1.5 and _zuletzt.back() == "scharf":
			_zuletzt.pop_back()
			scharf -= 1
			_fein_aus = 180
			_setze()
			return
	_fein_aus = maxi(0, _fein_aus - 1)
	if prozessor <= ZU_VIEL and warten < WARTET:
		# Prozessor und Grafikchip haben Luft, trotzdem fehlen Bilder: das liegt ausserhalb vom Spiel (Finger, Aufnahme).
		# Sparen macht das Bild nur unscharf und bringt nichts. Also nicht sparen, und Gespartes kommt zurueck.
		bilder = 60.0
	_letzte.append(bilder)
	if _letzte.size() > 6:
		_letzte.pop_front()
	var mittel := 0.0
	for w in _letzte:
		mittel += w / _letzte.size()
	if bilder >= 52.0 and _letzte.size() == 6 and mittel < 57.0 and _probe == 0 and _fein_aus == 0 and _ruhe == 0 and scharf < 2 and prozessor < ZU_VIEL:
		# nur ein paar Bilder fehlen, der Prozessor hat Luft: eine Spur groeber probieren
		_probe = 6
		_probe_vor = mittel
		_probe_sum = 0.0
		_letzte.clear()
		_spare(false, true)
		return
	if bilder < 52.0:
		_gut = 0
		_schlecht += 1
		if _ruhe == 0 and (_schlecht >= 2 or bilder < 42.0):
			_spare(prozessor > ZU_VIEL, warten >= WARTET)
	elif bilder >= 57.0:
		_schlecht = 0
		_gut += 1
		if _gut >= _warte and not _zuletzt.is_empty():
			_seit = 0
			_versucht = true
			if _zuletzt.pop_back() == "scharf":
				scharf -= 1
			else:
				leute -= 1
			_setze()
	else:
		_schlecht = 0


func _spare(rechnen: bool, grafik: bool) -> void:
	var war := stufe
	if grafik and scharf == SCHARF.size() - 1:
		rechnen = true             # mehr gibt das Bild nicht her: dann weniger zeigen
	if rechnen and leute == LEUTE.size() - 1:
		grafik = true
	if rechnen and leute < LEUTE.size() - 1:
		leute += 1
		_zuletzt.append("leute")
	if grafik and scharf < SCHARF.size() - 1:
		scharf += 1
		_zuletzt.append("scharf")
	if scharf + leute == war:
		return
	if _versucht and _seit < 40:
		_warte = mini(_warte * 2, 400)       # zu frueh zurueckgegangen: naechstes Mal laenger warten
	_versucht = false
	_setze()


func _setze() -> void:
	stufe = scharf + leute
	_letzte.clear()
	_gut = 0
	_schlecht = 0
	_ruhe = 2
	welt.menschen.soll = LEUTE[leute]
	welt._fenster()
