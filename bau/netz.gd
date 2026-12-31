extends RefCounted
## Baukasten fuer runde, weiche Formen. Sammelt Dreiecke in Feldern (auch in Nebenfaeden nutzbar)
## und macht daraus am Ende EIN Netz mit EINEM Material.

# Oberflaechen (Schichten im Textur-Stapel)
enum { GLATT, PUTZ, ZIEGEL, BRETTER, DACH, BLECH, BETON, DIELEN, STOFF, ASPHALT, STEINE, GRAS, KIES, FELS }
# Arten
enum { MATT, GLAS, LEUCHT, METALL, WIEGT, LAMPE, LACK, FERN, NEON, BACH, AMPEL, FENSTER, FASSADE, LADEN }

const SCHEIBE := 9         # "Muster" einer Schaufensterscheibe in flaechen

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()   # nur Fassaden: (Meter vom linken Wandrand, Wandbreite)
var idx := PackedInt32Array()
var kisten: Array = []  # Kollision: [Mitte, Groesse, Drehung um Y]
var basis := Transform3D()
var klein: RefCounted       # Ziel fuer Kleinteile (nur in der Naehe sichtbar); leer = dieses Netz
var mittel: RefCounted      # Ziel fuer Gartenmoebel und Aehnliches: mit Schatten, aber nur bis etwa 90 m
var grob := false           # Kleinkram: weniger Seiten an runden Formen
var mit_lod := false
var duenn: Array = []    # Kollision fuer Schmales (Masten, Zaeune): haelt die Figur auf, nicht die Kamera
var dinge: Array = []    # Greifbares: [Art, Lage (Transform3D, Mitte), Farbe] -> stadt/dinge.gd
var huelle: Array = []   # Vorspruenge (Balkone, Feuerleitern): nur die kletternden Arme weichen ihnen aus
var balkone := PackedVector3Array()   # feste Balkone, Laubengaenge, Podeste: Dreiecke, je Zelle EIN Koerper
var daecher: Array = []  # schraege Daecher zum Draufstehen: je eine Liste von Eckpunkten
var plaetze: Array = []  # hier sitzt oder steht jemand: [Art, Lage] (Blick nach +z) -> tools/wege.gd
var tueren: Array = []   # Haustueren mit Treppenhaus dahinter -> kern/haeuser.gd (siehe stadt/siedlung.gd _haus)
var ampeln: Array = []   # Lampen, die umschalten: [Ort der Mitte, Blickrichtung] -> kern/verkehr.gd
var flaechen: Array = [] # Hauswaende mit gemalten Fenstern und Scheiben: [links unten, rechts unten, y0, y1, Farbe, Muster] -> kern/schaden.gd
var baeume: Array = []   # Kronen: [Ort, Groesse, Drehung, Sorte]
var schnitte: Array = [] # hier beginnt je ein neues Stueck: [Ecke, Index]
var teile: Array = []    # Kleinteile in Stuecken (je ein Netz), jedes verschwindet fuer sich in der Ferne
var schatten := PackedInt32Array()   # Dreiecke fuer den Schatten (leer = alle)
var fern: Array = []    # Sparstufen fuer die Ferne: [Fehler in m, Dreiecke, Dreiecke fuer den Schatten]
var _nr := 0          # zaehlt die Kisten (siehe kiste)


var fenster: Array = []   # obere Fenster [Seite, u, y, Breite, Hoehe] fuer die Innenraeume


func leer() -> bool:
	return idx.is_empty()


func _p(pos: Vector3, nor: Vector3, farbe: Color, schicht: int, art: int) -> int:
	v.append(basis * pos)
	n.append(basis.basis * nor)
	# gebackener Schatten: Waende und Kanten werden zum Boden hin dunkler, Unterseiten auch
	if art == MATT or art == LACK or art == METALL:
		var schatten := 1.0
		if nor.y < -0.6:
			schatten = 0.7
		elif nor.y < 0.7 and pos.y > -0.2 and pos.y < 0.9:
			schatten = lerpf(0.68, 1.0, clampf(pos.y / 0.9, 0.0, 1.0))
		farbe = Color(farbe.r * schatten, farbe.g * schatten, farbe.b * schatten, farbe.a)
	c.append(farbe)
	uv.append(Vector2(schicht, art))
	uv2.append(Vector2.ZERO)
	return v.size() - 1


## Ab hier beginnt ein neues Stueck (siehe teilen).
func schnitt() -> void:
	schnitte.append([v.size(), idx.size()])


## Zerlegt das Netz an den Schnitten in "teile".
func teilen() -> void:
	schnitt()
	var a := [0, 0]
	for b: Array in schnitte:
		if b[1] > a[1]:
			var t: RefCounted = get_script().new()
			t.v = v.slice(a[0], b[0])
			t.n = n.slice(a[0], b[0])
			t.c = c.slice(a[0], b[0])
			t.uv = uv.slice(a[0], b[0])
			t.uv2 = uv2.slice(a[0], b[0])
			t.idx = idx.slice(a[1], b[1])
			for i in t.idx.size():
				t.idx[i] -= a[0]
			teile.append(t)
		a = b


## Zerlegt das Netz in Felder (je_seite x je_seite) um "mitte": was hinter der Kamera oder fern liegt,
## muss dann nicht gezeichnet werden. Zusammenhaengende Formen bleiben zusammen.
func felder(mitte: Vector3, je_seite: int, seite: float) -> void:
	var liste: Array = []
	for i in je_seite * je_seite:
		liste.append(get_script().new())
	var von := 0              # erster Index und erste Ecke der laufenden Form
	var ecke := 0
	var hoch := -1
	var i := 0
	var zahl := idx.size()
	while i < zahl:
		hoch = maxi(hoch, maxi(idx[i], maxi(idx[i + 1], idx[i + 2])))
		i += 3
		if i >= zahl or mini(idx[i], mini(idx[i + 1], idx[i + 2])) > hoch:
			var p := (v[ecke] + v[hoch]) * 0.5 - mitte
			var x := clampi(int((p.x / seite + 0.5) * je_seite), 0, je_seite - 1)
			var z := clampi(int((p.z / seite + 0.5) * je_seite), 0, je_seite - 1)
			var t: RefCounted = liste[z * je_seite + x]
			var neu: int = t.v.size() - ecke
			t.v.append_array(v.slice(ecke, hoch + 1))
			t.n.append_array(n.slice(ecke, hoch + 1))
			t.c.append_array(c.slice(ecke, hoch + 1))
			t.uv.append_array(uv.slice(ecke, hoch + 1))
			t.uv2.append_array(uv2.slice(ecke, hoch + 1))
			for k in range(von, i):
				t.idx.append(idx[k] + neu)
			von = i
			ecke = hoch + 1
	for t in liste:
		if not t.idx.is_empty():
			teile.append(t)


## Merkt sich, welche Dreiecke Schatten werfen: Winziges (Fugen, Griffe) sieht man im Schatten nicht.
func schatten_waehlen(kleinstes: float) -> void:
	var q := kleinstes * kleinstes
	for i in range(0, idx.size(), 3):
		var a := v[idx[i]]
		var b := v[idx[i + 1]]
		var d := v[idx[i + 2]]
		if a.distance_squared_to(b) > q or b.distance_squared_to(d) > q or d.distance_squared_to(a) > q:
			schatten.append(idx[i])
			schatten.append(idx[i + 1])
			schatten.append(idx[i + 2])


## Sparstufen fuer die Ferne: gleiche Ecken, aber ohne Formen, die dort duenner als etwa ein Bildpunkt sind.
## Stufe = [Dicke in m, Fehler in m]: Godot schaltet um, sobald "Fehler" kleiner als ein Bildpunkt ist.
func fern_waehlen(stufen: Array) -> void:
	fern.clear()
	var listen: Array = []
	for s in stufen:
		listen.append([PackedInt32Array(), PackedInt32Array()])
	var von := 0
	var ecke := 0
	var hoch := -1
	var i := 0
	var zahl := idx.size()
	while i < zahl:
		hoch = maxi(hoch, maxi(idx[i], maxi(idx[i + 1], idx[i + 2])))
		i += 3
		if i < zahl and mini(idx[i], mini(idx[i + 1], idx[i + 2])) <= hoch:
			continue
		# Dicke der Form = mittlere Kante ihres Kastens (Mast: duenn, Tafel: nicht)
		var k := AABB(v[ecke], Vector3.ZERO)
		for e in range(ecke + 1, hoch + 1):
			k = k.expand(v[e])
		var g := k.size
		var dick := maxf(minf(g.x, g.y), minf(maxf(g.x, g.y), g.z))
		if hoch - ecke == 3:
			dick *= 2.0            # einzelne Platten gehoeren oft zu einer groesseren Flaeche
		var kasten := hoch - ecke == 23 and i - von == 36
		for s in stufen.size():
			var grenze: float = stufen[s][0]
			if dick < grenze:
				continue
			for d in range(von, i, 3):
				var a := v[idx[d]]
				var b := v[idx[d + 1]]
				var c_ := v[idx[d + 2]]
				var lang := maxf(a.distance_to(b), maxf(b.distance_to(c_), c_.distance_to(a)))
				# schmale Seiten einer Kiste
				if kasten and (b - a).cross(c_ - a).length() < lang * grenze * 0.8:
					continue
				for q in 3:
					listen[s][0].append(idx[d + q])
				if lang > 0.8:
					for q in 3:
						listen[s][1].append(idx[d + q])
		von = i
		ecke = hoch + 1
	var vorher := zahl
	for s in stufen.size():
		var l: PackedInt32Array = listen[s][0]
		if l.size() < vorher * 0.88 and l.size() > 0 and listen[s][1].size() > 0:
			fern.append([stufen[s][1], l, listen[s][1]])
			vorher = l.size()


func fuer_klein() -> RefCounted:
	return klein if klein != null else self


## Dreieck; dreht sich selbst so, dass es zur Normalen zeigt.
## Netz fuer Mittelgrosses. Koerper, Dinge und Baeume darin holt nimm_mittel() am Ende zurueck.
func fuer_mittel() -> RefCounted:
	if mittel == null:
		mittel = get_script().new()
		mittel.klein = klein if klein != null else self
	mittel.basis = basis
	return mittel


func nimm_mittel() -> void:
	if mittel == null:
		return
	for l in ["kisten", "duenn", "dinge", "huelle", "balkone", "daecher", "plaetze", "ampeln", "baeume", "tueren"]:
		get(l).append_array(mittel.get(l))
		mittel.get(l).clear()


func tri(a: int, b: int, d: int) -> void:
	var g := (v[b] - v[a]).cross(v[d] - v[a])
	if g.dot(n[a] + n[b] + n[d]) > 0.0:
		idx.append(a)
		idx.append(d)
		idx.append(b)
	else:
		idx.append(a)
		idx.append(b)
		idx.append(d)


func viereck(a: int, b: int, d: int, e: int) -> void:
	tri(a, b, d)
	tri(a, d, e)


## Ebenes Viereck aus 4 Ecken (im Gegenuhrzeigersinn von vorn gesehen).
func platte(a: Vector3, b: Vector3, d: Vector3, e: Vector3, farbe: Color, schicht := GLATT, art := MATT) -> void:
	var nor := (b - a).cross(d - a).normalized()
	if nor == Vector3.ZERO:
		nor = (d - a).cross(e - a).normalized()
	var i := _p(a, nor, farbe, schicht, art)
	_p(b, nor, farbe, schicht, art)
	_p(d, nor, farbe, schicht, art)
	_p(e, nor, farbe, schicht, art)
	viereck(i, i + 1, i + 2, i + 3)


## Fensterscheibe mit Raum dahinter (im Shader gerechnet). Ecken: unten links, unten rechts, oben rechts, oben links.
func fenster_platte(a: Vector3, b: Vector3, d: Vector3, e: Vector3, zufall: float) -> void:
	var nor := (b - a).cross(d - a).normalized()
	var breit := a.distance_to(b) / 32.0
	var hoch := int(round(b.distance_to(d) * 10.0))
	var i := _p(a, nor, Color(0, 0, breit, zufall), hoch, FENSTER)
	_p(b, nor, Color(1, 0, breit, zufall), hoch, FENSTER)
	_p(d, nor, Color(1, 1, breit, zufall), hoch, FENSTER)
	_p(e, nor, Color(0, 1, breit, zufall), hoch, FENSTER)
	viereck(i, i + 1, i + 2, i + 3)


## Hauswand von a nach b (am Boden, von aussen gesehen von links nach rechts) zwischen y0 und y1.
## Die Fenster malt der Shader. muster: Fensterart, raster_y/stock: wo die Stockwerke beginnen.
func fassade(a: Vector3, b: Vector3, y0: float, y1: float, farbe: Color, schicht: int, muster: int, raster_y: float, stock: float) -> void:
	var breit := a.distance_to(b)
	var f := Color(farbe.r, farbe.g, farbe.b, muster / 8.0)
	var i := v.size()
	platte(Vector3(a.x, y0, a.z), Vector3(b.x, y0, b.z), Vector3(b.x, y1, b.z), Vector3(a.x, y1, a.z), f, schicht, FASSADE)
	uv2[i] = Vector2(0, breit)
	uv2[i + 1] = Vector2(breit, breit)
	uv2[i + 2] = Vector2(breit, breit)
	uv2[i + 3] = Vector2(0, breit)
	flaechen.append([basis * Vector3(a.x, y0, a.z), basis * Vector3(b.x, y0, b.z), basis.origin.y + y0, basis.origin.y + y1, farbe, muster])


## Wie fassade (a = Ursprung, laengs x), aber unten mit Loechern [x0, x1, Oberkante] fuer Haustueren.
func fassade_offen(breit: float, y0: float, y1: float, farbe: Color, schicht: int, muster: int, raster_y: float, stock: float, loecher: Array) -> void:
	var f := Color(farbe.r, farbe.g, farbe.b, muster / 8.0)
	var hoch := y0
	for l: Array in loecher:
		hoch = maxf(hoch, l[2])
	var teile := [[0.0, breit, hoch, y1]]
	if hoch > y0 + 0.001:
		var ab := 0.0
		for l: Array in loecher:
			teile.append([ab, l[0], y0, hoch])
			ab = l[1]
		teile.append([ab, breit, y0, hoch])
	for t: Array in teile:
		var i := v.size()
		platte(Vector3(t[0], t[2], 0), Vector3(t[1], t[2], 0), Vector3(t[1], t[3], 0), Vector3(t[0], t[3], 0), f, schicht, FASSADE)
		for k in 4:
			uv2[i + k] = Vector2(t[1] if k in [1, 2] else t[0], breit)
	flaechen.append([basis * Vector3(0, y0, 0), basis * Vector3(breit, y0, 0), basis.origin.y + y0, basis.origin.y + y1, farbe, muster])


## Hier ist Glas, das springen kann (nur merken, nichts malen): alle Fenster, die nicht "fassade" malt.
func merke_scheibe(x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	var a := basis * Vector3(x0, y0, z)
	flaechen.append([a, basis * Vector3(x1, y0, z), a.y, (basis * Vector3(x0, y1, z)).y, Color.BLACK, SCHEIBE])


## Schaufenster parallel zur x-Achse bei Tiefe z (Wand-Koordinaten). Den Raum dahinter rechnet der Shader.
func scheibe(x0: float, x1: float, y0: float, y1: float, z: float, zufall: float) -> void:
	var i := v.size()
	platte(Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z), Color(y0 / 8.0, y1 / 8.0, clampf(basis.origin.y / 32.0, 0.0, 1.0), zufall), GLATT, LADEN)
	uv2[i] = Vector2(0, x1 - x0)
	uv2[i + 1] = Vector2(x1 - x0, x1 - x0)
	uv2[i + 2] = Vector2(x1 - x0, x1 - x0)
	uv2[i + 3] = Vector2(0, x1 - x0)
	merke_scheibe(x0, x1, y0, y1, z)


## Kiste mit abgerundeten Kanten (24 Ecken, weiche Normalen).
func kiste(mitte: Vector3, gr: Vector3, farbe: Color, schicht := GLATT, art := MATT, r := 0.06, dreh := 0.0, fest := false, kipp := Basis()) -> void:
	# jede Kiste ein paar Millimeter anders gross: so liegen nie zwei Flaechen
	# genau aufeinander (die wuerden um jedes Bild streiten = flimmern)
	_nr += 1
	gr += Vector3.ONE * (0.004 * (_nr % 11))
	var h := gr * 0.5
	r = minf(r, minf(h.x, minf(h.y, h.z)) * 0.9)
	var drehung := Basis(Vector3.UP, dreh) * kipp
	var start := v.size()
	# Rundungen nur, wo man sie sieht (sparen Dreiecke)
	if r <= 0.11 or maxf(gr.x, maxf(gr.y, gr.z)) < 0.9:
		# Sehr schmale Fasen sieht man nicht: schlichte Kiste (12 statt 44 Dreiecke)
		for achse in 3:
			for s0 in [-1.0, 1.0]:
				var nor := Vector3.ZERO
				nor[achse] = s0
				var u := (achse + 1) % 3
				var w := (achse + 2) % 3
				var k0 := v.size()
				for q in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]:
					var p := Vector3.ZERO
					p[achse] = s0 * h[achse]
					p[u] = q[0] * h[u]
					p[w] = q[1] * h[w]
					_p(mitte + drehung * p, drehung * nor, farbe, schicht, art)
				viereck(k0, k0 + 1, k0 + 2, k0 + 3)
		if fest:
			fest_kiste(mitte, gr, dreh)
		return
	for k in 8:
		var s := Vector3(1.0 if k & 1 else -1.0, 1.0 if k & 2 else -1.0, 1.0 if k & 4 else -1.0)
		var p := Vector3(s.x * h.x, s.y * (h.y - r), s.z * (h.z - r))
		_p(mitte + drehung * p, drehung * Vector3(s.x, 0, 0), farbe, schicht, art)
		p = Vector3(s.x * (h.x - r), s.y * h.y, s.z * (h.z - r))
		_p(mitte + drehung * p, drehung * Vector3(0, s.y, 0), farbe, schicht, art)
		p = Vector3(s.x * (h.x - r), s.y * (h.y - r), s.z * h.z)
		_p(mitte + drehung * p, drehung * Vector3(0, 0, s.z), farbe, schicht, art)
	# Flaechen
	for achse in 3:
		var u := (achse + 1) % 3
		var w := (achse + 2) % 3
		for seite in 2:
			var basisk := seite << achse
			var e0 := start + basisk * 3 + achse
			var e1 := start + (basisk | (1 << u)) * 3 + achse
			var e2 := start + (basisk | (1 << u) | (1 << w)) * 3 + achse
			var e3 := start + (basisk | (1 << w)) * 3 + achse
			viereck(e0, e1, e2, e3)
	# Kanten
	for achse in 3:
		var u := (achse + 1) % 3
		var w := (achse + 2) % 3
		for k in 4:
			var basisk := ((k & 1) << u) | ((k >> 1) << w)
			var k2 := basisk | (1 << achse)
			viereck(start + basisk * 3 + u, start + k2 * 3 + u, start + k2 * 3 + w, start + basisk * 3 + w)
	# Ecken
	for k in 8:
		tri(start + k * 3, start + k * 3 + 1, start + k * 3 + 2)
	if fest:
		fest_kiste(mitte, gr, dreh)


func fest_kiste(mitte: Vector3, gr: Vector3, dreh := 0.0) -> void:
	kisten.append([basis * mitte, gr, dreh + basis.basis.get_euler().y])


func fest_duenn(mitte: Vector3, gr: Vector3, dreh := 0.0) -> void:
	duenn.append([basis * mitte, gr, dreh + basis.basis.get_euler().y])


## Etwas zum Packen und Werfen (siehe stadt/dinge.gd). mitte = Mitte des Gegenstands.
func ding(art: String, mitte: Vector3, dreh := 0.0, farbe := Color.WHITE) -> void:
	dinge.append([art, basis * Transform3D(Basis(Vector3.UP, dreh), mitte), farbe])


## Hier haelt sich jemand auf: "sitzen", "verkauf", "kunde". Fuesse bei mitte, Blick nach +z (dreh).
func platz(art: String, mitte: Vector3, dreh := 0.0) -> void:
	plaetze.append([art, basis * Transform3D(Basis(Vector3.UP, dreh), mitte)])


func fest_huelle(mitte: Vector3, gr: Vector3) -> void:
	huelle.append([basis * mitte, gr, basis.basis.get_euler().y])


## Fester Teil eines Balkons (Boden, Bruestung, Seite): Kiste von (x0, y0, z0) bis (x1, y1, z1), Ebene 1.
## Es sind Tausende, darum Dreiecke in EINEM Koerper statt einzelner Kisten.
func fest_teil(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	var e: Array[Vector3] = []
	for x: float in [x0, x1]:
		for y: float in [y0, y1]:
			for z: float in [z0, z1]:
				e.append(basis * Vector3(x, y, z))
	for q: int in [0, 1, 3, 0, 3, 2, 4, 6, 7, 4, 7, 5, 0, 4, 5, 0, 5, 1, 2, 3, 7, 2, 7, 6, 0, 2, 6, 0, 6, 4, 1, 5, 7, 1, 7, 3]:
		balkone.append(e[q])


## Schraeges Vordach: gedrehte Platte
func fest_schraeg(mitte: Vector3, gr: Vector3, kipp: Basis) -> void:
	var e: Array = []
	for x: float in [-0.5, 0.5]:
		for y: float in [-0.5, 0.5]:
			for z: float in [-0.5, 0.5]:
				e.append(mitte + kipp * (gr * Vector3(x, y, z)))
	fest_dach(e)


func fest_dach(ecken: Array) -> void:
	var p := PackedVector3Array()
	for e: Vector3 in ecken:
		p.append(basis * e)
	daecher.append(p)


## Schraege begehbare Flaeche (Treppe): kipp dreht um die Querachse.
func fest_rampe(mitte: Vector3, gr: Vector3, kipp: float) -> void:
	kisten.append([basis * mitte, gr, basis.basis.get_euler().y, kipp])


## Rundsaeule / Kegelstumpf von unten nach oben (in der Richtung "achse").
func rolle(fuss: Vector3, r0: float, r1: float, hoehe: float, farbe: Color, schicht := GLATT, art := MATT, seiten := 10, achse := Basis(), deckel := true) -> void:
	# duenne Stangen brauchen keine vielen Seiten
	var dick := maxf(r0, r1)
	seiten = mini(seiten, 3 if dick < 0.035 else (5 if dick < 0.12 else (8 if dick < 0.4 else 12)))
	if grob:
		seiten = mini(seiten, 3 if dick < 0.035 else (4 if dick < 0.12 else (6 if dick < 0.4 else 9)))
	var start := v.size()
	var neig := (r0 - r1) / maxf(hoehe, 0.001)
	for i in seiten + 1:
		var a := TAU * i / seiten
		var dir := Vector3(cos(a), 0, sin(a))
		var nor := (achse * Vector3(dir.x, neig, dir.z)).normalized()
		_p(fuss + achse * (dir * r0), nor, farbe, schicht, art)
		_p(fuss + achse * (dir * r1 + Vector3.UP * hoehe), nor, farbe, schicht, art)
	for i in seiten:
		var k := start + i * 2
		viereck(k, k + 2, k + 3, k + 1)
	if not deckel:
		return
	for ende in 2:
		var r := r0 if ende == 0 else r1
		if r < 0.005:
			continue
		var y := 0.0 if ende == 0 else hoehe
		var nor := achse * (Vector3.DOWN if ende == 0 else Vector3.UP)
		var m := _p(fuss + achse * Vector3(0, y, 0), nor, farbe, schicht, art)
		for i in seiten + 1:
			var a := TAU * i / seiten
			_p(fuss + achse * Vector3(cos(a) * r, y, sin(a) * r), nor, farbe, schicht, art)
		for i in seiten:
			tri(m, m + 1 + i, m + 2 + i)


func kugel(mitte: Vector3, r: Vector3, farbe: Color, schicht := GLATT, art := MATT, seiten := 10, ringe := 6, unten := -1.0) -> void:
	var dick := maxf(r.x, maxf(r.y, r.z))
	seiten = mini(seiten, 5 if dick < 0.12 else (7 if dick < 0.35 else 12))
	ringe = mini(ringe, 3 if dick < 0.12 else (4 if dick < 0.35 else 7))
	if grob:
		seiten = mini(seiten, 6 if dick < 0.35 else 9)
		ringe = mini(ringe, 3 if dick < 0.35 else 5)
	var start := v.size()
	for j in ringe + 1:
		var t := lerpf(asin(unten), PI / 2.0, float(j) / ringe)
		for i in seiten + 1:
			var a := TAU * i / seiten
			var p := Vector3(cos(a) * cos(t), sin(t), sin(a) * cos(t))
			_p(mitte + p * r, (p / r).normalized(), farbe, schicht, art)
	for j in ringe:
		for i in seiten:
			var k := start + j * (seiten + 1) + i
			viereck(k, k + 1, k + seiten + 2, k + seiten + 1)


## Zieht ein Profil (Punkte in X/Y) entlang Z; weiche Normalen ueber das Profil, Stirnseiten zu.
func profil(punkte: PackedVector2Array, z0: float, z1: float, farbe: Color, schicht := GLATT, art := MATT, weich := true, stirn := true, zu := false) -> void:
	var m := punkte.size()
	var mitte := Vector2.ZERO
	for p in punkte:
		mitte += p / m
	var kanten := m if zu else m - 1
	var normalen: Array[Vector2] = []
	for i in kanten:
		var d := punkte[(i + 1) % m] - punkte[i]
		var nor := Vector2(d.y, -d.x).normalized()
		if nor.dot((punkte[i] + punkte[(i + 1) % m]) * 0.5 - mitte) < 0.0:
			nor = -nor
		normalen.append(nor)
	for i in kanten:
		var a := punkte[i]
		var b := punkte[(i + 1) % m]
		var na := normalen[i]
		var nb := normalen[i]
		if weich:
			if zu or i > 0:
				var vor := normalen[(i - 1 + kanten) % kanten]
				if vor.dot(na) > 0.5:
					na = (na + vor).normalized()
			if zu or i < kanten - 1:
				var nach := normalen[(i + 1) % kanten]
				if nach.dot(nb) > 0.5:
					nb = (nb + nach).normalized()
		var k := _p(Vector3(a.x, a.y, z0), Vector3(na.x, na.y, 0), farbe, schicht, art)
		_p(Vector3(b.x, b.y, z0), Vector3(nb.x, nb.y, 0), farbe, schicht, art)
		_p(Vector3(b.x, b.y, z1), Vector3(nb.x, nb.y, 0), farbe, schicht, art)
		_p(Vector3(a.x, a.y, z1), Vector3(na.x, na.y, 0), farbe, schicht, art)
		viereck(k, k + 1, k + 2, k + 3)
	if stirn:
		var tris := Geometry2D.triangulate_polygon(punkte)
		for ende in 2:
			var z := z0 if ende == 0 else z1
			var nor := Vector3(0, 0, signf(z - (z0 + z1) * 0.5))
			var s := v.size()
			for p in punkte:
				_p(Vector3(p.x, p.y, z), nor, farbe, schicht, art)
			for t in range(0, tris.size(), 3):
				tri(s + tris[t], s + tris[t + 1], s + tris[t + 2])


## Schlauch entlang von Punkten (Kabel, Gelaender, Rohre).
func schlauch(punkte: Array, r: float, farbe: Color, art := MATT, seiten := 5) -> void:
	for i in punkte.size() - 1:
		var a: Vector3 = punkte[i]
		var b: Vector3 = punkte[i + 1]
		var d := b - a
		var l := d.length()
		if l < 0.001:
			continue
		var y := d / l
		var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.FORWARD).normalized()
		rolle(a, r, r, l, farbe, GLATT, art, seiten, Basis(x, y, x.cross(y)), false)


func dazu(o: RefCounted, t: Transform3D) -> void:
	var s := v.size()
	var tt := basis * t
	for i in o.v.size():
		v.append(tt * o.v[i])
		n.append(tt.basis * o.n[i])
	c.append_array(o.c)
	uv.append_array(o.uv)
	uv2.append_array(o.uv2)
	for i in o.idx:
		idx.append(s + i)
	for k in o.kisten:
		kisten.append([tt * k[0], k[1], k[2] + tt.basis.get_euler().y])


func netz(material: Material) -> ArrayMesh:
	var m := ArrayMesh.new()
	if idx.is_empty():
		return m
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = idx
	if mit_lod and idx.size() > 6000:
		# Vereinfachte Stufen fuer die Ferne gleich mitberechnen
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, material)
		im.generate_lods(60.0, 25.0, [])
		return im.get_mesh()
	var stufen := {}
	var dunkel := {}           # Schatten brauchen genauso viele Stufen
	if not schatten.is_empty():
		for f in fern:
			if f[2].size() >= schatten.size():
				continue
			stufen[f[0]] = f[1]
			dunkel[f[0]] = f[2]
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], stufen)
	m.surface_set_material(0, material)
	if not schatten.is_empty():
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		b[Mesh.ARRAY_VERTEX] = v
		b[Mesh.ARRAY_INDEX] = schatten
		var s := ArrayMesh.new()
		s.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, [], dunkel)
		m.shadow_mesh = s
	return m
