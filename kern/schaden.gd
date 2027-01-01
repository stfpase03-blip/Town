extends Node3D
## Schaden an der Stadt: Krater im Boden und in Hauswaenden, Spruenge in Scheiben, Brocken, Staub.
## boden(ort, staerke), wand(ort, normale, staerke) = ich pralle dagegen, wurf(…) = etwas trifft: Glas springt,
## Mauern nur bei Schwerem. staerke 0..1. Aufgerufen aus greifarme.gd, wurfding.gd, mensch.gd, wagen.gd.
## Jede Stelle ist ein kleines Netz, das sich an den festen Koerpern anschmiegt (Bordstein, Vorsprung);
## das Muster malt shader/schaden.gdshader. Wo Fenster und Scheiben sind, steht in stadt.flaechen.

const Netz := preload("res://bau/netz.gd")
const Plan := preload("res://stadt/plan.gd")
const STELLEN := 26                # mehr gibt es nie, die aelteste verschwindet
const BROCKEN := 220
const ACHSE := [4.2, 2.4, 1.6, 3.2, 3.0, 2.8, 3.6, 2.2, 3.0]        # Fenster der Fassaden wie in shader/welt.gdshader
const BREIT := [0.72, 0.5, 0.88, 0.94, 0.62, 0.46, 0.6, 0.66, 0.56]
const UNTEN := [0.22, 0.14, 0.08, 0.05, 0.26, 0.2, 0.04, 0.16, 0.3]
const OBEN := [0.82, 0.9, 0.94, 0.95, 0.80, 0.84, 0.82, 0.86, 0.84]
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
var _wurf_pause := 0.0
var _scheiben: Array = []          # Scheiben in Reichweite der Stelle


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
	var st := {"ort": unten, "n": Vector3.UP, "s": 0.0, "r": 0.2, "seed": 0.5, "flaeche": [], "scheiben": [], "mauer": true, "mi": null}
	_male(st, true)
	stellen.append(st)


## Ein Krater vor der Kamera (kern/vorwaermen.gd)
func _male_probe(ort: Vector3, n: Vector3) -> void:
	var st := {"ort": ort, "n": n, "s": 0.6, "r": 0.4, "seed": 0.5, "flaeche": [], "scheiben": [], "mauer": true, "mi": null}
	_male(st, true)
	stellen.append(st)


func _physics_process(delta: float) -> void:
	_pause -= delta
	_wurf_pause -= delta


func leere() -> void:
	for s in stellen:
		s.mi.queue_free()
	stellen.clear()
	_mm.visible_instance_count = 0
	_brocken = 0


## Aus der Hoehe aufgeschlagen.
func boden(ort: Vector3, s: float) -> void:
	if Plan.im_nassen(ort.x, 0.0, ort.z) and ort.y < Plan.WASSER_Y + 0.3:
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


## Ich pralle gegen eine Hauswand.
func wand(ort: Vector3, n: Vector3, s: float) -> void:
	if _pause > 0.0:
		return
	_pause = 0.3
	_treffer(ort, n, s, true)
	welt.kamera.stoss(0.04 + 0.12 * s)


## Etwas (Kiste, Mensch, Auto, Faust) trifft ein Haus. mauer: schwer genug fuer einen Krater im Stein.
## Zurueck: ist Glas gesprungen?
func wurf(ort: Vector3, n: Vector3, s: float, mauer := false) -> bool:
	if _wurf_pause > 0.0 or absf(n.y) > 0.4 or s < 0.06:
		return false
	return _treffer(ort, n, s, mauer)


func _treffer(ort: Vector3, n: Vector3, s: float, mauer: bool) -> bool:
	var f := _flaeche(ort, n)
	var glas := _im_fenster(f, ort) or _scheiben.any(func(g): return _in_scheibe(g, ort, 0.0))
	if not glas and not mauer:
		return false
	_wurf_pause = 0.08
	var farbe := Color(0.42, 0.39, 0.35)
	if not f.is_empty():
		farbe = (f[4] as Color).lerp(farbe, 0.45)
	var st := _stelle(ort, n, s, 0.95 + 1.55 * s if mauer else 0.6 + 1.5 * s, f, farbe, mauer)
	var fern: float = ort.distance_to(welt.spieler.global_position) * 0.25
	# was herausbricht, liegt unten vor der Wand
	var h: Dictionary = welt.menschen.strahl(ort + n * 0.7, ort + n * 0.7 - Vector3.UP * 40.0, 1)
	var unten: bool = not h.is_empty() and h.normal.y > 0.6
	if glas:
		welt.wracks.truemmer.glas(ort + n * 0.3)
		if s > 0.5:
			welt.wracks.truemmer.glas(ort + n * 0.4 + Vector3.UP * 0.5)
		if unten:
			for i in 4 + int(10.0 * s):
				_scherbe(h.position + n * randf_range(-0.3, 1.3) + n.cross(Vector3.UP) * randfn(0.0, st.r * 0.5), randf_range(0.05, 0.12 + 0.1 * s))
		if s < 0.3:
			welt.klang.kurz("glas_sprung", -7.0 + 8.0 * s - fern, randf_range(0.92, 1.06))
		else:
			welt.klang.kurz("glas_bruch", -8.0 + 6.0 * s - fern, lerpf(1.05, 0.9, s) * randf_range(0.96, 1.05))
	if mauer and (not glas or not f.is_empty()):
		_wolke(ort + n * 0.25, n, s * 0.8, farbe)
		if unten:
			for i in 3 + int(6.0 * s):
				var q: Vector3 = h.position + n * randf_range(-0.35, 0.9) + n.cross(Vector3.UP) * randfn(0.0, st.r * 0.45)
				_lege(q, Vector3.UP, randf_range(0.06, 0.13 + 0.12 * s), farbe)
	if mauer:
		welt.klang.kurz("wand_krach", -9.0 + 6.0 * s - (6.0 if glas else 0.0) - fern, lerpf(1.1, 0.88, s) * randf_range(0.95, 1.05))
	if ort.y < Plan.boden(ort.x, ort.z) + 12.0:
		welt.menschen.schreck(Vector3(ort.x, Plan.boden(ort.x, ort.z), ort.z), 5.0 + 6.0 * s)
	return glas


## Trifft es bei einer gemalten Fassade ein Fenster? (Masse wie in shader/welt.gdshader)
func _im_fenster(f: Array, ort: Vector3) -> bool:
	if f.is_empty():
		return false
	var m: int = f[5]
	var lang: float = (f[1] as Vector3).distance_to(f[0])
	var zahl := floorf((lang - 1.2) / ACHSE[m])
	var x: float = ((ort - f[0]).dot((f[1] - f[0]) / lang) - (lang - zahl * ACHSE[m]) * 0.5) / ACHSE[m]
	if m == 8 and lang < 15.0:       # Giebel im Plattenbau
		return false
	var y: float = ort.y / 3.0 if m == 8 else (ort.y - 6.0) / 3.8
	var rand: float = (1.0 - BREIT[m]) * 0.5
	return x > 0.0 and x < zahl and y > 0.0 and absf(fposmod(x, 1.0) - 0.5) < 0.5 - rand and fposmod(y, 1.0) > UNTEN[m] and fposmod(y, 1.0) < OBEN[m]


static func _in_scheibe(g: Array, p: Vector3, rand: float) -> bool:
	var d: Vector3 = g[1] - g[0]
	var u: float = (p - g[0]).dot(d.normalized())
	return u > -rand and u < d.length() + rand and p.y > g[2] - rand and p.y < g[3] + rand


## Neue Stelle, oder eine alte in der Naehe wird groesser.
func _stelle(ort: Vector3, n: Vector3, s: float, r: float, f: Array, farbe: Color, mauer := true) -> Dictionary:
	for alt in stellen:
		if (alt.n as Vector3).dot(n) > 0.9 and ort.distance_to(alt.ort) < maxf(alt.r, r) * 0.45:
			alt.s = minf(1.0, maxf(alt.s, s) + 0.15)
			alt.r = minf(maxf(alt.r, r) * 1.12, 3.9 if n.y > 0.5 else 2.8)
			alt.farbe = farbe
			alt.mauer = alt.mauer or mauer
			stellen.erase(alt)
			stellen.append(alt)
			_male(alt)
			return alt
	var st := {"ort": ort, "n": n, "s": s, "r": r, "seed": randf(), "flaeche": f, "scheiben": _scheiben if n.y < 0.5 else [], "mauer": mauer, "farbe": farbe, "mi": null}
	_male(st)
	stellen.append(st)
	if stellen.size() > STELLEN:
		stellen.pop_front().mi.queue_free()
	return st


## Hauswand mit gemalten Fenstern an dieser Stelle, leer = einfache Mauer. Sammelt auch _scheiben.
func _flaeche(ort: Vector3, n: Vector3) -> Array:
	var beste: Array = []
	_scheiben = []
	var nah := 0.75
	for z in welt.stadt.flaechen:
		var m := Plan.mitte(z)
		if absf(m.x - ort.x) > Plan.RASTER * 0.6 or absf(m.z - ort.z) > Plan.RASTER * 0.6:
			continue
		for f: Array in welt.stadt.flaechen[z]:
			var glas: bool = f[5] == Netz.SCHEIBE
			var rand := 2.8 if glas else 0.4
			if ort.y < f[2] - rand or ort.y > f[3] + rand:
				continue
			var d: Vector3 = f[1] - f[0]
			var lang := d.length()
			d /= lang
			var u: float = (ort - f[0]).dot(d)
			if u < -rand or u > lang + rand or d.cross(Vector3.UP).dot(n) < 0.9:
				continue
			var weg := absf((ort - f[0]).dot(n))
			if glas:
				if weg < 0.75:
					_scheiben.append(f)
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
	var muster := -1.0 if f.is_empty() else float(f[5]) + (0.0 if st.mauer else 20.0)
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
	# Pfeiler zwischen tief sitzenden Schaufenstern stehen etwas vor
	var vor := 0.0
	for g: Array in st.scheiben:
		if (g[0] - st.ort).dot(n) < -0.2:
			vor = 0.115
	for j in (TEILUNG if st.mauer or muster > -0.5 else 0):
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
					for g: Array in st.scheiben:
						if _in_scheibe(g, p, 0.0):
							da = 0.0
					p += n * vor
			v.append(p + n * 0.012)
			uv.append(q)
			uv2.append(Vector2(da, 0))
			c0.append_array([st.r, st.seed, st.s, muster])
			if i > 0 and j > 0:
				var k := j * TEILUNG + i
				idx.append_array([k, k - 1, k - TEILUNG, k - 1, k - TEILUNG - 1, k - TEILUNG])
	# jede Scheibe in Reichweite: ein Viereck genau auf dem Glas
	for g: Array in st.scheiben:
		var d: Vector3 = g[1] - g[0]
		var glang := d.length()
		d /= glang
		var u0: float = (st.ort - g[0]).dot(d)
		var x0 := maxf(-u0, -r)
		var x1 := minf(glang - u0, r)
		var y0 := maxf(g[2] - st.ort.y, -r)
		var y1 := minf(g[3] - st.ort.y, r)
		if x1 - x0 < 0.05 or y1 - y0 < 0.05:
			continue
		var k := v.size()
		var mitte: Vector3 = st.ort + n * ((g[0] - st.ort).dot(n) + 0.012)
		for e: Vector2 in [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]:
			v.append(mitte + d * e.x + Vector3.UP * e.y)
			uv.append(e)
			uv2.append(Vector2(1, 0))
			c0.append_array([st.r, st.seed, st.s, float(Netz.SCHEIBE)])
			c1.append_array([0.0, 0.0])
		idx.append_array([k, k + 2, k + 1, k, k + 3, k + 2])
	nor.resize(v.size())
	nor.fill(n)
	c.resize(v.size())
	c.fill(farbe)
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


## Glasscherbe, flach am Boden.
func _scherbe(ort: Vector3, gr: float) -> void:
	var h: Dictionary = welt.menschen.strahl(ort + Vector3.UP * 0.6, ort - Vector3.UP * 0.6, 1)
	if h.is_empty() or h.normal.y < 0.6:
		return
	var dreh := Basis(Vector3.UP, randf() * TAU) * Basis(Vector3.RIGHT, randf_range(-0.15, 0.15))
	_setze(Transform3D(dreh.scaled_local(Vector3(gr, 0.012, gr * randf_range(0.4, 0.9))), h.position + Vector3.UP * 0.02), Color(0.66, 0.8, 0.84))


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
