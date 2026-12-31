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
	"sport": {"lang": 2.25, "hoch": 1.14, "breit": 0.95, "licht": 0.76},
	"luxus": {"lang": 2.6, "hoch": 1.5, "breit": 0.93, "licht": 0.8},
}
# eigene Farben: Sportwagen grell, Limousinen vornehm
const LACK_VON := {
	"sport": ["#e8c21a", "#d8241c", "#f07818", "#6ac62e", "#f2f2ee", "#1f6fd0", "#16171a"],
	"luxus": ["#121316", "#e9e6de", "#1c2742", "#5a1424", "#a8aeb4"],
}
const DUNKEL := Color(0.09, 0.09, 0.1)
const CHROM := Color(0.8, 0.81, 0.83)
const GLAS := Color(0.13, 0.19, 0.24)

static var _karossen := {}
static var _rad: ArrayMesh


static func karosse(nr: int) -> ArrayMesh:
	return modell("limousine", nr)


static func farbe(art: String, nr: int) -> String:
	if art == "taxi":
		return "#e8b21c"
	var l: Array = LACK_VON.get(art, LACK)
	return l[nr % l.size()]


static func modell(art: String, nr: int) -> ArrayMesh:
	var f := farbe(art, nr)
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
	_forme(n, n, n, farbe, art)
	return n.netz(Material_.welt)


## n = Karosserie, sv/sh = Stossfaenger vorn und hinten (koennen abfallen)
static func _forme(n: RefCounted, sv: RefCounted, sh: RefCounted, farbe: Color, art: String) -> void:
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
		"sport":
			# flacher Keil, Kabine weit vorn, Motor hinten, grosser Fluegel
			_zug(n, [[-2.18, 0.42], [-2.22, 0.74], [-2.05, 0.86], [-1.3, 0.88], [0.75, 0.8], [1.5, 0.68], [2.05, 0.5], [2.22, 0.36], [2.18, 0.2]] + radlauf + [[-2.1, 0.2]], 0.92, farbe, Netz.LACK)
			_zug(n, [[-1.55, 0.84], [-0.6, 1.09], [0.1, 1.09], [1.05, 0.72]], 0.7, GLAS, Netz.METALL)
			_zug(n, [[-1.5, 0.85], [-0.62, 1.07], [-0.5, 1.14], [0.02, 1.14], [0.14, 1.07]], 0.66, farbe, Netz.LACK)
			for s in [-1.0, 1.0]:
				_k(n, Vector3(s * 0.94, 0.62, -0.72), Vector3(0.05, 0.26, 0.5), DUNKEL)                      # Lufteinlass
				_k(n, Vector3(s * 0.9, 0.24, 0.0), Vector3(0.12, 0.1, 1.7), DUNKEL)                          # Schweller
				_k(n, Vector3(s * 0.62, 0.99, -1.95), Vector3(0.05, 0.28, 0.14), DUNKEL)
				_k(n, Vector3(s * 0.22, 0.42, -2.24), Vector3(0.16, 0.12, 0.08), Color(0.7, 0.7, 0.72), Netz.METALL)
				_k(n, Vector3(s * 0.34, 0.735, 1.18), Vector3(0.1, 0.02, 0.9), DUNKEL)
			_k(n, Vector3(0, 1.14, -2.0), Vector3(1.75, 0.04, 0.34), DUNKEL)
			_k(n, Vector3(0, 0.24, 2.2), Vector3(1.6, 0.05, 0.22), DUNKEL)
			vorn = 2.2
			hinten = -2.22
		"luxus":
			# lange, hohe Limousine mit Kuehlergrill aus Chrom
			_zug(n, [[-2.5, 0.42], [-2.54, 0.66], [-2.42, 0.94], [-1.6, 1.0], [1.0, 1.0], [2.2, 0.95], [2.5, 0.88], [2.54, 0.42], [2.46, 0.28]] + radlauf + [[-2.42, 0.28]], 0.91, farbe, Netz.LACK)
			_zug(n, [[-1.95, 0.95], [-1.5, 1.42], [0.25, 1.42], [0.95, 0.95]], 0.75, GLAS, Netz.METALL)
			_zug(n, [[-1.62, 1.38], [-1.42, 1.5], [0.18, 1.5], [0.32, 1.39]], 0.78, farbe, Netz.LACK)
			for s in [-1.0, 1.0]:
				_k(n, Vector3(s * 0.76, 1.2, -0.45), Vector3(0.05, 0.48, 0.1), farbe, Netz.LACK)
				_k(n, Vector3(s * 0.76, 1.2, -1.5), Vector3(0.05, 0.48, 0.5), farbe, Netz.LACK)
				_k(n, Vector3(s * 0.92, 0.98, -0.3), Vector3(0.03, 0.03, 3.9), CHROM, Netz.METALL)
				_k(n, Vector3(s * 0.92, 0.36, 0.0), Vector3(0.03, 0.05, 1.7), CHROM, Netz.METALL)
			_k(n, Vector3(0, 0.74, 2.52), Vector3(0.62, 0.5, 0.1), CHROM, Netz.METALL)
			for i in 5:
				_k(n, Vector3(-0.22 + i * 0.11, 0.74, 2.575), Vector3(0.035, 0.42, 0.02), DUNKEL)
			_k(n, Vector3(0, 1.03, 2.42), Vector3(0.04, 0.12, 0.08), CHROM, Netz.METALL)
			vorn = 2.56
			hinten = -2.52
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
	var y: float = {"lieferwagen": 0.95, "pritsche": 0.8, "luxus": 0.8, "sport": 0.76}.get(art, 0.72)
	var flach := art == "sport"
	for s in [-1.0, 1.0]:
		_k(n, Vector3(s * (0.9 + breit), 0.78, -0.1), Vector3(0.04, 0.04, 0.16), DUNKEL)
		_k(n, Vector3(s * (0.96 + breit), 1.2 if art == "lieferwagen" else (0.86 if flach else 1.0), 1.25 if art == "lieferwagen" else 0.72), Vector3(0.16, 0.16, 0.1), farbe, Netz.LACK)
		_k(n, Vector3(s * 0.64, 0.51 if flach else (0.68 if art != "lieferwagen" else 0.78), vorn - (0.16 if flach else 0.06)), Vector3(0.34, 0.07 if flach else 0.15, 0.12), Color(1.0, 0.96, 0.85), Netz.LEUCHT)
		_k(n, Vector3(s * 0.68, y, hinten + 0.02), Vector3(0.28, 0.14, 0.1), Color(0.5, 0.04, 0.04), Netz.LACK)
	_k(sv, Vector3(0, 0.33 if flach else 0.44, vorn - 0.04), Vector3(1.5, 0.14, 0.14), DUNKEL)
	_k(sh, Vector3(0, 0.46, hinten + 0.02), Vector3(1.5, 0.16, 0.12), DUNKEL)
	_k(sh, Vector3(0, 0.6, hinten - 0.04), Vector3(0.46, 0.12, 0.06), Color(0.9, 0.9, 0.86))
	if not art in ["sport", "luxus"]:
		_k(sv, Vector3(0, 0.6, vorn - 0.02), Vector3(0.8, 0.12, 0.1), DUNKEL)
	if art == "taxi":
		_k(n, Vector3(0, 1.52, -0.4), Vector3(0.62, 0.16, 0.24), Color(0.98, 0.95, 0.8), Netz.LEUCHT)
		for s in [-1.0, 1.0]:
			for i in 10:
				_k(n, Vector3(s * 0.885, 0.8 + (i % 2) * 0.07, -0.85 + i * 0.16), Vector3(0.03, 0.07, 0.16), DUNKEL)
	if art == "gelaende":
		for t in ([n] if n == sv else [n, sv, sh]):
			_hoeher(t)


static func _hoeher(n: RefCounted) -> void:
	for i in n.v.size():       # hoeher und bulliger
		if n.v[i].y > 0.3:
			n.v[i].y = 0.3 + (n.v[i].y - 0.3) * 1.21


## Geparktes Auto mit Raedern in die Stadt bauen (fest, laesst sich nicht werfen)
static func parke(n: RefCounted, p: Vector3, dreh: float, art: String, f: Color) -> void:
	var g := Netz.new()
	g.klein = g
	_forme(g, g, g, f, art)
	var quer := Basis(Vector3.BACK, PI * 0.5)
	for i in 4:
		var s := 1.0 if i % 2 else -1.0
		var m := Vector3(s * SPUR, RAD, RADSTAND if i < 2 else -RADSTAND)
		g.rolle(m + Vector3(0.11, 0, 0), RAD, RAD, 0.22, Color(0.07, 0.07, 0.08), Netz.GLATT, Netz.MATT, 12, quer)
		g.rolle(m + Vector3(0.125, 0, 0), 0.23, 0.23, 0.25, Color(0.62, 0.63, 0.66), Netz.GLATT, Netz.METALL, 8, quer)
	n.fuer_mittel().dazu(g, Transform3D(Basis(Vector3.UP, dreh), p))
	var a: Dictionary = ARTEN[art]
	var h: float = a.hoch
	n.fest_kiste(p + Vector3(0, 0.45, 0), Vector3(1.85, 0.9, a.lang * 2.0), dreh)
	n.fest_kiste(p + Basis(Vector3.UP, dreh) * Vector3(0, h * 0.5 + 0.2, -0.5), Vector3(1.5, h - 0.4, 1.9), dreh)


# ---------------------------------------------------------------- feine Teile fuer kaputte Autos

# Linie der Motorhaube (z, y), erster Punkt = Scharnier; Tuer: [Scharnier z, Ende z, Oberkante, Aussenseite x]
const HAUBE := {"pritsche": [[1.06, 0.98], [1.9, 0.9], [2.14, 0.77]], "": [[1.02, 0.95], [1.75, 0.84], [2.06, 0.69]],
	"sport": [[1.0, 0.765], [1.5, 0.68], [2.0, 0.52]], "luxus": [[1.02, 1.0], [2.2, 0.95], [2.46, 0.9]]}
const TUER := {"lieferwagen": [0.86, -0.02, 1.16, 0.9], "pritsche": [0.62, -0.42, 0.92, 0.89], "sport": [0.62, -0.42, 0.8, 0.92], "luxus": [0.62, -0.42, 0.95, 0.91], "": [0.62, -0.4, 0.9, 0.88]}
const LACKIERT := Color(1, 1, 1, 0.5)      # Alpha 0.5: shader/auto.gdshader setzt hier die Lackfarbe ein

static var _fein := {}


## Rechnet alle Autos fein unterteilt vor (im Nebenfaden beim Start): nur so lassen sie sich verbeulen.
static func rechne_fein() -> void:
	for art in ARTEN:
		var teile := {}
		for name in ["rumpf", "stossv", "stossh", "haube", "tuerl", "tuerr", "loch"]:
			var n := Netz.new()
			n.klein = n
			teile[name] = n
		_forme(teile.rumpf, teile.stossv, teile.stossh, LACKIERT, art)
		var hoeher: bool = art == "gelaende"
		if art != "lieferwagen":
			var h: Array = HAUBE.get(art, HAUBE[""])
			_blech(teile.haube, h, 0.78, 0.022, LACKIERT)
			_blech(teile.loch, h, 0.72, 0.008, Color(0.03, 0.03, 0.035))
		var t: Array = TUER.get(art, TUER[""])
		for s in [["tuerl", 1.0], ["tuerr", -1.0]]:
			var mz: float = (t[0] + t[1]) * 0.5
			_k(teile[s[0]], Vector3(s[1] * (t[3] + 0.015), (t[2] + 0.34) * 0.5, mz), Vector3(0.05, t[2] - 0.34, t[0] - t[1]), LACKIERT, Netz.LACK)
			_k(teile[s[0]], Vector3(s[1] * (t[3] + 0.045), t[2] - 0.14, t[1] + 0.13), Vector3(0.03, 0.04, 0.15), DUNKEL)
		if hoeher:
			for name in ["haube", "loch", "tuerl", "tuerr"]:
				_hoeher(teile[name])
		var aus := {}
		for name in teile:
			if not teile[name].leer():
				_unterteile(teile[name], 0.4 if name == "rumpf" else 0.5)
				aus[name] = teile[name]
		_fein[art] = aus


static func fein(art: String) -> Dictionary:
	return _fein.get(art, {})


## Gewoelbtes Blech ueber der Linie (z, y), etwas angehoben
static func _blech(n: RefCounted, linie: Array, b: float, hoch: float, farbe: Color) -> void:
	for i in linie.size() - 1:
		var p := Vector3(0, linie[i][1] + hoch, linie[i][0])
		var q := Vector3(0, linie[i + 1][1] + hoch, linie[i + 1][0])
		var x := Vector3(b, 0, 0)
		n.platte(p - x, q - x, q + x, p + x, farbe, Netz.GLATT, Netz.LACK)
		n.platte(p + x, q + x, q - x, p - x, Color(0.1, 0.1, 0.11), Netz.GLATT, Netz.MATT)       # Unterseite


## Teilt jede Kante, die laenger ist, in der Mitte (Nachbardreiecke teilen gleich: keine Risse).
static func _unterteile(n: RefCounted, laengste: float) -> void:
	var q := laengste * laengste
	for runde in 6:
		var neu := PackedInt32Array()
		var mitten := {}
		var geteilt := false
		for i in range(0, n.idx.size(), 3):
			var e := [n.idx[i], n.idx[i + 1], n.idx[i + 2]]
			var m := [-1, -1, -1]
			var zahl := 0
			for k in 3:
				var a: int = e[k]
				var b: int = e[(k + 1) % 3]
				if n.v[a].distance_squared_to(n.v[b]) > q:
					var s := Vector2i(mini(a, b), maxi(a, b))
					if not mitten.has(s):
						mitten[s] = n.v.size()
						n.v.append((n.v[a] + n.v[b]) * 0.5)
						n.n.append((n.n[a] + n.n[b]).normalized())
						n.c.append(n.c[a].lerp(n.c[b], 0.5))
						n.uv.append(n.uv[a])
						n.uv2.append(Vector2.ZERO)
					m[k] = mitten[s]
					zahl += 1
			if zahl == 0:
				neu.append_array(e)
				continue
			geteilt = true
			if zahl == 3:
				neu.append_array([e[0], m[0], m[2], m[0], e[1], m[1], m[2], m[1], e[2], m[0], m[1], m[2]])
				continue
			# so drehen, dass die erste Kante geteilt ist (und bei zweien die letzte nicht)
			for k in 3:
				if m[0] >= 0 and (zahl == 1 or m[2] < 0):
					break
				e = [e[1], e[2], e[0]]
				m = [m[1], m[2], m[0]]
			if zahl == 1:
				neu.append_array([e[0], m[0], e[2], m[0], e[1], e[2]])
			else:
				neu.append_array([m[0], e[1], m[1], e[0], m[0], m[1], e[0], m[1], e[2]])
		n.idx = neu
		if not geteilt:
			break
