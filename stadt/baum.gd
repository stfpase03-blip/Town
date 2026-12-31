extends RefCounted
## Baeume und Buesche: Stamm als Form im Zellennetz, Krone aus Blattkarten (drei Sorten,
## je Zelle ein MultiMesh je Sorte).

const Netz := preload("res://bau/netz.gd")

static var _netze: Array = []

const WEIT := 230.0
const WEIT_KLEIN := 125.0          # bis zur Mitte der Zelle
const KLEINER_BUSCH := 0.42
const TOENE := [Color(0.95, 1.05, 0.8), Color(0.8, 0.95, 0.75), Color(1.2, 1.15, 0.7)]


## Krone mit Mitte (0,0,0), Halbmesser 1.
static func _krone(sorte: int, material: Material, karten: int, groesse: float) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31 + sorte
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in karten:
		var p := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
		if p.length() > 1.0:
			p = p.normalized() * rng.randf_range(0.6, 1.0)
		p.y *= 0.8
		var nor := (p + Vector3(0, 0.35, 0)).normalized()
		var x := nor.cross(Vector3(rng.randf_range(-1, 1), 1.0, rng.randf_range(-1, 1))).normalized()
		var y := x.cross(nor).normalized()
		var g := rng.randf_range(0.42, 0.62) * groesse
		var hell := 0.75 + 0.35 * clampf(p.y + 0.4, 0.0, 1.0)
		var f: Color = TOENE[sorte] * hell
		var ecken := [[-x - y, Vector2(0, 1)], [-x + y, Vector2(0, 0)], [x + y, Vector2(1, 0)], [x - y, Vector2(1, 1)]]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_color(f)
			st.set_uv(ecken[k][1])
			st.set_normal(nor)
			st.add_vertex(p + (ecken[k][0] as Vector3) * g)
	st.set_material(material)
	return st.commit()


## Nur im Hauptfaden rufen.
static func kronen(liste: Array) -> Array:
	if _netze.is_empty():
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/laub.gdshader")
		m.set_shader_parameter("bild", load("res://modelle/natur/laubbaum_c_1.png"))
		for s in 3:
			_netze.append(_krone(s, m, 20, 1.38))
		for s in 3:
			_netze.append(_krone(s, m, 8, 1.7))      # Busch
	var aus: Array = []
	# 0-2 Baeume, 3-5 Buesche, 6-8 kleine Buesche (Efeu, Beete: ohne Schatten, nur nah)
	for art in 9:
		var s: int = art if art < 6 else art - 3
		var von := liste.filter(func(e): return e[3] == s and (s < 3 or (e[1] < KLEINER_BUSCH) == (art >= 6)))
		if von.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _netze[s]
		mm.instance_count = von.size()
		for i in von.size():
			var e: Array = von[i]
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, e[2]).scaled(Vector3.ONE * e[1]), e[0]))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.visibility_range_end = WEIT if art < 6 else WEIT_KLEIN
		if art >= 6:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		aus.append(mi)
	return aus


## Baum mit Stamm am Fuss p (Koordinaten des Netzes).
static func pflanze(n: RefCounted, p: Vector3, hoch: float, rng: RandomNumberGenerator) -> void:
	var r := hoch * 0.34
	var holz := Color(0.34, 0.26, 0.19)
	n.rolle(p, hoch * 0.035, hoch * 0.022, hoch - r, holz, Netz.BRETTER, Netz.MATT, 6, Basis(), false)
	var k: RefCounted = n.fuer_klein()
	for i in 3:
		var w := TAU * i / 3.0 + rng.randf()
		k.schlauch([p + Vector3(0, hoch * 0.45, 0), p + Vector3(cos(w) * r * 0.6, hoch - r * 0.7, sin(w) * r * 0.6)], 0.04, holz)
	n.baeume.append([n.basis * (p + Vector3(0, hoch - r * 0.75, 0)), r, rng.randf() * TAU, rng.randi() % 3])
	n.fest_duenn(p + Vector3(0, 1.2, 0), Vector3(0.3, 2.4, 0.3))


static func busch(n: RefCounted, p: Vector3, r: float, rng: RandomNumberGenerator) -> void:
	n.baeume.append([n.basis * (p + Vector3(0, r * 0.65, 0)), r, rng.randf() * TAU, 3 + rng.randi() % 3])
