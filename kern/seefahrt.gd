extends Node3D
## Leben auf dem Meer: Schiffe fahren in weitem Bogen um die Insel (Frachter, Faehre, Fischer, Segler, Motorboot),
## Moewen kreisen ueber dem naechsten Ufer. Jedes Schiff ist EIN Netz ohne Koerper, hinkommen kann man nicht.

const Plan := preload("res://stadt/plan.gd")
const Netz := preload("res://bau/netz.gd")
const Material_ := preload("res://bau/material.gd")
const Schiffe := preload("res://stadt/schiffe.gd")
const Kueste := preload("res://stadt/kueste.gd")
const Fluss := preload("res://stadt/fluss.gd")

const KERN := Rect2(-570, -570, 1360, 1140)      # um dieses Rechteck geht es herum
const MOEWEN := 16

var welt: Node3D
var schiffe: Array = []          # [Bild, Abstand zur Insel, Weg, Tempo (minus = andersherum), Schaukeln, Tuten]
var _moewen: MultiMeshInstance3D
var _mitte := Vector3(600, 0, 0)
var _horn := 20.0
var _glocke := 5.0
var _t := 0.0


func _ready() -> void:
	Material_.laden()
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	_schiff(func(n: RefCounted) -> void: Schiffe.containerschiff(n, rng), 560.0, 2300.0, 7.0, 0.006, 104.0, true)
	_schiff(_faehre, 440.0, 5200.0, -9.0, 0.008, 62.0, true)
	_schiff(func(n: RefCounted) -> void: Schiffe.frachter(n, rng), 500.0, 6400.0, 6.0, 0.01, 78.0, true)
	for i in 2:
		var f := Color.html(["#a8402c", "#2f6f86"][i])
		_schiff(func(n: RefCounted) -> void: Schiffe.kutter(n, f, ""), 300.0 + i * 40.0, 900.0 + i * 3100.0, 4.0 - i * 9.0, 0.035, 15.0, false)
	for i in 4:
		var f := Color.html(["#f2f0e8", "#1f3f5c", "#d8433a", "#f2f0e8"][i])
		_schiff(_segler.bind(f), 235.0 + i * 24.0, 400.0 + i * 1550.0, 3.4 if i % 2 else -3.0, 0.05, 9.0, false)
	_schiff(func(n: RefCounted) -> void: Kueste.yacht(n, 16.0, Color(0.95, 0.94, 0.91), rng), 210.0, 3300.0, 14.0, 0.03, 16.0, false)
	_schwarm()


func _schiff(bau: Callable, abstand: float, weg: float, tempo: float, schaukeln: float, lang: float, gross: bool) -> void:
	var n := Netz.new()
	n.klein = Netz.new()         # Kleinkram sieht man auf die Entfernung nicht
	n.mittel = Netz.new()
	bau.call(n)
	# weisse Spur dahinter und Bugwelle
	var y := Plan.WASSER_Y + 0.22
	var weiss := Color(0.82, 0.9, 0.91)
	var b := lang * 0.1
	var spur := lang * (1.4 if absf(tempo) < 6.0 else 2.6)
	for s: float in [-1.0, 1.0]:
		var p := [Vector3(s * b * 0.5, y, lang * 0.3), Vector3(s * b * 1.1, y, lang * 0.3), Vector3(s * (b + spur * 0.22), y, lang * 0.45 + spur)]
		if s > 0.0:
			n.platte(p[1], p[0], p[2], p[2], weiss, Netz.GLATT)
		else:
			n.platte(p[0], p[1], p[2], p[2], weiss, Netz.GLATT)
	n.platte(Vector3(b * 0.55, y, lang * 0.46), Vector3(-b * 0.55, y, lang * 0.46), Vector3(0, y, lang * 0.46 + spur * 0.8), Vector3(0, y, lang * 0.46 + spur * 0.8), weiss, Netz.GLATT)
	n.felder(Vector3.ZERO, 1, 400.0)
	var mi := MeshInstance3D.new()
	mi.mesh = n.netz(Material_.welt)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 1450.0 if gross else 800.0
	add_child(mi)
	schiffe.append([mi, abstand, weg, tempo, schaukeln, gross])


## Weisse Autofaehre, 62 m
func _faehre(n: RefCounted) -> void:
	var weiss := Color(0.94, 0.94, 0.92)
	Schiffe.rumpf(n, 14.0, 62.0, 1.2, Color("#1f4f7a"), Plan.GRUND, Plan.WASSER_Y + 1.0, Color(0.5, 0.52, 0.52))
	for i in 3:
		var e := i * 2.5
		n.kiste(Vector3(0, 2.6 + i * 2.9, 2.0), Vector3(13.2 - i * 1.0, 2.8, 46.0 - e * 2.0), weiss, Netz.GLATT, Netz.MATT, 0.0)
		n.kiste(Vector3(0, 2.9 + i * 2.9, 2.0), Vector3(13.3 - i * 1.0, 0.9, 43.0 - e * 2.0), Schiffe.GLAS, Netz.GLATT, Netz.METALL, 0.0)
	n.kiste(Vector3(0, 11.3, -14.0), Vector3(13.6, 2.4, 5.0), weiss, Netz.GLATT, Netz.MATT, 0.0)
	n.kiste(Vector3(0, 11.6, -14.1), Vector3(13.7, 1.0, 5.1), Schiffe.GLAS, Netz.GLATT, Netz.METALL, 0.0)
	n.kiste(Vector3(0, 11.8, 10.0), Vector3(3.2, 5.0, 4.6), Color("#c8452c"), Netz.GLATT, Netz.MATT, 0.0)
	n.kiste(Vector3(0, 13.6, 10.0), Vector3(3.3, 1.0, 4.7), weiss, Netz.GLATT, Netz.MATT, 0.0)
	n.rolle(Vector3(0, 12.4, -13.0), 0.2, 0.1, 6.0, weiss, Netz.GLATT, Netz.MATT, 6)


## Segelboot mit gesetzten Segeln
func _segler(n: RefCounted, farbe: Color) -> void:
	var d := Plan.WASSER_Y + 0.85
	Fluss._rumpf(n, 0, 0, 2.7, 9.0, d, farbe)
	n.kiste(Vector3(0, d + 0.3, -0.2), Vector3(1.7, 0.6, 3.2), Color(0.95, 0.94, 0.91))
	n.rolle(Vector3(0, d, -0.9), 0.09, 0.05, 11.5, Color(0.8, 0.81, 0.82), Netz.GLATT, Netz.METALL, 6)
	var tuch := Color(0.97, 0.96, 0.92)
	for t: Array in [[Vector3(0.1, d + 1.5, -0.7), Vector3(1.1, d + 1.4, 3.4), Vector3(0.05, d + 11.0, -0.8)], [Vector3(0, d + 0.7, -4.3), Vector3(0.9, d + 1.0, -0.7), Vector3(0, d + 9.6, -1.0)]]:
		n.platte(t[0], t[1], t[2], t[2], tuch, Netz.STOFF)
		n.platte(t[1], t[0], t[2], t[2], tuch.darkened(0.14), Netz.STOFF)


## Ort und Richtung nach w Metern auf dem Bogen im Abstand d um die Insel
static func bahn(d: float, w: float) -> Array:
	var bogen := d * PI * 0.5
	var umfang := (KERN.size.x + KERN.size.y) * 2.0 + bogen * 4.0
	w = fposmod(w, umfang)
	var ecken := [KERN.position, Vector2(KERN.end.x, KERN.position.y), KERN.end, Vector2(KERN.position.x, KERN.end.y)]
	for i in 4:
		var a: Vector2 = ecken[i]
		var b: Vector2 = ecken[(i + 1) % 4]
		var r := (b - a).normalized()
		var aus := Vector2(r.y, -r.x)
		var l := a.distance_to(b)
		if w < l:
			return [a + r * w + aus * d, r]
		w -= l
		if w < bogen:
			var k := w / d
			return [b + aus.rotated(k) * d, r.rotated(k)]
		w -= bogen
	return [ecken[0], Vector2.RIGHT]


## Kleine weisse Moewen: ein MultiMesh, Fluegelschlag und Kreise rechnet der Grafikchip
func _schwarm() -> void:
	var f := SurfaceTool.new()
	f.begin(Mesh.PRIMITIVE_TRIANGLES)
	var weiss := Color(0.93, 0.94, 0.95)
	var grau := Color(0.6, 0.63, 0.67)
	for s: float in [-1.0, 1.0]:
		for d: Array in [[Vector3(0, 0, -0.16), Vector3(0, 0, 0.14), Vector3(s * 0.42, 0.06, 0.0), weiss], [Vector3(s * 0.42, 0.06, -0.1), Vector3(s * 0.42, 0.06, 0.1), Vector3(s * 0.85, 0.02, 0.1), grau], [Vector3(0, 0, -0.16), Vector3(s * 0.42, 0.06, -0.1), Vector3(s * 0.42, 0.06, 0.1), weiss]]:
			for k in 3:
				f.set_color(d[3])
				f.set_normal(Vector3.UP)
				f.add_vertex(d[k])
	for d: Array in [[Vector3(0, 0, -0.34), Vector3(0.07, 0, 0.0), Vector3(0, 0, 0.36)], [Vector3(0, 0, -0.34), Vector3(-0.07, 0, 0.0), Vector3(0, 0, 0.36)], [Vector3(0, 0.07, 0), Vector3(0, -0.08, 0), Vector3(0, 0, -0.36)]]:
		for k in 3:
			f.set_color(weiss)
			f.set_normal(Vector3.UP)
			f.add_vertex(d[k])
	var m := ShaderMaterial.new()
	m.shader = load("res://shader/moewe.gdshader")
	var netz := f.commit()
	netz.surface_set_material(0, m)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = netz
	mm.instance_count = MOEWEN
	for i in MOEWEN:
		mm.set_instance_transform(i, Transform3D())
		mm.set_instance_custom_data(i, Color(randf(), randf(), randf(), randf()))
	_moewen = MultiMeshInstance3D.new()
	_moewen.multimesh = mm
	_moewen.custom_aabb = AABB(Vector3(-70, -5, -70), Vector3(140, 45, 140))
	_moewen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_moewen.visibility_range_end = 260.0
	add_child(_moewen)


var _rest := 0.0


func _process(delta: float) -> void:
	if welt == null or welt.spieler == null:
		return
	var innen: bool = welt.bunker.innen
	visible = not innen
	if innen:
		return
	_t += delta
	# weit draussen und langsam: jedes dritte Bild reicht
	_rest += delta
	if Engine.get_process_frames() % 3 != 0:
		return
	delta = _rest
	_rest = 0.0
	var p: Vector3 = welt.spieler.global_position
	var nah := 1e9
	for s: Array in schiffe:
		s[2] = s[2] + s[3] * delta
		var o := bahn(s[1], s[2])
		var r: Vector2 = o[1] * signf(s[3])
		var mi: MeshInstance3D = s[0]
		var w := _t * 0.7 + float(s[1])
		mi.transform = Transform3D(Basis(Vector3.UP, atan2(-r.x, -r.y)) * Basis(Vector3.BACK, sin(w) * float(s[4])) * Basis(Vector3.RIGHT, sin(w * 0.8 + 1.0) * float(s[4]) * 0.5), Vector3(o[0].x, 0, o[0].y))
		if s[5]:
			nah = minf(nah, Vector2(p.x, p.z).distance_to(o[0]))
	var kueste := ufer_nah(p)
	if kueste.distance_to(_mitte) > 90.0 and Vector2(p.x, p.z).distance_to(Vector2(_mitte.x, _mitte.z)) > 120.0:
		_mitte = kueste
	_moewen.position = Vector3(_mitte.x, 9.0, _mitte.z)
	# Schiffshorn weit draussen, Glockenboje nah am Wasser
	_horn -= delta
	if _horn < 0.0:
		_horn = randf_range(45.0, 110.0)
		var am_meer := Vector2(p.x, p.z).distance_to(Vector2(kueste.x, kueste.z))
		if nah < 1100.0 and am_meer < 260.0:
			welt.klang.kurz("schiffshorn", randf_range(-23.0, -17.0) - am_meer * 0.03, randf_range(0.94, 1.05))
	_glocke -= delta
	if _glocke < 0.0:
		_glocke = randf_range(6.0, 15.0)
		if p.y < 6.0 and Plan.draussen(p.x, p.z) > 55.0:
			welt.klang.kurz("boje", randf_range(-30.0, -24.0), randf_range(0.95, 1.04))


## Naechster Punkt an der Wasserlinie
static func ufer_nah(p: Vector3) -> Vector3:
	var w := Plan.KUESTE_X - 92.0
	var z := Plan.KUESTE_Z + 92.0
	var o := Plan.meer_x() + 20.0
	var q := Vector3(clampf(p.x, w, o), 0, clampf(p.z, -z, z))
	var liste := [q.x - w, o - q.x, q.z + z, z - q.z]
	match liste.find(liste.min()):
		0: q.x = w
		1: q.x = o
		2: q.z = -z
		3: q.z = z
	return q
