extends Node3D
## Reichenviertel (stadt/villen.gd): Wasser in den Schwimmbecken, Springbrunnen, Musik der Poolparty, Voegel.
## Orte stehen in stadt/wege.res (tools/wege.gd). Alles Wasser ist EIN MultiMesh.

const Plan := preload("res://stadt/plan.gd")
const Strand := preload("res://stadt/strand.gd")
const Kaskade := preload("res://stadt/kaskade.gd")

var welt: Node3D
var _pools := PackedVector3Array()       # Mitte, halbe Groesse ...
var _brunnen := PackedVector3Array()     # Mitte, Halbmesser ...
var _musik := PackedVector3Array()
var _strahl: CPUParticles3D
var _toene: Array = []                   # [Abspieler, Orte, Lautstaerke nah, Reichweite]
var _such := 0.0
var _vogel := 6.0
var _moewe := 4.0
var _im_becken := false
var _t := 0.0


func _ready() -> void:
	var w: Resource = load("res://stadt/wege.res")
	_pools = w.pools
	_brunnen = w.brunnen
	_musik = w.musik
	var bild := NoiseTexture2D.new()
	bild.width = 128
	bild.height = 128
	bild.seamless = true
	bild.as_normal_map = true
	bild.bump_strength = 5.0
	bild.noise = FastNoiseLite.new()
	bild.noise.frequency = 0.035
	var m := ShaderMaterial.new()
	m.shader = load("res://shader/pool.gdshader")
	m.set_shader_parameter("wellen", bild)
	var flaeche := PlaneMesh.new()
	flaeche.size = Vector2(2, 2)
	flaeche.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = flaeche
	mm.instance_count = _pools.size() / 2
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(_pools[i * 2 + 1].x, 1, _pools[i * 2 + 1].z)), _pools[i * 2]))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# ein Wasserstrahl, er steht immer am naechsten Brunnen
	var tropfen := SphereMesh.new()
	tropfen.radius = 0.035
	tropfen.height = 0.09
	tropfen.radial_segments = 5
	tropfen.rings = 3
	var weiss := StandardMaterial3D.new()
	weiss.albedo_color = Color(0.85, 0.94, 0.97)
	weiss.roughness = 0.2
	tropfen.material = weiss
	_strahl = CPUParticles3D.new()
	_strahl.mesh = tropfen
	_strahl.amount = 90
	_strahl.lifetime = 1.15
	_strahl.direction = Vector3.UP
	_strahl.spread = 9.0
	_strahl.gravity = Vector3(0, -9.8, 0)
	_strahl.initial_velocity_min = 3.6
	_strahl.initial_velocity_max = 4.8
	_strahl.scale_amount_min = 0.6
	_strahl.scale_amount_max = 1.4
	_strahl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_strahl.emitting = false
	add_child(_strahl)
	var orte := PackedVector3Array()
	for i in range(0, _brunnen.size(), 2):
		orte.append(_brunnen[i])
	var ufer := PackedVector3Array()
	for z in range(320, 581, 13):
		ufer.append(Vector3(640, Plan.WASSER_Y, z))
		ufer.append(Vector3(640, Plan.WASSER_Y, -z))
	# rund um die Insel: im Westen kiesig, im Norden weich, im Sueden schlaegt es gegen Beton
	var weich := PackedVector3Array()
	var rauh := PackedVector3Array()
	var d := Plan.WASSERLINIE
	for z in range(-320, 321, 26):
		ufer.append(Vector3(Plan.KUESTE_X - d, Plan.WASSER_Y, z))
	for z in range(346, 651, 26):
		weich.append(Vector3(Plan.KUESTE_X - d, Plan.WASSER_Y, -z))
		rauh.append(Vector3(Plan.KUESTE_X - d, Plan.WASSER_Y, z))
	for x in range(-644, 640, 26):
		weich.append(Vector3(x, Plan.WASSER_Y, -Plan.KUESTE_Z - d))
		rauh.append(Vector3(x, Plan.WASSER_Y, Plan.KUESTE_Z + d))
	var stege := PackedVector3Array()
	for x in [-650, -680, -705]:
		stege.append(Vector3(x, -2, -62))
		stege.append(Vector3(x, -2, -508))
	stege.append_array([Vector3(246, -2, -655), Vector3(246, -2, -685), Vector3(-12, -2, 670)])
	var treppe := PackedVector3Array()
	for f: Array in Kaskade.faelle():
		treppe.append(f[0])
	var terrasse := Vector3(Plan.KASKADE_X, Plan.K_C + 1.5, -Plan.HUEGEL_Z)
	_faelle()
	for t in [["brunnen_1", orte, -13.0, 26.0], ["musik_1", _musik, -11.0, 70.0], ["brandung_1", ufer, -13.0, 85.0], ["riesenrad_1", PackedVector3Array([Vector3(Strand.RAD.x, 2.0, Strand.RAD.z)]), -15.0, 65.0],
			["beat_1", _koloss([[104, 2, 54], [-52, 14, -30], [-3, 8, 70]]), -13.0, 48.0], ["heizwerk_1", _koloss([[-108, 3, 46]]), -15.0, 34.0],
			["bruzzeln_1", _koloss([[20, 1, 61]]), -14.0, 15.0], ["tropfen_1", _koloss([[-60, 1, 88], [0, 1, 102], [62, 1, 86], [-40, -12, -84], [70, -12, -84]]), -14.0, 17.0],
			["brandung_sanft_1", weich, -13.0, 85.0], ["brandung_rau_1", rauh, -13.0, 85.0], ["steg_1", stege, -13.0, 30.0],
			["wassertreppe_1", treppe, -12.0, 42.0], ["casino_1", PackedVector3Array([terrasse + Vector3(-66, 0, -70)]), -13.0, 30.0], ["klavier_1", PackedVector3Array([terrasse + Vector3(69, 0, -87)]), -12.0, 42.0]]:
		var s: AudioStreamOggVorbis = load("res://ton/%s.ogg" % t[0])
		s.loop = true
		var a := AudioStreamPlayer.new()
		a.stream = s
		a.volume_db = -60.0
		add_child(a)
		_toene.append([a, t[1], t[2], t[3]])


## Die Wasserfaelle der Freitreppe (stadt/kaskade.gd): ein MultiMesh, das Laufen rechnet der Grafikchip
func _faelle() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shader/wasserfall.gdshader")
	var bild := NoiseTexture2D.new()
	bild.width = 128
	bild.height = 128
	bild.seamless = true
	bild.noise = FastNoiseLite.new()
	bild.noise.frequency = 0.04
	m.set_shader_parameter("rauschen", bild)
	var form := QuadMesh.new()
	form.size = Vector2(1, 1)
	form.center_offset = Vector3(0, -0.5, 0)
	form.subdivide_depth = 3
	form.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = form
	var alle: Array = Kaskade.faelle()
	mm.instance_count = alle.size()
	for i in alle.size():
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(alle[i][2], alle[i][1], 1.0)), alle[i][0]))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 420.0
	add_child(mi)


## Orte im Blockbau (stadt/koloss.gd), Hoehe ueber der Platte
func _koloss(liste: Array) -> PackedVector3Array:
	var aus := PackedVector3Array()
	for o: Array in liste:
		aus.append(Vector3(Plan.KOLOSS.x + o[0], Plan.PLATTE + o[1], Plan.KOLOSS.y + o[2]))
	return aus


func _physics_process(delta: float) -> void:
	if welt == null or welt.spieler == null:
		return
	var p: Vector3 = welt.spieler.global_position
	var innen: bool = welt.bunker.innen
	visible = not innen
	_such -= delta
	if _such <= 0.0:
		_such = 0.12
		_hoere(p, innen)
	if (p.x > 500.0 or Plan.draussen(p.x, p.z) > 10.0) and not innen:
		_moewe -= delta
		if _moewe < 0.0:
			_moewe = randf_range(7.0, 20.0)
			welt.klang.kurz("moewe", randf_range(-27.0, -20.0), randf_range(0.92, 1.06))
	if p.z > -Plan.HUEGEL_Z or innen:
		_im_becken = false
		return
	_vogel -= delta
	if _vogel < 0.0 and p.x < 560.0:
		_vogel = randf_range(5.0, 16.0)
		welt.klang.kurz("vogel", randf_range(-27.0, -21.0), randf_range(0.9, 1.06))
	_t -= delta
	var drin := false
	for i in range(0, _pools.size(), 2):
		var o := _pools[i]
		var g := _pools[i + 1]
		if absf(p.x - o.x) < g.x and absf(p.z - o.z) < g.z and p.y + welt.spieler.hoch < o.y - 0.05 and p.y > o.y - 3.0:
			drin = true
			var v: Vector3 = welt.spieler.velocity
			if not _im_becken or Vector2(v.x, v.z).length() > 0.8 and _t <= 0.0:
				_t = 0.5
				welt.wasser.platsch(p, 9.0 if not _im_becken else 0.0, o.y)
	_im_becken = drin


func _hoere(p: Vector3, innen: bool) -> void:
	for t: Array in _toene:
		var best := 1e9
		var wo := Vector3.ZERO
		for o: Vector3 in t[1]:
			if o.distance_to(p) < best:
				best = o.distance_to(p)
				wo = o
		var a: AudioStreamPlayer = t[0]
		var laut := -60.0
		if best < float(t[3]) and not innen:
			laut = float(t[2]) - 26.0 * pow(best / float(t[3]), 0.8)
		a.volume_db = lerpf(a.volume_db, laut, 0.3)
		if laut > -55.0 and not a.playing:
			a.play()
		elif a.volume_db < -52.0 and a.playing:
			a.stop()
		if a == _toene[0][0]:
			var nah := best < 70.0 and not innen
			if nah:
				_strahl.global_position = wo + Vector3.UP * 1.0
			if _strahl.emitting != nah:
				_strahl.emitting = nah
