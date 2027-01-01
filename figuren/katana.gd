extends SkeletonModifier3D
## Das Katana zum Metallanzug (kern/geraet.gd): Netz, wie ich es halte (nur rechts: stehen, rennen, im Kampf erhoben),
## und die Spur der Klinge. Hiebe und Haltungen rechnet tools/figur/katana.gd -> modelle/figuren/katana.res

const DATEN := "res://modelle/figuren/katana.res"

static var _netz: ArrayMesh
static var _mat: ShaderMaterial
static var _luft: ShaderMaterial

var figur: Node3D
var spieler: CharacterBody3D
var kampf := false              # Gegner nah: Klinge erhoben
var _mi: MeshInstance3D
var _arme := {}                 # Haltung -> {Knochen: Drehung}
var _spuren := {}               # Hieb -> {netz, von, bis, trifft}
var _bahn := {}                 # Hieb -> MeshInstance3D
var _wer: Array = []            # [Knochen, steht, rennt, wacht]
var _frei := 0.0                # 1 = der Arm macht die Haltung hier, 0 = die Bewegung selbst (Hieb, Sturz)
var _rennt := 0.0
var _wacht := 0.0


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shader/katana.gdshader")
		_mat.set_shader_parameter("rauschen", load("res://figuren/figur.gd")._rauschen)
	return _mat


## y = zur Spitze, z = Schneide. Die rechte Hand liegt bei 0.
static func netz() -> ArrayMesh:
	if _netz:
		return _netz
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Klinge: Ruecken, Grat, Schneide; leicht nach hinten gebogen, vorn schraeg zugespitzt
	var n := 26
	var ringe := []
	for i in n + 1:
		var u := float(i) / n
		var y := lerpf(0.07, 0.94, u)
		var spitz := clampf((u - 0.93) / 0.07, 0.0, 1.0)
		var breit := lerpf(1.45, 1.10, u)
		var z := -0.060 * u * u
		var ecken := [Vector3(-0.0042, y, z - 0.015 * breit), Vector3(-0.0056, y, z - 0.004 * breit), Vector3(0, y, z + 0.018 * breit),
			Vector3(0.0056, y, z - 0.004 * breit), Vector3(0.0042, y, z - 0.015 * breit)]
		for k in 5:       # die Schneide laeuft zum Ruecken
			ecken[k] = Vector3(ecken[k].x * (1.0 - spitz * 0.97), y, lerpf(ecken[k].z, z - 0.015 * breit, pow(spitz, 1.6)))
		ringe.append(ecken)
	st.set_color(Color(0, 0, 0))
	for i in n:
		for k in 5:
			var l := (k + 1) % 5
			_viereck(st, ringe[i][k], ringe[i][l], ringe[i + 1][l], ringe[i + 1][k], [-1.0, -0.25, 1.0, -0.25, -1.0][k], [-1.0, -0.25, 1.0, -0.25, -1.0][l], Color(0, 0, 0))
	# Griff: flachrund, in der Mitte schmaler
	_rohr(st, -0.20, 0.050, Vector2(0.0135, 0.0175), 0.10, 14, 6, Color(0.5, 0, 0))
	_rohr(st, -0.212, -0.196, Vector2(0.0155, 0.0195), 0.0, 14, 1, Color(1, 0, 0))
	_rohr(st, 0.046, 0.058, Vector2(0.0155, 0.0200), 0.0, 14, 1, Color(1, 0, 0))
	_rohr(st, 0.058, 0.066, Vector2(0.0420, 0.0460), 0.0, 24, 1, Color(1, 0, 0))
	_rohr(st, 0.066, 0.092, Vector2(0.0075, 0.0230), 0.0, 12, 1, Color(1, 0, 0))
	st.index()
	_netz = st.commit()
	_netz.surface_set_material(0, material())
	return _netz


static func _viereck(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, qa: float, qb: float, farbe: Color) -> void:
	var n := (c - a).cross(b - a)
	if n.length_squared() < 1e-14:
		n = (d - a).cross(c - a)
	n = n.normalized()
	for e in [[a, qa], [b, qb], [c, qb], [a, qa], [c, qb], [d, qa]]:
		st.set_color(farbe)
		st.set_normal(n)
		st.set_uv(Vector2(e[1], (e[0].y + 0.212) / 1.152))
		st.add_vertex(e[0])


static func _rohr(st: SurfaceTool, y0: float, y1: float, r: Vector2, taille: float, ecken: int, stufen: int, farbe: Color) -> void:
	var p := func(i: int, j: int) -> Vector3:
		var u := float(j) / stufen
		var k := 1.0 - taille * sin(u * PI)
		var w := TAU * i / ecken
		return Vector3(cos(w) * r.x * k, lerpf(y0, y1, u), sin(w) * r.y * k)
	for i in ecken:
		for j in stufen:
			var vier := [p.call(i, j), p.call(i, j + 1), p.call(i + 1, j + 1), p.call(i + 1, j)]
			for e in [0, 1, 2, 0, 2, 3]:
				var v: Vector3 = vier[e]
				st.set_color(farbe)
				st.set_normal(Vector3(v.x / (r.x * r.x), 0, v.z / (r.y * r.y)).normalized())
				st.set_uv(Vector2((float(i) + (1.0 if e in [2, 3, 5] else 0.0)) / ecken * 4.0, (v.y + 0.212) / 1.152))
				st.add_vertex(v)
		for d: Array in [[y0, -1.0], [y1, 1.0]]:
			var m := Vector3(0, d[0], 0)
			var a: Vector3 = p.call(i, 0 if d[1] < 0.0 else stufen)
			var b: Vector3 = p.call(i + 1, 0 if d[1] < 0.0 else stufen)
			for v: Vector3 in ([m, a, b] if d[1] < 0.0 else [m, b, a]):
				st.set_color(farbe)
				st.set_normal(Vector3(0, d[1], 0))
				st.set_uv(Vector2(0, (v.y + 0.212) / 1.152))
				st.add_vertex(v)


## An ein Skelett haengen (meines oder die Puppe im Bunker). Zurueck: das Schwert
static func haenge_an(sk: Skeleton3D) -> MeshInstance3D:
	var b := BoneAttachment3D.new()
	b.name = "Katana"
	b.bone_name = "hand_r"
	sk.add_child(b)
	var m := MeshInstance3D.new()
	m.mesh = netz()
	m.transform = (load(DATEN) as Resource).get_meta("griff")
	b.add_child(m)
	return m


func beginne(f: Node3D, sp: CharacterBody3D, sk: Skeleton3D) -> void:
	figur = f
	spieler = sp
	var lib: AnimationLibrary = load(DATEN)
	var x: AnimationLibrary = f.anim.get_animation_library("x")
	for n in lib.get_animation_list():
		if not x.has_animation(n):
			x.add_animation(n, lib.get_animation(n))
	_arme = lib.get_meta("arme")
	_spuren = lib.get_meta("spuren")
	_mi = haenge_an(sk)
	if _luft == null:
		_luft = ShaderMaterial.new()
		_luft.shader = load("res://shader/klingenspur.gdshader")
	for n: String in _spuren:
		var m := MeshInstance3D.new()
		m.name = "Spur_" + n
		m.mesh = _spuren[n].netz
		m.material_override = _luft
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		sk.add_child(m)
		_bahn[n] = m
	for k: String in _arme.wacht:
		_wer.append([sk.find_bone(k), _arme.steht[k], _arme.rennt[k], _arme.wacht[k]])
	name = "KatanaArme"
	sk.add_child(self)


## k = wie weit der Anzug schon an ist
func zeige(k: float) -> void:
	_mi.visible = k > 0.45
	active = k > 0.45
	material().set_shader_parameter("offen", clampf((k - 0.45) / 0.5, 0.0, 1.0))


func blutig(s: float) -> void:
	material().set_shader_parameter("blut", s)
	_luft.set_shader_parameter("rot", s * 0.55)


## Hinter dem Ladebild einmal zeigen (kern/vorwaermen.gd)
func probe(an: bool) -> void:
	for n: String in _bahn:
		_bahn[n].visible = an
	_luft.set_shader_parameter("zeit", 0.8)


## Name des laufenden Hiebs oder ""
func hieb() -> String:
	return figur.jetzt.trim_prefix("x/schlag_k_") if figur.jetzt.begins_with("x/schlag_k_") else ""


func _process(_delta: float) -> void:
	var h := hieb()
	for n: String in _bahn:
		var da := false
		if n == h and _mi.visible:
			var s: Dictionary = _spuren[n]
			var t: float = (figur.anim.current_animation_position - s.von) / (s.bis - s.von)
			da = t > 0.0 and t < 1.6
			if da:
				_luft.set_shader_parameter("zeit", t)
		_bahn[n].visible = da


func _process_modification_with_delta(dt: float) -> void:
	var j: String = figur.jetzt
	var selbst := j.begins_with("x/schlag") or j.begins_with("x/umfallen")
	_frei = move_toward(_frei, 0.0 if selbst else 1.0, dt * (30.0 if selbst else 5.0))
	_rennt = move_toward(_rennt, clampf((spieler.tempo_jetzt - 2.2) / 2.5, 0.0, 1.0), dt * 5.0)
	_wacht = move_toward(_wacht, 1.0 if kampf and spieler.tempo_jetzt < 4.5 else 0.0, dt * 4.5)
	if _frei <= 0.0:
		return
	var sk := get_skeleton()
	var w := smoothstep(0.0, 1.0, _wacht)
	for e in _wer:
		var soll := (e[1] as Quaternion).slerp(e[2], _rennt)
		if w > 0.0:
			soll = soll.slerp(e[3], w)
		sk.set_bone_pose_rotation(e[0], soll if _frei >= 1.0 else sk.get_bone_pose_rotation(e[0]).slerp(soll, _frei))
