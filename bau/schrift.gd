extends RefCounted
## Eigene Schildschrift aus Strichen: als echte Form auf das Schild gesetzt (Tiefe, Material, Licht).

const Netz := preload("res://bau/netz.gd")

# je Buchstabe Linienzuege im Raster 4 breit, 6 hoch
const Z := {
	"A": ["0 0 0 4 1 6 3 6 4 4 4 0", "0 2 4 2"], "B": ["0 0 0 6 3 6 4 5 4 4 3 3 0 3", "3 3 4 2 4 1 3 0 0 0"], "C": ["4 5 3 6 1 6 0 5 0 1 1 0 3 0 4 1"],
	"D": ["0 0 0 6 2 6 4 4 4 2 2 0 0 0"], "E": ["4 6 0 6 0 0 4 0", "0 3 3 3"], "F": ["4 6 0 6 0 0", "0 3 3 3"], "G": ["4 5 3 6 1 6 0 5 0 1 1 0 3 0 4 1 4 3 2 3"],
	"H": ["0 0 0 6", "4 0 4 6", "0 3 4 3"], "I": ["2 0 2 6", "1 0 3 0", "1 6 3 6"], "J": ["4 6 4 1 3 0 1 0 0 1"], "K": ["0 0 0 6", "4 6 0 2", "1 3 4 0"],
	"L": ["0 6 0 0 4 0"], "M": ["0 0 0 6 2 3 4 6 4 0"], "N": ["0 0 0 6 4 0 4 6"], "O": ["1 0 0 1 0 5 1 6 3 6 4 5 4 1 3 0 1 0"],
	"P": ["0 0 0 6 3 6 4 5 4 4 3 3 0 3"], "Q": ["1 0 0 1 0 5 1 6 3 6 4 5 4 1 3 0 1 0", "2 2 4 0"], "R": ["0 0 0 6 3 6 4 5 4 4 3 3 0 3", "2 3 4 0"],
	"S": ["4 5 3 6 1 6 0 5 0 4 1 3 3 3 4 2 4 1 3 0 1 0 0 1"], "T": ["0 6 4 6", "2 6 2 0"], "U": ["0 6 0 1 1 0 3 0 4 1 4 6"], "V": ["0 6 2 0 4 6"],
	"W": ["0 6 1 0 2 3 3 0 4 6"], "X": ["0 0 4 6", "0 6 4 0"], "Y": ["0 6 2 3 4 6", "2 3 2 0"], "Z": ["0 6 4 6 0 0 4 0"],
	"Ä": ["0 0 0 3 1 5 3 5 4 3 4 0", "0 2 4 2", "1 6 1.3 6", "2.7 6 3 6"], "Ö": ["1 0 0 1 0 4 1 5 3 5 4 4 4 1 3 0 1 0", "1 6 1.3 6", "2.7 6 3 6"],
	"Ü": ["0 4 0 1 1 0 3 0 4 1 4 4", "1 5.8 1 6.2", "3 5.8 3 6.2"],
	"0": ["1 0 0 1 0 5 1 6 3 6 4 5 4 1 3 0 1 0", "1 1 3 5"], "1": ["1 5 2 6 2 0", "1 0 3 0"], "2": ["0 5 1 6 3 6 4 5 4 4 0 0 4 0"],
	"3": ["0 6 4 6 2 3 3 3 4 2 4 1 3 0 0 0"], "4": ["3 0 3 6 0 2 4 2"], "5": ["4 6 0 6 0 3 3 3 4 2 4 1 3 0 0 0"], "6": ["3 6 1 5 0 3 0 1 1 0 3 0 4 1 4 2 3 3 0 3"],
	"7": ["0 6 4 6 1 0"], "8": ["1 3 0 4 0 5 1 6 3 6 4 5 4 4 3 3 1 3 0 2 0 1 1 0 3 0 4 1 4 2 3 3"], "9": ["1 0 3 1 4 3 4 5 3 6 1 6 0 5 0 4 1 3 4 3"],
	"-": ["1 3 3 3"], "–": ["0.5 3 3.5 3"], "·": ["1.8 3 2.2 3"], ",": ["2 0.5 1.6 -0.6"], ":": ["2 1 2 1.4", "2 3.8 2 4.2"], "?": ["0 5 1 6 3 6 4 5 4 4 2 2.6 2 1.8", "2 0 2 0.3"], ".": ["2 0 2 0.3"], "!": ["2 6 2 2", "2 0 2 0.3"], "&": ["4 0 1 4 1 5 2 6 3 5 0 2 0 1 1 0 2 0 4 2"], "'": ["2 6 2 5"],
}


static func breite(text: String, h: float) -> float:
	return text.length() * h * 0.82 - h * 0.16


## Zeichnet text mittig um p (lokal, Blick nach +Z). verblasst: Teile der Farbe fehlen.
static func schreibe(nz: RefCounted, p: Vector3, text: String, h: float, farbe: Color, art := Netz.LACK, tief := 0.02, verblasst := 0.0, r: RandomNumberGenerator = null) -> void:
	var e := h / 6.0
	var x0 := -breite(text, h) / 2.0
	var dick := h * 0.12
	text = text.to_upper()
	for i in text.length():
		var zeichen := text[i]
		if not Z.has(zeichen):
			continue
		var links := x0 + i * h * 0.82
		for zug in Z[zeichen]:
			var teile: PackedStringArray = (zug as String).split(" ", false)
			var pts: Array = []
			for k in range(0, teile.size() - 1, 2):
				pts.append(Vector3(links + float(teile[k]) * e, float(teile[k + 1]) * e - h / 2.0, 0) + p)
			for k in pts.size() - 1:
				var a: Vector3 = pts[k]
				var b: Vector3 = pts[k + 1]
				var f := farbe
				if verblasst > 0.0 and r != null:
					if r.randf() < verblasst * 0.3:
						continue
					f = farbe.darkened(r.randf() * verblasst * 0.6)
				var m := (a + b) / 2.0
				var w := atan2(b.y - a.y, b.x - a.x)
				nz.kiste(m, Vector3(a.distance_to(b) + dick, dick, tief), f, 0, art, 0.001, 0.0, false, Basis(Vector3.BACK, w))


## Schild in ein vorhandenes Netz zeichnen (viele Schilder = ein Zeichenaufruf).
static func male_tafel(nz: RefCounted, text: String, h: float, farbe: Color, leucht := false) -> void:
	var zeilen := text.split("\n")
	var breit := 0.0
	for z in zeilen:
		breit = maxf(breit, breite(z, h))
	var hoch := zeilen.size() * h * 1.4
	var hell := farbe.get_luminance() > 0.45
	var brett := Color(0.09, 0.08, 0.11) if leucht else (Color(0.2, 0.15, 0.12) if hell else Color(0.82, 0.77, 0.64))
	var rand := Color(0.45, 0.47, 0.5) if leucht else brett.darkened(0.35)
	var bw := breit + h * 0.8
	var bh := hoch + h * 0.3
	nz.kiste(Vector3(0, 0, -0.05), Vector3(bw, bh, 0.05), brett, Netz.GLATT if leucht else Netz.BRETTER, Netz.MATT, 0.001)
	for y in [-bh / 2, bh / 2]:
		nz.kiste(Vector3(0, y, -0.035), Vector3(bw + 0.06, maxf(0.03, h * 0.1), 0.08), rand, Netz.GLATT, Netz.METALL, 0.001)
	for x in [-bw / 2, bw / 2]:
		nz.kiste(Vector3(x, 0, -0.035), Vector3(maxf(0.03, h * 0.1), bh, 0.08), rand, Netz.GLATT, Netz.METALL, 0.001)
	for i in zeilen.size():
		var y := hoch / 2 - h * 0.7 - i * h * 1.4
		schreibe(nz, Vector3(0, y, -0.005), zeilen[i], h, farbe, Netz.NEON if leucht else Netz.MATT, 0.03)
