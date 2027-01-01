extends RefCounted
## Der Riesenanzug: genau der Metallanzug (figuren/anzug.gd, gleiche Haut, gleiche Platten, gleicher Shader), nur GROSS-mal
## so gross und mit einer Maske, die sich um den Kopf schliesst (sein Wunsch). Mein Skelett waechst mit, darum passen alle Bewegungen.

const Anzug := preload("res://figuren/anzug.gd")
const GROSS := 1.70              # so viel groesser als ich
const MASKE := Vector3(0.78, 0.92, 0.84)         # so eng sitzt die Maske, gemalt wird sie in ihrer alten Groesse

static var _netz: ArrayMesh
static var _mat: ShaderMaterial


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = Anzug.material().duplicate()
	return _mat


static func netz(koerper: MeshInstance3D, sk: Skeleton3D) -> ArrayMesh:
	if _netz:
		return _netz
	var a: Array = koerper.mesh.surface_get_arrays(0)
	var alt: int = a[Mesh.ARRAY_VERTEX].size()
	Anzug._v = PackedVector3Array()
	Anzug._n = PackedVector3Array()
	Anzug._k = PackedInt32Array()
	Anzug._b = PackedFloat32Array()
	Anzug._i = PackedInt32Array()
	Anzug._platten(sk, koerper.skin)
	var art := PackedFloat32Array()
	var nr := {}
	for i in koerper.skin.get_bind_count():
		var name := String(koerper.skin.get_bind_name(i))
		nr[name if name != "" else sk.get_bone_name(koerper.skin.get_bind_bone(i))] = i
	art.resize(Anzug._v.size())
	art.fill(0.5)
	# der Hals: sonst saehe man zwischen Kragen und Maske hindurch
	_rolle(nr["neck_01"], Vector3(0, 1.490, -0.030), Vector3.UP, [[0.076, 0.0], [0.072, 0.06], [0.072, 0.13]], Vector3.ONE, 16)
	while art.size() < Anzug._v.size():
		art.append(0.0)
	var ab := art.size()
	_helm(nr["Head"])
	while art.size() < Anzug._v.size():
		art.append(0.25)
	var je: int = a[Mesh.ARRAY_BONES].size() / alt
	var neu: int = Anzug._v.size()
	var ort: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var farbe := PackedColorArray()
	farbe.resize(alt + neu)
	farbe.fill(Color(0.5, 0, 0))
	var kn: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var ge: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	for i in neu:
		var p := Anzug._v[i]
		ort.append_array([p.x, p.y, p.z])
		if i >= ab:
			Anzug._v[i] = Vector3(p.x * MASKE.x, 1.515 + (p.y - 1.515) * MASKE.y, -0.012 + (p.z + 0.012) * MASKE.z)
			Anzug._n[i] = (Anzug._n[i] / MASKE).normalized()
		farbe[alt + i] = Color(art[i], 1.0, Anzug._b[i])
		for j in je:
			kn.append(Anzug._k[i] if j == 0 else 0)
			ge.append(1.0 if j == 0 else 0.0)
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	# jedes Dreieck der Platten so herum, dass man es von seiner Normalen aus sieht
	for d in range(0, Anzug._i.size(), 3):
		var i0 := Anzug._i[d]
		var i1 := Anzug._i[d + 1]
		var i2 := Anzug._i[d + 2]
		var falsch := (Anzug._v[i1] - Anzug._v[i0]).cross(Anzug._v[i2] - Anzug._v[i0]).dot(Anzug._n[i0] + Anzug._n[i1] + Anzug._n[i2]) > 0.0
		idx.append_array([alt + i0, alt + (i2 if falsch else i1), alt + (i1 if falsch else i2)])
	var aus := []
	aus.resize(Mesh.ARRAY_MAX)
	aus[Mesh.ARRAY_VERTEX] = a[Mesh.ARRAY_VERTEX] + Anzug._v
	aus[Mesh.ARRAY_NORMAL] = a[Mesh.ARRAY_NORMAL] + Anzug._n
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


static func haenge_an(koerper: MeshInstance3D, mein: Skeleton3D, wohin: Skeleton3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Riese"
	mi.mesh = netz(koerper, mein)
	mi.skin = koerper.skin
	wohin.add_child(mi)
	mi.skeleton = NodePath("..")
	return mi


## So gross bin ich, k 0..1 (waechst beim Ausfalten). modell = der Knoten ueber dem Skelett mit der Groesse
static func wachse(modell: Node3D, k: float, grund := 1.06) -> void:
	modell.scale = Vector3.ONE * grund * lerpf(1.0, GROSS, k)


# ---------------------------------------------------------------- Platten

## Der Helm: geschlossen um Kopf und Haare. Augenschlitze, Mund und Fugen malt der Shader (COLOR.r = 0.25).
static func _helm(k: int) -> void:
	var ab := Anzug._v.size()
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
			Anzug._ecke(p, n, k, 0.5)
	Anzug._gitter(ab, HOCH, UM)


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
	var ab := Anzug._v.size()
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
			Anzug._ecke(m + (c * float(umriss[i][0])) * platt + achse * float(umriss[i][1]), c / platt * d.y - achse * d.x, k, 0.0 if rille else 0.25 + lage * 4.0)
	Anzug._gitter(ab, umriss.size() - 1, seiten, achse.x < 0.0 or achse.y > 0.0)
