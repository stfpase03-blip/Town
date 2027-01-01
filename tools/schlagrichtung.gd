extends "res://tools/anzug.gd"
## Schlaegt er dorthin, wohin der Stick zeigt, und nicht nach der Kamera? MIT=anzug/arme/ohne; soll: ueberall unter 25 Grad
## MIT=anzug NR=20 godot --headless --fixed-fps 60 -s tools/schlagrichtung.gd
func _initialize() -> void:
	super()
	schritte = [[_da, 200], [_k, 400]]
func _stelle() -> void:
	_allein(1.3); m_._pause = 99.0
func _k(b):
	var wie := OS.get_environment("MIT")
	if b == 0: _zieh_an(0) if wie == "anzug" else _arme(wie == "arme")
	var sp = spiel.spieler
	var f: int = b / 80
	if f >= 1 and b % 80 == 0:
		_stelle()
		var v: Vector3 = spiel.kamera.vorwaerts()
		var rr: Vector3 = spiel.kamera.rechts()
		sp.blick = atan2(rr.x, rr.z) if f == 2 else atan2(v.x, v.z)
		sp.velocity = Vector3.ZERO
		merk.r = [Vector2(1, 0), Vector2.ZERO, Vector2(0, 1), Vector2(-1, 0)][f - 1]
		merk.soll = [rr, rr, -v, -rr][f - 1]
		m_.position = sp.position + [rr, rr, v, v][f - 1] * 1.5
	if f >= 1 and b % 80 == 2: spiel.steuerung.stick = merk.r; _knopf("schlagen")
	if f >= 1 and b % 80 == 12:
		var bl := Vector3(sin(sp.blick), 0, cos(sp.blick))
		print(wie, " ", ["Stick rechts", "kein Stick, schaut rechts", "Stick zu mir", "Stick links"][f - 1], " Winkel daneben ", snappedf(rad_to_deg(bl.angle_to(merk.soll)), 1))
		spiel.steuerung.stick = Vector2.ZERO
	spiel.leben.wert = 1.0
