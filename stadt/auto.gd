extends RefCounted
## Einfaches Auto aus Formen (Laenge in Z, vorn = +Z, Raeder am Boden bei y = 0).

const Netz := preload("res://bau/netz.gd")
const Material_ := preload("res://bau/material.gd")
const LACK := ["#a8322a", "#2f5f8f", "#d9d6cc", "#2b2d31", "#c79a34", "#4e7a5a", "#7d8790"]
const RADSTAND := 1.32      # halber Abstand der Achsen
const SPUR := 0.78
const RAD := 0.33

static var _karossen: Array = []
static var _rad: ArrayMesh


static func karosse(nr: int) -> ArrayMesh:
	if _karossen.is_empty():
		for f in LACK:
			_karossen.append(_baue(Color.html(f)))
	return _karossen[nr % _karossen.size()]


static func rad() -> ArrayMesh:
	if _rad == null:
		var n := Netz.new()
		n.klein = n
		var quer := Basis(Vector3.BACK, PI * 0.5)
		n.rolle(Vector3(0.11, 0, 0), RAD, RAD, 0.22, Color(0.07, 0.07, 0.08), Netz.GLATT, Netz.MATT, 12, quer)
		n.rolle(Vector3(0.125, 0, 0), 0.2, 0.2, 0.25, Color(0.6, 0.61, 0.63), Netz.GLATT, Netz.METALL, 10, quer)
		for i in 5:
			var w := TAU * i / 5.0
			n.kiste(Vector3(0, cos(w) * 0.11, sin(w) * 0.11), Vector3(0.27, 0.05, 0.05), Color(0.3, 0.3, 0.32), Netz.GLATT, Netz.MATT, 0.0)
		_rad = n.netz(Material_.welt)
	return _rad


## Seitenansicht (z, y) auf halbe Breite b ausziehen.
static func _zug(n: RefCounted, punkte: Array, b: float, farbe: Color, art: int) -> void:
	var p := PackedVector2Array()
	for q in punkte:
		p.append(Vector2(-q[0], q[1]))
	# profil() zieht in Z-Richtung: drehen, damit das Auto nach +Z schaut
	n.basis = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
	n.profil(p, -b, b, farbe, Netz.GLATT, art, true, true, true)
	n.basis = Transform3D()


static func _baue(farbe: Color) -> ArrayMesh:
	var n := Netz.new()
	n.klein = n
	var dunkel := Color(0.09, 0.09, 0.1)
	var glas := Color(0.13, 0.19, 0.24)
	# Unterteil mit Radausschnitten
	var unten: Array = [[-2.12, 0.42], [-2.16, 0.62], [-2.1, 0.86], [-1.5, 0.95], [1.0, 0.95], [1.75, 0.84], [2.08, 0.68], [2.14, 0.45], [2.05, 0.28]]
	for achse in [RADSTAND, -RADSTAND]:
		for i in 7:
			var w := PI * i / 6.0
			unten.append([achse + cos(w) * 0.41, 0.28 + sin(w) * 0.41])
	unten.append([-2.05, 0.28])
	_zug(n, unten, 0.88, farbe, Netz.LACK)
	n.kiste(Vector3(0, 0.36, 0), Vector3(1.5, 0.22, 3.7), dunkel, Netz.GLATT, Netz.MATT, 0.0)
	# Fensterband und Dach
	_zug(n, [[-1.62, 0.9], [-1.18, 1.36], [0.28, 1.36], [0.95, 0.9]], 0.74, glas, Netz.METALL)
	_zug(n, [[-1.24, 1.34], [-1.1, 1.43], [0.2, 1.43], [0.34, 1.34]], 0.77, farbe, Netz.LACK)
	for s in [-1.0, 1.0]:
		n.kiste(Vector3(s * 0.75, 1.13, -0.42), Vector3(0.05, 0.46, 0.09), farbe, Netz.GLATT, Netz.LACK, 0.0)
		n.kiste(Vector3(s * 0.9, 0.78, -0.1), Vector3(0.04, 0.04, 0.16), dunkel, Netz.GLATT, Netz.MATT, 0.0)
		n.kiste(Vector3(s * 0.96, 1.0, 0.72), Vector3(0.16, 0.13, 0.1), farbe, Netz.GLATT, Netz.LACK, 0.0)
		n.kiste(Vector3(s * 0.64, 0.68, 2.08), Vector3(0.34, 0.15, 0.12), Color(1.0, 0.96, 0.85), Netz.GLATT, Netz.LEUCHT, 0.0)
		n.kiste(Vector3(s * 0.66, 0.72, -2.13), Vector3(0.32, 0.14, 0.1), Color(0.75, 0.06, 0.05), Netz.GLATT, Netz.LACK, 0.0)
	n.kiste(Vector3(0, 0.44, 2.1), Vector3(1.5, 0.14, 0.14), dunkel, Netz.GLATT, Netz.MATT, 0.0)
	n.kiste(Vector3(0, 0.46, -2.14), Vector3(1.5, 0.16, 0.12), dunkel, Netz.GLATT, Netz.MATT, 0.0)
	n.kiste(Vector3(0, 0.58, -2.2), Vector3(0.46, 0.12, 0.06), Color(0.9, 0.9, 0.86), Netz.GLATT, Netz.MATT, 0.0)
	return n.netz(Material_.welt)
