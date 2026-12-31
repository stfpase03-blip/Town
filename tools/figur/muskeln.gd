extends SceneTree
## Macht aus der Spielfigur einen Muskelberg: verschiebt die Punkte in Ruhehaltung (Arme ausgestreckt) und
## schreibt modelle/figuren/ich_netz.res (figuren/ich.gd laedt es). Danach --import nicht noetig.
## godot --headless -s tools/figur/muskeln.gd     KRAFT=1.0 (0 = wie frueher)

const Ich := preload("res://figuren/ich.gd")
const ZIEL := "res://modelle/figuren/ich_netz.res"

# Muskeln (linke Seite, wird gespiegelt): [Mitte, Halbmesser, Dicke]. Die Dicke geht entlang der Oberflaeche nach aussen.
const MUSKELN := [
	# Schulter und Nacken
	[Vector3(0.235, 1.485, -0.07), Vector3(0.095, 0.085, 0.10), 0.040],      # Schulter oben
	[Vector3(0.245, 1.45, -0.01), Vector3(0.085, 0.075, 0.06), 0.026],       # Schulter vorn
	[Vector3(0.245, 1.45, -0.13), Vector3(0.085, 0.075, 0.06), 0.026],       # Schulter hinten
	[Vector3(0.105, 1.545, -0.06), Vector3(0.10, 0.075, 0.09), 0.045],       # Trapez
	[Vector3(0.05, 1.47, -0.14), Vector3(0.085, 0.12, 0.07), 0.018],         # Trapez hinten
	# Arm
	[Vector3(0.345, 1.45, -0.005), Vector3(0.105, 0.075, 0.07), 0.040],      # Bizeps
	[Vector3(0.330, 1.45, -0.14), Vector3(0.115, 0.080, 0.07), 0.036],       # Trizeps
	[Vector3(0.525, 1.465, -0.03), Vector3(0.095, 0.065, 0.055), 0.024],     # Unterarm vorn
	[Vector3(0.52, 1.44, -0.12), Vector3(0.10, 0.065, 0.06), 0.020],         # Unterarm hinten
	# Brust und Bauch
	[Vector3(0.092, 1.395, 0.09), Vector3(0.115, 0.085, 0.09), 0.030],       # Brust
	[Vector3(0.150, 1.415, 0.05), Vector3(0.075, 0.07, 0.08), 0.018],
	[Vector3(0.155, 1.30, -0.06), Vector3(0.07, 0.14, 0.10), 0.040],         # Latissimus
	[Vector3(0.095, 1.30, -0.13), Vector3(0.075, 0.13, 0.07), 0.022],
	[Vector3(0.038, 1.13, -0.12), Vector3(0.035, 0.12, 0.05), 0.012],        # Rueckenstrecker
	[Vector3(0.036, 1.255, 0.11), Vector3(0.036, 0.032, 0.05), 0.012],       # Bauch, drei Reihen
	[Vector3(0.036, 1.185, 0.11), Vector3(0.036, 0.034, 0.05), 0.012],
	[Vector3(0.035, 1.112, 0.11), Vector3(0.035, 0.036, 0.05), 0.011],
	[Vector3(0.115, 1.13, 0.05), Vector3(0.05, 0.10, 0.08), 0.012],          # schraege Bauchmuskeln
	# Beine
	[Vector3(0.085, 0.93, -0.13), Vector3(0.085, 0.10, 0.07), 0.018],        # Po
	[Vector3(0.150, 0.76, 0.02), Vector3(0.06, 0.17, 0.08), 0.030],          # Oberschenkel aussen
	[Vector3(0.095, 0.79, 0.05), Vector3(0.05, 0.16, 0.06), 0.026],          # vorn
	[Vector3(0.075, 0.625, 0.01), Vector3(0.045, 0.065, 0.05), 0.016],       # ueber dem Knie innen
	[Vector3(0.110, 0.74, -0.11), Vector3(0.075, 0.17, 0.06), 0.028],        # hinten
	[Vector3(0.150, 0.385, -0.11), Vector3(0.055, 0.13, 0.07), 0.016],       # Wade aussen
	[Vector3(0.080, 0.375, -0.11), Vector3(0.05, 0.13, 0.07), 0.016],        # Wade innen
]

var kraft := 1.0


func _initialize() -> void:
	if OS.get_environment("KRAFT") != "":
		kraft = float(OS.get_environment("KRAFT"))
	var f: Node3D = Ich.roh()
	var aus := {}
	var ruecken := 0.0
	var mi: MeshInstance3D = f.find_children("SuperHero_Male", "MeshInstance3D", true, false)[0]
	var a: Array = mi.mesh.surface_get_arrays(0)
	var alt: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var neu := _verschiebe(alt, a[Mesh.ARRAY_NORMAL], 1.0)
	for i in alt.size():      # wie weit rueckt der Ruecken unter dem Geraet hinaus?
		if alt[i].z < -0.09 and Vector2(alt[i].x, alt[i].y - 1.326).length() < 0.07:
			ruecken = minf(ruecken, neu[i].z - alt[i].z)
	aus["SuperHero_Male"] = [_fertig(a, alt, neu)]
	for name in ["Geraet", "Einfassung", "Schuhe", "Kopf"]:
		var m: MeshInstance3D = f.find_children(name, "MeshInstance3D", true, false)[0]
		var l: Array = []
		for s in m.mesh.get_surface_count():
			var b: Array = m.mesh.surface_get_arrays(s)
			var p: PackedVector3Array = b[Mesh.ARRAY_VERTEX]
			match name:
				"Kopf":        # nur der Hals wird dicker
					for i in p.size():
						var g := _stufe(1.655, 1.56, p[i].y) if p[i].z > -0.09 or p[i].y < 1.6 else 0.0
						p[i].x *= 1.0 + 0.26 * g * kraft
						p[i].z = -0.03 + (p[i].z + 0.03) * (1.0 + 0.16 * g * kraft)
				"Schuhe":
					for i in p.size():
						var mx := 0.13 * signf(p[i].x)
						p[i] = Vector3(mx + (p[i].x - mx) * (1.0 + 0.14 * kraft), p[i].y * (1.0 + 0.1 * kraft), -0.02 + (p[i].z + 0.02) * (1.0 + 0.10 * kraft))
				_:
					for i in p.size():
						p[i].z += ruecken
			b[Mesh.ARRAY_VERTEX] = p
			l.append(b)
		aus[name] = l
	var r := Resource.new()
	r.set_meta("netze", aus)
	print("Ruecken ", ruecken, "  gespeichert: ", error_string(ResourceSaver.save(r, ZIEL, ResourceSaver.FLAG_COMPRESS)))
	f.free()
	quit()


static func _stufe(a: float, b: float, x: float) -> float:
	return smoothstep(0.0, 1.0, (x - a) / (b - a))


func _verschiebe(p: PackedVector3Array, n: PackedVector3Array, menge: float) -> PackedVector3Array:
	var aus := p.duplicate()
	for i in p.size():
		var q := p[i]
		var s := -1.0 if q.x < 0.0 else 1.0
		q.x = absf(q.x)
		var nor := n[i] * Vector3(s, 1, 1)
		var v := Vector3.ZERO
		# Grundform: Glieder dicker, Brustkorb breiter und tiefer, Taille bleibt schmal
		if q.x > 0.19 and q.y > 1.3:
			var achse := Vector3(q.x, 1.45, -0.07)
			var d := 0.0
			if q.x < 0.46:
				d = lerpf(0.16, 0.26, _stufe(0.19, 0.30, q.x)) * lerpf(1.0, 0.6, _stufe(0.38, 0.46, q.x))
			elif q.x < 0.70:
				d = lerpf(0.16, 0.30, _stufe(0.46, 0.52, q.x)) * lerpf(1.0, 0.5, _stufe(0.56, 0.70, q.x))
			else:
				d = 0.15
			v += (q - achse) * Vector3(0, d, d)
		elif q.y > 1.0:
			var br := _stufe(1.08, 1.32, q.y) * _stufe(1.62, 1.50, q.y)
			v += Vector3(q.x * 0.13 * br, 0, (q.z + 0.01) * 0.17 * br)
			v += Vector3(q.x, 0, q.z + 0.02) * 0.05 * _stufe(1.32, 1.08, q.y)
		if q.y < 1.02:
			var d := 0.0
			if q.y > 0.53:
				d = 0.15 * _stufe(1.02, 0.84, q.y) * lerpf(1.0, 0.6, _stufe(0.66, 0.53, q.y))
			else:
				d = lerpf(0.09, 0.17, _stufe(0.53, 0.42, q.y)) * lerpf(1.0, 0.4, _stufe(0.30, 0.12, q.y))
			v += (q - Vector3(0.114, q.y, -0.045)) * d
		for m in MUSKELN:
			var e: Vector3 = (q - m[0]) / m[1]
			var l := e.length_squared()
			if l < 1.0:
				v += nor * m[2] * (1.0 - l) * (1.0 - l * 0.35)
		if absf(p[i].x) < 0.012:
			v.x = 0.0
		aus[i] = p[i] + v * Vector3(s, 1, 1) * kraft * menge
	return aus


## Neue Normalen (verschweisst), Ruhelage zum Schneiden der Kleidung, Furchen zwischen den Muskeln als Farbe.
func _fertig(a: Array, alt: PackedVector3Array, neu: PackedVector3Array) -> Array:
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var nr := {}
	var zu := PackedInt32Array()
	for p in alt:
		var k := Vector3i((p * 20000.0).round())
		zu.append(nr.get_or_add(k, nr.size()))
	var nach := []
	nach.resize(nr.size())
	var ort := PackedVector3Array()
	ort.resize(nr.size())
	var summe := PackedVector3Array()
	summe.resize(nr.size())
	for i in alt.size():
		ort[zu[i]] = neu[i]
	for k in nr.size():
		nach[k] = {}
	for i in range(0, idx.size(), 3):
		var x := zu[idx[i]]
		var y := zu[idx[i + 1]]
		var z := zu[idx[i + 2]]
		var g := (ort[z] - ort[x]).cross(ort[y] - ort[x])
		for e in [[x, y, z], [y, z, x], [z, x, y]]:
			summe[e[0]] += g
			nach[e[0]][e[1]] = true
			nach[e[0]][e[2]] = true
	# Furche: liegt der Punkt tiefer als seine Nachbarn?
	var tief := PackedFloat32Array()
	tief.resize(nr.size())
	for k in nr.size():
		var m := Vector3.ZERO
		var l := 0.0
		for b: int in nach[k]:
			m += ort[b]
			l += ort[b].distance_to(ort[k])
		var c := maxf(1.0, nach[k].size())
		tief[k] = (m / c - ort[k]).dot(summe[k].normalized()) / maxf(l / c, 0.0001)
	for runde in 2:
		var w := tief.duplicate()
		for k in nr.size():
			var m := 0.0
			for b: int in nach[k]:
				m += tief[b]
			w[k] = lerpf(tief[k], m / maxf(1.0, nach[k].size()), 0.5)
		tief = w
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var r := PackedFloat32Array()
	for i in alt.size():
		n.append(summe[zu[i]].normalized())
		var t := clampf(0.5 + tief[zu[i]] * 2.2, 0.0, 1.0)
		c.append(Color(t, t, t, 1.0))
		r.append_array([alt[i].x, alt[i].y, alt[i].z])
	a[Mesh.ARRAY_VERTEX] = neu
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TANGENT] = null
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_CUSTOM0] = r
	return a
