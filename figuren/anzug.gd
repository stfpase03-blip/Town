extends RefCounted
## Der Metallanzug: ganz silbern, rechter Arm in der Farbe meiner Gang, um den Kopf schliesst sich eine Maske (sein Wunsch).
## Ein Netz: mein Koerper (ich_netz.res) als Metallhaut, dazu feste Platten (Schultern, Ellbogen, Knie, Stiefel, Kragen),
## die jede an einem Knochen haengen. Fugen und Glanz malt shader/anzug.gdshader.

const MASKE := Vector3(0.78, 0.92, 0.84)         # so eng sitzt sie, gemalt wird sie in ihrer alten Groesse

static var _netz: ArrayMesh
static var _mat: ShaderMaterial

# beim Bauen
static var _v: PackedVector3Array
static var _n: PackedVector3Array
static var _k: PackedInt32Array           # je Ecke: Knochen
static var _b: PackedFloat32Array         # je Ecke: Abstand zum Rand der Platte (Fuge)
static var _i: PackedInt32Array


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shader/anzug.gdshader")
		_mat.set_shader_parameter("rauschen", load("res://figuren/figur.gd")._rauschen)
	return _mat


## koerper = das Netz "SuperHero_Male" meiner Figur, sk = ihr Skelett
static func netz(koerper: MeshInstance3D, sk: Skeleton3D) -> ArrayMesh:
	if _netz:
		return _netz
	var a: Array = koerper.mesh.surface_get_arrays(0)
	var alt: int = a[Mesh.ARRAY_VERTEX].size()
	_v = PackedVector3Array()
	_n = PackedVector3Array()
	_k = PackedInt32Array()
	_b = PackedFloat32Array()
	_i = PackedInt32Array()
	_platten(sk, koerper.skin)
	var art := PackedFloat32Array()
	var nr := {}
	for i in koerper.skin.get_bind_count():
		var name := String(koerper.skin.get_bind_name(i))
		nr[name if name != "" else sk.get_bone_name(koerper.skin.get_bind_bone(i))] = i
	art.resize(_v.size())
	art.fill(0.5)
	# der Hals: sonst saehe man zwischen Kragen und Maske hindurch
	_rolle(nr["neck_01"], Vector3(0, 1.490, -0.030), Vector3.UP, [[0.076, 0.0], [0.072, 0.06], [0.072, 0.13]], Vector3.ONE, 16)
	while art.size() < _v.size():
		art.append(0.0)
	var ab := art.size()
	_helm(nr["Head"])
	while art.size() < _v.size():
		art.append(0.25)
	var je: int = a[Mesh.ARRAY_BONES].size() / alt
	var neu: int = _v.size()
	var ort: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var farbe := PackedColorArray()
	farbe.resize(alt + neu)
	farbe.fill(Color(0.5, 0, 0))
	var kn: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var ge: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	for i in neu:
		var p := _v[i]
		ort.append_array([p.x, p.y, p.z])
		if i >= ab:
			_v[i] = Vector3(p.x * MASKE.x, 1.515 + (p.y - 1.515) * MASKE.y, -0.012 + (p.z + 0.012) * MASKE.z)
			_n[i] = (_n[i] / MASKE).normalized()
		farbe[alt + i] = Color(art[i], 1.0, _b[i])
		for j in je:
			kn.append(_k[i] if j == 0 else 0)
			ge.append(1.0 if j == 0 else 0.0)
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	# jedes Dreieck der Platten so herum, dass man es von seiner Normalen aus sieht
	for d in range(0, _i.size(), 3):
		var i0 := _i[d]
		var i1 := _i[d + 1]
		var i2 := _i[d + 2]
		var falsch := (_v[i1] - _v[i0]).cross(_v[i2] - _v[i0]).dot(_n[i0] + _n[i1] + _n[i2]) > 0.0
		idx.append_array([alt + i0, alt + (i2 if falsch else i1), alt + (i1 if falsch else i2)])
	var aus := []
	aus.resize(Mesh.ARRAY_MAX)
	aus[Mesh.ARRAY_VERTEX] = a[Mesh.ARRAY_VERTEX] + _v
	aus[Mesh.ARRAY_NORMAL] = a[Mesh.ARRAY_NORMAL] + _n
	aus[Mesh.ARRAY_COLOR] = farbe
	aus[Mesh.ARRAY_CUSTOM0] = ort
	aus[Mesh.ARRAY_BONES] = kn
	aus[Mesh.ARRAY_WEIGHTS] = ge
	aus[Mesh.ARRAY_INDEX] = idx
	_netz = ArrayMesh.new()
	_netz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, aus, [], {},
		Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | (Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if je == 8 else 0))
	_netz.surface_set_material(0, material())
	return _netz


## Haengt den Anzug an ein Skelett (meines oder die Puppe im Bunker).
static func haenge_an(koerper: MeshInstance3D, mein: Skeleton3D, wohin: Skeleton3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Anzug"
	mi.mesh = netz(koerper, mein)
	mi.skin = koerper.skin
	wohin.add_child(mi)
	mi.skeleton = NodePath("..")
	return mi


# ---------------------------------------------------------------- Platten (Ruhehaltung: Meter, Arme ausgestreckt)

static func _platten(sk: Skeleton3D, haut: Skin) -> void:
	var nr := {}
	for i in haut.get_bind_count():
		var name := String(haut.get_bind_name(i))
		nr[name if name != "" else sk.get_bone_name(haut.get_bind_bone(i))] = i
	for s: float in [-1.0, 1.0]:
		var e := "_l" if s > 0.0 else "_r"
		# Schulter: grosse Kappe, darunter zwei Lamellen zum Oberarm hin
		_schale(nr["upperarm" + e], Vector3(s * 0.300, 1.462, -0.066), Vector3(0.062, 0.100, 0.100), Vector3(s * 0.05, 1, 0), 1.25)
		_schale(nr["upperarm" + e], Vector3(s * 0.268, 1.464, -0.066), Vector3(0.068, 0.108, 0.106), Vector3(s * 0.02, 1, 0), 1.3)
		_schale(nr["upperarm" + e], Vector3(s * 0.222, 1.462, -0.066), Vector3(0.088, 0.120, 0.116), Vector3(s * -0.1, 1, 0), 1.35)
		# Ellbogen hinten, Knie vorn
		_schale(nr["lowerarm" + e], Vector3(s * 0.463, 1.455, -0.080), Vector3(0.052, 0.050, 0.056), Vector3(0, 0, -1), 1.35)
		_schale(nr["calf" + e], Vector3(s * 0.116, 0.548, -0.020), Vector3(0.062, 0.078, 0.066), Vector3(0, 0, 1), 1.35)
		_stiefel(nr, e, s)
	_kragen(nr["spine_03"])


static func _ecke(p: Vector3, n: Vector3, k: int, rand: float) -> void:
	_v.append(p)
	_n.append(n.normalized())
	_k.append(k)
	_b.append(clampf(rand, 0.0, 1.0))


static func _gitter(ab: int, ringe: int, seiten: int, rum := false) -> void:
	for r in ringe:
		for s in seiten:
			var a := ab + r * (seiten + 1) + s
			var b := a + seiten + 1
			_i.append_array([a, a + 1, b, a + 1, b + 1, b] if not rum else [a, b, a + 1, a + 1, b, b + 1])


## Stueck eines Ellipsoids um die Achse herum, mit umgelegtem Rand. winkel = so weit reicht es (Bogenmass)
static func _schale(k: int, m: Vector3, gr: Vector3, achse: Vector3, winkel: float) -> void:
	achse = achse.normalized()
	var x := achse.cross(Vector3(0, 0, 1) if absf(achse.z) < 0.8 else Vector3(0, 1, 0)).normalized()
	var y := achse.cross(x)
	var ab := _v.size()
	const SEITEN := 20
	const RINGE := 7
	for r in RINGE + 2:
		var w := winkel * minf(float(r) / RINGE, 1.0)
		for s in SEITEN + 1:
			var t := TAU * s / SEITEN
			var d := achse * cos(w) + (x * cos(t) + y * sin(t)) * sin(w)
			var p := d * gr
			var n := d / gr
			if r > RINGE:               # Rand nach innen
				p *= 0.86
				n = -achse * 0.5 + n.normalized() * 0.5
			_ecke(m + p, n, k, (winkel - w) * 1.0 + 0.02 if r <= RINGE else 0.0)
	_gitter(ab, RINGE + 1, SEITEN)


## Stiefel: Querschnitte von der Ferse zur Spitze, vorn am Ballen beweglich, oben eine Manschette
static func _stiefel(nr: Dictionary, e: String, s: float) -> void:
	# [z, halbe Breite, Hoehe]
	var q := [[-0.159, 0.001, 0.040], [-0.157, 0.014, 0.055], [-0.150, 0.036, 0.085], [-0.128, 0.050, 0.118], [-0.090, 0.056, 0.134], [-0.045, 0.057, 0.126], [0.000, 0.059, 0.102],
		[0.045, 0.062, 0.084], [0.060, 0.063, 0.080], [0.095, 0.060, 0.070], [0.125, 0.050, 0.058], [0.143, 0.034, 0.045], [0.152, 0.012, 0.032], [0.154, 0.001, 0.022]]
	const SEITEN := 18
	var ab := _v.size()
	for i in q.size():
		for j in SEITEN + 1:
			var t := TAU * j / SEITEN
			# Oval mit flacher Sohle
			var c := Vector2(cos(t), sin(t))
			var f := Vector2(signf(c.x) * pow(absf(c.x), 0.75), signf(c.y) * pow(absf(c.y), 0.8))
			var p := Vector3(s * 0.118 + f.x * q[i][1], maxf(0.002, q[i][2] * (0.42 + 0.58 * f.y)), q[i][0])
			var vor: Array = q[maxi(i - 1, 0)]
			var nach: Array = q[mini(i + 1, q.size() - 1)]
			var steil: float = (vor[1] - nach[1]) / maxf(nach[0] - vor[0], 0.001)
			var n := Vector3(c.x, c.y, clampf(steil, -1.5, 1.5) * 0.8)
			if f.y < -0.68:
				n = Vector3.DOWN
			# Fugen: Sohlenkante, Spitze, Spann
			var fuge: float = minf(absf(p.y - 0.020), minf(absf(p.z - 0.052), absf(p.z + 0.060 - p.y * 0.35))) * 10.0
			_ecke(p, n, nr[("foot" if q[i][0] < 0.05 else "ball") + e], fuge)
	_gitter(ab, q.size() - 1, SEITEN, true)
	# Manschette um den Knoechel
	ab = _v.size()
	var m := [[0.070, 0.050], [0.100, 0.060], [0.155, 0.066], [0.178, 0.066], [0.182, 0.050]]
	for i in m.size():
		for j in SEITEN + 1:
			var t := TAU * j / SEITEN
			var c := Vector3(cos(t), 0, sin(t))
			_ecke(Vector3(s * 0.114, m[i][0], -0.084) + Vector3(c.x * m[i][1], 0, c.z * m[i][1] * 1.12), c + Vector3.UP * (1.5 if i == 4 else 0.0), nr["calf" + e], [0.5, 0.5, 0.22, 0.02, 0.0][i])
	_gitter(ab, m.size() - 1, SEITEN)


static func _kragen(k: int) -> void:
	const SEITEN := 28
	var ab := _v.size()
	# [Hoehe, Halbmesser, wie nah am Rand]
	var q := [[1.462, 0.142, 0.0], [1.480, 0.126, 0.3], [1.505, 0.106, 0.3], [1.532, 0.094, 0.1], [1.538, 0.088, 0.0], [1.520, 0.080, 0.0]]
	for i in q.size():
		for j in SEITEN + 1:
			var t := TAU * j / SEITEN
			var c := Vector3(cos(t), 0, sin(t))
			# hinten hoeher als vorn
			var hoch: float = q[i][0] - c.z * 0.030
			_ecke(Vector3(c.x * q[i][1] * 1.05, hoch, -0.034 + c.z * q[i][1] * 0.95), c * (1.0 if i < 4 else 0.1 if i == 4 else -1.0) + Vector3.UP * 0.8, k, q[i][2])
	_gitter(ab, q.size() - 1, SEITEN)


## Die Maske: geschlossen um Kopf und Haare. Augenschlitze, Mund und Fugen malt der Shader (COLOR.r = 0.25).
static func _helm(k: int) -> void:
	var ab := _v.size()
	const UM := 40
	const HOCH := 26
	for i in HOCH + 1:
		for j in UM + 1:
			var p := _helm_ort(float(j) / UM, float(i) / HOCH)
			var du := _helm_ort(float(j) / UM + 0.004, float(i) / HOCH) - _helm_ort(float(j) / UM - 0.004, float(i) / HOCH)
			var dv := _helm_ort(float(j) / UM, minf(1.0, float(i) / HOCH + 0.004)) - _helm_ort(float(j) / UM, maxf(0.0, float(i) / HOCH - 0.004))
			var n := du.cross(dv)
			n = n.normalized() if n.length_squared() > 1e-14 else Vector3.UP
			if n.dot(p - Vector3(0, 1.70, 0.0)) < 0.0:
				n = -n
			_ecke(p, n, k, 0.5)
	_gitter(ab, HOCH, UM)


static func _helm_ort(u: float, v: float) -> Vector3:
	var w := TAU * u
	var y := lerpf(1.515, 1.862, sin((v - 0.5) * PI) * 0.5 + 0.5)
	var h := (y - 1.690) / (0.172 if y > 1.690 else 0.175)
	# oben rund, unten zum Kinn hin schmal und offen
	var r := sqrt(maxf(0.0, 1.0 - pow(absf(h), 2.6))) if h > 0.0 else 1.0 - 0.34 * pow(-h, 1.7)
	var x := sin(w)
	var z := cos(w)
	var eckig := pow(pow(absf(x), 2.5) + pow(absf(z), 2.5), -1.0 / 2.5)
	var vorn := maxf(0.0, z)
	var p := Vector3(x * eckig * 0.156 * r, y, -0.012 + z * eckig * (0.178 if z > 0.0 else 0.172) * r)
	# Gesicht: Brauenkante, darunter zurueck, Nase und Kinn vor
	p.z += pow(vorn, 3.0) * (0.016 * exp(-pow((y - 1.738) / 0.016, 2.0)) - 0.016 * exp(-pow((y - 1.700) / 0.020, 2.0)) + 0.022 * exp(-pow((y - 1.565) / 0.040, 2.0)))
	p.z += 0.020 * exp(-pow(p.x / 0.030, 2.0)) * smoothstep(0.6, 1.0, z) * smoothstep(1.56, 1.64, y) * smoothstep(1.80, 1.72, y)
	return p


## Gedrehtes Teil um eine Achse: Umriss [Halbmesser, Lage]; platt = quer gestaucht (nur bei Achse y)
static func _rolle(k: int, m: Vector3, achse: Vector3, umriss: Array, platt := Vector3.ONE, seiten := 28) -> void:
	var x := achse.cross(Vector3(0, 0, 1)).normalized()
	var y := achse.cross(x)
	var ab := _v.size()
	var lage := 0.0
	for i in umriss.size():
		var vor: Array = umriss[maxi(i - 1, 0)]
		var nach: Array = umriss[mini(i + 1, umriss.size() - 1)]
		var d := Vector2(nach[0] - vor[0], nach[1] - vor[1]).normalized()
		lage = minf(absf(float(umriss[i][1]) - float(umriss[0][1])), absf(float(umriss[-1][1]) - float(umriss[i][1])))
		# Rille: schmaler als beide Nachbarn
		var rille: bool = i > 0 and i < umriss.size() - 1 and (umriss[i][0] < vor[0] - 0.004 or umriss[i][0] < nach[0] - 0.004)
		for s in seiten + 1:
			var c := x * cos(TAU * s / seiten) + y * sin(TAU * s / seiten)
			_ecke(m + (c * float(umriss[i][0])) * platt + achse * float(umriss[i][1]), c / platt * d.y - achse * d.x, k, 0.0 if rille else 0.25 + lage * 4.0)
	_gitter(ab, umriss.size() - 1, seiten, achse.x < 0.0 or achse.y > 0.0)
