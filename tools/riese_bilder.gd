extends "res://tools/anzug.gd"
## Bilder vom Riesenanzug (figuren/riese.gd): TEIL=bild WAS=falten/hinten/kopf/seite/ramme/einschlag/packen NR=99 OUT=Ordner, mit --fixed-fps 60
func _initialize() -> void:
	super()
	if OS.get_environment("WAS") in ["packen", "ramme", "einschlag"]:
		return
	schritte = [[_neu, 150]]
func _zieh_an(b: int) -> void:
	super(b)
	if b == 0:
		spiel.geraet.teil = "riese"
		spiel.geraet.form = "riese"
func _neu(b: int) -> void:
	var g = spiel.geraet
	if b == 0:
		g.teil = "riese"
		if spiel.arme.an: spiel.arme.umschalten()
		_hin(P.BUNKER + Vector3(-3, 0.1, -9.0), 2.2)
		merk = {"k": _kamera()}
		merk.k.fov = 34.0
	var w: Dictionary = {"falten": 0.55, "hinten": PI - 0.5, "kopf": 0.35, "seite": 1.5}
	var was := OS.get_environment("WAS")
	var p: Vector3 = spiel.spieler.position + Vector3.UP * (2.85 if was == "kopf" else 1.6)
	var a: float = spiel.spieler.blick + w[was]
	merk.k.look_at_from_position(p + Vector3(sin(a), 0.10, cos(a)) * (3.2 if was == "kopf" else 7.0), p)
	_aus()
	if b == 40: g.umschalten()
	var wann := [45, 58, 70, 82, 95, 108, 122, 145] if was in ["falten", "hinten"] else [145]
	# zeichnet nur kurz vor jedem Foto; geht nur mit --fixed-fps
	RenderingServer.render_loop_enabled = b < 3 or wann.any(func(x): return b >= x - 3 and b <= x + 1)
	if was in ["falten", "hinten"]:
		if b in wann:
			warte = 3
			_foto("%s%03d" % [was, b])
	elif b == 145:
		warte = 3
		_foto(was)
func _foto(n: String) -> void:
	super(n)
func _aus() -> void:
	for c in spiel.find_children("*", "CanvasLayer", true, false): c.visible = false
func _schau_zu(k: Camera3D, w: float, _weit := 5.2) -> void:
	_aus()
	k.fov = 44.0
	var p: Vector3 = spiel.spieler.position + Vector3.UP * 1.75
	var a: float = spiel.spieler.blick + w
	k.look_at_from_position(p + Vector3(sin(a), 0.10, cos(a)) * 7.6, p)
