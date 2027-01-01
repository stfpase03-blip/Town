extends "res://tools/banden.gd"
## Kommen Tote an steilen Haengen zur Ruhe? (Kritik: einer zappelte zehn Sekunden)
## godot --headless --fixed-fps 60 -s tools/hang.gd    SAAT=…
var _wer: Array = []
var _dauer: Array = []
var _hang: Array = []


func _initialize() -> void:
	seed(int(OS.get_environment("SAAT")) + 1)
	super()
	schritte = [[_bereit, 120], [_wurf, 900]]


func _bereit(b: int) -> void:
	var m := Vector3(62, 17, 440)
	if b == 0:
		spiel.stadt.sofort(m)
		spiel.leben.wert = 1.0
	_still()
	spiel.spieler.position = m + Vector3.UP * 25.0
	if b == 119:
		for i in 4000:
			var p := m + Vector3(randf_range(-60, 60), 8, randf_range(-60, 60))
			var h: Dictionary = spiel.menschen.strahl(p, p - Vector3.UP * 30.0, 1)
			if not h.is_empty() and h.normal.y > 0.25 and h.normal.y < 0.92 and h.normal.y > float(OS.get_environment("AB")) and _hang.size() < 8:
				_hang.append(h)


func _wurf(b: int) -> void:
	_still()
	spiel.spieler.position = Vector3(62, 32, 440)
	spiel.leben.wert = 1.0
	if b == 0:
		for i in mini(8, _hang.size()):
			var m = spiel.menschen.liste[i]
			m.visible = true
			m.position = _hang[i].position + _hang[i].normal * 1.0
			m.sterben(Vector3(randf_range(-4, 4), 4, randf_range(-4, 4)))
			_wer.append(m)
			_dauer.append(-1)
	for i in _wer.size():
		var m = _wer[i]
		if m.was == "tot" and m.schlaff and not m.schlaff.wach and _dauer[i] < 0:
			_dauer[i] = b
	if b % 60 == 59 and b < 840 and OS.get_environment("LAUT") == "1":
		print("  s ", b / 60 + 1, " ", _wer.map(func(m): return "%s %.1f" % [m.was.left(3), m.schlaff.schnell if m.schlaff and m.schlaff.wach else -1.0]))
	if b == 899:
		print("  Hang ", _hang.map(func(h): return snappedf(h.normal.y, 0.01)))
		_pruef("Haenge gefunden", _hang.size() >= 5, _hang.size())
		_pruef("alle liegen nach 5 s still", _dauer.all(func(d): return d >= 0 and d < 300), _dauer.map(func(d): return snappedf(d / 60.0, 0.1)))
