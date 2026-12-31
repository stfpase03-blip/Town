extends Node3D
## Schaden an der Stadt: Krater im Boden und in Hauswaenden, Spruenge in Scheiben, Brocken, Staub.
## boden(ort, staerke) und wand(ort, normale, staerke), staerke 0..1. Aufgerufen aus figuren/greifarme.gd.
## Jede Stelle ist ein kleines Netz, das sich an den festen Koerpern anschmiegt (Bordstein, Vorsprung);
## das Muster malt shader/schaden.gdshader. Wo Fenster und Scheiben sind, steht in stadt.flaechen.

const Netz := preload("res://bau/netz.gd")
const Plan := preload("res://stadt/plan.gd")
const STELLEN := 26                # mehr gibt es nie, die aelteste verschwindet
const BROCKEN := 220
const TEILUNG := 11                # Strahlen je Seite

var welt: Node3D
var stellen: Array = []            # {ort, n, s, r, mi, flaeche, seed}
var _mat: ShaderMaterial
var _mm: MultiMesh
var _brocken := 0
var _stein: Array = []             # fliegende Splitter
var _staub: Array = []
var _nr := 0
var _pause := 0.0
var _neben: Array = []             # Scheiben neben der Stelle: dort kein Stein


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shader/schaden.gdshader")
	var stein := _steinnetz()
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = stein
	_mm.instance_count = BROCKEN
	_mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-5000, -50, -5000), Vector3(10000, 400, 10000))
	add_child(mi)
	for i in 3:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 0.95
		p.amount = 20
		p.lifetime = 1.0
		p.mesh = stein
		p.gravity = Vector3(0, -17, 0)
		p.angular_velocity_min = -400.0
		p.angular_velocity_max = 400.0
		p.scale_amount_min = 0.05
		p.scale_amount_max = 0.2
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		_stein.append(p)
		var q: CPUParticles3D = preload("res://stadt/truemmer.gd").rauch()
		q.emitting = false
		q.one_shot = true
		q.explosiveness = 0.9
		q.amount = 9
		q.lifetime = 1.5
		q.gravity = Vector3(0, 0.3, 0)
		q.damping_min = 2.0
		q.damping_max = 3.5
		add_child(q)
		_staub.append(q)
	# hinter dem Ladebild einmal unter der Strasse zeichnen: dann hakt der erste Sprung nicht
	var unten: Vector3 = welt.spieler.position - Vector3.UP * 4.0
	_mm.visible_instance_count = 1
	_mm.set_instance_transform(0, Transform3D(Basis().scaled(Vector3.ONE * 0.01), unten))
	_wolke(unten, Vector3.UP, 0.1, Color.GRAY)
	_wolke(unten, Vector3.UP, 0.1, Color.GRAY)
	_probe.call_deferred(unten)


func _probe(unten: Vector3) -> void:
	var st := {"ort": unten, "n": Vector3.UP, "s": 0.0, "r": 0.2, "seed": 0.5, "flaeche": [], "neben": [], "mi": null}
	_male(st, true)
	stellen.append(st)


func _physics_process(delta: float) -> void:
	_pause -= delta


func leere() -> void:
	for s in stellen:
		s.mi.queue_free()
	stellen.clear()
	_mm.visible_instance_count = 0
	_brocken = 0


## Aus der Hoehe aufgeschlagen.
func boden(ort: Vector3, s: float) -> void:
	if Plan.im_nassen(ort.x) and ort.y < Plan.WASSER_Y + 0.3:
		return
	var h: Dictionary = welt.menschen.strahl(ort + Vector3.UP * 0.5, ort - Vector3.UP * 0.8, 1)
	if h.is_empty() or h.normal.y < 0.5:
		return
	var farbe := Color(0.3, 0.285, 0.265)
	var st := _stelle(h.position, h.normal, s, 1.25 + 2.3 * s, [], farbe)
	_wolke(h.position + h.normal * 0.2, h.normal, s, farbe)
	_schutt(st, farbe)
	welt.klang.kurz("boden_krach", -9.0 + 7.0 * s, lerpf(1.12, 0.86, s) * randf_range(0.95, 1.05))
	welt.kamera.stoss(0.06 + 0.19 * s)
	welt.menschen.schreck(ort, 7.0 + 12.0 * s)


## Gegen eine Hauswand geprallt.
func wand(ort: Vector3, n: Vector3, s: float) -> void:
	if _pause > 0.0:
		return
	_pause = 0.3
	var f := _flaeche(ort, n)
	var farbe := Color(0.42, 0.39, 0.35)
	if not f.is_empty() and f[5] != Netz.SCHEIBE:
		farbe = (f[4] as Color).lerp(farbe, 0.45)
	var st := _stelle(ort, n, s, 0.95 + 1.55 * s, f, farbe)
	var scheibe: bool = not f.is_empty() and f[5] == Netz.SCHEIBE
	if scheibe:
		welt.wracks.truemmer.glas(ort + n * 0.3)
		welt.klang.kurz("glas_mittel", -8.0 + 4.0 * s, randf_range(0.8, 0.9))
	else:
		_wolke(ort + n * 0.25, n, s * 0.8, farbe)
	# was herausbricht, liegt unten vor der Wand
	var h: Dictionary = welt.menschen.strahl(ort + n * 0.7, ort + n * 0.7 - Vector3.UP * 40.0, 1)
	if not h.is_empty() and h.normal.y > 0.6 and not scheibe:
		for i in 3 + int(6.0 * s):
			var q: Vector3 = h.position + n * randf_range(-0.35, 0.9) + n.cross(Vector3.UP) * randfn(0.0, st.r * 0.45)
			_lege(q, Vector3.UP, randf_range(0.06, 0.13 + 0.12 * s), farbe)
	welt.klang.kurz("wand_krach", -9.0 + 6.0 * s - (6.0 if scheibe else 0.0), lerpf(1.1, 0.88, s) * randf_range(0.95, 1.05))
	welt.kamera.stoss(0.04 + 0.12 * s)
	if ort.y < 12.0:
		welt.menschen.schreck(Vector3(ort.x, welt.spieler.global_position.y, ort.z), 5.0 + 6.0 * s)


## Neue Stelle, oder eine alte in der Naehe wird groesser.
func _stelle(ort: Vector3, n: Vector3, s: float, r: float, f: Array, farbe: Color) -> Dictionary:
	for alt in stellen:
		if (alt.n as Vector3).dot(n) > 0.9 and ort.distance_to(alt.ort) < maxf(alt.r, r) * 0.45:
			alt.s = minf(1.0, maxf(alt.s, s) + 0.15)
			alt.r = minf(maxf(alt.r, r) * 1.12, 3.9 if n.y > 0.5 else 2.8)
			alt.farbe = farbe
			stellen.erase(alt)
			stellen.append(alt)
			_male(alt)
			return alt
	var st := {"ort": ort, "n": n, "s": s, "r": r, "seed": randf(), "flaeche": f, "neben": _neben if n.y < 0.5 and f.is_empty() else [], "farbe": farbe, "mi": null}
	_male(st)
	stellen.append(st)
	if stellen.size() > STELLEN:
		stellen.pop_front().mi.queue_free()
	return st


## Hauswand mit gemalten Fenstern oder Scheibe an dieser Stelle, leer = einfache Mauer.
func _flaeche(ort: Vector3, n: Vector3) -> Array:
	var beste: Array = []
	_neben = []
	var nah := 0.75
	for z in welt.stadt.flaechen:
		var m := Plan.mitte(z)
		if absf(m.x - ort.x) > Plan.RASTER * 0.6 or absf(m.z - ort.z) > Plan.RASTER * 0.6:
			continue
		for f: Array in welt.stadt.flaechen[z]:
			if ort.y < f[2] - 0.6 or ort.y > f[3] + 0.6:
				continue
			var d: Vector3 = f[1] - f[0]
			var lang := d.length()
			d /= lang
			var u: float = (ort - f[0]).dot(d)
			var glas: bool = f[5] == Netz.SCHEIBE
			var rand := 2.5 if glas else 0.4
			if u < -rand or u > lang + rand or d.cross(Vector3.UP).dot(n) < 0.9:
				continue
			var weg := absf((ort - f[0]).dot(n))
			if glas and weg < 0.75 and (u < 0.0 or u > lang or ort.y < f[2] or ort.y > f[3]):
				_neben.append(f)         # daneben: der Pfeiler zwischen den Scheiben
				continue
			if weg < nah:
				nah = weg
				beste = f
	return beste


## Baut das Netz: ein Gitter, dessen Ecken auf der getroffenen Flaeche liegen.
func _male(st: Dictionary, leer := false) -> void:
	var n: Vector3 = st.n
	var t := Vector3(n.z, 0, -n.x).normalized() if absf(n.y) < 0.6 else Vector3.RIGHT.slide(n).normalized()
	var b := n.cross(t)              # an Waenden: nach oben
	if absf(n.y) >= 0.6:
		b = -b                       # am Boden: nach +z
	var r: float = st.r * 1.1
	var f: Array = st.flaeche
	var muster := -1.0 if f.is_empty() else float(f[5])
	var lang := 0.0
	var tief := 0.0
	if not f.is_empty():
		lang = (f[1] as Vector3).distance_to(f[0])
		tief = ((f[0] as Vector3) - st.ort).dot(n)       # die gemalte Wand selbst
	var v := PackedVector3Array()
	var nor := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	var idx := PackedInt32Array()
	var farbe: Color = (st.get("farbe", Color.GRAY) as Color).srgb_to_linear()
	for j in TEILUNG:
		for i in TEILUNG:
			var q := Vector2(i, j) / (TEILUNG - 1.0) * 2.0 - Vector2.ONE
			q *= r
			var p: Vector3 = st.ort + t * q.x + b * q.y
			var da := 1.0
			if muster > -0.5:
				# gemalte Wand: genau auf ihrer Flaeche, nicht ueber ihren Rand
				p += n * tief
				var u: float = (p - f[0]).dot((f[1] - f[0]) / lang)
				if u < -0.05 or u > lang + 0.05 or p.y < f[2] - 0.05 or p.y > f[3] + 0.05:
					da = 0.0
				c1.append_array([u, lang])
			else:
				c1.append_array([0.0, 0.0])
				if not leer:
					var h: Dictionary = welt.menschen.strahl(p + n * 0.4, p - n * 0.4, 1)
					if h.is_empty() or h.normal.dot(n) < 0.6:
						da = 0.0
					else:
						p = h.position
					for g: Array in st.neben:
						var d: Vector3 = g[1] - g[0]
						var u: float = (p - g[0]).dot(d.normalized())
						if u > 0.0 and u < d.length() and p.y > g[2] and p.y < g[3]:
							da = 0.0
					if not st.neben.is_empty():
						p += n * 0.115           # Pfeiler stehen etwas vor
			v.append(p + n * 0.012)
			nor.append(n)
			c.append(farbe)
			uv.append(q)
			uv2.append(Vector2(da, 0))
			c0.append_array([st.r, st.seed, st.s, muster])
			if i > 0 and j > 0:
				var k := j * TEILUNG + i
				idx.append_array([k, k - 1, k - TEILUNG, k - 1, k - TEILUNG - 1, k - TEILUNG])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = nor
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_CUSTOM0] = c0
	a[Mesh.ARRAY_CUSTOM1] = c1
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {},
		Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	m.surface_set_material(0, _mat)
	if st.mi == null:
		st.mi = MeshInstance3D.new()
		st.mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		st.mi.visibility_range_end = 130.0
		add_child(st.mi)
	st.mi.mesh = m


## Aufgeworfene Platten und Brocken rings um einen Krater im Boden.
func _schutt(st: Dictionary, farbe: Color) -> void:
	var s: float = st.s
	for i in 9 + int(17.0 * s):
		var w := randf() * TAU
		var platte := i % 3 != 0
		var weit: float = st.r * (randf_range(0.26, 0.42) if platte else randf_range(0.15, 1.0))
		var aussen := Vector3(cos(w), 0, sin(w))
		var q: Vector3 = st.ort + aussen * weit
		var h: Dictionary = welt.menschen.strahl(q + Vector3.UP * 0.5, q - Vector3.UP * 0.6, 1)
		if h.is_empty() or h.normal.y < 0.6:
			continue
		if platte:
			# gebrochene Platte, aussen hochgedrueckt
			var gr := randf_range(0.22, 0.34 + 0.22 * s)
			var kipp := Basis(aussen.cross(Vector3.UP).normalized(), -randf_range(0.2, 0.65)) * Basis(Vector3.UP, randf() * TAU)
			_setze(Transform3D(kipp.scaled_local(Vector3(gr, 0.09 + 0.05 * s, gr * randf_range(0.6, 1.0))), h.position + Vector3.UP * 0.02), farbe)
		else:
			_lege(h.position, h.normal, randf_range(0.05, 0.12 + 0.08 * s), farbe)


func _lege(ort: Vector3, n: Vector3, gr: float, farbe: Color) -> void:
	var dreh := Basis.from_euler(Vector3(randf() * TAU, randf() * TAU, randf() * TAU))
	_setze(Transform3D(dreh.scaled_local(Vector3(gr, gr * randf_range(0.5, 0.8), gr * randf_range(0.6, 1.1))), ort + n * gr * 0.2), farbe)


func _setze(t: Transform3D, farbe: Color) -> void:
	_mm.visible_instance_count = maxi(_mm.visible_instance_count, _brocken + 1)
	_mm.set_instance_transform(_brocken, t)
	_mm.set_instance_color(_brocken, farbe.darkened(randf_range(0.0, 0.35)).srgb_to_linear())
	_brocken = (_brocken + 1) % BROCKEN


## Splitter und Staub.
func _wolke(ort: Vector3, n: Vector3, s: float, farbe: Color) -> void:
	var p: CPUParticles3D = _stein[_nr]
	var q: CPUParticles3D = _staub[_nr]
	_nr = (_nr + 1) % _stein.size()
	p.global_position = ort
	p.direction = n
	p.spread = 65.0
	p.color = farbe.srgb_to_linear()
	p.emission_sphere_radius = 0.3 + 0.5 * s
	p.initial_velocity_min = 1.5 + 2.0 * s
	p.initial_velocity_max = 4.0 + 6.0 * s
	p.restart()
	q.global_position = ort
	q.direction = n
	q.spread = 80.0
	q.emission_sphere_radius = 0.5 + 0.9 * s
	q.initial_velocity_min = 0.8 + 1.0 * s
	q.initial_velocity_max = 1.8 + 3.0 * s
	q.scale_amount_min = 1.1 + 0.9 * s
	q.scale_amount_max = 1.7 + 1.6 * s
	q.color = Color(1.35, 1.3, 1.22, 0.42)
	q.restart()


## Kantiger Brocken, etwa 1 m gross (wird verkleinert).
static func _steinnetz() -> ArrayMesh:
	var e: Array[Vector3] = []
	for i in 8:
		var q := Vector3(i & 1, (i >> 1) & 1, (i >> 2) & 1) - Vector3.ONE * 0.5
		var z := Vector3(sin(i * 5.3), sin(i * 9.1 + 1.0), sin(i * 3.7 + 2.0)) * 0.14
		e.append(q + z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for f: Array in [[0, 1, 5, 4], [2, 6, 7, 3], [0, 4, 6, 2], [1, 3, 7, 5], [0, 2, 3, 1], [4, 5, 7, 6]]:
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(e[f[k]])
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	return st.commit()
