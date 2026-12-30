extends RefCounted
## Ein Hochhaus im Stil der Innenstadt von Chicago. Die Fenster zeichnet der Shader
## auf die Wand (Aufgabe 2 macht daraus echte Tiefe).

const Netz := preload("res://bau/netz.gd")

# Stil: Fenstermuster (Index im Shader), Wandfarben, Textur, Stockwerke
const STILE := [
	# Chicagoer Schule: Ziegel und Terrakotta, breite Fenster
	{"muster": 0, "schicht": Netz.ZIEGEL, "farben": ["#9a5540", "#7d4636", "#b08262", "#c9b291"], "von": 8, "bis": 18},
	# Art deco: heller Kalkstein, schmale hohe Fenster, Stufen nach oben
	{"muster": 1, "schicht": Netz.PUTZ, "farben": ["#cdc3ad", "#b9ad97", "#d8cfbd", "#a89c88"], "von": 18, "bis": 42},
	# Schwarzer Stahl und dunkles Glas
	{"muster": 2, "schicht": Netz.GLATT, "farben": ["#25282c", "#33302c", "#1f2630"], "von": 22, "bis": 52},
	# Blaugruenes Glas
	{"muster": 3, "schicht": Netz.GLATT, "farben": ["#8fa6b4", "#7f9c9a", "#a4b2bc"], "von": 20, "bis": 55},
	# Heller Beton mit Fensterraster
	{"muster": 4, "schicht": Netz.PUTZ, "farben": ["#c2beb4", "#aaa79f", "#d5d0c4"], "von": 10, "bis": 28},
]
const STOCK := 3.8
const SOCKEL := 6.0     # hohes Erdgeschoss


## gasse: welche Wand zur Hintergasse zeigt (1 = +x, 3 = -x)
static func baue(n: RefCounted, x0: float, z0: float, x1: float, z1: float, rng: RandomNumberGenerator, gasse: int) -> void:
	var stil: Dictionary = STILE[rng.randi() % STILE.size()]
	var farbe := Color.html(stil.farben[rng.randi() % stil.farben.size()])
	var stockwerke := rng.randi_range(stil.von, stil.bis)
	var hoehe := SOCKEL + stockwerke * STOCK
	var dunkel := farbe.darkened(0.45)

	# Erdgeschoss mit grossen Scheiben (zur Gasse nur Mauer und Tueren), darueber ein Gurtgesims
	_quader(n, x0, 0.0, z0, x1, SOCKEL, z1, dunkel, Netz.BETON, 5, 0.0, SOCKEL, gasse)
	_rueckwand(n, x0 if gasse == 3 else x1, z0, z1, -1.0 if gasse == 3 else 1.0, Color.html(["#8a5443", "#74483c", "#93705a", "#817a72"][rng.randi() % 4]), rng)
	_gesims(n, x0, z0, x1, z1, SOCKEL, 0.5, 0.3, farbe.lightened(0.15))

	# Turm: ab einer gewissen Hoehe nach oben in Stufen schmaler
	var stufen: Array = [[0.0, hoehe]]
	if stockwerke > 22 and (stil.muster == 1 or rng.randf() < 0.45):
		var a := SOCKEL + roundf(stockwerke * rng.randf_range(0.4, 0.55)) * STOCK
		stufen = [[0.0, a], [rng.randf_range(3.0, 6.0), hoehe]]
		if stockwerke > 30 and rng.randf() < 0.6:
			var b := a + roundf((hoehe - a) / STOCK * 0.6) * STOCK
			stufen = [[0.0, a], [rng.randf_range(3.0, 5.0), b], [rng.randf_range(6.5, 9.0), hoehe]]
	var unten := SOCKEL
	var ein := 0.0
	for s in stufen:
		ein = minf(s[0], (minf(x1 - x0, z1 - z0) - 10.0) * 0.5)
		var oben: float = s[1]
		_quader(n, x0 + ein, unten, z0 + ein, x1 - ein, oben, z1 - ein, farbe, stil.schicht, stil.muster, SOCKEL, STOCK)
		_gesims(n, x0 + ein, z0 + ein, x1 - ein, z1 - ein, oben, 0.9, 0.35, farbe.lightened(0.1))
		unten = oben
	# Dach: ein, zwei Technikaufbauten
	var bx := x1 - x0 - 2.0 * ein
	var bz := z1 - z0 - 2.0 * ein
	for i in rng.randi_range(1, 2):
		var gr := Vector3(bx * rng.randf_range(0.2, 0.4), rng.randf_range(2.5, 5.0), bz * rng.randf_range(0.15, 0.3))
		var p := Vector3((x0 + x1) * 0.5 + rng.randf_range(-0.2, 0.2) * bx, hoehe + gr.y * 0.5, (z0 + z1) * 0.5 + (i - 0.5) * bz * 0.4)
		n.kiste(p, gr, Color(0.45, 0.45, 0.46), Netz.BLECH, Netz.MATT, 0.0, 0.0, true)


## Vier Waende (mit Fenstern) und das flache Dach.
static func _quader(n: RefCounted, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float,
		farbe: Color, schicht: int, muster: int, raster_y: float, stock: float, ohne := -1) -> void:
	var ecken := [Vector3(x0, 0, z1), Vector3(x1, 0, z1), Vector3(x1, 0, z0), Vector3(x0, 0, z0)]
	for i in 4:
		if i != ohne:
			n.fassade(ecken[i], ecken[(i + 1) % 4], y0, y1, farbe, schicht, muster, raster_y, stock)
	n.platte(Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(x0, y1, z0), Color(0.36, 0.35, 0.34), Netz.DACH)
	n.fest_kiste(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0))


## Erdgeschoss zur Gasse: schlichte Mauer mit Stahltueren und einem Rolltor.
static func _rueckwand(n: RefCounted, x: float, z0: float, z1: float, aus: float, farbe: Color, rng: RandomNumberGenerator) -> void:
	_wand(n, x, z0, z1, 0.0, SOCKEL, aus, farbe, Netz.ZIEGEL)
	var z := z0 + rng.randf_range(2.0, 5.0)
	var tor := true
	while z < z1 - 5.0:
		var breit := 3.6 if tor else 1.1
		var hoch := 3.8 if tor else 2.3
		var ton := Color(0.42, 0.43, 0.44) if tor else Color(0.2, 0.24, 0.27)
		_wand(n, x + aus * 0.03, z, z + breit, 0.0, hoch, aus, ton, Netz.BLECH)
		z += breit + rng.randf_range(4.0, 9.0)
		tor = not tor


## Senkrechte Flaeche quer zu X; aus = Richtung, in die sie zeigt (+1 / -1).
static func _wand(n: RefCounted, x: float, z0: float, z1: float, y0: float, y1: float, aus: float, farbe: Color, schicht: int) -> void:
	var a := z1 if aus > 0.0 else z0
	var b := z0 if aus > 0.0 else z1
	n.platte(Vector3(x, y0, a), Vector3(x, y0, b), Vector3(x, y1, b), Vector3(x, y1, a), farbe, schicht)


static func _gesims(n: RefCounted, x0: float, z0: float, x1: float, z1: float, y: float, hoch: float, vor: float, farbe: Color) -> void:
	n.kiste(Vector3((x0 + x1) * 0.5, y, (z0 + z1) * 0.5), Vector3(x1 - x0 + 2.0 * vor, hoch, z1 - z0 + 2.0 * vor), farbe, Netz.BETON, Netz.MATT, 0.0)
