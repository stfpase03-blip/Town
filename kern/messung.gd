extends RefCounted
## Bildrate und laengste Haenger.

var jetzt := 0.0        # laengstes Bild der letzten 10 Sekunden (ms)
var schlimmst := 0.0    # laengstes Bild seit dem Start (ms), ohne die ersten 3 Sekunden
var _alt := 0
var _je := PackedFloat32Array()      # laengstes Bild je Sekunde (zehn Plaetze im Kreis)
var _sek := -1
var _ab := 0


func neu() -> void:
	_alt = 0


## Muss fast nichts kosten: laeuft in jedem Bild.
func bild() -> void:
	var t := Time.get_ticks_usec()
	var ms := t / 1000
	if _ab == 0:
		_ab = ms + 3000
	var dauer := (t - _alt) / 1000.0 if _alt > 0 and ms > _ab else 0.0
	_alt = t
	schlimmst = maxf(schlimmst, dauer)
	var sek := ms / 1000
	if sek != _sek:
		if _je.is_empty() or sek - _sek > 9:
			_je.resize(10)
			_je.fill(0.0)
		_sek = sek
		_je[sek % 10] = 0.0
		jetzt = 0.0
		for w in _je:
			jetzt = maxf(jetzt, w)
	if dauer > _je[sek % 10]:
		_je[sek % 10] = dauer
		jetzt = maxf(jetzt, dauer)


## Laengstes Bild der letzten etwa anderthalb Sekunden (ms)
func letzte() -> float:
	if _je.is_empty():
		return 0.0
	return maxf(_je[_sek % 10], _je[(_sek + 9) % 10])
