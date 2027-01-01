extends "res://tools/anzug.gd"
## Liegen Tote natuerlich? Kaempft wie TEIL=schwer und misst jeden, der zur Ruhe gekommen ist: steckt etwas im
## Boden, sitzt der Oberkoerper aufrecht, ragen die Arme hoch?
## TEIL=schwer WIE=wild NR=99 SAAT=1 godot --headless --fixed-fps 60 -s tools/liegen.gd
var _schon := {}
var _becken := 0.0
var _summe := {"tote": 0, "im Boden": 0, "sitzt": 0, "Arm hoch": 0}


func _process(d: float) -> bool:
	var ende: bool = super(d)
	if b_ == null:
		return ende
	for m in b_.leute:
		if m.was != "tot":
			_schon.erase(m)
			if m.was in ["liegt", "kriecht"] and m._t > 0.9 and seit % 20 == 0 and m.visible:
				_sieh(m)
		elif m.schlaff and not m.schlaff.wach and not m.gehalten and not _schon.has(m):
			_schon[m] = true
			_messe(m)
	if ende:
		print("Liegen: ", _summe)
	return ende


## Was man sieht: die Knochen
func _knochen(m: Node3D) -> Array:
	var sk: Skeleton3D = m.skelett()
	_becken = m.position.y + 0.1
	var h := []
	for n in m.Schlaff.KNOCHEN:
		var t := Transform3D()
		var k := sk.find_bone(n)
		while k >= 0:
			t = sk.get_bone_pose(k) * t
			k = sk.get_bone_parent(k)
		var o: Vector3 = sk.global_transform * t.origin
		var s: Dictionary = spiel.menschen.strahl(Vector3(o.x, maxf(o.y, _becken + 0.35), o.z), o - Vector3.UP * 3.0, 1)
		h.append(snappedf(o.y - s.position.y, 0.01) if not s.is_empty() else -9.0)
	return h


func _sieh(m: Node3D) -> void:
	var h := _knochen(m)
	var was: String = m.was
	_summe[was] = _summe.get(was, 0) + 1
	if h.min() < -0.08:
		_summe[was + " im Boden"] = _summe.get(was + " im Boden", 0) + 1
		if OS.get_environment("LAUT") != "":
			print("  ", was, " ", h, " ", m.figur.jetzt, " t %.1f" % m._t, " ab ", m.ab.keys(), " dreh ", m._dreh)


func _messe(m: Node3D) -> void:
	var p: PackedVector3Array = m.schlaff.p
	_summe.tote += 1
	_becken = p[0].y
	var h := []
	for o in p:
		var t: Dictionary = spiel.menschen.strahl(Vector3(o.x, maxf(o.y, _becken + 0.35), o.z), o - Vector3.UP * 3.0, 1)
		h.append(snappedf(o.y - t.position.y, 0.01) if not t.is_empty() else -9.0)
	var sicht := _knochen(m)
	var weg := 0.0
	for i in [0, 1, 2, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15]:
		weg = maxf(weg, absf(sicht[i] - h[i]))
	if weg > 0.12:
		_summe["Knochen falsch"] = _summe.get("Knochen falsch", 0) + 1
		if OS.get_environment("LAUT") != "":
			print("  Knochen ", sicht, " Punkte ", h)
	var tief: float = h.min()
	var arm := 0.0
	for e in [[4, 5, 6, "unterarm_l", "arm_l"], [7, 8, 9, "unterarm_r", "arm_r"]]:
		if not m.ab.has(e[3]) and not m.ab.has(e[4]):
			arm = maxf(arm, h[e[2]] - h[e[0]])
	var sitzt: float = h[2] - h[0]
	_summe["im Boden"] += int(tief < -0.04)
	_summe.sitzt += int(sitzt > 0.3)
	_summe["Arm hoch"] += int(arm > 0.25)
	if tief < -0.04 or sitzt > 0.3 or arm > 0.25:
		if OS.get_environment("LAUT") != "":
			print("  tief %.2f sitzt %.2f arm %.2f seit %.1f " % [tief, sitzt, arm, m.schlaff._seit], m.ab.keys(), " ", h)
