extends "res://tools/blut.gd"
## Pruefung explodierende Autos: faengt Feuer, knallt, trifft Menschen, Kettenreaktion, Wrack bleibt, Ende.
## godot --headless --fixed-fps 60 -s tools/knall.gd   (TEIL=a/b; OUT=ordner mit Bildschirm: Bilder)

const HIER := Vector3(-52.2, 0.2, 20)
var auto: Node3D


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)
	var teil := OS.get_environment("TEIL")
	if teil in ["", "a"]:
		schritte += [[_brennt, 620], [_aus, 1300]]
	if teil in ["", "b"]:
		schritte += [[_kette, 900], [_wurf, 500]]


func _wagen(p: Vector3) -> Node3D:
	var e: Dictionary = {}
	for a in spiel.verkehr.autos:
		if a.kurve == null or not a.kurve:
			e = a
			break
	if e.is_empty():
		e = spiel.verkehr.autos[0]
	var w: Node3D = spiel.wracks.loese(e)
	w.global_transform = Transform3D(Basis(Vector3.UP, 0.4), p)
	w.wecke(Vector3.ZERO)
	return w


func _brennt(b: int) -> void:
	if b == 0:
		_hin(HIER, PI)
		_arme(false)
	if b == 30:
		_einer(6.0)
		auto = _wagen(HIER + Vector3(-9, 0.8, -9))
		merk = {}
	if b == 60:
		for i in 6:
			auto.verbeule(auto.global_position + Vector3(0.5, 0.2, 1.0), Vector3(-1, 0, -0.3), 0.9)
		wer.position = HIER + Vector3(2.4, 0, -5.5)
	if b == 65:
		_pruef("faengt Feuer", spiel.explosion.brennt(auto), "%.2f" % auto.bild.wert)
	if b > 65 and not merk.has("knall"):      # bleibt stehen, statt wegzulaufen
		wer.was = "gestrandet"
		wer.position = auto.global_position * Vector3(1, 0, 1) + Vector3(4.6, 0.2, 1.5)
	if b == 150:
		_zu(auto.global_position + Vector3.UP * 0.8, Vector3(3.0, 1.6, 6.0))
		_foto("brennt")
	if b > 65 and not merk.has("knall") and auto.bild.mat.get_shader_parameter("russ") == 1.0:
		merk.knall = b
	if merk.has("knall") and b - merk.knall in [1, 5, 14, 30]:
		_zu(auto.global_position + Vector3.UP * 1.0, Vector3(3.0, 2.8, 12.0))
		_foto("knall%d" % (b - merk.knall))
	if b == 500:
		_zu(auto.global_position + Vector3.UP * 0.5, Vector3(3.0, 2.0, 5.0))
		_foto("wrack")
	if b == 619:
		_pruef("knallt nach 3 bis 6 s", merk.get("knall", 0) > 230 and merk.knall < 440, merk.get("knall", 0))
		_pruef("Mensch daneben hat es abbekommen", wer.leben < 0.9, "%s %.2f" % [wer.was, wer.leben])
		_pruef("Teile fliegen ab", spiel.wracks.truemmer._teile.size() >= 2, spiel.wracks.truemmer._teile.size())


func _aus(b: int) -> void:
	if b == 1299:
		_pruef("ausgebrannt, kein zweiter Knall", spiel.explosion._brand.is_empty() and is_instance_valid(auto) and auto.has_meta("feuer"), "")


func _kette(b: int) -> void:
	if b == 0:
		_hin(HIER, PI)
	if b == 30:
		merk = {"w": [], "max": 0.0}
		for i in 4:
			var w := _wagen(HIER + Vector3(-9.0, 0.8, -8.0 - i * 5.0))
			w.bild.wert = 0.75
			merk.w.append(w)
		merk.w[0].bild.wert = 1.0
	if b > 40:
		var t := Time.get_ticks_usec()
		spiel.explosion._physics_process(0.0001)
		merk.max = maxf(merk.max, (Time.get_ticks_usec() - t) / 1000.0)
	if b == 899:
		var n: int = merk.w.filter(func(w): return is_instance_valid(w) and w.bild.mat.get_shader_parameter("russ") == 1.0).size()
		_pruef("Kettenreaktion", n >= 2, "%d von 4, laengster Knall %.1f ms" % [n, merk.max])


## Ein Auto zweimal hart geworfen: brennt oder knallt.
func _wurf(b: int) -> void:
	if b == 0:
		_hin(HIER, PI)
		auto = _wagen(HIER + Vector3(-9, 2.0, -12))
		merk = {"wert": []}
	if b in [5, 160, 320]:
		if b > 5:
			merk.wert.append(snappedf(auto.bild.wert, 0.01))
		auto.global_position = HIER + Vector3(-9, 3.0, -12)
		auto.geworfen(Vector3(17, 3, 0))
	if b == 499:
		merk.wert.append(snappedf(auto.bild.wert, 0.01) if is_instance_valid(auto) else -1.0)
		_pruef("nach spaetestens drei harten Wuerfen brennt es", not is_instance_valid(auto) or auto.has_meta("feuer"), merk.wert)
