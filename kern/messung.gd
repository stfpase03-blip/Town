extends RefCounted
## Bildrate und laengste Haenger.

var jetzt := 0.0        # laengstes Bild der letzten 10 Sekunden (ms)
var schlimmst := 0.0    # laengstes Bild seit dem Start (ms), ohne die ersten 3 Sekunden
var _alt := 0
var _bilder: Array = []     # [Zeitpunkt ms, Dauer ms]
var _ab := 0


func neu() -> void:
	_alt = 0


func bild() -> void:
	var t := Time.get_ticks_usec()
	var ms := t / 1000
	if _ab == 0:
		_ab = ms + 3000
	if _alt > 0 and ms > _ab:
		var dauer := (t - _alt) / 1000.0
		_bilder.append([ms, dauer])
		schlimmst = maxf(schlimmst, dauer)
	_alt = t
	while not _bilder.is_empty() and ms - int(_bilder[0][0]) > 10000:
		_bilder.pop_front()
	jetzt = 0.0
	for b in _bilder:
		jetzt = maxf(jetzt, b[1])
