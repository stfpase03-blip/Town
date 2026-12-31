extends RefCounted
## Altstadt: krumme Gassen, Fachwerk, Markt mit Brunnen, Kirche, Rathaus, Stadtmauer mit Toren.
## Ein Netz aus Gassenlinien (XN x KN Felder) liegt ueber dem ganzen Viertel; die Knoten sind leicht
## verschoben. Jedes Feld ist ein Haeuserkranz um einen Hof und gehoert zu genau einer Zelle.
## Boden ueberall y = 0 (Pflaster).

const Netz := preload("res://bau/netz.gd")
const Plan := preload("res://stadt/plan.gd")
const Baum := preload("res://stadt/baum.gd")
const Moebel := preload("res://stadt/moebel.gd")
const Fluss := preload("res://stadt/fluss.gd")
const Haus := preload("res://stadt/althaus.gd")
const Hof := preload("res://stadt/althof.gd")
const Bauten := preload("res://stadt/altbauten.gd")

const RAND_MAUER := 12.0            # von der Aussenkante bis zur ersten Gassenlinie
const JE_ZELLE := 3                 # Felder je Zelle und Richtung
const TIEF := 8.5
const PFLASTER := Color(0.6, 0.56, 0.5)
const RINNE := Color(0.38, 0.35, 0.32)
const STEIN := Color(0.64, 0.59, 0.51)
# besondere Felder (Spalte, Reihe)
const MARKT := [Vector2i(3, 8), Vector2i(3, 9)]
const KIRCHE := [Vector2i(2, 8), Vector2i(2, 9)]
const RATHAUS := Vector2i(3, 7)
const PLAETZE := [Vector2i(1, 4), Vector2i(4, 2), Vector2i(1, 12), Vector2i(4, 12)]
const NORDTOR := Plan.KASKADE_X + Plan.K_ACHSE     # Tor zum Reichenviertel (stadt/kaskade.gd)
const WESTTOR := -62.0        # Tor zum Strand (stadt/kueste.gd), z in der Welt
const SUEDTOR := Plan.KOLOSS.x + 12.0      # Tor zum Blockbau (stadt/koloss.gd), x in der Welt
const TORE := [3, 9, 12]            # Gassenlinien mit Stadttor an der Oststrasse


static func _r() -> Rect2i:
	return Plan.VIERTEL.altstadt


static func west() -> float:
	return _r().position.x * Plan.RASTER - Plan.BLOCK * 0.5 - Plan.STRASSE


static func ost() -> float:
	return (_r().end.x - 1) * Plan.RASTER + Plan.BLOCK * 0.5


static func nord() -> float:
	return _r().position.y * Plan.RASTER - Plan.BLOCK * 0.5 - Plan.STRASSE


static func sued() -> float:
	return (_r().end.y - 1) * Plan.RASTER + Plan.BLOCK * 0.5 + Plan.STRASSE


static func xn() -> int:
	return _r().size.x * JE_ZELLE


static func kn() -> int:
	return _r().size.y * JE_ZELLE


## Gassenlinie k in Z-Richtung: jede dritte liegt genau in der Mitte einer Querstrasse der Stadt.
static func linie_z(k: int) -> float:
	return nord() + Plan.STRASSE * 0.5 + k * Plan.RASTER / JE_ZELLE


static func knoten(i: int, k: int) -> Vector2:
	var x0 := west() + RAND_MAUER
	var p := Vector2(lerpf(x0, ost(), float(i) / xn()), linie_z(k))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(i, k)) + 77
	var am_platz := i >= 2 and i <= 4 and k >= 7 and k <= 10
	if not am_platz:
		if i > 0 and i < xn():
			p.x += rng.randf_range(-4.5, 4.5)
		if k > 0 and k < kn() and i < xn() and not (i == xn() - 1 and k % 3 == 0):
			p.y += rng.randf_range(-4.5, 4.5)
	return p


## halbe Breite der Gasse auf einer Linie
static func _halb_z(k: int) -> float:
	return 4.5 if k % 3 == 0 else 2.6 + 0.35 * (k * 7 % 3)


static func _halb_x(i: int) -> float:
	return 0.0 if i == xn() else (2.5 if i == 0 else 2.7 + 0.4 * (i * 5 % 3))


## Ecken eines Feldes hinter den Gassen: Suedwest, Suedost, Nordost, Nordwest.
static func feld(i: int, k: int) -> Array[Vector2]:
	var e := [knoten(i, k + 1), knoten(i + 1, k + 1), knoten(i + 1, k), knoten(i, k)]
	var weit := [_halb_z(k + 1), _halb_x(i + 1), _halb_z(k), _halb_x(i)]
	var von: Array[Vector2] = []
	var weg: Array[Vector2] = []
	for s in 4:
		var d: Vector2 = (e[(s + 1) % 4] - e[s]).normalized()
		von.append(e[s] - Vector2(-d.y, d.x) * float(weit[s]))
		weg.append(d)
	var aus: Array[Vector2] = []
	for s in 4:
		var vor := (s + 3) % 4
		aus.append(Geometry2D.line_intersects_line(von[vor], weg[vor], von[s], weg[s]))
	return aus


static func setze(n: RefCounted, t: Transform3D) -> void:
	n.basis = t
	n.klein.basis = t


## Lage mit x = von a nach b, z = nach aussen (zur Gasse).
static func lage(a: Vector2, d: Vector2) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, atan2(-d.y, d.x)), Vector3(a.x, 0, a.y))


static func baue(n: RefCounted, zelle: Vector2i, m: Vector3, rng: RandomNumberGenerator) -> void:
	var h := Plan.BLOCK * 0.5
	var x0 := m.x - h - Plan.STRASSE
	var x1 := m.x + h
	var z0 := m.z - h - Plan.STRASSE
	var z1 := m.z + h
	if zelle.y == _r().end.y - 1:
		z1 += Plan.STRASSE
	n.platte(Vector3(x0, 0, z1), Vector3(x1, 0, z1), Vector3(x1, 0, z0), Vector3(x0, 0, z0), PFLASTER, Netz.STEINE)
	var ci := (zelle.x - _r().position.x) * JE_ZELLE
	var ck := (zelle.y - _r().position.y) * JE_ZELLE
	for a in JE_ZELLE:
		for b in JE_ZELLE:
			var f := Vector2i(ci + a, ck + b)
			var r := RandomNumberGenerator.new()
			r.seed = hash(f) + 1234
			n.klein.schnitt()
			_rinnen(n, f)
			if f == RATHAUS:
				_kranz(n, f, r, true)
			elif f in PLAETZE:
				Bauten.platz(n, feld(f.x, f.y), r)
			elif not (f in MARKT or f in KIRCHE):
				_kranz(n, f, r, false)
			setze(n, Transform3D())
	n.klein.schnitt()
	# Markt und Kirche gehoeren ganz zu der Zelle mit dem unteren Feld
	if _in(MARKT[1], ci, ck):
		var p := (knoten(MARKT[0].x, MARKT[0].y) + knoten(MARKT[1].x + 1, MARKT[1].y + 1)) * 0.5
		Bauten.markt(n, Vector3(p.x, 0, p.y), rng)
	if _in(KIRCHE[1], ci, ck):
		var p := (knoten(KIRCHE[0].x, KIRCHE[0].y) + knoten(KIRCHE[1].x + 1, KIRCHE[1].y + 1)) * 0.5
		setze(n, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(p.x + 13.0, 0, p.y)))
		Bauten.kirche(n, rng)
	setze(n, Transform3D())
	n.klein.schnitt()
	_mauern(n, zelle, Vector2(x0, z0), Vector2(x1, z1), rng)
	if zelle.x == _r().end.x - 1:
		for k: int in TORE:
			if k >= ck and k < ck + JE_ZELLE:
				setze(n, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(ost() - 1.0, 0, linie_z(k))))
				n.klein.schnitt()
				Bauten.tor(n)
	setze(n, Transform3D())
	n.klein.teilen()


static func _in(f: Vector2i, ci: int, ck: int) -> bool:
	return f.x >= ci and f.x < ci + JE_ZELLE and f.y >= ck and f.y < ck + JE_ZELLE


## Dunkle Regenrinne in der Mitte der Gassen (obere und linke Kante des Feldes).
static func _rinnen(n: RefCounted, f: Vector2i) -> void:
	var strecken := [[knoten(f.x, f.y), knoten(f.x + 1, f.y)], [knoten(f.x, f.y), knoten(f.x, f.y + 1)]]
	if f.y == kn() - 1:
		strecken.append([knoten(f.x, f.y + 1), knoten(f.x + 1, f.y + 1)])
	for i in strecken.size():
		if f in MARKT or f in KIRCHE:
			continue
		var a: Vector2 = strecken[i][0]
		var b: Vector2 = strecken[i][1]
		var d := (b - a).normalized()
		var q := Vector2(-d.y, d.x) * 0.22
		a += d * 0.3
		b -= d * 0.3
		var y := 0.03
		n.platte(Vector3(a.x + q.x, y, a.y + q.y), Vector3(b.x + q.x, y, b.y + q.y), Vector3(b.x - q.x, y, b.y - q.y), Vector3(a.x - q.x, y, a.y - q.y), RINNE, Netz.STEINE)


## Haeuser rund um einen Hof. Jede Seite faengt mit einem Eckhaus an und hoert vor dem naechsten auf.
static func _kranz(n: RefCounted, f: Vector2i, rng: RandomNumberGenerator, rathaus: bool) -> void:
	var e := feld(f.x, f.y)
	var durchgang := 1 + rng.randi() % 3
	var alt_farbe := -1
	for s in 4:
		var a := e[s]
		var b := e[(s + 1) % 4]
		var d := (b - a).normalized()
		var lang := a.distance_to(b) - TIEF + 0.3
		var t := lage(a, d)
		if rathaus and s == 0:
			setze(n, t)
			Bauten.rathaus(n, lang)
			continue
		var x := 0.0
		var nr := 0
		var haupt := (s == 0 and (f.y + 1) % 3 == 0) or (s == 2 and f.y % 3 == 0) or (s == 1 and f.x == xn() - 1) \
				or Vector2i(f.x, f.y) in [Vector2i(3, 10), Vector2i(4, 8), Vector2i(4, 9), Vector2i(2, 7), Vector2i(2, 10)]
		if s == durchgang:
			lang -= 2.6
		while x < lang - 1.0:
			var rest := lang - x
			var w := rng.randf_range(6.2, 9.4)
			if rest < 12.4:
				w = rest if rest < 9.6 else rest * 0.5
			if s == durchgang and nr == 0:
				# sonst endet der Durchgang vor der Wand des Nachbarhauses
				w = maxf(w, minf(TIEF + 1.5, lang - 5.0))
			# Durchgang zum Hof hinter dem ersten Haus
			if s == durchgang and nr == 1:
				setze(n, t * Transform3D(Basis(), Vector3(x, 0, 0)))
				Haus.durchgang(n, 2.6, TIEF, rng)
				x += 2.6
				lang += 2.6
			var farbe := rng.randi() % Haus.FARBEN.size()
			if farbe == alt_farbe:
				farbe = (farbe + 3) % Haus.FARBEN.size()
			alt_farbe = farbe
			setze(n, t * Transform3D(Basis(), Vector3(x, 0, -rng.randf_range(0.0, 0.3) if nr > 0 else 0.0)))
			Haus.baue(n, w, TIEF, Color.html(Haus.FARBEN[farbe]), nr == 0, haupt, rng, clampf(TIEF + 1.5 - x, 0.0, w))
			x += w
			nr += 1
		# quer ueber die schmale Gasse: Waesche, Wimpel oder ein Brueckenhaus (nur Ost- und Suedseite, sonst doppelt)
		setze(n, t)
		var gasse := (_halb_x(f.x + 1) if s == 1 else _halb_z(f.y + 1)) * 2.0
		if (s == 1 and f.x < xn() - 1 or s == 0 and f.y < kn() - 1) and gasse < 8.0 and not _frei(f, s):
			if rng.randf() < 0.35:
				Haus.brueckenhaus(n, lang * rng.randf_range(0.35, 0.65), gasse, rng)
			else:
				Haus.leine(n, lang * 0.3, gasse, rng, rng.randf() < 0.6)
				Haus.leine(n, lang * 0.75, gasse, rng, rng.randf() < 0.6)
	setze(n, Transform3D())
	Hof.hof(n, innen(e, 11.0 if rathaus else TIEF), rng)


## Liegt gegenueber ein Platz? Dann haengt dort nichts herueber.
static func _frei(f: Vector2i, s: int) -> bool:
	var g := f + (Vector2i(1, 0) if s == 1 else Vector2i(0, 1))
	return g in MARKT or g in KIRCHE or g in PLAETZE


## Die vier Ecken zwischen den Rueckseiten der Haeuser.
## vorn: so tief ist das Haus an der ersten Seite (Rathaus).
static func innen(e: Array[Vector2], vorn := TIEF) -> Array[Vector2]:
	var aus: Array[Vector2] = []
	for s in 4:
		var d := (e[(s + 1) % 4] - e[s]).normalized()
		var v := (e[s] - e[(s + 3) % 4]).normalized()
		aus.append(Geometry2D.line_intersects_line(e[s] - Vector2(-d.y, d.x) * (vorn if s == 0 else TIEF), d, e[s] - Vector2(-v.y, v.x) * (vorn if s == 1 else TIEF), v))
	return aus


# ---------------------------------------------------------------- Stadtmauer

static func _mauern(n: RefCounted, zelle: Vector2i, a: Vector2, b: Vector2, rng: RandomNumberGenerator) -> void:
	var r := _r()
	if zelle.x == r.position.x:
		# Westmauer: x laeuft nach Norden, z zeigt in die Stadt (nach Osten)
		setze(n, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(a.x, 0, b.y)))
		if zelle.y == 0:
			# Tor zum Fischerstrand
			Bauten.mauer(n, b.y - WESTTOR - 5.0)
			setze(n, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(a.x + 0.1, 0, WESTTOR)))
			Bauten.tor(n)
			setze(n, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(a.x, 0, WESTTOR - 5.0)))
			Bauten.mauer(n, WESTTOR - 5.0 - a.y)
		else:
			Bauten.mauer(n, b.y - a.y)
		setze(n, Transform3D())
		Fluss._treppe(n, a.x + 3.0, a.x + 5.0, a.y + 50.0, Bauten.MAUER_HOCH, 0.0, 2.0, 0.0)
		Bauten.rundturm(n, Vector3(a.x + 2.0, 0, a.y + (4.0 if zelle.y == r.position.y else 0.0)))
		if zelle.y == r.end.y - 1:
			Bauten.rundturm(n, Vector3(a.x + 2.0, 0, b.y - 4.0))
		# gruener Streifen an der Mauer
		var z := a.y + 16.0
		while z < b.y - 8.0:
			if absf(z - a.y - 55.0) > 10.0 and absf(z - WESTTOR) > 9.0:
				Baum.pflanze(n, Vector3(a.x + 6.6, 0, z), rng.randf_range(5.0, 7.5), rng)
				_bank(n, a.x + 5.2, z + 5.0)
			z += 13.0
	for ende in 2:
		if zelle.y != (r.position.y if ende == 0 else r.end.y - 1):
			continue
		var lang := b.x - a.x
		var am_ost := zelle.x == r.end.x - 1
		if am_ost:
			lang -= 5.0
		if ende == 0:
			var ab := a.x
			if NORDTOR > a.x and NORDTOR < b.x:
				setze(n, Transform3D(Basis(), Vector3(a.x, 0, a.y)))
				Bauten.mauer(n, NORDTOR - 5.0 - a.x)
				setze(n, Transform3D(Basis(Vector3.UP, PI), Vector3(NORDTOR, 0, a.y + 0.1)))
				Bauten.tor(n)
				ab = NORDTOR + 5.0
				lang = a.x + lang - ab
			setze(n, Transform3D(Basis(), Vector3(ab, 0, a.y)))
		else:
			setze(n, Transform3D(Basis(Vector3.UP, PI), Vector3(a.x + lang, 0, b.y)))
			if SUEDTOR > a.x and SUEDTOR < b.x:
				# Luecke mit Tor
				Bauten.mauer(n, a.x + lang - SUEDTOR - 5.0)
				setze(n, Transform3D(Basis(), Vector3(SUEDTOR, 0, b.y - 0.1)))
				Bauten.tor(n)
				lang = SUEDTOR - 5.0 - a.x
				setze(n, Transform3D(Basis(Vector3.UP, PI), Vector3(a.x + lang, 0, b.y)))
		Bauten.mauer(n, lang)
		setze(n, Transform3D())
		if am_ost:
			Bauten.rundturm(n, Vector3(b.x - 5.0, 0, a.y + 3.5 if ende == 0 else b.y - 3.5))


static func _bank(n: RefCounted, x: float, z: float) -> void:
	setze(n, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, -0.15, z)))
	Moebel.bank(n, 0.0, 0.0)
	setze(n, Transform3D())
