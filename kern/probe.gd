extends Node3D
## Belastungsprobe: stellt Stufe fuer Stufe mehr Test-Menschen und Test-Autos um die Figur
## und misst dabei. Knopf "Probe" startet und beendet. Sie laufen durch alles hindurch.

const Plan := preload("res://stadt/plan.gd")
const Figur := preload("res://figuren/figur.gd")
const Auto := preload("res://stadt/auto.gd")

# [Menschen, Autos]
const STUFEN := [[0, 0], [10, 5], [20, 10], [30, 15], [40, 20], [60, 30], [80, 40], [100, 50], [130, 65]]
const RUHE := 1.5           # nach dem Hinstellen kurz warten
const MESSEN := 5.0
const MENSCH_WEIT := 70.0
const AUTO_WEIT := 120.0
const LANGSAM_MS := 25.0    # laenger als ein Bild: das sieht man

var welt: Node3D
var laeuft := false         # misst gerade
var an := false             # Leute und Autos sind da
var ergebnis: Array = []    # je Stufe {menschen, autos, fps, ruckler, gpu, eigen}
var _menschen: Array = []
var _autos: Array = []
var _raeder: MultiMeshInstance3D
var _stufe := 0
var _t := 0.0
var _alt := 0
var _bilder: Array = []
var _gpu := 0.0
var _eigen := 0.0
var _eigen_us := 0
var _nr := 0
var _vorher := {}          # erste Messung einer Stufe, die nicht fluessig war
var _rng := RandomNumberGenerator.new()
var _tafel: Label
var _ebene: CanvasLayer


func umschalten() -> void:
	if an:
		stopp()
	else:
		start()


func start() -> void:
	stopp()
	an = true
	laeuft = true
	ergebnis.clear()
	_stufe = 0
	_t = 0.0
	_bilder.clear()
	_vorher = {}
	_rng.seed = 7           # jede Probe gleich
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_raeder = MultiMeshInstance3D.new()
	_raeder.multimesh = MultiMesh.new()
	_raeder.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_raeder.multimesh.mesh = Auto.rad()
	_raeder.multimesh.instance_count = STUFEN[-1][1] * 4
	_raeder.multimesh.visible_instance_count = 0
	_raeder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_raeder.custom_aabb = AABB(Vector3(-2000, -10, -2000), Vector3(4000, 40, 4000))
	add_child(_raeder)
	_ebene = CanvasLayer.new()
	add_child(_ebene)
	_tafel = Label.new()
	_tafel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tafel.add_theme_font_size_override("font_size", 17)
	_tafel.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_tafel.add_theme_constant_override("outline_size", 6)
	_ebene.add_child(_tafel)
	_schreibe()


func stopp() -> void:
	if an:
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), false)
	an = false
	laeuft = false
	for k in get_children():
		k.queue_free()
	_menschen.clear()
	_autos.clear()
	_raeder = null
	_tafel = null


func _notification(was: int) -> void:
	# die Pause im Hintergrund nicht mitmessen
	if was == NOTIFICATION_APPLICATION_RESUMED or was == NOTIFICATION_APPLICATION_FOCUS_IN:
		_alt = 0


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	var jetzt := Time.get_ticks_usec()
	var ms := (jetzt - _alt) / 1000.0 if _alt > 0 else 0.0
	_alt = jetzt
	if not an:
		return
	if laeuft:
		_ablauf(ms, delta)
	_nr += 1
	_bewege_menschen(delta)
	_bewege_autos(delta)
	_eigen_us = Time.get_ticks_usec() - jetzt


func _ablauf(ms: float, delta: float) -> void:
	var soll: Array = STUFEN[_stufe]
	# hoechstens ein Mensch und ein Auto je Bild
	if _menschen.size() < soll[0] or _autos.size() < soll[1]:
		if _menschen.size() < soll[0]:
			_neuer_mensch()
		if _autos.size() < soll[1]:
			_neues_auto()
		_t = 0.0
		return
	_t += delta
	if _t < RUHE:
		_bilder.clear()
		_gpu = 0.0
		_eigen = 0.0
		return
	if ms > 0.0:
		_bilder.append(ms)
		_gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
		_eigen += _eigen_us / 1000.0
	if _t < RUHE + MESSEN or _bilder.is_empty():
		return
	var summe := 0.0
	var lahm := 0
	for b: float in _bilder:
		summe += b
		if b > LANGSAM_MS:
			lahm += 1
	var e := {"menschen": soll[0], "autos": soll[1], "fps": _bilder.size() * 1000.0 / summe,
		"ruckler": 100.0 * lahm / _bilder.size(), "gpu": _gpu / _bilder.size(), "eigen": _eigen / _bilder.size()}
	_t = 0.0
	_bilder.clear()
	# nicht fluessig: einmal nachmessen, es kann ein einzelner Haenger gewesen sein
	if not gut(e) and _vorher.is_empty():
		_vorher = e
		return
	if not _vorher.is_empty() and _vorher.fps > e.fps:
		e = _vorher
	_vorher = {}
	ergebnis.append(e)
	print("Probe: ", e)
	_stufe += 1
	# deutlich zu viel: aufhoeren
	if _stufe >= STUFEN.size() or e.fps < 45.0 or e.ruckler > 25.0:
		_fertig()
	_schreibe()


static func gut(e: Dictionary) -> bool:
	return e.fps >= 56.0 and e.ruckler < 5.0


## Am Ende bleibt die letzte fluessige Stufe stehen, zum Herumlaufen.
func _fertig() -> void:
	laeuft = false
	var bleib := letzte_gute()
	var soll: Array = STUFEN[maxi(bleib, 0)]
	while _menschen.size() > soll[0]:
		_menschen.pop_back().k.queue_free()
	while _autos.size() > soll[1]:
		_autos.pop_back().k.queue_free()
	_raeder.multimesh.visible_instance_count = _autos.size() * 4


## Hoechste Stufe, bis zu der alles fluessig war (-1: schon ohne Leute nicht).
func letzte_gute() -> int:
	var g := -1
	for i in ergebnis.size():
		if not gut(ergebnis[i]):
			break
		g = i
	return g


func _schreibe() -> void:
	if _tafel == null:
		return
	var z: PackedStringArray = []
	if laeuft:
		z.append("PROBE  Stufe %d von %d:  %d Menschen, %d Autos" % [_stufe + 1, STUFEN.size(), STUFEN[_stufe][0], STUFEN[_stufe][1]])
	else:
		var g := letzte_gute()
		if g < 0:
			z.append("FERTIG  Schon ohne Menschen nicht ganz flüssig")
		else:
			z.append("FERTIG  Flüssig bis %d Menschen und %d Autos%s" % [STUFEN[g][0], STUFEN[g][1], " (mehr nicht geprüft)" if g == STUFEN.size() - 1 else ""])
		z.append("Bitte jetzt ein Bildschirmfoto machen")
	for e in ergebnis:
		var s := "%s %d Menschen, %d Autos:  %.0f Bilder/s, Ruckler %.0f %%, Leute %.1f ms" % ["+" if gut(e) else "-", e.menschen, e.autos, e.fps, e.ruckler, e.eigen]
		if e.gpu > 0.05:
			s += ", Grafik %.1f ms" % e.gpu
		z.append(s)
	_tafel.text = "\n".join(z)
	_tafel.position = Vector2(welt.steuerung._rand.x + 100.0, 58)


# ---------------------------------------------------------------- Menschen

## Punkt auf dem Gehweg rund um einen Block. s = Weg in Metern, a = halbe Seite.
static func _ring(m: Vector3, a: float, s: float) -> Vector3:
	var l := a * 2.0
	s = fposmod(s, l * 4.0)
	var r := s - floorf(s / l) * l - a
	match int(s / l):
		0: return Vector3(m.x + r, Plan.KANTE, m.z - a)
		1: return Vector3(m.x + a, Plan.KANTE, m.z + r)
		2: return Vector3(m.x - r, Plan.KANTE, m.z + a)
	return Vector3(m.x - a, Plan.KANTE, m.z - r)


func _setze_mensch(e: Dictionary, nah: float) -> void:
	var p: Vector3 = welt.spieler.position
	var beste := INF
	for versuch in 60:
		var z := Vector2i(roundi(p.x / Plan.RASTER) + _rng.randi_range(-1, 1), roundi(p.z / Plan.RASTER) + _rng.randi_range(-1, 1))
		if not Plan.gibt(z) or Plan.viertel(z) in ["fluss", "altstadt", "kai", "koloss", "kaskade", "kueste"]:
			continue
		var a := Plan.BLOCK * 0.5 + _rng.randf_range(0.9, 2.6)
		var s := _rng.randf() * a * 8.0
		var d := _ring(Plan.mitte(z), a, s).distance_to(Vector3(p.x, Plan.KANTE, p.z))
		# passend in der Naehe, sonst wenigstens so nah wie moeglich
		var schlecht := maxf(nah - d, 0.0) + maxf(d - MENSCH_WEIT, 0.0)
		if schlecht < beste:
			beste = schlecht
			e.m = Plan.mitte(z)
			e.a = a
			e.s = s
			if schlecht <= 0.0:
				break


func _neuer_mensch() -> void:
	var i := _menschen.size()
	var w := Figur.zufall(100 + i)
	w.frau = false          # bisher gibt es nur ein Grundmodell
	if w.haar == "Haar_Knoten":
		w.haar = "Haar_Lang"
	var f: Node3D = Figur.baue(w)
	f.fuesse.free()          # Feinheiten nur fuer die eigene Figur
	add_child(f)
	for mi: MeshInstance3D in f.find_children("*", "MeshInstance3D", true, false):
		mi.lod_bias = 0.35
		if mi.name == "Eyes" or mi.name == "Brauen":
			mi.visibility_range_end = 12.0
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# wie spaeter im Spiel: jeder hat einen festen Koerper (Ebene 128 stoert hier niemanden)
	var k := AnimatableBody3D.new()
	k.collision_layer = 128
	k.collision_mask = 0
	k.sync_to_physics = false
	var form := CollisionShape3D.new()
	form.shape = CapsuleShape3D.new()
	form.shape.radius = 0.3
	form.shape.height = 1.7
	form.position.y = 0.86
	k.add_child(form)
	f.add_child(k)
	var steht := _rng.randf() < 0.2
	var e := {"k": f, "v": 0.0 if steht else _rng.randf_range(1.1, 1.6), "r": 1.0 if _rng.randf() < 0.5 else -1.0, "m": Vector3.ZERO, "a": 52.0, "s": 0.0, "dt": 0.0}
	_setze_mensch(e, 6.0)
	if steht:
		f.spiele(["reden", "telefonieren", "arme_verschraenkt", "stehen"][_rng.randi() % 4])
	else:
		f.geh(e.v)
	f.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	f.anim.advance(_rng.randf() * 2.0)
	f.position = _ring(e.m, e.a, e.s)
	f.rotation.y = _rng.randf() * TAU
	_menschen.append(e)


func _bewege_menschen(delta: float) -> void:
	var p: Vector3 = welt.spieler.position
	var kam: Vector3 = welt.kamera.global_position
	for i in _menschen.size():
		var e: Dictionary = _menschen[i]
		var f: Node3D = e.k
		if e.v > 0.0:
			e.s += e.v * e.r * delta
			var q := _ring(e.m, e.a, e.s)
			var d := q - f.position
			f.position = q
			if d.length_squared() > 0.000001:
				f.rotation.y = lerp_angle(f.rotation.y, atan2(d.x, d.z), minf(1.0, delta * 8.0))
		if Vector2(f.position.x - p.x, f.position.z - p.z).length() > MENSCH_WEIT + 25.0 and (_nr + i) % 20 == 0:
			_setze_mensch(e, 45.0)
			f.position = _ring(e.m, e.a, e.s)
		# weiter weg: Bewegung seltener rechnen
		e.dt += delta
		var weit := f.position.distance_to(kam)
		var takt := 1 if weit < 22.0 else (2 if weit < 45.0 else 4)
		if (_nr + i) % takt == 0:
			f.anim.advance(e.dt)
			e.dt = 0.0


# ---------------------------------------------------------------- Autos

## Autos fahren nur auf den Strassen in Z-Richtung, rechts, zwei Spuren je Richtung.
func _setze_auto(e: Dictionary, nah: float) -> void:
	var p: Vector3 = welt.spieler.position
	var g := Plan.grenze()
	for versuch in 40:
		var spalte := roundi((p.x + Plan.RASTER * 0.5) / Plan.RASTER) + _rng.randi_range(-1, 1)
		var x := spalte * Plan.RASTER - Plan.RASTER * 0.5
		var z := p.z + _rng.randf_range(nah, AUTO_WEIT - 10.0) * (1.0 if _rng.randf() < 0.5 else -1.0)
		if Plan.viertel(Vector2i(spalte, 0)) == "altstadt":      # dort fahren keine Autos
			continue
		if Plan.im_nassen(x):
			continue
		if x < g.position.x or x > g.end.x or z < g.position.y + 4.0 or z > g.end.y - 4.0:
			continue
		e.r = 1.0 if _rng.randf() < 0.5 else -1.0
		e.x = x - e.r * [1.9, 5.6][_rng.randi() % 2]
		e.z = z
		var frei := true
		for o in _autos:
			frei = frei and (o == e or o.x != e.x or absf(o.z - z) > 9.0)
		if frei:
			return


func _neues_auto() -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Auto.karosse(_autos.size())
	add_child(mi)
	var k := AnimatableBody3D.new()
	k.collision_layer = 128
	k.collision_mask = 0
	k.sync_to_physics = false
	var form := CollisionShape3D.new()
	form.shape = BoxShape3D.new()
	form.shape.size = Vector3(1.8, 1.3, 4.3)
	form.position.y = 0.75
	k.add_child(form)
	mi.add_child(k)
	var e := {"k": mi, "x": 0.0, "z": 0.0, "r": 1.0, "v": 8.0, "will": _rng.randf_range(8.0, 13.0), "dreh": 0.0}
	_setze_auto(e, 8.0)
	_autos.append(e)


func _bewege_autos(delta: float) -> void:
	var p: Vector3 = welt.spieler.position
	var g := Plan.grenze()
	var mm := _raeder.multimesh
	mm.visible_instance_count = _autos.size() * 4
	for i in _autos.size():
		var e: Dictionary = _autos[i]
		# Abstand halten: zum Auto davor und zu mir
		var frei := 60.0
		for o in _autos:
			if o.x == e.x:
				var d: float = (o.z - e.z) * e.r
				if d > 0.0:
					frei = minf(frei, d - 5.0)
		if absf(p.x - e.x) < 1.6 and p.y < 2.0 and (p.z - e.z) * e.r > 0.0:
			frei = minf(frei, (p.z - e.z) * e.r - 3.5)
		e.v = move_toward(e.v, minf(e.will, maxf(0.0, frei * 0.9)), delta * (4.0 if frei > 10.0 else 14.0))
		e.z += e.v * e.r * delta
		if absf(e.z - p.z) > AUTO_WEIT or absf(e.x - p.x) > Plan.RASTER * 2.0 or e.z < g.position.y + 3.0 or e.z > g.end.y - 3.0:
			_setze_auto(e, 70.0)
		var mi: Node3D = e.k
		mi.position = Vector3(e.x, 0.0, e.z)
		mi.rotation.y = 0.0 if e.r > 0.0 else PI
		e.dreh = fmod(e.dreh + e.v * delta / Auto.RAD, TAU)
		var roll := Basis(Vector3.RIGHT, e.dreh)
		for j in 4:
			var o := Vector3(Auto.SPUR if j % 2 else -Auto.SPUR, Auto.RAD, Auto.RADSTAND if j < 2 else -Auto.RADSTAND)
			mm.set_instance_transform(i * 4 + j, Transform3D(mi.basis * roll, mi.position + mi.basis * o))
