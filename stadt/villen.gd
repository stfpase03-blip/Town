extends RefCounted
## Das Reichenviertel am Huegel im Norden: Villen mit Pool und Blick auf die Stadt, Palmen, teure Autos.
## Gelaende in plan.gd (PROFILE_NORD): tief = Sueden (+z, zur Stadt), hoch = Norden (-z).
## Alles in Koordinaten der Zelle: x, z ab Mitte des Grundstuecks, y ueber der unteren Strasse der Zelle.
## Einfahrten kommen von den steigenden Strassen links und rechts, dort wo sie gerade so hoch sind wie der Platz.

const Plan := preload("res://stadt/plan.gd")
const Netz := preload("res://bau/netz.gd")
const Schrift := preload("res://bau/schrift.gd")
const Moebel := preload("res://stadt/moebel.gd")
const Baum := preload("res://stadt/baum.gd")
const Kram := preload("res://stadt/siedlung_kram.gd")
const Garten := preload("res://stadt/wohngarten.gd")
const Auto := preload("res://stadt/auto.gd")
const Villa := preload("res://stadt/villa.gd")
const Luxus := preload("res://stadt/villen_kram.gd")

const P := 7.65           # ein Platz: z -34 .. 36
const U := 5.15           # zwei Stufen: Garten unten z 6 .. 38
const O := 11.15          # Haus oben z -40 .. -4
const RASEN := Color(0.38, 0.5, 0.25)
const HANG := Color(0.45, 0.49, 0.28)
const PFLASTER := Color(0.78, 0.74, 0.67)
const DECK := Color(0.83, 0.8, 0.74)

const SPORT := ["#e8c21a", "#d8241c", "#f07818", "#6ac62e", "#f2f2ee", "#1f6fd0", "#16171a", "#c23a8a"]
const NOBEL := ["#121316", "#e9e6de", "#1c2742", "#5a1424", "#a8aeb4"]


static func baue(n: RefCounted, zelle: Vector2i, m: Vector3, rng: RandomNumberGenerator) -> void:
	var T := Transform3D(Basis(), Vector3(m.x, Plan.STEIGUNG * Plan.stufe(zelle), m.z))
	Kram.setze(n, T)
	var loecher: Array = []       # Schwimmbecken: hier hat das Gelaende ein Loch
	match zelle:
		Vector2i(-2, -3): _paar(n, T, loecher, rng, ["kubus", "spanisch"])
		Vector2i(-1, -3): _paar(n, T, loecher, rng, ["pavillon", "riegel"])
		Vector2i(0, -3): _club(n, T, loecher, rng)
		Vector2i(1, -3): _party(n, T, loecher, rng)
		Vector2i(2, -3): _paar(n, T, loecher, rng, ["rund", "kubus2"])
		Vector2i(-4, -4): _irrgarten(n, T, loecher, rng)
		Vector2i(-3, -4): _residenz(n, T, loecher, rng)
		Vector2i(-2, -4): _paar(n, T, loecher, rng, ["riegel2", "pavillon"])
		Vector2i(-1, -4): _schloss(n, T, loecher, rng)
		Vector2i(0, -4): _gipfel(n, T, loecher, rng)
		Vector2i(1, -4): _paar(n, T, loecher, rng, ["ufo", "spanisch2"])
		Vector2i(2, -4): _golf(n, T, loecher, rng)
		Vector2i(4, -3): _paar(n, T, loecher, rng, ["stufen", "zwilling"])
		Vector2i(4, -4): _hotel(n, T, loecher, rng)
	Kram.setze(n, T)
	_boden(n, zelle, loecher)
	_boeschung(n, zelle, rng)
	for i in 4:
		_strassenrand(n, zelle, T, i, rng)
	Kram.setze(n, Transform3D())
	n.nimm_mittel()


# ---------------------------------------------------------------- Gelaende

static func _boden(n: RefCounted, zelle: Vector2i, loecher: Array) -> void:
	var p := Plan.profil(zelle)
	var xs := [-50.0, -50.0 + Plan.RANDSTREIFEN, 50.0 - Plan.RANDSTREIFEN, 50.0]
	for j in p.size() - 1:
		var z0: float = -p[j + 1][0]          # oben am Hang
		var z1: float = -p[j][0]
		var steil: bool = p[j + 1][1] - p[j][1] > 0.1
		var farbe := HANG if steil else RASEN
		for i in 3:
			var a := Vector3(xs[i], Plan.KANTE + Plan.gelaende(zelle, xs[i], z1), z1)
			var b := Vector3(xs[i + 1], Plan.KANTE + Plan.gelaende(zelle, xs[i + 1], z1), z1)
			var c := Vector3(xs[i + 1], Plan.KANTE + Plan.gelaende(zelle, xs[i + 1], z0), z0)
			var d := Vector3(xs[i], Plan.KANTE + Plan.gelaende(zelle, xs[i], z0), z0)
			if i != 1:
				# verwundene Flaeche zwischen steigender Strasse und ebenem Platz: kurze Stuecke, sonst entstehen Graeben
				var teile := ceili((z1 - z0) / 5.0)
				for k in teile:
					var u := lerpf(z1, z0, float(k) / teile)
					var v := lerpf(z1, z0, float(k + 1) / teile)
					var q := []
					for w in [[i, u], [i + 1, u], [i + 1, v], [i, v]]:
						q.append(Vector3(xs[w[0]], Plan.KANTE + Plan.gelaende(zelle, xs[w[0]], w[1]), w[1]))
					for e in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
						n.platte(e[0], e[1], e[2], e[2], farbe, Netz.GRAS)
						_keil(n, e)
			elif steil:
				n.platte(a, b, c, d, farbe, Netz.GRAS)
				_keil(n, [a, b, c, d])
			else:
				var stuecke := [Rect2(a.x, z0, b.x - a.x, z1 - z0)]
				for l: Rect2 in loecher:
					var neu := []
					for r: Rect2 in stuecke:
						neu += _ohne(r, l)
					stuecke = neu
				for r: Rect2 in stuecke:
					var e := [Vector3(r.position.x, a.y, r.end.y), Vector3(r.end.x, a.y, r.end.y), Vector3(r.end.x, a.y, r.position.y), Vector3(r.position.x, a.y, r.position.y)]
					n.platte(e[0], e[1], e[2], e[3], farbe, Netz.GRAS)
					_keil(n, e)


static func _keil(n: RefCounted, oben: Array) -> void:
	var alle := oben.duplicate()
	for q: Vector3 in oben:
		alle.append(q + Vector3.DOWN * 3.0)
	n.fest_dach(alle)


## Rechteck r ohne das Loch l: bis zu vier Stuecke
static func _ohne(r: Rect2, l: Rect2) -> Array:
	var i := r.intersection(l)
	if i.size.x < 0.01 or i.size.y < 0.01:
		return [r]
	var aus := []
	for q in [Rect2(r.position.x, r.position.y, r.size.x, i.position.y - r.position.y), Rect2(r.position.x, i.end.y, r.size.x, r.end.y - i.end.y),
			Rect2(r.position.x, i.position.y, i.position.x - r.position.x, i.size.y), Rect2(i.end.x, i.position.y, r.end.x - i.end.x, i.size.y)]:
		if q.size.x > 0.01 and q.size.y > 0.01:
			aus.append(q)
	return aus


## Belag auf einer Ebene (g = Gelaende), ausserhalb der Loecher
static func _belag(n: RefCounted, x0: float, x1: float, z0: float, z1: float, g: float, farbe: Color, schicht: int, loecher := [], hoch := 0.035) -> void:
	var stuecke := [Rect2(x0, z0, x1 - x0, z1 - z0)]
	for l: Rect2 in loecher:
		var neu := []
		for r: Rect2 in stuecke:
			neu += _ohne(r, l)
		stuecke = neu
	for r: Rect2 in stuecke:
		n.platte(Vector3(r.position.x, g + hoch, r.end.y), Vector3(r.end.x, g + hoch, r.end.y), Vector3(r.end.x, g + hoch, r.position.y), Vector3(r.position.x, g + hoch, r.position.y), farbe, schicht)


## Bepflanzte Boeschungen: Agaven, runde Buesche, bluehende Hecken, Mauer unten am Gehweg
static func _boeschung(n: RefCounted, zelle: Vector2i, rng: RandomNumberGenerator) -> void:
	var p := Plan.profil(zelle)
	for j in p.size() - 1:
		if p[j + 1][1] - p[j][1] < 0.1:
			continue
		# niedrige Stuetzmauern aus Naturstein teilen den Hang in Beete
		var stufen := 3 if p[j + 1][1] - p[j][1] > 5.5 else 2
		for i in stufen:
			var t := (i + 0.35) / stufen
			var y := Plan.KANTE + lerpf(p[j][1], p[j + 1][1], t)
			var z := -lerpf(p[j][0], p[j + 1][0], t)
			for s in ([[-43.8, -27.4], [-22.6, 22.6], [27.4, 43.8]] if p[j][0] > -20.0 and p[j][0] < 0.0 else [[-43.8, 43.8]]):
				Kram._k(n, s[0], s[1], y - 0.6, y + 0.75, z - 0.25, z + 0.25, Color(0.66, 0.58, 0.47), Netz.STEINE)
				n.fest_kiste(Vector3((s[0] + s[1]) * 0.5, y + 0.1, z), Vector3(s[1] - s[0], 1.3, 0.5))
		for i in 64:
			var x := rng.randf_range(-43.0, 43.0)
			var t := rng.randf_range(0.15, 0.85)
			var q := Vector3(x, Plan.KANTE + lerpf(p[j][1], p[j + 1][1], t), -lerpf(p[j][0], p[j + 1][0], t))
			if i % 5 == 0:
				Luxus.agave(n, q, rng.randf_range(0.5, 0.9), rng)
			elif i % 7 == 0:
				var h := rng.randf_range(3.5, 6.0)
				Luxus.zypresse(n, q, h)
			else:
				Baum.busch(n, q, rng.randf_range(0.6, 1.3), rng)
				if i % 3 == 0:
					Luxus.blueten(n, q + Vector3(0, 0.3, 0), 0.9, rng)
	# weisse Mauer mit Lichtern ueber dem unteren Gehweg
	var z := 48.6
	for s in [-1.0, 1.0]:
		var a := 1.6 if s > 0.0 else -45.0
		Villa._mauer(n, a, a + 43.4, z - 0.15, z + 0.15, 1.15, Villa.WEISS)
		Kram._k(n, a - 0.06, a + 43.46, 1.13, 1.25, z - 0.22, z + 0.22, Villa.STEIN, Netz.BETON)
		for k in 4:
			Kram._k(n.fuer_klein(), a + 5.0 + k * 11.0, a + 5.5 + k * 11.0, 0.55, 0.62, z + 0.15, z + 0.2, Villa.LICHT, Netz.GLATT, Netz.LEUCHT)


# ---------------------------------------------------------------- Strasse

static func _strassenrand(n: RefCounted, zelle: Vector2i, T: Transform3D, i: int, rng: RandomNumberGenerator) -> void:
	var a := Plan.BLOCK * 0.5 + Plan.GEHWEG
	var L := a * 2.0
	var hier := func(u: float) -> void:
		Villa._wand(n, T, -a, -a, a, a, 0.0, i)
		var p: Vector3 = n.basis * Vector3(u, 0, 0)
		Kram.setze(n, n.basis * Transform3D(Basis(), Vector3(0, Plan.hang(p.x, p.z - 0.001) - T.origin.y, 0)))
	hier.call(1.2)
	Moebel.stoppschild(n, 1.2)
	# Einfahrten (auf den Seiten 1 und 3) frei lassen: u zaehlt dort von unten bzw. von oben
	var frei := -99.0
	if i % 2:
		var ez := einfahrt(zelle)
		frei = a - ez if i == 1 else a + ez
	var u := 8.6             # Ecken frei fuer die Zebrastreifen
	var nr := 0
	while u < L - 5.0:
		if absf(u - frei) > 4.4:
			hier.call(u)
			if nr % 2 == 0:
				Baum.palme(n, Vector3(u, Plan.KANTE - 0.1, -0.75), rng.randf_range(8.5, 11.5), rng)
				# runde Baumscheibe
				n.fuer_klein().rolle(Vector3(u, Plan.KANTE, -0.75), 0.62, 0.62, 0.03, Color(0.5, 0.44, 0.36), Netz.KIES, Netz.MATT, 9)
			elif nr % 4 == 1:
				Luxus.laterne(n, Vector3(u, Plan.KANTE, -0.6))
			elif rng.randf() < 0.5 and i % 2 == 0:
				Moebel.bank(n, u, -3.4)
			else:
				Garten._kuebel(n, Vector3(u, Plan.KANTE, -3.6), 0.42, rng)
		u += 6.8
		nr += 1
	Kram.setze(n, T)


## Hier liegt die Einfahrt (z ab Mitte): dort ist die Seitenstrasse so hoch wie der Platz.
static func einfahrt(zelle: Vector2i) -> float:
	return -30.0 if zelle in Plan.ZWEI_STUFEN else -9.0


## Einfahrt von der Strasse (seite = -1 links, 1 rechts) bis x = bis, mit Tor
static func _einfahrt(n: RefCounted, zelle: Vector2i, seite: float, bis: float, g: float, zufahrt: Color, _rng: RandomNumberGenerator, name := "") -> void:
	var ez := einfahrt(zelle)
	var b := 2.6
	# auf dem Randstreifen liegt der Belag genau auf dem Gelaende
	var innen := 50.0 - Plan.RANDSTREIFEN
	for d in [[-b, 0.0], [0.0, b]]:
		var z0: float = ez + d[0]
		var z1: float = ez + d[1]
		for t in [[50.0, 48.0], [48.0, 46.0], [46.0, innen]]:
			var e := []
			for q in [[t[0], z1], [t[1], z1], [t[1], z0], [t[0], z0]]:
				e.append(Vector3(seite * q[0], Plan.KANTE + Plan.gelaende(zelle, q[0], q[1]) + 0.07, q[1]))
			if seite > 0.0:
				e.reverse()
			n.platte(e[0], e[1], e[2], e[3], zufahrt, Netz.BETON)
	_belag(n, minf(seite * innen, bis), maxf(seite * innen, bis), ez - b, ez + b, g, zufahrt, Netz.BETON)
	# Torpfeiler, Schiebetor steht halb offen
	for s in [-1.0, 1.0]:
		var p := Vector3(seite * (innen - 0.6), g, ez + s * (b + 0.45))
		Kram._k(n, p.x - 0.4, p.x + 0.4, g, g + 2.4, p.z - 0.4, p.z + 0.4, Villa.WEISS, Netz.PUTZ)
		Kram._k(n, p.x - 0.48, p.x + 0.48, g + 2.38, g + 2.5, p.z - 0.48, p.z + 0.48, Villa.STEIN, Netz.BETON)
		n.kugel(p + Vector3(0, 2.72, 0), Vector3(0.22, 0.22, 0.22), Villa.LICHT, Netz.GLATT, Netz.LEUCHT, 8, 5)
		n.fest_kiste(p + Vector3(0, 1.25, 0), Vector3(0.85, 2.5, 0.85))
	var alt := Kram.ein(n, Vector3(seite * (innen - 0.6), g, ez + b * 1.15), PI * 0.5)
	var o: RefCounted = n.fuer_mittel()
	for y in [0.15, 1.75]:
		Kram._k(o, -1.6, 1.6, y, y + 0.1, -0.55, -0.45, Garten.EISEN, Netz.GLATT, Netz.METALL)
	for k in 14:
		Kram._k(o, -1.57 + k * 0.235, -1.53 + k * 0.235, 0.15, 2.0, -0.52, -0.48, Garten.EISEN, Netz.GLATT, Netz.METALL)
	n.fest_duenn(Vector3(0, 1.0, -0.5), Vector3(3.2, 2.0, 0.12))
	Kram.setze(n, alt)
	if name != "":
		# Namensschild auf einer Tafel, sie reicht vom Pfeiler zur Hecke
		var lang := name.length() * 0.27 + 0.3
		var tz := ez - b - 0.05 - lang * 0.5
		Kram._k(n, minf(seite * (innen - 0.16), seite * (innen - 0.06)), maxf(seite * (innen - 0.16), seite * (innen - 0.06)), g + 1.3, g + 1.95, tz - lang * 0.5, tz + lang * 0.5, Color(0.13, 0.13, 0.14))
		alt = Kram.ein(n, Vector3(seite * (innen - 0.05), g + 1.5, tz), seite * PI * 0.5)
		Schrift.schreibe(n.fuer_mittel(), Vector3(0, 0, 0.02), name, 0.3, Villa.GOLD, Netz.METALL, 0.05)
		Kram.setze(n, alt)


## Dichte Hecke von a nach b (Fusspunkte, entlang x oder z)
static func hecke(n: RefCounted, x0: float, x1: float, z0: float, z1: float, g: float, hoch := 1.7) -> void:
	Kram._k(n, x0, x1, g - 0.1, g + hoch, z0, z1, Color(0.22, 0.42, 0.17), Netz.GRAS)
	n.fest_kiste(Vector3((x0 + x1) * 0.5, g + hoch * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, hoch, z1 - z0))


# ---------------------------------------------------------------- zwei Villen auf einem Platz

static func _paar(n: RefCounted, T: Transform3D, loecher: Array, rng: RandomNumberGenerator, haeuser: Array) -> void:
	var zelle := Vector2i(roundi(T.origin.x / Plan.RASTER), roundi(T.origin.z / Plan.RASTER))
	# Hecken: in der Mitte und an den Seiten (vorn bleibt die Aussicht frei)
	hecke(n, -0.5, 0.5, -33.0, 27.0, P, 2.1)
	for s in [-1.0, 1.0]:
		var x: float = s * 43.4
		hecke(n, x - 0.45, x + 0.45, -33.0, -13.2, P)
		hecke(n, x - 0.45, x + 0.45, -4.8, 26.0, P)
	hecke(n, -43.0, 43.0, -33.9, -33.0, P)
	for i in 2:
		var seite := -1.0 if i == 0 else 1.0
		_grundstueck(n, zelle, seite, haeuser[i], loecher, rng)


## Halbes Grundstueck: Mitte bei x = seite * 22, 42 m breit
static func _grundstueck(n: RefCounted, zelle: Vector2i, seite: float, art: String, loecher: Array, rng: RandomNumberGenerator) -> void:
	var mx := seite * 22.0
	var hof := PFLASTER if not art in ["riegel", "riegel2"] else Color(0.5, 0.5, 0.5)
	var hz := 4.0                       # Mitte des Hauses
	var vor := hz - 5.5                 # Hauswand zur Vorfahrt
	_einfahrt(n, zelle, seite, mx + seite * 15.0, P, hof, rng, {"kubus": "WEISS 1", "spanisch": "CASA SOL", "pavillon": "GLASHAUS", "riegel": "NOIR", "rund": "ORBIT", "kubus2": "BLOCK", "riegel2": "K 7", "ufo": "UFO", "spanisch2": "LA PALMA", "stufen": "MEERBLICK", "zwilling": "TWIN"}.get(art, ""))
	_belag(n, mx - 17.0, mx + 17.0, -14.0, vor + 1.4, P, hof, Netz.BETON, [], 0.05)
	# das Haus
	var alt := Kram.ein(n, Vector3(mx, P, hz))
	match art:
		"kubus": Villa.kubus(n, rng, seite)
		"kubus2": Villa.kubus(n, rng, seite, Color(0.24, 0.23, 0.22), Color(0.86, 0.8, 0.7), "villa_block")
		"spanisch": Villa.spanisch(n, rng, seite)
		"spanisch2": Villa.spanisch(n, rng, -seite, Color(0.88, 0.62, 0.45), "villa_palma")
		"pavillon": Villa.pavillon(n, rng, seite, "villa_party" if zelle == Vector2i(-1, -3) else "villa_glas")
		"riegel": Villa.riegel(n, rng, seite)
		"riegel2": Villa.riegel(n, rng, -seite, Color(0.32, 0.24, 0.19))
		"rund": Villa.rundhaus(n, rng)
		"ufo": Villa.ufo(n, rng)
		"stufen": Villa.stufen(n, rng, seite)
		"zwilling": Villa.zwilling(n, rng)
	Kram.setze(n, alt)
	# Garage hinten am Hang, Autos im Hof
	var gx := mx + seite * -9.0
	alt = Kram.ein(n, Vector3(gx, P, -18.6), PI)
	Villa.garage(n, 3, Villa.WEISS if art != "riegel" else Villa.DUNKEL, [Color(0.55, 0.4, 0.26), Color(0.3, 0.31, 0.33), Color(0.85, 0.84, 0.8)][rng.randi() % 3], rng)
	Kram.setze(n, alt)
	var kein := art == "ufo"            # dort steht das Treppenhaus im Hof
	Auto.parke(n, Vector3(gx + seite * 1.6, P + 0.05, -11.6), (0.35 if seite > 0.0 else -0.35) + PI * 0.5, "sport", Color.html(SPORT[rng.randi() % SPORT.size()]))
	Auto.parke(n, Vector3(mx + seite * 11.5, P + 0.05, -15.6 if not kein else -16.4), rng.randf_range(-0.1, 0.1), ["luxus", "gelaende"][rng.randi() % 2], Color.html(NOBEL[rng.randi() % NOBEL.size()]))
	if not kein:
		Auto.parke(n, Vector3(mx + seite * 7.6, P + 0.05, -15.8), rng.randf_range(-0.1, 0.1), "sport", Color.html(SPORT[rng.randi() % SPORT.size()]))
	# hinten: Garten am Hang
	for i in 5:
		Luxus.zypresse(n, Vector3(mx - 17.0 + i * 3.1, P, -30.5) if seite > 0.0 else Vector3(mx + 17.0 - i * 3.1, P, -30.5), rng.randf_range(5.0, 7.0))
	Baum.pflanze(n, Vector3(mx + seite * 15.0, P, -27.0), 8.5, rng)
	Baum.palme(n, Vector3(mx + seite * 7.0, P, -28.0), 10.0, rng)
	# Terrasse mit Pool zur Aussicht
	var z0 := 13.6
	var z1 := 35.4
	var laenge := rng.randf_range(12.0, 16.0)
	var pool := Rect2(mx - laenge * 0.5 + seite * rng.randf_range(-3.0, 2.0), 24.5, laenge, 7.4)
	loecher.append(pool)
	_belag(n, mx - 19.5, mx + 19.5, z0, z1, P, DECK if art != "pavillon" else Color(0.62, 0.45, 0.3), Netz.BETON if art != "pavillon" else Netz.BRETTER, [pool])
	Luxus.becken(n, pool, P, rng)
	Villa.gelaender(n, Vector3(mx - 19.8, P, 35.7), Vector3(mx + 19.8, P, 35.7))
	for i in 5:
		var x := pool.position.x + 1.4 + i * (pool.size.x - 2.8) / 4.0
		Luxus.liege(n, Vector3(x, P + 0.04, 22.3), 0.0, rng, i % 2 == 0)
	for i in 2:
		Garten._schirm(n, Vector3(pool.position.x + 3.0 + i * (pool.size.x - 6.0), P, 21.2), 1.7, Color.html(["#f2efe6", "#2f5a78", "#c8963a", "#b8483a"][rng.randi() % 4]))
	# Sitzecke an der Feuerstelle neben dem Pool
	var ex := pool.end.x + 4.2 if mx + 19.5 - pool.end.x > pool.position.x - mx + 19.5 else pool.position.x - 4.2
	Luxus.lounge(n, Vector3(ex, P + 0.035, 30.0), rng)
	Luxus.bar(n, Vector3(mx - seite * 15.5, P + 0.035, 17.5), rng)
	Baum.palme(n, Vector3(mx - 18.6, P, 34.0), 9.0, rng)
	Baum.palme(n, Vector3(mx + 18.6, P, 15.0), 9.5, rng)
	for i in 6:
		Garten._kuebel(n, Vector3(mx - 18.0 + i * 7.2, P, 14.3 if i % 5 else 19.0), 0.45, rng)
	n.platz("sekt", Vector3(mx - 2.0, P + 0.035, 16.6), 0.6)
	n.platz("sekt", Vector3(mx - 1.2, P + 0.035, 17.6), PI + 0.8)
	n.platz("handy", Vector3(mx + 7.0, P + 0.035, 33.6), 0.0)
	n.platz("sekt", Vector3(mx - 8.0, P + 0.035, 34.2), 0.3)
	if art in ["spanisch2", "rund"]:
		Luxus.brunnen(n, Vector3(mx + seite * 3.4, P + 0.05, -9.2), 1.7)
	if art in ["kubus", "riegel2"]:
		Luxus.skulptur(n, Vector3(mx + seite * 2.8, P + 0.05, -10.0), rng)


# ---------------------------------------------------------------- Tennisclub am Boulevard

static func _club(n: RefCounted, T: Transform3D, loecher: Array, rng: RandomNumberGenerator) -> void:
	var zelle := Vector2i(0, -3)
	for s in [-1.0, 1.0]:
		_einfahrt(n, zelle, s, s * 4.0, P, PFLASTER, rng, "CLUB")
		hecke(n, s * 43.4 - 0.45, s * 43.4 + 0.45, -33.0, -13.2, P)
		hecke(n, s * 43.4 - 0.45, s * 43.4 + 0.45, -4.8, 34.0, P)
	hecke(n, -43.0, 43.0, -33.9, -33.0, P)
	_belag(n, -30.0, 30.0, -20.0, -4.0, P, PFLASTER, Netz.BETON, [], 0.05)
	Luxus.brunnen(n, Vector3(0, P + 0.05, -12.0), 3.0)
	# Vorfahrt: eine Reihe teurer Autos
	for i in 9:
		var x := -26.5 + i * 3.4 + (0.0 if i < 5 else 22.5)
		var art: String = ["sport", "luxus", "sport", "gelaende", "sport"][i % 5]
		Auto.parke(n, Vector3(x, P + 0.05, -17.0), rng.randf_range(-0.05, 0.05), art, Color.html(SPORT[(i * 3 + 1) % SPORT.size()] if art == "sport" else NOBEL[i % NOBEL.size()]))
	# Clubhaus
	var alt := Kram.ein(n, Vector3(0, P, 2.0))
	Villa.pavillon(n, rng, 1.0, "villa_club")
	Kram.setze(n, alt)
	alt = Kram.ein(n, Vector3(0, P + 4.7, 10.2))
	Schrift.schreibe(n, Vector3(6.0, 0.0, -2.4), "HILLSIDE CLUB", 1.0, Villa.GOLD, Netz.METALL, 0.12)
	Kram.setze(n, alt)
	# Terrasse mit Tischen
	_belag(n, -15.0, 15.0, 9.6, 21.0, P, Color(0.62, 0.45, 0.3), Netz.BRETTER)
	for i in 6:
		var o := Vector3(-11.0 + (i % 3) * 11.0, P + 0.035, 13.2 + (i / 3) * 4.8)
		Garten._tisch(n, o, 0.55, Villa.WEISS)
		Garten._schirm(n, o, 1.7, Color.html(["#2f5a48", "#f2efe6"][i % 2]))
		for s in [-1.0, 1.0]:
			Garten.sitz(n, o + Vector3(s * 1.05, 0, 0), -s * PI * 0.5, 0.7, Villa.HOLZ)
	n.platz("sekt", Vector3(-5.2, P + 0.035, 11.4), 1.2)
	n.platz("sekt", Vector3(-4.2, P + 0.035, 11.8), -1.9)
	n.platz("handy", Vector3(5.5, P + 0.035, 20.0), 0.0)
	# Tennisplaetze links und rechts, Pool in der Mitte
	Luxus.tennis(n, Vector3(-29.5, P, 15.0), Color(0.72, 0.36, 0.22), rng)
	Luxus.tennis(n, Vector3(29.5, P, 15.0), Color(0.2, 0.45, 0.62), rng)
	var pool := Rect2(-11.0, 25.0, 22.0, 7.0)
	loecher.append(pool)
	_belag(n, -15.0, 15.0, 21.0, 35.4, P, DECK, Netz.BETON, [pool])
	Luxus.becken(n, pool, P, rng)
	for i in 7:
		Luxus.liege(n, Vector3(-9.9 + i * 3.3, P + 0.04, 23.0), 0.0, rng, i % 2 == 0)
	Villa.gelaender(n, Vector3(-15.0, P, 35.7), Vector3(15.0, P, 35.7))
	for i in 6:
		Baum.palme(n, Vector3(-40.0 + i * 16.0, P, -29.0), rng.randf_range(9.0, 11.0), rng)
	for i in 8:
		Luxus.zypresse(n, Vector3(-37.0 + i * 10.5, P, -31.3), 6.0)
	for s in [-1.0, 1.0]:
		Baum.palme(n, Vector3(s * 16.4, P, 22.0), 10.0, rng)
		Baum.palme(n, Vector3(s * 16.4, P, 33.0), 9.0, rng)


# ---------------------------------------------------------------- Party-Villa: Haus oben, grosser Pool unten

static func _haus_oben(n: RefCounted, zelle: Vector2i, rng: RandomNumberGenerator, name: String, zufahrt := PFLASTER) -> void:
	for s in [-1.0, 1.0]:
		_einfahrt(n, zelle, s, s * 24.0, O, zufahrt, rng, name)
		hecke(n, s * 43.4 - 0.45, s * 43.4 + 0.45, -25.8, -5.0, O)
		hecke(n, s * 43.4 - 0.45, s * 43.4 + 0.45, 7.0, 36.0, U)
	hecke(n, -43.0, 43.0, -39.8, -38.9, O)
	_belag(n, -26.0, 26.0, -37.0, -24.0, O, zufahrt, Netz.BETON, [], 0.05)
	for s in [-1.0, 1.0]:
		Luxus.treppe(n, s * 25.0, 6.4, U, -4.4, O)
	Villa.gelaender(n, Vector3(-23.4, O, -4.3), Vector3(23.4, O, -4.3))
	for s in [-1.0, 1.0]:
		Villa.gelaender(n, Vector3(minf(s * 26.6, s * 42.8), O, -4.3), Vector3(maxf(s * 26.6, s * 42.8), O, -4.3))
	for i in 7:
		Luxus.zypresse(n, Vector3(-39.0 + i * 13.0, O, -37.9), 6.5)


static func _party(n: RefCounted, T: Transform3D, loecher: Array, rng: RandomNumberGenerator) -> void:
	_haus_oben(n, Vector2i(1, -3), rng, "PARTY", Color(0.5, 0.5, 0.52))
	for s in [-1.0, 1.0]:
		var alt := Kram.ein(n, Vector3(s * 14.6, O, -17.0))
		if s < 0.0:
			Villa.kubus(n, rng, s, Color(0.2, 0.2, 0.22), Villa.WEISS)
		else:
			Villa.riegel(n, rng, s, Color(0.6, 0.16, 0.2))
		Kram.setze(n, alt)
	for i in 7:
		var art: String = ["sport", "sport", "gelaende", "sport", "luxus", "sport", "sport"][i]
		Auto.parke(n, Vector3(-21.0 + i * 4.4 + (6.5 if i > 3 else 0.0), O + 0.05, -34.0), rng.randf_range(-0.08, 0.08), art, Color.html(SPORT[(i * 3) % SPORT.size()] if art == "sport" else NOBEL[i % NOBEL.size()]))
	# unten: Poolparty mit Musik
	var pool := Rect2(-14.0, 14.0, 28.0, 11.0)
	loecher.append(pool)
	_belag(n, -24.0, 24.0, 8.0, 37.0, U, DECK, Netz.BETON, [pool])
	Luxus.becken(n, pool, U, rng)
	Luxus.ringe(n, pool, U, rng)
	Luxus.buehne(n, Vector3(0, U + 0.035, 32.0), rng)
	for i in 8:
		Luxus.liege(n, Vector3(-13.0 + i * 3.7, U + 0.04, 11.6), 0.0, rng, i % 3 == 0)
	for s in [-1.0, 1.0]:
		Luxus.bar(n, Vector3(s * 20.5, U + 0.035, 19.5), rng)
		Luxus.lounge(n, Vector3(s * 19.0, U + 0.035, 30.5), rng)
		Luxus.lichterkette(n, Vector3(s * 23.0, U, 9.0), Vector3(s * 23.0, U, 36.0))
		for i in 3:
			Baum.palme(n, Vector3(s * (28.0 + i * 5.5), U, 12.0 + i * 10.0), rng.randf_range(9.0, 12.0), rng)
		Baum.pflanze(n, Vector3(s * 38.0, U, 14.0), 8.0, rng)
	Villa.gelaender(n, Vector3(-24.0, U, 37.3), Vector3(24.0, U, 37.3))
	for i in 14:
		var w := i * 2.4
		n.platz("sekt" if i % 3 else "tanzen", Vector3(-9.0 + (i % 7) * 3.0 + sin(w) * 0.6, U + 0.035, 27.4 + (i / 7) * 1.7), w)


# ---------------------------------------------------------------- Schloss mit Brunnen und Garten

static func _schloss(n: RefCounted, T: Transform3D, loecher: Array, rng: RandomNumberGenerator) -> void:
	_haus_oben(n, Vector2i(-1, -4), rng, "SCHLOSS")
	var alt := Kram.ein(n, Vector3(0, O, -15.6))
	Villa.schloss(n, rng)
	Kram.setze(n, alt)
	for i in 6:
		Auto.parke(n, Vector3(-23.5 + i * 3.4 + (30.0 if i > 2 else 0.0), O + 0.05, -36.0), 0.0, "luxus" if i % 3 != 1 else "sport", Color.html(NOBEL[i % NOBEL.size()] if i % 3 != 1 else SPORT[i]))
	# Barockgarten: Brunnen in der Mitte, Hecken im Muster, langes Wasserbecken
	_belag(n, -4.0, 4.0, 8.0, 37.0, U, Color(0.82, 0.75, 0.6), Netz.KIES)
	_belag(n, -30.0, -4.0, 20.5, 24.5, U, Color(0.82, 0.75, 0.6), Netz.KIES)
	_belag(n, 4.0, 30.0, 20.5, 24.5, U, Color(0.82, 0.75, 0.6), Netz.KIES)
	Luxus.brunnen(n, Vector3(0, U + 0.035, 22.5), 3.2)
	for s in [-1.0, 1.0]:
		for z in [13.6, 31.2]:
			for r in [9.0, 5.0]:
				var x: float = s * 17.0
				var t: float = r * 0.52
				for e in [[x - r, x + r, z - t - 0.35, z - t], [x - r, x + r, z + t, z + t + 0.35], [x - r, x - r + 0.35, z - t, z + t], [x + r - 0.35, x + r, z - t, z + t]]:
					hecke(n, e[0], e[1], e[2], e[3], U, 0.7)
			Garten._kegelbusch(n, Vector3(s * 17.0, U, z), 2.6)
			for e in [-1.0, 1.0]:
				Garten._kugelbusch(n, Vector3(s * 17.0 + e * 7.0, U, z), 0.7)
			for i in 10:
				Luxus.blueten(n, Vector3(s * 17.0 - 3.6 + i * 0.8, U + 0.1, z + (1.4 if i % 2 else -1.4)), 0.35, rng)
		Villa.loewe(n, Vector3(s * 5.2, U, 9.0))
		Luxus.skulptur(n, Vector3(s * 30.5, U, 22.5), rng)
		for i in 4:
			Luxus.zypresse(n, Vector3(s * 34.0, U, 9.0 + i * 8.5), 6.5)
	n.platz("sekt", Vector3(-4.6, U + 0.03, 18.6), 0.5)
	n.platz("handy", Vector3(5.0, U + 0.03, 27.6), 2.4)
	n.platz("sekt", Vector3(-3.7, U + 0.03, 19.6), PI + 0.5)
	Villa.gelaender(n, Vector3(-30.0, U, 37.3), Vector3(30.0, U, 37.3))


# ---------------------------------------------------------------- ganz oben in der Mitte: Villa mit Hubschrauber

static func _gipfel(n: RefCounted, T: Transform3D, loecher: Array, rng: RandomNumberGenerator) -> void:
	_haus_oben(n, Vector2i(0, -4), rng, "SKYLINE", Color(0.55, 0.55, 0.56))
	var alt := Kram.ein(n, Vector3(-9.0, O, -16.5))
	Villa.riegel(n, rng, -1.0, Villa.WEISS)
	Kram.setze(n, alt)
	alt = Kram.ein(n, Vector3(15.0, O, -16.0))
	Villa.rundhaus(n, rng)
	Kram.setze(n, alt)
	for i in 4:
		Auto.parke(n, Vector3(-24.0 + i * 4.2, O + 0.05, -34.0), 0.0, ["sport", "luxus", "sport", "sport"][i], Color.html([SPORT[6], NOBEL[0], SPORT[1], SPORT[5]][i]))
	Luxus.hubschrauber(n, Vector3(31.0, U, 21.0), rng)
	var pool := Rect2(-21.0, 26.0, 30.0, 9.0)
	loecher.append(pool)
	_belag(n, -26.0, 16.0, 14.0, 37.0, U, DECK, Netz.BETON, [pool])
	Luxus.becken(n, pool, U, rng)
	for i in 6:
		Luxus.liege(n, Vector3(-18.0 + i * 4.6, U + 0.04, 23.6), 0.0, rng, i % 2 == 0)
		if i % 2 == 0:
			Garten._schirm(n, Vector3(-15.8 + i * 4.6, U, 22.4), 1.7, Villa.WEISS)
	Luxus.lounge(n, Vector3(-8.0, U + 0.035, 17.6), rng)
	Luxus.bar(n, Vector3(6.0, U + 0.035, 16.6), rng)
	Villa.gelaender(n, Vector3(-26.0, U, 37.3), Vector3(42.0, U, 37.3))
	for i in 4:
		Baum.palme(n, Vector3(-40.0 + i * 4.4, U, 10.0 + (i * 13) % 26), rng.randf_range(9.0, 12.0), rng)
	Luxus.skulptur(n, Vector3(2.8, O + 0.05, -31.0), rng)
	for p in [Vector3(-3.0, U + 0.035, 21.0), Vector3(12.0, U + 0.035, 30.0), Vector3(13.0, U + 0.035, 31.0)]:
		n.platz("sekt", p, p.x)


# ---------------------------------------------------------------- Hotel ueber dem Meer

static func _hotel(n: RefCounted, T: Transform3D, loecher: Array, rng: RandomNumberGenerator) -> void:
	_haus_oben(n, Vector2i(4, -4), rng, "HOTEL")
	var alt := Kram.ein(n, Vector3(0, O, -15.0))
	Villa.hotel(n, rng)
	Kram.setze(n, alt)
	for i in 6:
		var art: String = ["luxus", "sport", "gelaende"][i % 3]
		Auto.parke(n, Vector3(-22.0 + i * 3.6 + (22.0 if i > 2 else 0.0), O + 0.05, -34.6), 0.0, art, Color.html(NOBEL[i % 5] if art != "sport" else SPORT[i]))
	var pool := Rect2(-18.0, 23.0, 36.0, 10.0)
	loecher.append(pool)
	_belag(n, -26.0, 26.0, 8.0, 37.0, U, DECK, Netz.BETON, [pool])
	Luxus.becken(n, pool, U, rng)
	Luxus.ringe(n, pool, U, rng)
	for i in 11:
		Luxus.liege(n, Vector3(-17.0 + i * 3.4, U + 0.04, 20.4), 0.0, rng, i % 3 == 0)
		if i % 2:
			Garten._schirm(n, Vector3(-15.3 + i * 3.4, U, 19.2), 1.7, Color.html(["#2f7f9a", "#f2efe6"][i / 2 % 2]))
	for s in [-1.0, 1.0]:
		Luxus.bar(n, Vector3(s * 21.5, U + 0.035, 13.5), rng)
		Luxus.lounge(n, Vector3(s * 11.0, U + 0.035, 13.0), rng)
		for i in 4:
			Baum.palme(n, Vector3(s * (24.0 if i < 2 else 34.0), U, 18.0 + (i % 2) * 15.0), rng.randf_range(9.0, 12.0), rng)
		Baum.pflanze(n, Vector3(s * 38.0, U, 15.0), 8.0, rng)
		n.platz("sekt", Vector3(s * 5.0, U + 0.035, 16.6), s)
		n.platz("handy", Vector3(s * 8.0, U + 0.035, 35.6), 0.0)
	Luxus.brunnen(n, Vector3(0.0, U + 0.035, 12.0), 2.2)
	Villa.gelaender(n, Vector3(-26.0, U, 37.3), Vector3(26.0, U, 37.3))


# ---------------------------------------------------------------- Golf und Landhaus

static func _golf(n: RefCounted, T: Transform3D, loecher: Array, rng: RandomNumberGenerator) -> void:
	_haus_oben(n, Vector2i(2, -4), rng, "GREEN")
	for s in [-1.0, 1.0]:
		var alt := Kram.ein(n, Vector3(s * 16.5, O, -15.0))
		if s < 0.0:
			Villa.spanisch(n, rng, 1.0, Color(0.93, 0.9, 0.84))
		else:
			Villa.pavillon(n, rng, -1.0)
		Kram.setze(n, alt)
	for i in 5:
		var art: String = ["gelaende", "sport", "luxus", "sport", "gelaende"][i]
		Auto.parke(n, Vector3(-20.0 + i * 9.0, O + 0.05, -34.5), 0.0, art, Color.html(NOBEL[(i + 1) % 5] if art != "sport" else SPORT[i + 3]))
	Luxus.golf(n, Vector3(-12.0, U, 22.0), rng)
	var pool := Rect2(14.0, 24.0, 16.0, 8.0)
	loecher.append(pool)
	_belag(n, 11.0, 33.0, 17.0, 36.0, U, DECK, Netz.BETON, [pool])
	Luxus.becken(n, pool, U, rng)
	for i in 4:
		Luxus.liege(n, Vector3(16.0 + i * 3.8, U + 0.04, 21.4), 0.0, rng, i % 2 == 0)
	Villa.gelaender(n, Vector3(10.0, U, 37.3), Vector3(42.0, U, 37.3))
	for i in 6:
		Baum.pflanze(n, Vector3(-39.0 + i * 5.0, U, 35.0 if i % 2 else 9.5), rng.randf_range(6.5, 9.0), rng)
	for i in 3:
		Baum.palme(n, Vector3(36.0, U, 12.0 + i * 10.0), 10.0, rng)


# ---------------------------------------------------------------- ueber dem Casino: Terrassenhaus, unten Badegarten

static func _residenz(n: RefCounted, T: Transform3D, loecher: Array, rng: RandomNumberGenerator) -> void:
	_haus_oben(n, Vector2i(-3, -4), rng, "RESIDENZ")
	var alt := Kram.ein(n, Vector3(0, O, -15.5))
	Villa.terrassenhaus(n, rng)
	Kram.setze(n, alt)
	for i in 8:
		var art: String = ["luxus", "sport", "gelaende", "sport"][i % 4]
		Auto.parke(n, Vector3(-20.5 + i * 3.6 + (12.5 if i > 3 else 0.0), O + 0.05, -34.2), 0.0, art, Color.html(NOBEL[i % 5] if art != "sport" else SPORT[(i * 2 + 1) % SPORT.size()]))
	# drei Becken wie Kleeblaetter, dazwischen Stege
	var becken := [Rect2(-31.0, 21.0, 16.0, 11.0), Rect2(-9.0, 18.0, 18.0, 14.0), Rect2(15.0, 21.0, 16.0, 11.0)]
	for r: Rect2 in becken:
		loecher.append(r)
	_belag(n, -36.0, 36.0, 8.0, 37.0, U, DECK, Netz.BETON, becken)
	for r: Rect2 in becken:
		Luxus.becken(n, r, U, rng)
	Luxus.ringe(n, becken[1], U, rng)
	for s in [-1.0, 1.0]:
		for i in 4:
			Luxus.liege(n, Vector3(s * (17.0 + i * 4.0), U + 0.04, 18.2), 0.0, rng, i % 2 == 0)
			if i % 2 == 0:
				Garten._schirm(n, Vector3(s * (19.0 + i * 4.0), U, 17.2), 1.7, Color.html("#c96f4a" if s < 0.0 else "#f2efe6"))
		Luxus.lounge(n, Vector3(s * 12.0, U + 0.035, 12.4), rng)
		Baum.palme(n, Vector3(s * 12.0, U, 25.0), 10.0, rng)
		Baum.palme(n, Vector3(s * 34.0, U, 12.0), 9.5, rng)
		Baum.palme(n, Vector3(s * 34.0, U, 34.5), 10.5, rng)
		Baum.pflanze(n, Vector3(s * 39.5, U, 22.0), 7.0, rng)
		n.platz("sekt", Vector3(s * 11.8, U + 0.035, 33.8), s)
		n.platz("handy", Vector3(s * 5.0, U + 0.035, 35.6), 0.0)
	Luxus.bar(n, Vector3(0, U + 0.035, 11.0), rng)
	Villa.gelaender(n, Vector3(-36.0, U, 37.3), Vector3(36.0, U, 37.3))


# ---------------------------------------------------------------- Anwesen mit Irrgarten

static func _irrgarten(n: RefCounted, T: Transform3D, loecher: Array, rng: RandomNumberGenerator) -> void:
	_haus_oben(n, Vector2i(-4, -4), rng, "ARKADIA", Color(0.82, 0.75, 0.6))
	var alt := Kram.ein(n, Vector3(0, O, -16.0))
	Villa.arkadia(n, rng)
	Kram.setze(n, alt)
	var pool := Rect2(-5.0, -15.4, 10.0, 8.4)
	loecher.append(pool)
	Luxus.becken(n, pool, O, rng)
	for i in 4:
		Auto.parke(n, Vector3([-22.0, -17.6, 14.0, 21.6][i], O + 0.05, -34.2), 0.0, ["luxus", "sport", "gelaende", "sport"][i], Color.html([NOBEL[1], SPORT[3], NOBEL[0], SPORT[7]][i]))
	# Irrgarten: Gaenge 3 m breit, in der Mitte ein goldener Pavillon
	const W := 3.7
	var nx := 19
	var nz := 7
	var x0 := -nx * W * 0.5
	var z0 := 9.6
	var mitte := Rect2i(8, 2, 3, 3)
	var ost := {}        # Feld -> offen nach +x
	var sued := {}       # Feld -> offen nach +z
	var besucht := {}
	for i in mitte.size.x:
		for j in mitte.size.y:
			besucht[mitte.position + Vector2i(i, j)] = true
	var stapel: Array[Vector2i] = [Vector2i(9, 6)]
	besucht[stapel[0]] = true
	while not stapel.is_empty():
		var f: Vector2i = stapel[-1]
		var wahl := []
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var g: Vector2i = f + d
			if g.x >= 0 and g.y >= 0 and g.x < nx and g.y < nz and not besucht.has(g):
				wahl.append(d)
		if wahl.is_empty():
			stapel.pop_back()
			continue
		var d: Vector2i = wahl[rng.randi() % wahl.size()]
		(ost if d.y == 0 else sued)[f if d.x + d.y > 0 else f + d] = true
		besucht[f + d] = true
		stapel.append(f + d)
	# ein paar Abkuerzungen, dazu die Tueren zur Mitte und nach draussen
	for i in 12:
		(ost if i % 2 else sued)[Vector2i(rng.randi_range(0, nx - 2), rng.randi_range(0, nz - 2))] = true
	for q in [Vector2i(9, 1), Vector2i(9, 4)]:
		sued[q] = true
	var offen := func(f: Vector2i, nach_ost: bool) -> bool:
		var g := f + (Vector2i(1, 0) if nach_ost else Vector2i(0, 1))
		if mitte.has_point(f) and mitte.has_point(g):
			return true
		if mitte.has_point(f) != mitte.has_point(g) and not (f in [Vector2i(9, 1), Vector2i(9, 4)] and not nach_ost):
			return false
		return (ost if nach_ost else sued).has(f)
	const D := 0.36
	const H := 2.0
	# Hecken entlang x, zusammenhaengende Stuecke in einem
	for j in nz + 1:
		var ab := -1
		for i in nx + 1:
			var zu := i < nx
			if zu:
				if j == 0 or j == nz:
					zu = i != 9 and not (j == nz and i in [1, 17])
				else:
					zu = not offen.call(Vector2i(i, j - 1), false)
			if zu and ab < 0:
				ab = i
			elif not zu and ab >= 0:
				hecke(n, x0 + ab * W - D, x0 + i * W + D, z0 + j * W - D, z0 + j * W + D, U, H)
				ab = -1
	for i in nx + 1:
		var ab := -1
		for j in nz + 1:
			var zu := j < nz
			if zu and i > 0 and i < nx:
				zu = not offen.call(Vector2i(i - 1, j), true)
			if zu and ab < 0:
				ab = j
			elif not zu and ab >= 0:
				hecke(n, x0 + i * W - D + 0.03, x0 + i * W + D - 0.03, z0 + ab * W - D + 0.05, z0 + j * W + D - 0.05, U, H - 0.05)
				ab = -1
	_belag(n, x0, x0 + nx * W, z0, z0 + nz * W, U, Color(0.82, 0.75, 0.6), Netz.KIES)
	# Kugeln auf den Ecken, Pavillon in der Mitte
	for i in 10:
		for z in [z0, z0 + nz * W]:
			if i != 4 and i != 5:
				n.kugel(Vector3(x0 + i * nx * W / 9.0, U + H + 0.3, z), Vector3(0.55, 0.55, 0.55), Color(0.24, 0.44, 0.18), Netz.GRAS, Netz.MATT, 9, 6)
	var m := Vector3(0, U, z0 + 3.5 * W)
	n.rolle(m, 3.6, 3.6, 0.3, Villa.WEISS, Netz.BETON, Netz.MATT, 12)
	n.fest_dach(range(24).map(func(i): return m + Vector3(cos(TAU * i / 12.0) * 3.5, 0.3 if i < 12 else -0.2, sin(TAU * i / 12.0) * 3.5)))
	for i in 8:
		var w := TAU * (i + 0.5) / 8.0
		var p := m + Vector3(cos(w) * 3.0, 0.3, sin(w) * 3.0)
		n.rolle(p, 0.2, 0.17, 3.4, Villa.WEISS, Netz.GLATT, Netz.MATT, 9, Basis(), false)
		n.fest_duenn(p + Vector3(0, 1.7, 0), Vector3(0.34, 3.4, 0.34))
	n.rolle(m + Vector3(0, 3.7, 0), 3.5, 3.5, 0.35, Villa.WEISS, Netz.GLATT, Netz.MATT, 12)
	n.kugel(m + Vector3(0, 4.0, 0), Vector3(3.3, 2.0, 3.3), Villa.GOLD, Netz.GLATT, Netz.METALL, 12, 6, 0.0)
	n.kugel(m + Vector3(0, 6.2, 0), Vector3(0.24, 0.34, 0.24), Villa.GOLD, Netz.GLATT, Netz.METALL, 8, 5)
	n.fest_dach(range(12).map(func(i): return m + Vector3(cos(TAU * i / 12.0) * 3.4, 3.7, sin(TAU * i / 12.0) * 3.4)) + range(8).map(func(i): return m + Vector3(cos(TAU * i / 8.0) * 1.8, 5.6, sin(TAU * i / 8.0) * 1.8)))
	n.fest_huelle(m + Vector3(0, 3.9, 0), Vector3(5.4, 0.5, 5.4))
	Luxus.skulptur(n, m + Vector3(0, 0.3, 0), rng)
	n.platz("sekt", m + Vector3(-1.9, 0.32, 1.0), 1.4)
	n.platz("handy", m + Vector3(4.4, 0.04, 0.6), 0.4)
	for s in [-1.0, 1.0]:
		for i in 4:
			Luxus.zypresse(n, Vector3(s * 39.0, U, 10.0 + i * 8.0), 6.5)
		n.platz("sekt", Vector3(s * 14.0, U + 0.04, 7.6), s)
		n.platz("handy", Vector3(s * 30.0, U + 0.04, 7.6), 0.0)
