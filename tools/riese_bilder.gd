extends "res://tools/riese.gd"
## Bilder vom Riesenanzug (figuren/riese.gd): TEIL=bild WAS=falten/hinten/kopf/seite/ramme/einschlag/packen NR=99 OUT=Ordner, mit --fixed-fps 60
func _initialize() -> void:
	super()
	if OS.get_environment("WAS") == "bunker":
		schritte = [[_stand, 110]]
		return
	if OS.get_environment("WAS") in ["packen", "keule", "ramme", "einschlag", "rollen", "kaputt"]:
		schritte = [[_da, 200], [_zieh_an, 130], [_kampf, 260]]
		return
	schritte = [[_neu, 150]]
func _zieh_an(b: int) -> void:
	RenderingServer.render_loop_enabled = b < 3
	super(b)


func _stand(b: int) -> void:
	if b == 0:
		spiel.geraet.an = false
		spiel.geraet.teil = "arme"
		_hin(Vector3(P.BUNKER.x - 5.0, UNTEN, P.BUNKER.z + 2.5), -0.35)
	if b == 20:
		spiel.werkbank._ready()
	if b == 60: _foto("bunker")
	if b == 70:
		_hin(Vector3(P.BUNKER.x, UNTEN, P.BUNKER.z + 5.9), 0.0)
	if b == 85: _knopf("werkbank")
	if b == 100: _foto("karte")


func _kampf(b: int) -> void:
	var was := OS.get_environment("WAS")
	if b == 0:
		merk = {"k": _kamera() if OS.get_environment("SPIEL") == "" else null}
	if b == 20:
		_fuenf({"ramme": 7.0, "einschlag": 6.0, "keule": 4.0, "rollen": 40.0}.get(was, 2.8), 0.06 if was == "ramme" else 0.35, 1.0 if was == "ramme" else 0.0)
		spiel.spieler.beschmiere(0.3)
		if was == "keule":
			var bild: Node3D = load("res://stadt/wagen_bild.gd").new()
			bild.baue("limousine", Color(0.2, 0.3, 0.5))
			var w = load("res://stadt/wagen.gd").new()
			w.welt = spiel
			w.baue(bild, "limousine")
			spiel.wracks.add_child(w)
			spiel.wracks.lose.append(w)
			w.global_position = spiel.spieler.position + Vector3(0, 1.0, 0)
			spiel.geraet.wucht._hebe({"w": w, "ort": w.global_position + Vector3.FORWARD})
	if b > 20 and was != "kaputt":
		_ruhig()
	var t := b - 60
	var wann: Array = {"packen": [6, 10, 14, 50, 56, 90, 98, 104], "keule": [0, 7, 12, 16, 20, 26, 100, 112], "rollen": [50, 62, 75, 90, 105, 120, 150, 165],
		"ramme": [20, 30, 36, 42, 46, 50], "einschlag": [30, 62, 74, 80, 83, 92], "kaputt": [10, 30, 50, 66, 74, 80, 90, 110]}[was]
	if was == "packen" and t in [0, 40, 80, 100] or was == "keule" and t in [0, 96]:
		_knopf("schlagen")
	if was in ["ramme", "einschlag", "rollen"]:
		spiel.steuerung.stick = Vector2(0, -1.0) if t > 0 and t < (30 if was == "einschlag" else 130) else Vector2.ZERO
	if was == "einschlag" and t == 2:
		spiel.steuerung.gehalten["sprung"] = true
	if t == 20:
		spiel.steuerung.gehalten.clear()
	if was == "kaputt" and t > 0 and t % 2 == 0 and t < 90:
		spiel.leben.schutz = 0.0
		spiel.leben.treffer(0.12, Vector3.FORWARD)
	if OS.get_environment("SPIEL") == "":      # sonst so, wie er es im Spiel sieht
		_schau_zu(merk.k, 0.9 if was in ["packen", "keule"] else 2.2 if was == "rollen" and t > 100 else -1.1)
	RenderingServer.render_loop_enabled = b < 3 or wann.any(func(x): return t >= x - 3 and t <= x + 1)
	if t in wann:
		warte = 3
		_foto("%s%03d" % [was, t])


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
	k.fov = 44.0 if OS.get_environment("NAH") == "" else 13.0
	var p: Vector3 = spiel.spieler.position + Vector3.UP * 1.75
	var a: float = spiel.spieler.blick + w
	k.look_at_from_position(p + Vector3(sin(a), 0.10, cos(a)) * 7.6, p if OS.get_environment("NAH") == "" else p + Vector3(sin(spiel.spieler.blick), 0, cos(spiel.spieler.blick)) * 1.0 + Vector3.UP * 0.9)
