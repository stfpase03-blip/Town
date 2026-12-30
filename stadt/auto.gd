extends RefCounted
## Autos aus Formen (Laenge in Z, vorn = +Z, Raeder am Boden bei y = 0).

const Netz := preload("res://bau/netz.gd")
const Material_ := preload("res://bau/material.gd")
const LACK := ["#a8322a", "#2f5f8f", "#d9d6cc", "#2b2d31", "#c79a34", "#4e7a5a", "#7d8790"]
const RADSTAND := 1.32      # halber Abstand der Achsen
const SPUR := 0.78
const RAD := 0.33
# halbe Laenge, Hoehe des Dachs, halbe Breite, Hoehe der Rueckleuchten
const ARTEN := {
	"limousine": {"lang": 2.2, "hoch": 1.43, "breit": 0.9, "licht": 0.72},
	"kombi": {"lang": 2.2, "hoch": 1.47, "breit": 0.9, "licht": 0.72},
	"gelaende": {"lang": 2.2, "hoch": 1.72, "breit": 0.9, "licht": 0.86},
	"pritsche": {"lang": 2.3, "hoch": 1.62, "breit": 0.9, "licht": 0.8},
	"lieferwagen": {"lang": 2.45, "hoch": 2.1, "breit": 0.92, "licht": 0.95},
	"taxi": {"lang": 2.2, "hoch": 1.43, "breit": 0.9, "licht": 0.72},
}
const DUNKEL := Color(0.09, 0.09, 0.1)
const GLAS := Color(0.13, 0.19, 0.24)

static var _karossen := {}
static var _rad: ArrayMesh


static func karosse(nr: int) -> ArrayMesh:
	return modell("limousine", nr)


static func modell(art: String, nr: int) -> ArrayMesh:
	var f: String = "#e8b21c" if art == "taxi" else LACK[nr % LACK.size()]
	if not _karossen.has(art + f):
		_karossen[art + f] = _baue(Color.html(f), art)
	return _karossen[art + f]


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


static func _k(n: RefCounted, ort: Vector3, gr: Vector3, farbe: Color, art := Netz.MATT) -> void:
	n.kiste(ort, gr, farbe, Netz.GLATT, art, 0.0)


static func _baue(farbe: Color, art: String) -> ArrayMesh:
	var n := Netz.new()
	n.klein = n
	var radlauf: Array = []
	for achse in [RADSTAND, -RADSTAND]:
		for i in 7:
			var w := PI * i / 6.0
			radlauf.append([achse + cos(w) * 0.41, 0.28 + sin(w) * 0.41])
	var vorn := 2.14            # Stossstangen
	var hinten := -2.16
	match art:
		"lieferwagen":
			_zug(n, [[-2.4, 0.4], [-2.42, 1.9], [-2.3, 2.1], [0.95, 2.1], [1.12, 2.0], [1.66, 1.18], [2.22, 1.02], [2.36, 0.8], [2.38, 0.45], [2.28, 0.28]] + radlauf + [[-2.3, 0.28]], 0.9, farbe, Netz.LACK)
			# Frontscheibe und Seitenfenster
			_zug(n, [[1.1, 1.93], [1.2, 1.97], [1.72, 1.22], [1.62, 1.2]], 0.79, GLAS, Netz.METALL)
			for s in [-1.0, 1.0]:
				_k(n, Vector3(s * 0.9, 1.5, 0.75), Vector3(0.05, 0.56, 0.75), GLAS, Netz.METALL)
				_k(n, Vector3(s * 0.905, 1.2, -0.9), Vector3(0.03, 0.04, 2.4), farbe.darkened(0.25))
				_k(n, Vector3(s * 0.36, 1.55, -2.42), Vector3(0.6, 0.55, 0.05), GLAS, Netz.METALL)
			vorn = 2.36
			hinten = -2.42
		"pritsche":
			_zug(n, [[-2.24, 0.45], [-2.26, 0.98], [-0.75, 0.98], [1.0, 0.98], [1.9, 0.9], [2.16, 0.76], [2.2, 0.45], [2.1, 0.28]] + radlauf + [[-2.15, 0.28]], 0.89, farbe, Netz.LACK)
			_zug(n, [[-0.72, 0.94], [-0.6, 1.52], [0.42, 1.52], [1.05, 0.94]], 0.76, GLAS, Netz.METALL)
			_zug(n, [[-0.68, 1.5], [-0.58, 1.62], [0.32, 1.62], [0.46, 1.5]], 0.79, farbe, Netz.LACK)
			# Ladeflaeche mit Bordwaenden
			_k(n, Vector3(0, 0.995, -1.5), Vector3(1.5, 0.03, 1.36), DUNKEL)
			for s in [-1.0, 1.0]:
				_k(n, Vector3(s * 0.82, 1.08, -1.5), Vector3(0.1, 0.22, 1.5), farbe, Netz.LACK)
				_k(n, Vector3(s * 0.77, 1.24, -0.12), Vector3(0.05, 0.6, 0.09), farbe, Netz.LACK)
			_k(n, Vector3(0, 1.08, -2.2), Vector3(1.74, 0.22, 0.1), farbe, Netz.LACK)
			_k(n, Vector3(0.2, 1.17, -1.35), Vector3(0.7, 0.34, 0.6), Color(0.5, 0.36, 0.2))
			vorn = 2.2
			hinten = -2.26
		_:
			_zug(n, [[-2.12, 0.42], [-2.16, 0.62], [-2.1, 0.86], [-1.5, 0.95], [1.0, 0.95], [1.75, 0.84], [2.08, 0.68], [2.14, 0.45], [2.05, 0.28]] + radlauf + [[-2.05, 0.28]], 0.88, farbe, Netz.LACK)
			if art in ["kombi", "gelaende"]:
				_zug(n, [[-2.02, 0.9], [-1.78, 1.4], [0.28, 1.4], [0.95, 0.9]], 0.74, GLAS, Netz.METALL)
				_zug(n, [[-1.86, 1.37], [-1.72, 1.47], [0.2, 1.47], [0.34, 1.37]], 0.77, farbe, Netz.LACK)
				for s in [-1.0, 1.0]:
					_k(n, Vector3(s * 0.75, 1.15, -1.28), Vector3(0.05, 0.48, 0.1), farbe, Netz.LACK)
					_k(n, Vector3(s * 0.62, 1.5, -0.75), Vector3(0.05, 0.05, 1.7), DUNKEL)
			else:
				_zug(n, [[-1.62, 0.9], [-1.18, 1.36], [0.28, 1.36], [0.95, 0.9]], 0.74, GLAS, Netz.METALL)
				_zug(n, [[-1.24, 1.34], [-1.1, 1.43], [0.2, 1.43], [0.34, 1.34]], 0.77, farbe, Netz.LACK)
			for s in [-1.0, 1.0]:
				_k(n, Vector3(s * 0.75, 1.13, -0.42), Vector3(0.05, 0.46, 0.09), farbe, Netz.LACK)
	_k(n, Vector3(0, 0.36, 0), Vector3(1.5, 0.22, 3.7), DUNKEL)
	var breit := 0.02 if art == "lieferwagen" else 0.0
	var y: float = {"lieferwagen": 0.95, "pritsche": 0.8}.get(art, 0.72)
	for s in [-1.0, 1.0]:
		_k(n, Vector3(s * (0.9 + breit), 0.78, -0.1), Vector3(0.04, 0.04, 0.16), DUNKEL)
		_k(n, Vector3(s * (0.96 + breit), 1.2 if art == "lieferwagen" else 1.0, 1.25 if art == "lieferwagen" else 0.72), Vector3(0.16, 0.16, 0.1), farbe, Netz.LACK)
		_k(n, Vector3(s * 0.64, 0.68 if art != "lieferwagen" else 0.78, vorn - 0.06), Vector3(0.34, 0.15, 0.12), Color(1.0, 0.96, 0.85), Netz.LEUCHT)
		_k(n, Vector3(s * 0.68, y, hinten + 0.02), Vector3(0.28, 0.14, 0.1), Color(0.5, 0.04, 0.04), Netz.LACK)
	_k(n, Vector3(0, 0.44, vorn - 0.04), Vector3(1.5, 0.14, 0.14), DUNKEL)
	_k(n, Vector3(0, 0.46, hinten + 0.02), Vector3(1.5, 0.16, 0.12), DUNKEL)
	_k(n, Vector3(0, 0.6, hinten - 0.04), Vector3(0.46, 0.12, 0.06), Color(0.9, 0.9, 0.86))
	_k(n, Vector3(0, 0.6, vorn - 0.02), Vector3(0.8, 0.12, 0.1), DUNKEL)
	if art == "taxi":
		_k(n, Vector3(0, 1.52, -0.4), Vector3(0.62, 0.16, 0.24), Color(0.98, 0.95, 0.8), Netz.LEUCHT)
		for s in [-1.0, 1.0]:
			for i in 10:
				_k(n, Vector3(s * 0.885, 0.8 + (i % 2) * 0.07, -0.85 + i * 0.16), Vector3(0.03, 0.07, 0.16), DUNKEL)
	if art == "gelaende":
		for i in n.v.size():       # hoeher und bulliger
			if n.v[i].y > 0.3:
				n.v[i].y = 0.3 + (n.v[i].y - 0.3) * 1.21
	return n.netz(Material_.welt)
