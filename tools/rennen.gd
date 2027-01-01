extends "res://tools/anzug.gd"
## Wie schnell rennt er wirklich? MIT=anzug/arme AB=0/3 godot --headless --fixed-fps 60 -s tools/rennen.gd (Ort 2 und 3 enden an einem Haus)
func _initialize() -> void:
	super()
	schritte = [[_r, 3 * 720]]
var orte := [[-64.0, 46.0, PI], [-64.0, 46.0, 0.0], [60.0, 46.0, PI/2], [-64.0, -46.0, -PI/2], [190.0, 46.0, PI], [60.0, -130.0, 0.0]]
func _r(b: int) -> void:
	var i: int = b / 720 + int(OS.get_environment("AB"))
	var k: int = b % 720
	if k == 0:
		if b == 0: _zieh_an(0) if OS.get_environment("MIT") == "anzug" else _arme(true)
		_hin(Vector3(orte[i][0], 0.2, orte[i][1]), orte[i][2])
		merk = {"w": 0.0, "max": 0.0, "min": 99.0, "zeit": 0, "p": spiel.spieler.position}
		spiel.steuerung.stick = Vector2.ZERO
	if k == 40: spiel.steuerung.stick = Vector2(0, -1); merk.p = spiel.spieler.position
	if k > 40:
		var v: float = spiel.spieler.tempo_jetzt
		merk.w += Vector2(spiel.spieler.position.x - merk.p.x, spiel.spieler.position.z - merk.p.z).length()
		merk.p = spiel.spieler.position
		merk.max = maxf(merk.max, v)
		if v > 15.0 and merk.zeit == 0: merk.zeit = k - 40
		if k > 160 and v < 10.0: merk.lahm = merk.get("lahm", 0) + 1
	if k == 719: print(OS.get_environment("MIT"), " Ort ", i, ": %.0f m, max %.1f, 15 m/s nach %.2f s, langsam %d Bilder, am Ende " % [merk.w, merk.max, merk.zeit / 60.0, merk.get("lahm", 0)], spiel.spieler.position)
	spiel.leben.wert = 1.0
