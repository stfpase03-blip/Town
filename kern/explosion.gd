extends Node3D
## Autos mit zu viel Schaden fangen Feuer und fliegen nach ein paar Sekunden in die Luft: Feuerball, Druckwelle
## (Menschen, andere Autos, Kleinzeug, Fenster, Boden, ich), danach brennt das schwarze Wrack aus.

const Plan := preload("res://stadt/plan.gd")
const Auto := preload("res://stadt/auto.gd")
const AB := 0.97                   # ab diesem Schaden brennt es
const WEIT := 13.0                 # so weit reicht die Druckwelle
const FEUER := 5                   # so viele brennen hoechstens gleichzeitig

var welt: Node3D
var _brand: Array = []             # {w, t, knallt, v, bild, rauch, aus}
var _feuer: Array = []
var _rauch: Array = []
var _ball: Array = []
var _funken: Array = []
var _blitz: Array = []             # [Netz, Zeit]
var _nr := 0
var _spaeter: Array = []           # Fensterschaeden, je Bild einer
var _pause := 0.0
var _ton: AudioStreamPlayer


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_priority = 11            # nach den Greifarmen: Flammen kleben am getragenen Auto
	var flamme := ShaderMaterial.new()
	flamme.shader = load("res://shader/autofeuer.gdshader")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for w: float in [0.3, 0.3 + PI / 3.0, 0.3 + PI * 2.0 / 3.0]:
		var x := Vector3(cos(w), 0, sin(w)) * 1.05
		var oben := Vector3.UP * 2.9
		for p in [[-x, Vector2(0, 1)], [x, Vector2(1, 1)], [x + oben, Vector2(1, 0)], [-x, Vector2(0, 1)], [x + oben, Vector2(1, 0)], [-x + oben, Vector2(0, 0)]]:
			st.set_uv(p[1])
			st.set_uv2(Vector2(w * 7.0, 0))
			st.add_vertex(p[0])
	var netz := st.commit()
	for i in FEUER:
		var m := MeshInstance3D.new()
		m.mesh = netz
		var eigen: ShaderMaterial = flamme.duplicate()
		eigen.set_shader_parameter("wer", i * 4.3)
		m.material_override = eigen
		m.visible = false
		m.visibility_range_end = 160.0
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_feuer.append(m)
		var r := preload("res://stadt/truemmer.gd").rauch()
		r.emitting = false
		r.amount = 9
		r.lifetime = 3.6
		r.initial_velocity_min = 1.6
		r.initial_velocity_max = 2.6
		r.scale_amount_min = 1.6
		r.scale_amount_max = 2.4
		r.visibility_range_end = 160.0
		var f := Gradient.new()
		f.set_color(0, Color(0.05, 0.048, 0.045, 0.85))
		f.set_color(1, Color(0.16, 0.155, 0.15, 0.0))
		r.color_ramp = f
		add_child(r)
		_rauch.append(r)
	# Feuerball: dichter als Rauch, in der Mitte undurchsichtig
	var ball_netz: QuadMesh = preload("res://stadt/truemmer.gd").rauch().mesh.duplicate()
	var bm3: StandardMaterial3D = ball_netz.material.duplicate()
	var dicht := GradientTexture2D.new()
	dicht.gradient = Gradient.new()
	dicht.gradient.set_color(0, Color(1, 1, 1, 1))
	dicht.gradient.set_color(1, Color(1, 1, 1, 0))
	dicht.gradient.add_point(0.45, Color(1, 1, 1, 0.85))
	dicht.width = 64
	dicht.height = 64
	dicht.fill = GradientTexture2D.FILL_RADIAL
	dicht.fill_from = Vector2(0.5, 0.5)
	dicht.fill_to = Vector2(1.0, 0.5)
	bm3.albedo_texture = dicht
	ball_netz.material = bm3
	for i in 2:
		var b := preload("res://stadt/truemmer.gd").rauch()
		b.emitting = false
		b.one_shot = true
		b.explosiveness = 0.93
		b.amount = 26
		b.lifetime = 1.5
		b.spread = 85.0
		b.gravity = Vector3(0, 2.5, 0)
		b.damping_min = 5.0
		b.damping_max = 8.0
		b.initial_velocity_min = 0.5
		b.initial_velocity_max = 7.0
		b.emission_sphere_radius = 1.0
		b.scale_amount_min = 2.4
		b.scale_amount_max = 4.2
		b.visibility_range_end = 260.0
		b.mesh = ball_netz
		var k := Curve.new()
		k.max_value = 2.0
		k.add_point(Vector2(0, 0.8))
		k.add_point(Vector2(0.25, 1.35))
		k.add_point(Vector2(1, 2.0))
		b.scale_amount_curve = k
		var f := Gradient.new()
		f.set_color(0, Color(1.0, 0.86, 0.45, 1.0))
		f.set_color(1, Color(0.12, 0.11, 0.1, 0.0))
		f.add_point(0.12, Color(1.0, 0.5, 0.1, 1.0))
		f.add_point(0.3, Color(0.62, 0.2, 0.05, 1.0))
		f.add_point(0.48, Color(0.07, 0.06, 0.055, 0.9))
		b.color_ramp = f
		add_child(b)
		_ball.append(b)
		var s := CPUParticles3D.new()
		s.emitting = false
		s.one_shot = true
		s.explosiveness = 0.95
		s.amount = 34
		s.lifetime = 1.3
		s.direction = Vector3.UP
		s.spread = 80.0
		s.gravity = Vector3(0, -13, 0)
		s.initial_velocity_min = 7.0
		s.initial_velocity_max = 19.0
		s.particle_flag_align_y = true
		s.scale_amount_min = 0.5
		s.scale_amount_max = 1.4
		var bm := BoxMesh.new()
		bm.size = Vector3(0.03, 0.2, 0.03)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(1.0, 0.62, 0.18)
		bm.material = mat
		s.mesh = bm
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(s)
		_funken.append(s)
	# Lichtblitz: ein heller Schein fuer drei, vier Bilder
	var q := QuadMesh.new()
	q.size = Vector2(15, 15)
	var bm2 := (preload("res://stadt/truemmer.gd").rauch().mesh as QuadMesh).material.duplicate() as StandardMaterial3D
	bm2.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm2.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bm2.no_depth_test = true
	bm2.albedo_color = Color(1.0, 0.75, 0.4)
	q.material = bm2
	var bl := MeshInstance3D.new()
	bl.mesh = q
	bl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bl)
	_blitz = [bl, 0.4]
	_ton = AudioStreamPlayer.new()
	var laut: AudioStreamOggVorbis = load("res://ton/autobrand_1.ogg")
	laut.loop = true
	_ton.stream = laut
	add_child(_ton)
	# einmal unter der Strasse zeichnen: beim ersten Knall hakt dann nichts
	var unten: Vector3 = welt.spieler.position - Vector3.UP * 40.0
	for t in _ball + _funken:
		t.global_position = unten
		t.restart()
	bl.global_position = unten
	_feuer[0].global_position = unten
	_feuer[0].visible = true
	_rauch[0].global_position = unten
	_rauch[0].emitting = true
	get_tree().create_timer(0.6, false).timeout.connect(func(): if _brand.is_empty(): _feuer[0].visible = false; _rauch[0].emitting = false)


func leere() -> void:
	for e in _brand.duplicate():
		_loesche(e)
	_spaeter.clear()


func brennt(w: Node3D) -> bool:
	return _brand.any(func(e): return is_same(e.w, w))


## Feuer faengt es nur einmal; ausgebrannte Wracks tun nichts mehr.
func zuende(w: Node3D, gleich := false) -> void:
	if w.has_meta("feuer") or welt.wasser.im_wasser(w.global_position):
		return
	w.set_meta("feuer", true)
	if _brand.size() >= FEUER:
		var alt: Dictionary = {}
		for e in _brand:
			if e.aus and (alt.is_empty() or e.t > alt.t):
				alt = e
		if alt.is_empty():
			gleich = true
			alt = _brand[0]
			if not alt.aus:
				knall(alt)
		_loesche(alt)
	var frei := 0
	for i in FEUER:
		if not _brand.any(func(e): return e.nr == i):
			frei = i
			break
	var e := {"w": w, "t": 0.0, "knallt": 0.15 if gleich else randf_range(3.2, 5.2), "v": w.linear_velocity, "nr": frei, "aus": false}
	_brand.append(e)
	_feuer[frei].visible = true
	_rauch[frei].emitting = true
	welt.menschen.ton("zuendet", w.global_position, 0.0)
	welt.menschen.schreck(w.global_position, 14.0)


func _loesche(e: Dictionary) -> void:
	_brand.erase(e)
	_feuer[e.nr].visible = false
	_rauch[e.nr].emitting = false


## Flammen und Rauch jedes Bild an ihr Auto setzen.
func _process(_delta: float) -> void:
	for e in _brand:
		var w: Node3D = e.w
		if not is_instance_valid(w) or w.is_queued_for_deletion():
			continue
		# erst aus der Haube, das Wrack brennt in der Mitte (egal, wie herum es liegt)
		var ort: Vector3 = w.global_position + Vector3.UP * 0.4 if e.aus else w.bild.global_transform * Vector3(0, 0.95, Auto.ARTEN[w.art].lang * 0.62)
		_feuer[e.nr].global_position = ort - Vector3.UP * 0.25
		_rauch[e.nr].global_position = ort + Vector3.UP * 1.2


func _physics_process(delta: float) -> void:
	_pause -= delta
	if _blitz[1] > 0.0:
		_blitz[1] -= delta
		_blitz[0].visible = _blitz[1] > 0.0
		_blitz[0].transparency = clampf(1.0 - _blitz[1] / 0.12, 0.0, 1.0)
	if not _spaeter.is_empty():
		var s: Array = _spaeter.pop_front()
		welt.schaden.wurf(s[0], s[1], s[2], s[3])
	for w in welt.wracks.lose:
		if w.bild.wert >= AB and not w.has_meta("feuer"):
			zuende(w)
	var ich: Vector3 = welt.spieler.global_position
	var nah := 1e9
	for e in _brand.duplicate():
		var w: Node3D = e.w
		if not is_instance_valid(w) or w.is_queued_for_deletion():
			_loesche(e)
			continue
		e.t += delta
		nah = minf(nah, w.global_position.distance_to(ich))
		# faengt klein an; das ausgebrannte Wrack brennt langsam herunter
		var gr := lerpf(0.35, 1.0, minf(1.0, e.t / 2.5)) if not e.aus else lerpf(1.35, 0.3, clampf((e.t - 5.0) / 14.0, 0.0, 1.0))
		_feuer[e.nr].scale = Vector3(gr, gr, gr)
		if welt.wasser.im_wasser(w.global_position):
			_loesche(e)
			continue
		if e.aus:
			if e.t > 20.0:
				_loesche(e)
			elif not e.get("heiss", false) or fmod(e.t, 1.0) < delta:
				e.heiss = true
			continue
		var ruck: float = (w.linear_velocity - e.v).length()
		e.v = w.linear_velocity
		# ein harter Aufprall laesst den Tank sofort hochgehen
		if e.t > 0.25 and ruck > 9.0 and not w.gehalten and not w.freeze:
			e.knallt = 0.0
		if e.t >= e.knallt and _pause <= 0.0:
			knall(e)
	# Knistern vom naechsten Feuer
	if nah > 30.0 or welt.bunker.innen:
		if _ton.playing:
			_ton.stop()
	else:
		if not _ton.playing:
			_ton.volume_db = -40.0
			_ton.play()
		_ton.volume_db = lerpf(_ton.volume_db, -5.0 - nah * 0.9, minf(1.0, delta * 6.0))


func knall(e: Dictionary) -> void:
	e.aus = true
	e.t = 0.0
	_pause = 0.22
	var w: Node3D = e.w
	var ort: Vector3 = w.global_position + Vector3.UP * 0.3
	if welt.arme.traegt == w:
		welt.arme.traegt = null
		w.geworfen(Vector3.UP * 2.0)
	var ich: Vector3 = welt.spieler.global_position + Vector3.UP * 0.9
	# --- was man sieht und hoert
	_nr = (_nr + 1) % 2
	for p in [_ball[_nr], _funken[_nr]]:
		p.global_position = ort
		p.restart()
	_blitz[0].global_position = ort + Vector3.UP
	_blitz[1] = 0.12
	var fern := ort.distance_to(ich)
	if not (welt.bunker.innen and ort.y > -2.0):
		welt.klang.kurz("explosion", 3.0 - fern * 0.12, randf_range(0.92, 1.06))
	if fern < 60.0:
		welt.kamera.stoss(0.45 * (1.0 - fern / 60.0))
	# --- das Auto selbst: schwarz, zerbeult, Teile fliegen
	w.bild.mat.set_shader_parameter("russ", 1.0)
	w.wecke(Vector3(randf_range(-1.5, 1.5), 7.5, randf_range(-1.5, 1.5)), Vector3(randf_range(-2, 2), randf_range(-1, 1), randf_range(-2, 2)))
	var lang: float = Auto.ARTEN[w.art].lang
	for q: Vector3 in [Vector3(0, 0.9, lang), Vector3(0, 0.6, -lang), Vector3(0.9, 0.8, 0.2), Vector3(-0.9, 0.8, -0.2), Vector3(0, 1.3, 0.3), Vector3(0, 0.9, lang), Vector3(0.9, 0.8, 0.3), Vector3(-0.9, 0.8, 0.3), Vector3(0.9, 0.5, -1.4)]:
		for teil in w.bild.treffer(q, (Vector3(0, 0.5, 0) - q) * Vector3(1, 0.2, 1) if q.y < 1.2 else Vector3.UP, 0.85):
			if teil is MeshInstance3D:
				welt.wracks.truemmer.teil(teil, (w.bild.global_basis * q).normalized() * 11.0 + Vector3.UP * 4.0)
				teil.material_override = w.bild.mat if teil.material_override != null else null
	welt.wracks.truemmer.glas(ort + Vector3.UP * 0.6)
	# --- Druckwelle
	for m in welt.menschen.liste.duplicate():
		var d: float = m.mitte().distance_to(ort)
		if d < WEIT and (d < 3.0 or welt.menschen.strahl(ort + Vector3.UP * 0.8, m.mitte() + Vector3.UP * 0.4, 1).is_empty()):
			m.druckwelle(ort, clampf(1.12 - d / (WEIT * 0.85), 0.02, 1.0))
	welt.menschen.schreck(ort, 34.0)
	for a in welt.wracks.suche(ort, 9.0):
		var k: Node3D = a.auto.k if a.has("auto") else a.w
		if k == w:
			continue
		var weg: Vector3 = a.ort - ort
		var s := clampf(1.0 - a.punkt.distance_to(ort) / 9.0, 0.0, 1.0)
		weg = (Vector3(weg.x, 0, weg.z).normalized() + Vector3.UP * 0.6) * (3.0 + 8.0 * s)
		welt.wracks.getroffen(k, a.punkt, weg, 0.25 + 0.65 * s, s > 0.3)
	for d in welt.stadt.dinge_nah(ort, 6.0).slice(0, 5):
		var weg: Vector3 = d.ort - ort
		if welt.menschen.strahl(ort + Vector3.UP * 0.5, d.ort + Vector3.UP * 0.3, 1).is_empty():
			welt.stadt.nimm(d, welt).geworfen((weg.normalized() + Vector3.UP * 0.7) * randf_range(8.0, 14.0))
	if not welt.arme.steuert() and fern < 9.0:
		welt.spieler.angefahren((ich - ort).normalized() * 34.0 * (1.0 - fern / 11.0))
	# Fenster rundum und der Boden
	var h: Dictionary = welt.menschen.strahl(ort + Vector3.UP * 0.4, ort - Vector3.UP * 2.0, 1)
	if not h.is_empty():
		welt.schaden.boden(h.position, 0.75)
	var treffer := []
	for i in 14:
		var r := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 14.0) + Vector3.UP * (0.12 if i % 2 else 0.45)
		var g: Dictionary = welt.menschen.strahl(ort + Vector3.UP * 0.6, ort + r * 13.0, 1)
		if not g.is_empty() and absf(g.normal.y) < 0.4:
			treffer.append([ort.distance_to(g.position), g])
	treffer.sort_custom(func(x, y): return x[0] < y[0])
	for t in treffer.slice(0, 5):
		_spaeter.append([t[1].position, t[1].normal, clampf(1.05 - t[0] / 14.0, 0.25, 1.0), t[0] < 3.5])
