extends RefCounted
## Der Riesenanzug: wie der Metallanzug (figuren/anzug.gd, gleicher Shader), aber fast 3 m hoch und massig.
## Mein Skelett waechst mit, darum passen alle Bewegungen. Der Kopf behaelt seine Groesse, um ihn schliesst sich ein Helm (sein Wunsch).
## Netz: mein Koerper, an jeder Stelle dicker (_dick), darueber schwere Platten.

const Anzug := preload("res://figuren/anzug.gd")
const GROSS := 1.70              # so viel groesser als ich
const KOPF := 0.95               # wie in ich.gd
const HALS := -0.070             # so tief sinkt der Kopf in den Kragen
const SCHULTER := 0.125          # so weit ruecken die Arme nach aussen
const HUEFTE := 0.075
const HAND := 1.75
const STUECKE := 8               # so viele fallen nacheinander ab; 9 Helm und 10 Brust erst ganz am Ende

# Wie viel dicker: [Stelle, quer, tief]
const ARM := [[0.225, 1.0], [0.30, 0.85], [0.70, 0.90], [0.74, 1.0], [1.2, 1.0]]
const RUMPF := [[0.80, 1.10, 1.05], [0.97, 1.14, 1.10], [1.06, 1.10, 1.10], [1.16, 1.20, 1.18], [1.28, 1.42, 1.30], [1.40, 1.45, 1.30], [1.48, 1.35, 1.25], [1.60, 1.25, 1.25]]
const BEIN := [[0.0, 0.85], [0.60, 0.85], [0.80, 0.88], [1.0, 1.0]]

static var _netz: ArrayMesh
static var _mat: ShaderMaterial
static var _nr: PackedInt32Array         # je Ecke: zu welchem Stueck sie gehoert, 0 = faellt nie ab
static var _stuecke := {}                # Nr -> [Netz, Knochen], einzeln zum Wegfliegen
static var _stueck_mat: ShaderMaterial
static var _art: PackedFloat32Array      # je Ecke: 0 dunkel, 0.25 Helm, 0.5 silbern, 1 rot (COLOR.r im Shader)


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = Anzug.material().duplicate()
	return _mat


static func _kurve(k: Array, x: float, spalte := 1) -> float:
	for i in k.size() - 1:
		if x < k[i + 1][0]:
			var u := smoothstep(k[i][0], k[i + 1][0], x)
			return lerpf(k[i][spalte], k[i + 1][spalte], u)
	return k[-1][spalte]


static func _dick(p: Vector3) -> Vector3:
	var a := absf(p.x)
	var s := signf(p.x)
	var rumpf := Vector3(p.x * _kurve(RUMPF, p.y, 1), p.y, -0.015 + (p.z + 0.015) * _kurve(RUMPF, p.y, 2))
	if p.y > 1.2:
		var f := _kurve(ARM, a)
		var arm := Vector3(p.x, 1.4555 + (p.y - 1.4555) * f, -0.069 + (p.z + 0.069) * f)
		return rumpf.lerp(arm, smoothstep(0.16, 0.27, a))
	var b := _kurve(BEIN, p.y)
	var bein := Vector3(s * (0.114 + (a - 0.114) * b), p.y, -0.036 + (p.z + 0.036) * b)
	return bein.lerp(rumpf, smoothstep(0.80, 0.99, p.y))


static func netz(koerper: MeshInstance3D, sk: Skeleton3D) -> ArrayMesh:
	if _netz:
		return _netz
	var a: Array = koerper.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var alt := v.size()
	const E := 0.002
	for i in alt:
		var p := v[i]
		var q := _dick(p)
		# Normale mitdrehen: zwei Tangenten durch die Verformung schicken
		var x := n[i].cross(Vector3.UP if absf(n[i].y) < 0.8 else Vector3.RIGHT).normalized()
		var y := n[i].cross(x)
		var m := (_dick(p + x * E) - q).cross(_dick(p + y * E) - q)
		v[i] = q
		if m.length_squared() > 1e-16:
			n[i] = m.normalized()
	Anzug._v = PackedVector3Array()
	Anzug._n = PackedVector3Array()
	Anzug._k = PackedInt32Array()
	Anzug._b = PackedFloat32Array()
	Anzug._i = PackedInt32Array()
	_art = PackedFloat32Array()
	_nr = PackedInt32Array()
	_platten(sk, koerper.skin)
	var je: int = a[Mesh.ARRAY_BONES].size() / alt
	var neu: int = Anzug._v.size()
	var ort: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var farbe := PackedColorArray()
	farbe.resize(alt + neu)
	farbe.fill(Color(0.5, 0, 0))
	for i in alt:            # Arme und Beine sind unter den Platten dunkel (0), Rumpf silbern, Haende wie sonst
		var x := absf(ort[i * 3])
		var y := ort[i * 3 + 1]
		if y > 1.2:
			farbe[i].r = 0.35 if x < 0.16 else 0.0 if x < 0.70 else 0.5
		else:
			farbe[i].r = 0.35 if y > 0.93 else 0.0
	var kn: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var ge: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	for i in neu:
		ort.append_array([Anzug._v[i].x, Anzug._v[i].y, Anzug._v[i].z])
		farbe[alt + i] = Color(_art[i] if i < _art.size() else 0.5, 1.0, Anzug._b[i], 1.0 - 0.05 * (_nr[i] if i < _nr.size() else 0))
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
	aus[Mesh.ARRAY_VERTEX] = v + Anzug._v
	aus[Mesh.ARRAY_NORMAL] = n + Anzug._n
	aus[Mesh.ARRAY_COLOR] = farbe
	aus[Mesh.ARRAY_CUSTOM0] = ort
	aus[Mesh.ARRAY_BONES] = kn
	aus[Mesh.ARRAY_WEIGHTS] = ge
	aus[Mesh.ARRAY_INDEX] = idx
	_netz = ArrayMesh.new()
	_netz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, aus, [], {},
		Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | (Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if je == 8 else 0))
	_netz.surface_set_material(0, material())
	_einzeln(sk, koerper.skin, farbe, alt, idx)
	return _netz


static func haenge_an(koerper: MeshInstance3D, mein: Skeleton3D, wohin: Skeleton3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Riese"
	mi.mesh = netz(koerper, mein)
	mi.skin = koerper.skin
	wohin.add_child(mi)
	mi.skeleton = NodePath("..")
	return mi


## Groesse von mir und meinen Gelenken, k 0..1 (waechst beim Ausfalten). modell = der Knoten ueber dem Skelett mit der Groesse
static func wachse(modell: Node3D, sk: Skeleton3D, k: float, grund := 1.06) -> void:
	var g := lerpf(1.0, GROSS, k)
	modell.scale = Vector3.ONE * grund * g
	var kopf := sk.find_bone("Head")
	sk.set_bone_pose_scale(kopf, Vector3.ONE * KOPF / g)
	sk.set_bone_pose_position(kopf, sk.get_bone_rest(kopf).origin + Vector3(0, HALS * k, 0.030 * k))
	for s in ["l", "r"]:
		for e: Array in [["upperarm_", 0.045, SCHULTER], ["thigh_", 0.018, HUEFTE]]:
			var i := sk.find_bone(e[0] + s)
			var ruhe := sk.get_bone_rest(i).origin
			sk.set_bone_pose_position(i, ruhe * (1.0 + (float(e[1]) + float(e[2]) * k) / ruhe.length()))
		sk.set_bone_pose_scale(sk.find_bone("hand_" + s), Vector3.ONE * lerpf(1.0, HAND, k))


# ---------------------------------------------------------------- Platten

static func _stueck(nr: int) -> void:
	while _nr.size() < Anzug._v.size():
		_nr.append(nr)


## Jedes Stueck, das abfallen kann, noch einmal als eigenes Netz ohne Skelett, schon in der vollen Groesse
static func _einzeln(sk: Skeleton3D, haut: Skin, farbe: PackedColorArray, alt: int, idx: PackedInt32Array) -> void:
	_stueck_mat = material().duplicate()
	_stueck_mat.set_shader_parameter("offen", 1.0)
	_stueck_mat.set_shader_parameter("blut", 0.45)
	_stueck_mat.set_shader_parameter("ab", 0)
	_stuecke = {}
	for nr in range(1, 11):
		var neu := {}
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var f := PackedColorArray()
		var o := PackedFloat32Array()
		var j := PackedInt32Array()
		var b := -1
		for i in idx:
			var e := i - alt
			if e < 0 or _nr[e] != nr:
				continue
			if not neu.has(e):
				neu[e] = v.size()
				b = Anzug._k[e]
				v.append(Anzug._v[e] * 1.06 * GROSS)
				n.append(Anzug._n[e])
				f.append(farbe[i])
				o.append_array([Anzug._v[e].x, Anzug._v[e].y, Anzug._v[e].z])
			j.append(neu[e])
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = f
		a[Mesh.ARRAY_CUSTOM0] = o
		a[Mesh.ARRAY_INDEX] = j
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		m.surface_set_material(0, _stueck_mat)
		var name := String(haut.get_bind_name(b))
		_stuecke[nr] = [m, sk.find_bone(name) if name != "" else haut.get_bind_bone(b)]


## Ein Stueck, so wie es gerade an mir sitzt (fuer truemmer.teil())
static func stueck(nr: int, sk: Skeleton3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _stuecke[nr][0]
	var b: int = _stuecke[nr][1]
	var l := sk.global_transform * sk.get_bone_global_pose(b) * sk.get_bone_global_rest(b).affine_inverse()
	mi.set_meta("lage", Transform3D(l.basis.orthonormalized(), l.origin))
	return mi


## Alles seit dem letzten Mal bekommt diese Farbe
static func _male(art: float) -> void:
	while _art.size() < Anzug._v.size():
		_art.append(art)


static func _platten(sk: Skeleton3D, haut: Skin) -> void:
	var nr := {}
	for i in haut.get_bind_count():
		var name := String(haut.get_bind_name(i))
		nr[name if name != "" else sk.get_bone_name(haut.get_bind_bone(i))] = i
	var R := Vector3.RIGHT
	var U := Vector3.UP
	var B := Vector3.BACK
	for s: float in [-1.0, 1.0]:
		var e := "_l" if s > 0.0 else "_r"
		var farbe := 0.5 if s > 0.0 else 1.0
		# ---- Arm: Schulter aus drei dicken Schalen, oben ein Wulst als Kante
		var o: int = nr["upperarm" + e]
		Anzug._schale(o, Vector3(s * 0.355, 1.462, -0.068), Vector3(0.075, 0.122, 0.128), Vector3(s * 0.10, 1, 0), 1.75)
		Anzug._schale(o, Vector3(s * 0.300, 1.472, -0.068), Vector3(0.092, 0.152, 0.156), Vector3(s * 0.05, 1, 0), 1.85)
		Anzug._schale(o, Vector3(s * 0.222, 1.478, -0.066), Vector3(0.138, 0.196, 0.190), Vector3(s * -0.05, 1, 0), 2.1)
		Anzug._schale(o, Vector3(s * 0.216, 1.512, -0.066), Vector3(0.146, 0.186, 0.178), Vector3(s * -0.05, 1, 0), 1.15)
		_stueck(1 if s > 0.0 else 5)
		Anzug._schale(nr["lowerarm" + e], Vector3(s * 0.463, 1.455, -0.085), Vector3(0.066, 0.072, 0.082), Vector3(0, 0, -1), 1.35)
		# Unterarm: schwerer Panzer, zur Hand hin schmaler, mit Ringnut
		_rolle(nr["lowerarm" + e], Vector3(s * 0.492, 1.4555, -0.069), Vector3(s, 0, 0), [[0.074, 0.010], [0.112, 0.0], [0.128, 0.012], [0.131, 0.034], [0.118, 0.042], [0.118, 0.050], [0.130, 0.058], [0.120, 0.135], [0.108, 0.142], [0.108, 0.150], [0.116, 0.158], [0.104, 0.205], [0.088, 0.212], [0.066, 0.200]])
		_kiste(nr["lowerarm" + e], Vector3(s * 0.585, 1.565, -0.069), Vector3(0.070, 0.022, 0.060), 0.018, Vector2(0.85, 0.75))
		_stueck(8 if s > 0.0 else 2)
		# Handruecken
		_kiste(nr["hand" + e], Vector3(s * 0.768, 1.490, -0.060), Vector3(0.052, 0.018, 0.050), 0.017, Vector2(0.85, 0.8))
		_male(farbe)
		_stueck(0)
		# ---- Bein
		Anzug._schale(nr["thigh" + e], Vector3(s * 0.160, 0.900, -0.036), Vector3(0.140, 0.120, 0.165), Vector3(s, 0.35, 0), 1.25)
		_rolle(nr["thigh" + e], Vector3(s * 0.130, 0.935, -0.036), -U, [[0.090, 0.030], [0.126, 0.0], [0.146, 0.022], [0.150, 0.100], [0.140, 0.170], [0.144, 0.180], [0.138, 0.235], [0.116, 0.270], [0.102, 0.280], [0.085, 0.265]])
		_kiste(nr["thigh" + e], Vector3(s * 0.134, 0.785, 0.094), Vector3(0.072, 0.105, 0.040), 0.040, Vector2(1.28, 1.05), Basis(R, 0.05) * Basis(U, s * 0.18))
		_stueck(0 if s > 0.0 else 6)
		_rolle(nr["calf" + e], Vector3(s * 0.116, 0.500, -0.062), -U, [[0.080, 0.020], [0.098, 0.0], [0.112, 0.014], [0.126, 0.080], [0.126, 0.170], [0.112, 0.260], [0.104, 0.300], [0.110, 0.312], [0.110, 0.345], [0.100, 0.356], [0.080, 0.350]])
		_kiste(nr["calf" + e], Vector3(s * 0.116, 0.548, 0.052), Vector3(0.076, 0.070, 0.052), 0.046, Vector2(0.84, 0.9))
		_kiste(nr["calf" + e], Vector3(s * 0.116, 0.335, 0.052), Vector3(0.066, 0.150, 0.048), 0.050, Vector2(1.36, 1.25), Basis(R, 0.03))
		_kiste(nr["calf" + e], Vector3(s * 0.116, 0.370, -0.155), Vector3(0.060, 0.100, 0.040), 0.046, Vector2(1.28, 1.35))
		_stueck(4 if s > 0.0 else 0)
		_groesser(func(): Anzug._stiefel(nr, e, s), Vector3(s * 0.116, 0.0, -0.045), Vector3(1.60, 1.30, 1.34))
		_kiste(nr["ball" + e], Vector3(s * 0.116, 0.062, 0.140), Vector3(0.082, 0.046, 0.072), 0.034, Vector2(0.82, 0.62))
		_kiste(nr["foot" + e], Vector3(s * 0.116, 0.120, 0.020), Vector3(0.072, 0.048, 0.060), 0.030, Vector2(0.85, 0.55), Basis(R, 0.42))
		_kiste(nr["foot" + e], Vector3(s * 0.116, 0.065, -0.190), Vector3(0.066, 0.060, 0.034), 0.026, Vector2(0.85, 0.8))
		# ---- Brust: eine dicke Platte je Seite, darunter die Flanke
		var br: int = nr["spine_03"]
		_stueck(0)
		_kiste(br, Vector3(s * 0.124, 1.388, 0.112), Vector3(0.112, 0.098, 0.080), 0.056, Vector2(1.14, 0.74), Basis(U, s * 0.26) * Basis(R, -0.10))
		_stueck(3 if s > 0.0 else 10)
		_kiste(br, Vector3(s * 0.172, 1.250, 0.060), Vector3(0.050, 0.060, 0.078), 0.034, Vector2(1.30, 1.1), Basis(U, s * 0.45) * Basis(B, s * -0.20))
		_stueck(0)
		_kiste(br, Vector3(s * 0.120, 1.375, -0.135), Vector3(0.108, 0.120, 0.052), 0.038, Vector2(1.18, 0.8), Basis(U, s * -0.22))
		_stueck(0 if s > 0.0 else 7)
		# vom Nacken zur Schulter
		_kiste(br, Vector3(s * 0.118, 1.500, -0.035), Vector3(0.092, 0.040, 0.105), 0.034, Vector2(0.82, 0.78), Basis(B, s * -0.16))
		# Bauch: drei Reihen
		for i in 3:
			_kiste(nr[["spine_02", "spine_01", "spine_01"][i]], Vector3(s * 0.050, 1.228 - i * 0.062, 0.104 - i * 0.004), Vector3(0.046 - i * 0.002, 0.029, 0.030), 0.018)
		_male(0.5)
	var ru: int = nr["spine_03"]
	# Mitte des Rueckens: dort kam alles heraus
	_kiste(ru, Vector3(0, 1.345, -0.165), Vector3(0.052, 0.150, 0.046), 0.030, Vector2(1.5, 1.0))
	for i in 3:
		_kiste(nr["spine_01"], Vector3(0, 1.165 - i * 0.050, -0.122), Vector3(0.060, 0.021, 0.034), 0.016)
	# Brustbein
	_kiste(ru, Vector3(0, 1.365, 0.150), Vector3(0.026, 0.085, 0.034), 0.018, Vector2(1.5, 0.7), Basis(R, -0.10))
	# Guertel
	_rolle(nr["pelvis"], Vector3(0, 0.990, -0.012), U, [[0.150, 0.0], [0.184, 0.006], [0.192, 0.020], [0.192, 0.045], [0.184, 0.058], [0.150, 0.062]], Vector3(1.0, 1.0, 0.80), 40)
	_kiste(nr["pelvis"], Vector3(0, 1.012, 0.150), Vector3(0.062, 0.034, 0.018), 0.014)
	_kiste(nr["pelvis"], Vector3(0, 0.915, 0.085), Vector3(0.052, 0.075, 0.040), 0.032, Vector2(1.45, 1.1), Basis(R, 0.16))
	# Halsring
	_rolle(ru, Vector3(0, 1.495, -0.030), U, [[0.170, 0.0], [0.176, 0.030], [0.164, 0.058], [0.140, 0.064], [0.125, 0.050]], Vector3(1.05, 1.0, 1.0), 36)
	_male(0.5)
	_stueck(0)
	_helm(nr["Head"])
	_stueck(9)
	_male(0.25)


## Der Helm: geschlossen um Kopf und Haare. Augenschlitze, Mund und Fugen malt der Shader (COLOR.r = 0.25).
static func _helm(k: int) -> void:
	var ab := Anzug._v.size()
	const UM := 56
	const HOCH := 36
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
	# Kinn und Backen als eigene Platten, Kamm von der Stirn nach hinten
	for s: float in [-1.0, 1.0]:
		_kiste(k, Vector3(s * 0.158, 1.690, -0.020), Vector3(0.016, 0.060, 0.062), 0.014, Vector2(0.9, 0.85), Basis(Vector3.BACK, s * 0.06))
	_kiste(k, Vector3(0, 1.842, -0.040), Vector3(0.020, 0.026, 0.125), 0.016, Vector2(0.7, 0.72))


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


## Was "bau" neu anlegt, um m herum groesser machen
static func _groesser(bau: Callable, m: Vector3, wie: Vector3) -> void:
	var ab := Anzug._v.size()
	bau.call()
	for i in range(ab, Anzug._v.size()):
		Anzug._v[i] = m + (Anzug._v[i] - m) * wie
		Anzug._n[i] = (Anzug._n[i] / wie).normalized()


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


## Dicke Platte mit runden Kanten (r), oben (+y) auf "oben" breiter oder schmaler
static func _kiste(k: int, m: Vector3, h: Vector3, r: float, oben := Vector2.ONE, dreh := Basis()) -> void:
	r = minf(r, minf(h.x, minf(h.y, h.z)) * 0.98)
	var stufen := func(g: float) -> Array: return [-g, -g + r * 0.18, -g + r * 0.5, -g + r, 0.0, g - r, g - r * 0.5, g - r * 0.18, g]
	for achse in 3:
		for s: float in [-1.0, 1.0]:
			var u := (achse + 1) % 3
			var w := (achse + 2) % 3
			var su: Array = stufen.call(h[u])
			var sw: Array = stufen.call(h[w])
			var ab := Anzug._v.size()
			for i in 9:
				for j in 9:
					var p := Vector3.ZERO
					p[achse] = h[achse] * s
					p[u] = su[i]
					p[w] = sw[j]
					var innen := p.clamp(-(h - Vector3.ONE * r), h - Vector3.ONE * r)
					var n := (p - innen).normalized()
					var q := innen + n * r
					var hoch := (q.y / h.y + 1.0) * 0.5
					var f := Vector2(lerpf(1.0, oben.x, hoch), lerpf(1.0, oben.y, hoch))
					q.x *= f.x
					q.z *= f.y
					# nach aussen leicht gewoelbt
					Anzug._ecke(m + dreh * q, dreh * Vector3(n.x, n.y - (absf(n.x) * (oben.x - 1.0) * h.x + absf(n.z) * (oben.y - 1.0) * h.z) * 0.5 / h.y, n.z), k, 0.5)
			Anzug._gitter(ab, 8, 8, s < 0.0)
