extends RefCounted
## Reichenviertel neben der Altstadt: von der Stadtmauer in drei Ebenen den Huegel hinauf (Gegenstueck zum Koloss).
## Unten die Promenade mit Boutiquen, in der Mitte Rosengarten und Restaurants, oben Casino und Skybar.
## In der Achse die Freitreppe mit dem Wasser. Ein Stueck ueber zwei Zellen, jedes Teil baut die Zelle, in der es liegt.
## Koordinaten: x = u ab Plan.KASKADE_X, z = -v (v = Meter ab Stadtmauer), +z = Blick auf die Altstadt.

const Plan := preload("res://stadt/plan.gd")
const Netz := preload("res://bau/netz.gd")
const Schrift := preload("res://bau/schrift.gd")
const Moebel := preload("res://stadt/moebel.gd")
const Baum := preload("res://stadt/baum.gd")
const Kram := preload("res://stadt/siedlung_kram.gd")
const Garten := preload("res://stadt/wohngarten.gd")
const Auto := preload("res://stadt/auto.gd")
const Villa := preload("res://stadt/villa.gd")
const Villen := preload("res://stadt/villen.gd")
const Luxus := preload("res://stadt/villen_kram.gd")

const B := Plan.K_B
const C := Plan.K_C
const HALB := 124.0
const L := Plan.K_ACHSE - Plan.K_TREPPE     # Freitreppe von L bis R
const R := Plan.K_ACHSE + Plan.K_TREPPE
const GANG := 5.0                 # so tief sind die Bogengaenge
const SAND := Color(0.87, 0.79, 0.64)
const HELL := Color(0.93, 0.89, 0.8)
const PLATTEN := Color(0.8, 0.76, 0.68)
const DUNKEL := Color(0.62, 0.55, 0.47)
const KUPFER := Color(0.36, 0.56, 0.5)
const WASSER := Color(0.42, 0.72, 0.8)
const ROT := Color(0.62, 0.08, 0.1)
const BOUTIQUEN := ["MAISON OR", "BELLUNA", "KARAT", "VERANO", "LEDER & CO", "PARFUM", "UHREN", "SEIDE", "DIAMANT", "CHOCOLAT", "COIFFEUR", "GALERIE", "VINOTHEK", "SCHUHE", "PELLE", "JUWELEN", "BRAUT", "HERREN", "OPTIK", "ANTIK"]
const KUECHEN := ["TRATTORIA", "SUSHI", "CAFE ROSE", "EIS", "STEAK 9", "AUSTERN", "BISTRO", "TEEHAUS", "TAPAS", "CREPES"]
const STOFFE := ["#7a1f2c", "#1f3a4a", "#2f5a40", "#c9a24a", "#f0ebe0", "#3a2f4a"]


static func baue(n: RefCounted, zelle: Vector2i, _rng: RandomNumberGenerator) -> void:
	var T := Transform3D(Basis(), Vector3(Plan.KASKADE_X, 0, -Plan.HUEGEL_Z))
	Kram.setze(n, T)
	var west := zelle.x == -4
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(zelle) + 317
	var loecher := [] if west else [Rect2(46.0, -80.0, 46.0, 8.0)]       # Becken der Skybar
	_grund(n, west, loecher)
	_umrandung(n, west)
	if not west:
		_wassertreppe(n, rng)
	for s: Array in ([[-HALB + 1.0, L]] if west else [[R, HALB - 1.0]]):
		_bogengang(n, s[0], s[1], 0.0, -26.0, BOUTIQUEN, 0 if west else 11, rng)
		_bogengang(n, s[0], s[1], B, -62.0, KUECHEN, 0 if west else 5, rng)
	_promenade(n, west, rng)
	if west:
		_rosengarten(n, rng)
		_casino(n, T, rng)
	else:
		_restaurants(n, rng)
		_skybar(n, T, loecher[0], rng)
	_beete(n, west, rng)
	_strasse_oben(n, zelle, rng)
	Kram.setze(n, Transform3D())
	n.nimm_mittel()


static func _k(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	Kram._k(n, x0, x1, y0, y1, z0, z1, farbe, schicht, art)


static func _fest(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	n.fest_kiste(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0))


static func _kf(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	_k(n, x0, x1, y0, y1, z0, z1, farbe, schicht, art)
	_fest(n, x0, x1, y0, y1, z0, z1)


static func _flach(n: RefCounted, x0: float, x1: float, z0: float, z1: float, y: float, farbe: Color, schicht := Netz.BETON) -> void:
	n.platte(Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y, z0), Vector3(x0, y, z0), farbe, schicht)


# ---------------------------------------------------------------- Boden

static func _grund(n: RefCounted, west: bool, loecher: Array) -> void:
	var a := -HALB if west else 0.0
	var b := 0.0 if west else HALB
	# unten
	_flach(n, a, b, -26.0 - GANG, 0.0, 0.0, PLATTEN, Netz.STEINE)
	_fest(n, a, b, -1.5, 0.0, -26.0 - GANG, 0.0)
	# Mitte und oben: links und rechts der Freitreppe mit Bogengang, dahinter voll
	for s: Array in ([[a, L], [L, b]] if west else [[a, R], [R, b]]):
		var achse := absf((s[0] + s[1]) * 0.5 - Plan.K_ACHSE) < Plan.K_TREPPE
		var tief := 0.0 if achse else GANG
		_flach(n, s[0], s[1], -62.0 - tief if not achse else -50.0, -26.0, B, PLATTEN.lightened(0.05), Netz.BETON)
		_fest(n, s[0], s[1], -1.5, B, -62.0 - GANG, -26.0 - tief)
		if not achse:
			_fest(n, s[0], s[1], B - 1.1, B, -26.0 - GANG, -26.0)
			_fest(n, s[0], s[1], C - 1.1, C, -62.0 - GANG, -62.0)
		var stuecke := [Rect2(s[0], -100.0, s[1] - s[0], 38.0)]
		for l: Rect2 in loecher:
			var neu := []
			for r: Rect2 in stuecke:
				neu += Villen._ohne(r, l)
			stuecke = neu
		for r: Rect2 in stuecke:
			_flach(n, r.position.x, r.end.x, r.position.y, r.end.y, C, PLATTEN, Netz.STEINE)
			_fest(n, r.position.x, r.end.x, C - 3.0, C, r.position.y, minf(r.end.y, -62.0 - tief))
		_fest(n, s[0], s[1], B - 1.0, C - 3.0, -100.0, -62.0 - tief)
	# Muster: dunkle Bahnen quer
	for i in 12:
		var x := a + 5.0 + i * 10.4
		if x > L - 1.0 and x < R + 1.0:
			continue
		_flach(n, x, x + 0.6, -25.0, -0.6, 0.014, DUNKEL, Netz.STEINE)
		_flach(n, x, x + 0.6, -61.0, -27.0, B + 0.014, DUNKEL.lightened(0.15), Netz.STEINE)


## Mauer am linken und rechten Rand: neben der steigenden Strasse, hoch genug fuer beide Seiten
static func _umrandung(n: RefCounted, west: bool) -> void:
	var seite := -1.0 if west else 1.0
	var teile := [[0.0, 12.0], [12.0, 26.0], [26.0, 38.0], [38.0, 50.0], [50.0, 62.0], [62.0, 74.0], [74.0, 87.0], [87.0, 100.0]] if west \
		else [[5.0, 13.0], [13.0, 20.0], [20.0, 26.0], [26.0, 36.0], [36.0, 46.5], [53.5, 62.0], [62.0, 74.0], [74.0, 87.0], [87.0, 99.0]]
	for t: Array in teile:
		var eben := Plan.kaskade_boden(100.0, (t[0] + t[1]) * 0.5)
		var oben := maxf(Plan.STEIGUNG * t[1] / 100.0 + Plan.KANTE, eben) + 1.0
		var x0 := seite * (HALB - 0.05)
		var x1 := seite * (HALB - 0.75)
		_kf(n, minf(x0, x1), maxf(x0, x1), minf(eben, Plan.STEIGUNG * t[0] / 100.0) - 0.8, oben, -t[1], -t[0], SAND, Netz.STEINE)
		_k(n, minf(x0, x1) - 0.1, maxf(x0, x1) + 0.1, oben - 0.05, oben + 0.12, -t[1] - 0.05, -t[0] + 0.05, HELL, Netz.BETON)
		for v in [t[0] + 0.5, (t[0] + t[1]) * 0.5]:
			n.kugel(Vector3(seite * (HALB - 0.4), oben + 0.42, -v), Vector3(0.34, 0.34, 0.34), Color(0.24, 0.44, 0.2), Netz.GRAS, Netz.MATT, 8, 5)
	# Stirnwaende der Bogengaenge: sonst laeuft man am Ende unter die Strasse
	for t: Array in [[-0.8, B - 0.03, -26.0], [B - 0.8, C - 0.03, -62.0]]:
		var x0 := seite * (HALB - 0.08)
		var x1 := seite * (HALB - 0.8)
		_kf(n, minf(x0, x1), maxf(x0, x1), t[0], t[1], t[2] - GANG - 0.3, t[2] + 0.05, SAND, Netz.STEINE)
	if west:
		return
	# Eingaenge von der Strasse im Osten: kurze verwundene Rampe, dort wo die Strasse so hoch ist wie die Ebene
	for t: Array in [[0.0, 5.0, 0.0], [46.5, 53.5, B]]:
		for k in 2:
			var va := lerpf(t[0], t[1], k * 0.5)
			var vb := lerpf(t[0], t[1], k * 0.5 + 0.5)
			var ya: float = Plan.STEIGUNG * va / 100.0 + Plan.KANTE
			var yb: float = Plan.STEIGUNG * vb / 100.0 + Plan.KANTE
			var y: float = t[2] + 0.03
			var e := [Vector3(118.5, y, -va), Vector3(HALB, ya, -va), Vector3(HALB, yb, -vb), Vector3(118.5, y, -vb)]
			for d in [[e[0], e[1], e[2]], [e[0], e[2], e[3]]]:
				n.platte(d[0], d[1], d[2], d[2], DUNKEL, Netz.STEINE)
				var alle: Array = d.duplicate()
				for q: Vector3 in d:
					alle.append(q + Vector3.DOWN * 1.2)
				n.fest_dach(alle)


# ---------------------------------------------------------------- Freitreppe mit Wasser

static func _wassertreppe(n: RefCounted, rng: RandomNumberGenerator) -> void:
	var m := Plan.K_ACHSE
	for f: Array in [[-14.0, 0.0, -26.0, B], [-50.0, B, -62.0, C]]:
		var zahl := 40
		var tritt: float = (f[0] - f[2]) / zahl
		var hub: float = (f[3] - f[1]) / zahl
		for s in [-1.0, 1.0]:
			var x0: float = m - 14.0 if s < 0.0 else m + 4.4
			var x1: float = x0 + 9.6
			for i in zahl:
				_k(n, x0, x1, f[1] - 0.3 if i < 3 else f[1] + (i - 2) * hub, f[1] + (i + 1) * hub, f[0] - (i + 1) * tritt, f[0] - i * tritt, HELL.darkened(0.06 * (i % 2)), Netz.BETON)
			n.fest_dach([Vector3(x0, f[1] + hub, f[0]), Vector3(x1, f[1] + hub, f[0]), Vector3(x0, f[3], f[2] + tritt), Vector3(x1, f[3], f[2] + tritt), Vector3(x0, f[3], f[2]), Vector3(x1, f[3], f[2]),
				Vector3(x0, f[1] - 0.5, f[0]), Vector3(x1, f[1] - 0.5, f[0]), Vector3(x0, f[1] - 0.5, f[2]), Vector3(x1, f[1] - 0.5, f[2])])
			# aeussere Wange in Stufen, darauf Kugeln und Schalen
			var a: float = m - 14.9 if s < 0.0 else m + 14.0
			for i in 4:
				var z0: float = lerpf(f[0], f[2], (i + 1) / 4.0)
				var z1: float = lerpf(f[0], f[2], i / 4.0)
				var y: float = lerpf(f[1], f[3], (i + 1) / 4.0) + 0.85
				_kf(n, a, a + 0.9, f[1] - 0.3, y, z0, z1, SAND, Netz.STEINE)
				_k(n, a - 0.08, a + 0.98, y - 0.02, y + 0.12, z0 - 0.04, z1 + 0.04, HELL, Netz.BETON)
				if i % 2 == 0:
					n.kugel(Vector3(a + 0.45, y + 0.5, (z0 + z1) * 0.5), Vector3(0.36, 0.36, 0.36), Villa.LICHT, Netz.GLATT, Netz.LEUCHT, 9, 6)
				else:
					Garten._kuebel(n, Vector3(a + 0.45, y + 0.1, (z0 + z1) * 0.5), 0.36, rng)
			# innere Mauer zum Wasser
			a = m - 4.4 if s < 0.0 else m + 4.0
			for i in 6:
				var z0: float = lerpf(f[0], f[2], (i + 1) / 6.0)
				var z1: float = lerpf(f[0], f[2], i / 6.0)
				var y: float = lerpf(f[1], f[3], (i + 1) / 6.0) + 0.45
				_kf(n, a, a + 0.4, f[1] - 0.3, y, z0, z1, HELL, Netz.BETON)
		# sechs Becken, aus jedem faellt das Wasser ins naechste
		for i in 6:
			var z0: float = lerpf(f[0], f[2], (i + 1) / 6.0)
			var z1: float = lerpf(f[0], f[2], i / 6.0)
			var y: float = lerpf(f[1], f[3], (i + 1) / 6.0)
			_kf(n, m - 4.0, m + 4.0, f[1] - 0.3, y - 0.25, z0, z1, Color(0.6, 0.8, 0.82))
			_kf(n, m - 4.0, m + 4.0, f[1] - 0.3, y + 0.1, z1 - 0.3, z1, HELL, Netz.BETON)
			_wasser(n, m - 4.0, m + 4.0, z0, z1 - 0.3, y + 0.12)
	# Becken unten und auf der mittleren Ebene, dazwischen bleibt Platz zum Queren
	_becken(n, m - 6.0, m + 6.0, -14.0, -6.5, 0.0)
	_becken(n, m - 4.4, m + 4.4, -50.0, -36.0, B)
	n.plaetze.append(["brunnen", Transform3D(Basis.from_scale(Vector3.ONE * 2.0), n.basis * Vector3(m, 0.5, -9.0))])
	n.plaetze.append(["brunnen", Transform3D(Basis.from_scale(Vector3.ONE * 2.0), n.basis * Vector3(m, B + 0.5, -41.0))])
	for s in [-1.0, 1.0]:
		Villa.loewe(n, Vector3(m + s * 8.4, 0.0, -8.0))
		Luxus.zypresse(n, Vector3(m + s * 17.6, B, -30.0), 7.5)
		Luxus.zypresse(n, Vector3(m + s * 17.6, B, -46.0), 7.5)
		n.platz("sekt", Vector3(m + s * 7.0, B, -33.5), s * 0.9)
		n.platz("handy", Vector3(m + s * 8.0, B, -30.0), 0.0)


## Rechteckiges Becken mit Rand, das Wasser steht ueber dem Platz (kein Loch noetig)
static func _becken(n: RefCounted, x0: float, x1: float, z0: float, z1: float, y: float) -> void:
	_flach(n, x0, x1, z0, z1, y + 0.05, Color(0.55, 0.8, 0.84), Netz.GLATT)
	for e: Array in [[x0 - 0.45, x1 + 0.45, z1, z1 + 0.45], [x0 - 0.45, x0, z0, z1], [x1, x1 + 0.45, z0, z1], [x0 - 0.45, x1 + 0.45, z0 - 0.02, z0 + 0.3]]:
		_kf(n, e[0], e[1], y - 0.2, y + 0.5, e[2], e[3], HELL, Netz.BETON)
	_wasser(n, x0, x1, z0 + 0.3, z1, y + 0.34)


static func _wasser(n: RefCounted, x0: float, x1: float, z0: float, z1: float, y: float) -> void:
	n.plaetze.append(["pool", Transform3D(Basis.from_scale(Vector3((x1 - x0) * 0.5, 1, (z1 - z0) * 0.5)), n.basis * Vector3((x0 + x1) * 0.5, y, (z0 + z1) * 0.5))])


## Wasserfaelle der Freitreppe: [Mitte der Oberkante, Fallhoehe, Breite] in der Welt (gezeichnet in kern/pools.gd)
static func faelle() -> Array:
	var aus := []
	for f: Array in [[-14.0, 0.0, -26.0, B], [-50.0, B, -62.0, C]]:
		for i in 6:
			var unten := lerpf(f[1], f[3], i / 6.0) + (0.12 if i else 0.3)
			var oben := lerpf(f[1], f[3], (i + 1) / 6.0) + 0.14
			aus.append([Vector3(Plan.KASKADE_X + Plan.K_ACHSE, oben, -Plan.HUEGEL_Z + lerpf(f[0], f[2], i / 6.0) + 0.06), oben - unten, 7.6])
	return aus


## Blumenbeete mit niedriger Hecke an der vorderen Kante der Ebenen
static func _beete(n: RefCounted, west: bool, rng: RandomNumberGenerator) -> void:
	for t: Array in [[B, -28.4], [C, -64.0]]:
		var x := -HALB + 5.0 if west else R + 7.0
		var i := 0
		while x < (L - 13.0 if west else HALB - 12.0):
			var y: float = t[0]
			var z: float = t[1]
			if not (y > 10.0 and absf(x + 3.5 + 66.0) < 6.5):
				_flach(n, x, x + 7.0, z - 1.4, z, y + 0.12, Color(0.34, 0.27, 0.2), Netz.KIES)
				n.fest_kiste(Vector3(x + 3.5, y + 0.05, z - 0.7), Vector3(7.0, 0.14, 1.4))
				for e: Array in [[x - 0.2, x + 7.2, z, z + 0.22], [x - 0.2, x + 7.2, z - 1.62, z - 1.4], [x - 0.2, x, z - 1.4, z], [x + 7.0, x + 7.2, z - 1.4, z]]:
					Villen.hecke(n, e[0], e[1], e[2], e[3], y, 0.42)
				for k in 5:
					var q := Vector3(x + 0.9 + k * 1.3, y + 0.3, z - 0.7)
					n.fuer_mittel().kugel(q, Vector3(0.55, 0.34, 0.5), Color(0.28, 0.45, 0.2), Netz.GRAS, Netz.MATT, 7, 4)
					Luxus.blueten(n, q + Vector3(0, 0.12, 0), 0.6, rng)
				if i % 2 == 0:
					Garten._kegelbusch(n, Vector3(x + 3.5, y, z - 0.7), 1.9)
			x += 9.6
			i += 1


# ---------------------------------------------------------------- Bogengang mit Laeden, traegt die Ebene darueber

static func _bogengang(n: RefCounted, a: float, b: float, y: float, z: float, namen: Array, ab: int, rng: RandomNumberGenerator) -> void:
	if b - a < 6.0:
		return
	var zahl := roundi((b - a) / 5.6)
	var w := (b - a) / zahl
	var oben := (B if y < 1.0 else C) - 0.02
	var hinten := z - GANG
	var kaempfer := y + 3.5
	var r := w * 0.5 - 0.45
	for i in zahl + 1:
		var x := a + i * w
		_kf(n, x - 0.45, x + 0.45, y - 0.1, kaempfer, z - 0.8, z, SAND, Netz.STEINE)
		_k(n, x - 0.55, x + 0.55, kaempfer - 0.18, kaempfer + 0.08, z - 0.9, z + 0.1, HELL, Netz.BETON)
		_k(n.fuer_mittel(), x - 0.55, x + 0.55, y, y + 0.35, z - 0.9, z + 0.1, DUNKEL, Netz.BETON)
		# Goldene Lampe am Pfeiler
		n.fuer_mittel().kugel(Vector3(x, y + 2.7, z + 0.28), Vector3(0.17, 0.24, 0.17), Villa.LICHT, Netz.GLATT, Netz.LEUCHT, 7, 5)
		_k(n.fuer_klein(), x - 0.05, x + 0.05, y + 2.98, y + 3.05, z, z + 0.32, Villa.GOLD, Netz.GLATT, Netz.METALL)
	for i in zahl:
		var m := a + (i + 0.5) * w
		for k in 8:
			var w0 := PI * k / 8.0
			var w1 := PI * (k + 1) / 8.0
			var p := Vector3(m + cos(w0) * r, kaempfer + sin(w0) * r, z)
			var q := Vector3(m + cos(w1) * r, kaempfer + sin(w1) * r, z)
			var t := Vector3(0, 0, -0.8)
			var op := Vector3(p.x, oben, z)
			var oq := Vector3(q.x, oben, z)
			n.platte(q, p, op, oq, SAND, Netz.STEINE)
			n.platte(p + t, q + t, oq + t, op + t, SAND.darkened(0.1), Netz.STEINE)
			n.platte(p, q, q + t, p + t, HELL.darkened(0.08), Netz.BETON)
		_k(n.fuer_mittel(), m - 0.24, m + 0.24, kaempfer + r - 0.12, kaempfer + r + 0.5, z - 0.1, z + 0.12, HELL, Netz.BETON)
		_laden(n, m, w, y, hinten, namen[(ab + i) % namen.size()], y > 1.0, i, rng)
	# Zwickel ueber den Pfeilern
	for i in zahl + 1:
		var x := a + i * w
		for t in [0.0, -0.8]:
			var e := [Vector3(x - 0.45, kaempfer, z + t), Vector3(x + 0.45, kaempfer, z + t), Vector3(x + 0.45, oben, z + t), Vector3(x - 0.45, oben, z + t)]
			if t < 0.0:
				e = [e[1], e[0], e[3], e[2]]
			n.platte(e[0], e[1], e[2], e[3], SAND if t == 0.0 else SAND.darkened(0.1), Netz.STEINE)
	_fest(n, a - 0.45, b + 0.45, kaempfer + r, oben, z - 0.8, z)
	# Decke, Gesims, Gelaender oben
	n.platte(Vector3(a, oben - 0.25, hinten), Vector3(b, oben - 0.25, hinten), Vector3(b, oben - 0.25, z - 0.8), Vector3(a, oben - 0.25, z - 0.8), HELL, Netz.PUTZ)
	_kf(n, a - 0.4, b + 0.4, oben - 0.3, oben + 0.1, z - 0.3, z + 0.35, HELL, Netz.BETON)
	n.fest_huelle(Vector3((a + b) * 0.5, oben - 0.1, z), Vector3(b - a + 0.8, 0.4, 0.7))
	var teile := ceili((b - a) / 14.0)
	for i in teile:
		var x0 := lerpf(a, b, float(i) / teile)
		var x1 := lerpf(a, b, float(i + 1) / teile)
		Villa._balustrade(n, Vector3(x0 + 0.35, oben + 0.1, z), Vector3(x1 - 0.35, oben + 0.1, z))
		_kf(n, x0 - 0.35, x0 + 0.35, oben, oben + 1.2, z - 0.35, z + 0.3, SAND, Netz.BETON)
		Garten._kuebel(n, Vector3(x0, oben + 1.2, z), 0.28, rng)


## Ein Laden hinten im Bogengang: Schaufenster, Tuer, Markise, Schild
static func _laden(n: RefCounted, m: float, w: float, y: float, z: float, name: String, essen: bool, nr: int, rng: RandomNumberGenerator) -> void:
	var alt := Kram.ein(n, Vector3(m, y, z))
	var h := w * 0.5
	var stoff := Color.html(STOFFE[(nr * 5 + (2 if essen else 0)) % STOFFE.size()])
	var links := nr % 2 == 0
	# Schaufenster und Tuer
	var f0 := -h + 0.35 if links else -h + 1.85
	var f1 := h - 1.85 if links else h - 0.35
	var t0 := h - 1.65 if links else -h + 0.45
	n.scheibe(f0, f1, 0.45, 3.0, 0.02, rng.randf())
	n.scheibe(t0, t0 + 1.2, 0.05, 2.6, 0.02, rng.randf())
	for e: Array in [[-h, minf(f0, t0), 0.0, 3.1], [minf(f1, t0 + 1.2), maxf(f0, t0), 0.0, 3.1], [maxf(f1, t0 + 1.2), h, 0.0, 3.1], [f0, f1, 0.0, 0.45], [f0, f1, 3.0, 3.1], [t0, t0 + 1.2, 2.6, 3.1], [-h, h, 3.1, 7.3]]:
		Villa._platte(n, e[0], e[1], e[2], e[3], 0.02, stoff.darkened(0.35) if e[3] < 3.2 else HELL, Netz.GLATT if e[3] < 3.2 else Netz.PUTZ)
	_k(n.fuer_klein(), t0 + (0.12 if links else 1.0), t0 + (0.2 if links else 1.08), 0.9, 1.7, 0.03, 0.12, Villa.GOLD, Netz.GLATT, Netz.METALL)
	# Schild
	_k(n.fuer_mittel(), -h + 0.35, h - 0.35, 3.3, 4.1, 0.02, 0.12, stoff.darkened(0.45))
	var gross := minf(0.42, (w - 1.2) / (name.length() * 0.82))
	Schrift.schreibe(n.fuer_mittel(), Vector3(0, 3.7, 0.15), name, gross, Villa.GOLD, Netz.METALL, 0.05)
	Villa.band(n.fuer_mittel(), -h + 0.4, h - 0.4, 3.24, 0.16)
	# Deckenlampe
	n.fuer_mittel().kugel(Vector3(0, 6.7, 2.1), Vector3(0.3, 0.2, 0.3), Villa.LICHT, Netz.GLATT, Netz.LEUCHT, 8, 5)
	if not essen and nr % 3 == 1:
		Garten._kuebel(n, Vector3(f0 + 0.2, 0, 0.6), 0.34, rng)
	Kram.setze(n, alt)


# ---------------------------------------------------------------- unten: Promenade zwischen Stadtmauer und Boutiquen

static func _promenade(n: RefCounted, west: bool, rng: RandomNumberGenerator) -> void:
	var a := -HALB + 9.0 if west else R + 5.0
	var b := L - 5.0 if west else HALB - 10.0
	var i := 0
	var x := a
	while x < b:
		# zwei Reihen Palmen in Beeten, dazwischen flaniert man
		for z in [-5.0, -19.5]:
			if i % 2 == (0 if z > -10.0 else 1):
				Luxus.laterne(n, Vector3(x, 0, z))
				continue
			_kf(n, x - 1.5, x + 1.5, -0.1, 0.42, z - 1.0, z + 1.0, HELL, Netz.BETON)
			_flach(n, x - 1.3, x + 1.3, z - 0.8, z + 0.8, 0.46, Color(0.36, 0.5, 0.24), Netz.GRAS)
			Baum.palme(n, Vector3(x, 0.4, z), rng.randf_range(8.5, 11.0), rng)
			Luxus.blueten(n, Vector3(x - 0.8, 0.45, z), 0.45, rng)
			Luxus.blueten(n, Vector3(x + 0.8, 0.45, z), 0.45, rng)
		if i % 2 == 0:
			var alt := Kram.ein(n, Vector3(x + 4.4, -Plan.KANTE, -3.2), PI)
			Moebel.bank(n, 0.0, 0.0)
			Kram.setze(n, alt)
		i += 1
		x += 8.8
	if west:
		_salon(n, Vector3(-52.0, 0, -12.2), rng)
		Luxus.skulptur(n, Vector3(-94.0, 0, -12.0), rng)
		_kiosk(n, Vector3(-22.0, 0, -12.0), rng)
	else:
		_kiosk(n, Vector3(52.0, 0, -12.0), rng)
		Luxus.brunnen(n, Vector3(84.0, 0, -12.0), 2.6)
		Luxus.skulptur(n, Vector3(104.0, 0, -12.0), rng)
	for k in 5:
		var px := lerpf(a + 4.0, b - 4.0, (k + 0.5) / 5.0)
		n.platz("handy" if k % 2 else "sekt", Vector3(px, 0.02, -23.0), rng.randf_range(-0.6, 0.6) + PI * (k % 2))


## Offener Glaspavillon mit Sportwagen auf runden Podesten
static func _salon(n: RefCounted, p: Vector3, rng: RandomNumberGenerator) -> void:
	var alt := Kram.ein(n, p)
	var h := 15.0
	_kf(n, -h, h, -0.1, 0.16, -4.6, 4.6, Color(0.2, 0.2, 0.21), Netz.BETON)
	Villa.dach(n, -h, h, -4.6, 4.6, 4.4, Villa.WEISS, [0.7, 0.7, 0.7, 0.7], 0.35)
	for x in [-14.4, -4.8, 4.8, 14.4]:
		for z in [-4.2, 4.2]:
			_k(n, x - 0.1, x + 0.1, 0.1, 4.4, z - 0.1, z + 0.1, Villa.DUNKEL, Netz.GLATT, Netz.METALL)
			n.fest_duenn(Vector3(x, 2.2, z), Vector3(0.22, 4.4, 0.22))
	Villa.band(n, -h, h, 4.36, 4.9)
	Villa.band(n, -h, h, 4.36, -4.9)
	for i in 3:
		var x := -9.6 + i * 9.6
		n.rolle(Vector3(x, 0.1, 0), 3.0, 3.0, 0.3, Villa.WEISS, Netz.GLATT, Netz.LACK, 12)
		n.rolle(Vector3(x, 0.12, 0), 3.06, 3.06, 0.1, Villa.LICHT, Netz.GLATT, Netz.LEUCHT, 12, Basis(), false)
		var e := []
		for k in 10:
			for y in [0.1, 0.4]:
				e.append(Vector3(x + cos(TAU * k / 10.0) * 3.0, y, sin(TAU * k / 10.0) * 3.0))
		n.fest_dach(e)
		Auto.parke(n, Vector3(x, 0.4, 0), 0.5 + i * 0.9, "sport", Color.html(["#d8241c", "#e8c21a", "#16171a"][i]))
		n.platz("handy", Vector3(x + 4.6, 0.18, 2.6), -2.2)
	for s in [0.0, PI]:
		var q := Kram.ein(n, Vector3(0, 5.3, sin(s + PI * 0.5) * 4.9), s)
		Schrift.schreibe(n, Vector3.ZERO, "MOTORSALON", 0.95, Villa.GOLD, Netz.METALL, 0.12)
		_k(n, -4.0, 4.0, -0.62, -0.5, -0.05, 0.05, Villa.DUNKEL)
		Kram.setze(n, q)
	Kram.setze(n, alt)


## Runder Kiosk mit Champagner, Tische davor
static func _kiosk(n: RefCounted, p: Vector3, rng: RandomNumberGenerator) -> void:
	var alt := Kram.ein(n, p)
	n.rolle(Vector3.ZERO, 1.7, 1.7, 1.1, Color(0.18, 0.32, 0.28), Netz.BRETTER, Netz.MATT, 12, Basis(), false)
	n.rolle(Vector3(0, 1.1, 0), 1.95, 1.95, 0.1, HELL, Netz.GLATT, Netz.LACK, 12)
	n.rolle(Vector3(0, 1.1, 0), 0.9, 0.9, 1.8, Color(0.18, 0.32, 0.28), Netz.BRETTER, Netz.MATT, 10, Basis(), false)
	n.rolle(Vector3(0, 2.9, 0), 2.7, 0.3, 1.1, KUPFER, Netz.BLECH, Netz.MATT, 12)
	n.kugel(Vector3(0, 4.1, 0), Vector3(0.26, 0.3, 0.26), Villa.GOLD, Netz.GLATT, Netz.METALL, 8, 5)
	for i in 6:
		var w := TAU * (i + 0.5) / 6.0
		n.rolle(Vector3(cos(w) * 1.8, 1.1, sin(w) * 1.8), 0.05, 0.05, 1.85, Villa.GOLD, Netz.GLATT, Netz.METALL, 5)
	n.fest_kiste(Vector3(0, 0.6, 0), Vector3(3.2, 1.2, 3.2))
	n.fest_kiste(Vector3(0, 0.6, 0), Vector3(3.2, 1.2, 3.2), PI * 0.25)
	n.fest_kiste(Vector3(0, 1.9, 0), Vector3(1.5, 2.2, 1.5))
	n.fest_dach(range(10).map(func(i): return Vector3(cos(TAU * i / 10.0) * 2.7, 2.9, sin(TAU * i / 10.0) * 2.7)) + [Vector3(0.3, 4.0, 0), Vector3(-0.3, 4.0, 0), Vector3(0, 4.0, 0.3)])
	for i in 8:
		n.fuer_klein().rolle(Vector3(cos(i * 0.8) * 1.5, 1.2, sin(i * 0.8) * 1.5), 0.045, 0.03, 0.3, Color(0.16, 0.34, 0.2), Netz.GLATT, Netz.LACK, 6)
	for s in [-1.0, 1.0]:
		for z in [-3.2, 3.2]:
			var o := Vector3(s * 5.6, 0, z)
			Garten._tisch(n, o, 0.5, Villa.WEISS)
			Garten._schirm(n, o, 1.7, Color.html(STOFFE[rng.randi() % STOFFE.size()]))
			for e in [-1.0, 1.0]:
				Garten.sitz(n, o + Vector3(e * 1.0, 0, 0), -e * PI * 0.5, 0.7, Villa.HOLZ)
	n.platz("sekt", Vector3(2.6, 0.02, 0.6), -1.9)
	n.platz("sekt", Vector3(-2.7, 0.02, -0.4), 1.6)
	Kram.setze(n, alt)


# ---------------------------------------------------------------- Mitte links: Rosengarten mit Schachbrett und Pergola

static func _rosengarten(n: RefCounted, rng: RandomNumberGenerator) -> void:
	# vier Beete um einen Brunnen
	var m := Vector3(-34.0, B, -44.0)
	Luxus.brunnen(n, m, 3.0)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var c := m + Vector3(sx * 12.5, 0, sz * 8.2)
			_flach(n, c.x - 7.4, c.x + 7.4, c.z - 4.2, c.z + 4.2, B + 0.03, Color(0.36, 0.5, 0.24), Netz.GRAS)
			for e: Array in [[-7.5, 7.5, -4.4, -4.0], [-7.5, 7.5, 4.0, 4.4], [-7.5, -7.1, -4.0, 4.0], [7.1, 7.5, -4.0, 4.0]]:
				Villen.hecke(n, c.x + e[0], c.x + e[1], c.z + e[2], c.z + e[3], B, 0.6)
			Garten._kegelbusch(n, c, 2.4)
			for i in 12:
				var q := c + Vector3(-5.6 + (i % 6) * 2.24, 0, -2.0 if i < 6 else 2.0)
				n.fuer_mittel().kugel(q + Vector3(0, 0.35, 0), Vector3(0.5, 0.42, 0.5), Color(0.26, 0.42, 0.2), Netz.GRAS, Netz.MATT, 7, 4)
				Luxus.blueten(n, q + Vector3(0, 0.5, 0), 0.5, rng)
	for s in [-1.0, 1.0]:
		var alt := Kram.ein(n, m + Vector3(s * 3.6, -Plan.KANTE, 8.0), -s * PI * 0.5)
		Moebel.bank(n, 0.0, 0.0)
		Kram.setze(n, alt)
	# grosses Schachspiel
	var o := Vector3(-68.0, B, -44.0)
	_kf(n, o.x - 6.6, o.x + 6.6, B - 0.1, B + 0.05, o.z - 6.6, o.z + 6.6, HELL, Netz.BETON)
	for i in 64:
		if (i + i / 8) % 2:
			var x := o.x - 6.0 + (i % 8) * 1.5
			var z := o.z - 6.0 + (i / 8) * 1.5
			_flach(n, x, x + 1.5, z, z + 1.5, B + 0.075, Color(0.16, 0.16, 0.17), Netz.GLATT)
	for i in 14:
		var weiss := i < 7
		var feld := Vector2i([0, 2, 3, 4, 7, 5, 1][i % 7], [0, 1, 0, 2, 1, 3, 1][i % 7] if weiss else 7 - [0, 1, 0, 2, 0, 3, 1][i % 7])
		_figur(n, Vector3(o.x - 5.25 + feld.x * 1.5, B + 0.05, o.z - 5.25 + feld.y * 1.5), i % 7, Color(0.94, 0.92, 0.86) if weiss else Color(0.13, 0.12, 0.12))
	n.platz("sekt", o + Vector3(-7.6, 0, 1.0), PI * 0.5)
	n.platz("handy", o + Vector3(7.6, 0, -1.0), -PI * 0.5)
	# Pergola mit Glyzinien, Sofas darunter
	var p := Vector3(-101.0, B, -44.0)
	for i in 6:
		var x := p.x - 12.5 + i * 5.0
		for z in [-3.4, 3.4]:
			n.rolle(Vector3(x, B, p.z + z), 0.28, 0.24, 3.3, HELL, Netz.GLATT, Netz.MATT, 9, Basis(), false)
			n.fest_duenn(Vector3(x, B + 1.65, p.z + z), Vector3(0.5, 3.3, 0.5))
		_k(n, x - 0.1, x + 0.1, B + 3.42, B + 3.66, p.z - 4.3, p.z + 4.3, Villa.HOLZ, Netz.BRETTER)
	for z in [-3.4, 3.4]:
		_k(n, p.x - 13.4, p.x + 13.4, B + 3.26, B + 3.46, p.z + z - 0.13, p.z + z + 0.13, Villa.HOLZ.darkened(0.15), Netz.BRETTER)
	_fest(n, p.x - 13.4, p.x + 13.4, B + 3.3, B + 3.62, p.z - 4.3, p.z + 4.3)
	for i in 34:
		var q := Vector3(p.x + rng.randf_range(-12.6, 12.6), B + 3.7, p.z + rng.randf_range(-3.9, 3.9))
		n.kugel(q, Vector3(rng.randf_range(0.7, 1.2), 0.32, rng.randf_range(0.7, 1.1)), Color(0.3, 0.47, 0.22), Netz.GRAS, Netz.MATT, 7, 4)
		n.fuer_mittel().kugel(q + Vector3(0, -0.55, 0), Vector3(0.18, 0.42, 0.18), [Color(0.62, 0.45, 0.78), Color(0.75, 0.6, 0.86)][i % 2], Netz.GRAS, Netz.MATT, 6, 4)
	Luxus.lounge(n, p + Vector3(-7.0, 0, 0), rng)
	Luxus.lounge(n, p + Vector3(6.0, 0, 0), rng)
	for i in 4:
		Baum.palme(n, Vector3(-88.0 + i * 24.0, B, -57.5 if i % 2 else -30.6), rng.randf_range(8.0, 10.0), rng)
	for i in 5:
		Luxus.zypresse(n, Vector3(-119.0, B, -31.0 - i * 6.4), 6.5)


## Schachfigur, art 0..6
static func _figur(n: RefCounted, p: Vector3, art: int, f: Color) -> void:
	var h: float = [1.1, 0.75, 1.35, 0.75, 1.0, 0.75, 0.75][art]
	n.rolle(p, 0.42, 0.36, 0.16, f, Netz.GLATT, Netz.LACK, 10)
	n.rolle(p + Vector3(0, 0.14, 0), 0.3, 0.16, h * 0.75, f, Netz.GLATT, Netz.LACK, 9, Basis(), false)
	match art:
		0: n.rolle(p + Vector3(0, h * 0.8, 0), 0.28, 0.3, 0.32, f, Netz.GLATT, Netz.LACK, 9)
		2:
			n.rolle(p + Vector3(0, h * 0.8, 0), 0.18, 0.28, 0.3, f, Netz.GLATT, Netz.LACK, 9)
			n.kiste(p + Vector3(0, h + 0.2, 0), Vector3(0.1, 0.36, 0.08), Villa.GOLD, Netz.GLATT, Netz.METALL, 0.0)
			n.kiste(p + Vector3(0, h + 0.24, 0), Vector3(0.28, 0.09, 0.08), Villa.GOLD, Netz.GLATT, Netz.METALL, 0.0)
		4: n.kugel(p + Vector3(0, h * 0.95, 0), Vector3(0.2, 0.32, 0.2), f, Netz.GLATT, Netz.LACK, 9, 6)
		_: n.kugel(p + Vector3(0, h * 0.95, 0), Vector3(0.23, 0.23, 0.23), f, Netz.GLATT, Netz.LACK, 9, 6)
	n.fest_duenn(p + Vector3(0, h * 0.5, 0), Vector3(0.6, h, 0.6))


# ---------------------------------------------------------------- Mitte rechts: Restaurants im Freien

static func _restaurants(n: RefCounted, rng: RandomNumberGenerator) -> void:
	for i in 12:
		var o := Vector3(35.0 + (i % 6) * 9.6, B, -57.4 if i < 6 else -52.0)
		if i % 6 == 3:
			continue
		Garten._tisch(n, o, 0.6, Villa.WEISS)
		if i < 6:
			Garten._schirm(n, o, 1.8, Color.html(STOFFE[(i * 2 + 1) % STOFFE.size()]))
		for s in [-1.0, 1.0]:
			Garten.sitz(n, o + Vector3(s * 1.1, 0, 0), -s * PI * 0.5, 0.75, Villa.HOLZ)
	Luxus.bar(n, Vector3(62.5, B, -46.0), rng)
	# Spiegelteich mit kleinen Inseln, dahinter die Aussicht
	_becken(n, 34.0, 92.0, -38.5, -32.0, B)
	for i in 5:
		var x := 40.0 + i * 11.5
		n.rolle(Vector3(x, B, -35.2), 1.5, 1.4, 0.62, HELL, Netz.BETON, Netz.MATT, 12)
		n.fest_kiste(Vector3(x, B + 0.31, -35.2), Vector3(2.2, 0.62, 2.2))
		if i % 2:
			Baum.pflanze(n, Vector3(x, B + 0.5, -35.2), 4.6, rng)
		else:
			Garten._kugelbusch(n, Vector3(x, B + 0.55, -35.2), 0.9)
		for k in 5:
			var w := rng.randf() * TAU
			n.fuer_mittel().rolle(Vector3(x + cos(w) * rng.randf_range(2.2, 3.6), B + 0.35, -35.2 + sin(w) * 2.4), 0.3, 0.3, 0.03, Color(0.3, 0.52, 0.28), Netz.GRAS, Netz.MATT, 8)
	n.plaetze.append(["brunnen", Transform3D(Basis.from_scale(Vector3.ONE * 1.5), n.basis * Vector3(63.0, B + 0.4, -35.2))])
	Luxus.lichterkette(n, Vector3(33.0, B, -48.6), Vector3(58.0, B, -48.6))
	Luxus.lichterkette(n, Vector3(67.5, B, -48.6), Vector3(92.0, B, -48.6))
	for i in 5:
		Baum.palme(n, Vector3(31.5 + i * 16.5, B, -43.0), rng.randf_range(8.0, 10.5), rng)
	Luxus.skulptur(n, Vector3(104.0, B, -42.0), rng)
	Luxus.skulptur(n, Vector3(98.0, B, -35.0), rng)
	for i in 4:
		Luxus.zypresse(n, Vector3(119.0, B, -30.0 - i * 4.6), 6.5)
	for p in [Vector3(45.0, B, -42.2), Vector3(46.0, B, -41.4), Vector3(76.0, B, -43.0), Vector3(84.0, B, -29.6), Vector3(56.0, B, -29.4)]:
		n.platz("sekt", p, p.x)


# ---------------------------------------------------------------- oben links: das Casino

static func _casino(n: RefCounted, T: Transform3D, rng: RandomNumberGenerator) -> void:
	var M := T * Transform3D(Basis(), Vector3(-66.0, C, -80.5))
	Kram.setze(n, M)
	var f := Color(0.95, 0.88, 0.74)
	Villa._mauer(n, -31.0, 31.0, -8.5, 7.0, 10.0, f)
	_k(n, -31.4, 31.4, 9.8, 10.3, -8.9, 7.4, Villa.WEISS)
	_fest(n, -31.4, 31.4, 9.8, 10.3, -8.9, 7.4)
	n.fest_huelle(Vector3(0, 10.05, -0.75), Vector3(62.8, 0.5, 16.3))
	# Mansarddach aus gruenem Kupfer
	var u := [Vector3(-31.0, 10.3, 7.0), Vector3(31.0, 10.3, 7.0), Vector3(31.0, 10.3, -8.5), Vector3(-31.0, 10.3, -8.5)]
	var o := [Vector3(-28.6, 14.4, 4.6), Vector3(28.6, 14.4, 4.6), Vector3(28.6, 14.4, -6.1), Vector3(-28.6, 14.4, -6.1)]
	for i in 4:
		n.platte(u[i], u[(i + 1) % 4], o[(i + 1) % 4], o[i], KUPFER, Netz.BLECH)
	n.platte(o[0], o[1], o[2], o[3], KUPFER.darkened(0.25), Netz.DACH)
	n.fest_dach(u + o)
	for z in [4.6, -6.1]:
		_k(n, -28.7, 28.7, 14.35, 14.6, z - 0.12, z + 0.12, Villa.GOLD, Netz.GLATT, Netz.METALL)
	# Fenster: unten hohe Boegen, oben Reihe
	for i in 4:
		var L4 := Villa._wand(n, M, -31.0, -8.5, 31.0, 7.0, 0.0, i)
		var zahl := 15 if i % 2 == 0 else 3
		for k in zahl:
			var x := 2.2 + k * (L4 - 4.4) / (zahl - 1)
			if i % 2 == 0 and absf(x - L4 * 0.5) < 8.5:
				continue
			Villa.bogenfenster(n, x, 0.9, 1.9, 2.8, rng)
			Villa.bogenfenster(n, x, 6.1, 1.5, 1.7, rng)
			_k(n, x - 2.0, x - 1.6, 0.0, 9.8, 0.0, 0.18, Villa.WEISS)
		Villa._zierband(n, L4, 5.3)
		_k(n, 0.0, L4, 0.0, 0.6, 0.0, 0.2, DUNKEL, Netz.STEINE)
	Kram.setze(n, M)
	# Mittelbau mit grosser Kuppel, vorn und hinten ein Eingang
	Villa._mauer(n, -8.0, 8.0, -10.5, 9.0, 14.0, f.lightened(0.15))
	_kf(n, -8.5, 8.5, 13.8, 14.5, -11.0, 9.5, Villa.WEISS)
	n.fest_huelle(Vector3(0, 14.15, -0.75), Vector3(17.0, 0.7, 20.5))
	n.rolle(Vector3(0, 14.4, -0.75), 6.6, 6.4, 3.0, f, Netz.PUTZ, Netz.MATT, 12, Basis(), false)
	n.rolle(Vector3(0, 17.2, -0.75), 6.9, 6.9, 0.4, Villa.WEISS, Netz.GLATT, Netz.MATT, 12)
	n.kugel(Vector3(0, 17.5, -0.75), Vector3(6.4, 6.0, 6.4), KUPFER, Netz.BLECH, Netz.MATT, 12, 7, 0.0)
	n.rolle(Vector3(0, 23.3, -0.75), 1.0, 0.8, 1.6, Villa.GOLD, Netz.GLATT, Netz.METALL, 9)
	n.kugel(Vector3(0, 25.2, -0.75), Vector3(0.7, 0.7, 0.7), Villa.GOLD, Netz.GLATT, Netz.METALL, 9, 6)
	for i in 12:
		var w := TAU * (i + 0.5) / 12.0
		var d := Vector3(cos(w), 0, sin(w))
		n.kiste(Vector3(0, 15.9, -0.75) + d * 6.4, Vector3(0.12, 1.9, 1.2), Color(1.0, 0.82, 0.5), Netz.GLATT, Netz.LEUCHT, 0.0, -w)
		if i % 2:
			var rippe := []
			for k in 7:
				var h := PI * 0.5 * k / 6.0
				rippe.append(Vector3(0, 17.5, -0.75) + d * cos(h) * 6.45 + Vector3(0, sin(h) * 6.05, 0))
			n.schlauch(rippe, 0.12, Villa.GOLD, Netz.METALL, 5)
	var kuppel := []
	for k in 10:
		var w := TAU * k / 10.0
		for q: Array in [[6.6, 14.4], [6.8, 17.6], [4.8, 21.5]]:
			kuppel.append(Vector3(cos(w) * q[0], q[1], sin(w) * q[0] - 0.75))
	kuppel.append(Vector3(0, 23.4, -0.75))
	n.fest_dach(kuppel)
	for seite in 2:
		var S := M if seite == 0 else M * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -1.5))
		Kram.setze(n, S)
		# drei Goldtueren unter dem Vordach
		for i in 3:
			var x := -4.6 + i * 4.6
			_k(n, x - 1.35, x + 1.35, 0.0, 4.2, 9.0, 9.12, Villa.GOLD, Netz.GLATT, Netz.METALL)
			n.scheibe(x - 1.1, x + 1.1, 0.1, 3.9, 9.14, 0.5)
			Villa.bogenfenster(_vor(n, S, 9.0), x, 10.2, 2.0, 2.6, rng)
			Kram.setze(n, S)
		for x in [-7.4, -2.4, 2.4, 7.4]:
			n.rolle(Vector3(x, 0.0, 12.0), 0.36, 0.32, 5.0, Villa.WEISS, Netz.GLATT, Netz.MATT, 10, Basis(), false)
			_k(n, x - 0.45, x + 0.45, 4.7, 5.05, 11.55, 12.45, Villa.GOLD, Netz.GLATT, Netz.METALL)
			n.fest_duenn(Vector3(x, 2.5, 12.0), Vector3(0.68, 5.0, 0.68))
		_kf(n, -8.2, 8.2, 5.0, 5.6, 9.0, 12.8, Villa.WEISS)
		n.fest_huelle(Vector3(0, 5.3, 10.9), Vector3(16.4, 0.6, 3.8))
		for i in 21:
			n.fuer_mittel().kugel(Vector3(-8.0 + i * 0.8, 5.3, 12.85), Vector3(0.11, 0.11, 0.11), Color(1.0, 0.85, 0.5), Netz.GLATT, Netz.LEUCHT, 5, 3)
		# Leuchtschrift auf dunkelroter Tafel mit goldenem Rahmen
		_kf(n, -6.6, 6.6, 5.55, 9.25, 12.0, 12.3, Color(0.3, 0.03, 0.05), Netz.GLATT)
		for q: Array in [[-6.8, 6.8, 9.15, 9.4], [-6.8, 6.8, 5.5, 5.75], [-6.8, -6.55, 5.6, 9.3], [6.55, 6.8, 5.6, 9.3]]:
			_k(n, q[0], q[1], q[2], q[3], 11.96, 12.42, Villa.GOLD, Netz.GLATT, Netz.METALL)
		Schrift.schreibe(n, Vector3(0, 6.35, 12.4), "CASINO", 2.2, Color(1.0, 0.86, 0.52), Netz.LEUCHT, 0.2)
		_flach(n, -1.6, 1.6, 9.1, 13.4 if seite else 15.4, 0.03, ROT, Netz.STOFF)
		for s in [-1.0, 1.0]:
			for z in [9.8, 13.2]:
				n.fuer_mittel().rolle(Vector3(s * 1.9, 0, z), 0.06, 0.05, 1.0, Villa.GOLD, Netz.GLATT, Netz.METALL, 6)
			n.fuer_mittel().schlauch([Vector3(s * 1.9, 0.92, 9.8), Vector3(s * 1.9, 0.66, 11.5), Vector3(s * 1.9, 0.92, 13.2)], 0.035, ROT, Netz.MATT, 5)
		n.platz("handy", Vector3(3.4, 0.0, 10.4), 0.2)
	Kram.setze(n, M)
	# Ecktuerme
	for s in [-1.0, 1.0]:
		for z in [6.0, -7.5]:
			var p := Vector3(s * 30.0, 0, z)
			n.rolle(p, 3.0, 3.0, 14.0, f.lightened(0.08), Netz.PUTZ, Netz.MATT, 12, Basis(), false)
			n.rolle(p + Vector3(0, 13.8, 0), 3.3, 3.3, 0.45, Villa.WEISS, Netz.GLATT, Netz.MATT, 12)
			n.kugel(p + Vector3(0, 14.2, 0), Vector3(2.9, 3.6, 2.9), KUPFER, Netz.BLECH, Netz.MATT, 12, 6, 0.0)
			n.rolle(p + Vector3(0, 17.7, 0), 0.22, 0.0, 2.4, Villa.GOLD, Netz.GLATT, Netz.METALL, 6)
			var e := []
			for k in 10:
				for y in [0.0, 14.2]:
					e.append(p + Vector3(cos(TAU * k / 10.0) * 3.0, y, sin(TAU * k / 10.0) * 3.0))
			n.fest_dach(e)
			n.fest_dach(range(10).map(func(k): return p + Vector3(cos(TAU * k / 10.0) * 2.8, 14.2, sin(TAU * k / 10.0) * 2.8)) + [p + Vector3(1.0, 17.5, 0), p + Vector3(-1.0, 17.5, 0), p + Vector3(0, 17.5, 1.0)])
			for k in 12:
				var w := TAU * k / 12.0
				if cos(w) * s < -0.2:
					continue
				for y in [2.6, 7.4, 11.6]:
					n.kiste(p + Vector3(cos(w) * 2.96, y, sin(w) * 2.96), Vector3(0.14, 2.0 if y < 11.0 else 1.2, 0.8), Color(0.98, 0.78, 0.45) if (k + int(y)) % 3 == 0 else Color(0.2, 0.28, 0.36), Netz.GLATT, Netz.LEUCHT if (k + int(y)) % 3 == 0 else Netz.METALL, 0.0, -w)
	Kram.setze(n, T)
	# Platz davor: ein Roulette-Rad als Mosaik
	var m := Vector3(-66.0 - 19.0, C, -67.4)
	for mm: Vector3 in [m, m + Vector3(38.0, 0, 0)]:
		_scheibe(n, mm + Vector3(0, 0.02, 0), 4.2, 24, Villa.GOLD)
		for i in 24:
			var q := []
			for k in 2:
				var w := TAU * (i + k) / 24.0
				q.append(mm + Vector3(cos(w), 0, -sin(w)) * 3.9 + Vector3(0, 0.035, 0))
				q.append(mm + Vector3(cos(w), 0, -sin(w)) * 2.3 + Vector3(0, 0.035, 0))
			n.platte(q[1], q[0], q[2], q[3], Color(0.1, 0.45, 0.25) if i == 0 else ROT if i % 2 else Color(0.1, 0.1, 0.11), Netz.GLATT)
		_scheibe(n, mm + Vector3(0, 0.05, 0), 2.1, 16, Color(0.45, 0.28, 0.16))
		_scheibe(n, mm + Vector3(0, 0.065, 0), 0.8, 12, Villa.GOLD)
	for i in 6:
		var x := -112.0 + i * 18.4
		Baum.palme(n, Vector3(x, C, -65.6), rng.randf_range(9.0, 11.0), rng)
	for s in [-1.0, 1.0]:
		Luxus.lounge(n, Vector3(-66.0 + s * 42.0, C, -68.6), rng)
		Villa.loewe(n, Vector3(-66.0 + s * 10.0, C, -67.0))
		n.platz("sekt", Vector3(-66.0 + s * 5.0, C, -64.6), s * 0.4)
		n.platz("sekt", Vector3(-66.0 + s * 26.0, C, -66.0), s)
		n.platz("sekt", Vector3(-66.0 + s * 27.0, C, -66.6), PI + s)
	# Vorfahrt an der Strasse
	for i in 6:
		var x := -100.0 + i * 5.6 + (39.0 if i > 2 else 0.0)
		var art: String = ["luxus", "sport", "sport"][i % 3]
		Auto.parke(n, Vector3(x, C, -96.2), PI * 0.5, art, Color.html(["#121316", "#d8241c", "#e8c21a", "#e9e6de", "#1f6fd0", "#16171a"][i]))
	for i in 2:
		Luxus.zypresse(n, Vector3(-119.0, C, -70.0 - i * 9.0), 7.0)


static func _vor(n: RefCounted, S: Transform3D, z: float) -> RefCounted:
	Kram.setze(n, S * Transform3D(Basis(), Vector3(0, 0, z)))
	return n


static func _scheibe(n: RefCounted, m: Vector3, r: float, seiten: int, farbe: Color) -> void:
	for i in seiten:
		var a := TAU * i / seiten
		var b := TAU * (i + 1) / seiten
		var q := m + Vector3(cos(b), 0, -sin(b)) * r
		n.platte(m, m + Vector3(cos(a), 0, -sin(a)) * r, q, q, farbe, Netz.GLATT)


# ---------------------------------------------------------------- oben rechts: Skybar mit Becken ueber der Stadt

static func _skybar(n: RefCounted, T: Transform3D, pool: Rect2, rng: RandomNumberGenerator) -> void:
	Villen._belag(n, 38.0, 100.0, -84.0, -63.0, C, Villen.DECK, Netz.BETON, [pool])
	Luxus.becken(n, pool, C, rng)
	Luxus.ringe(n, pool, C, rng)
	for i in 9:
		Luxus.liege(n, Vector3(49.0 + i * 5.0, C + 0.04, -68.6), 0.0, rng, i % 2 == 0)
		if i % 2:
			Garten._schirm(n, Vector3(51.5 + i * 5.0, C, -69.0), 1.7, Color.html(["#f2efe6", "#c9a24a"][i / 2 % 2]))
	# runder Turm aus verschobenen Scheiben
	var M := T * Transform3D(Basis(), Vector3(104.0, C, -84.0))
	var y := 0.0
	for e in 5:
		var w := e * 1.9
		var weg := Vector3(cos(w) * 1.3, 0, sin(w) * 1.0) if e else Vector3.ZERO
		Kram.setze(n, M * Transform3D(Basis(Vector3.UP, 0.0), weg))
		Villa.rund(n, 7.0 - e * 0.35, y, 3.3, Villa.WEISS, Vector2i(-7, 7), rng, 16)
		Villa.scheibe(n, Vector3(0, y + 3.3, 0), 9.2 - e * 0.4, 0.4, Villa.WEISS, Villa.STEIN, 24)
		for i in 14:
			var a := TAU * i / 14.0
			n.kiste(Vector3(sin(a) * (9.0 - e * 0.4), y + 3.27, cos(a) * (9.0 - e * 0.4)), Vector3(1.6, 0.05, 0.08), Villa.LICHT if e % 2 == 0 else Color(1.0, 0.5, 0.75), Netz.GLATT, Netz.LEUCHT, 0.0, a)
		if e < 4:
			for i in 6:
				var a := TAU * (i + 0.5) / 6.0
				var q := Vector3(sin(a) * (8.2 - e * 0.4), y + 3.7, cos(a) * (8.2 - e * 0.4))
				n.fuer_mittel().kugel(q + Vector3(0, 0.2, 0), Vector3(0.6, 0.4, 0.6), Color(0.28, 0.46, 0.22), Netz.GRAS, Netz.MATT, 7, 4)
		y += 3.7
	Kram.setze(n, M * Transform3D(Basis(), Vector3(cos(7.6) * 1.3, y, sin(7.6))))
	Garten._schirm(n, Vector3(2.6, 0.02, 0), 1.7, Villa.WEISS)
	Baum.pflanze(n, Vector3(-3.0, 0, -2.0), 4.5, rng)
	for s in [0.0, PI]:
		var q := Kram.ein(n, Vector3(0, 1.4, 0), s - 0.35)
		Schrift.schreibe(n, Vector3(0, 0, 5.4), "SKYBAR", 1.9, Color(1.0, 0.42, 0.7), Netz.LEUCHT, 0.2)
		_k(n, -4.6, 4.6, -1.35, -1.1, 5.3, 5.5, Villa.DUNKEL)
		n.fest_duenn(Vector3(0, 0, 5.4), Vector3(9.2, 2.6, 0.3))
		Kram.setze(n, q)
	Kram.setze(n, T)
	Luxus.bar(n, Vector3(40.5, C, -84.0), rng)
	Luxus.lounge(n, Vector3(33.5, C, -69.0), rng)
	Luxus.lounge(n, Vector3(84.0, C, -88.0), rng)
	Luxus.lounge(n, Vector3(54.0, C, -88.0), rng)
	_fluegel(n, Vector3(69.0, C, -87.0), rng)
	Luxus.lichterkette(n, Vector3(47.0, C, -83.4), Vector3(92.0, C, -83.4))
	for i in 5:
		Baum.palme(n, Vector3(31.0 + i * 16.0, C, -95.4), rng.randf_range(9.0, 11.5), rng)
		Garten._kuebel(n, Vector3(39.0 + i * 13.0, C, -92.4), 0.5, rng)
	for i in 10:
		var p := Vector3(60.0 + (i % 5) * 4.4, C + 0.02, -82.0 - (i / 5) * 1.2 - float(i % 2) * 0.5)
		n.platz("sekt" if i % 3 else "tanzen", p, i * 1.9)
	n.platz("handy", Vector3(70.0, C + 0.04, -64.6), 0.0)
	n.platz("sekt", Vector3(94.0, C + 0.04, -65.0), 0.4)


## Weisser Konzertfluegel auf kleiner Buehne (seine Musik: kern/pools.gd)
static func _fluegel(n: RefCounted, p: Vector3, rng: RandomNumberGenerator) -> void:
	var alt := Kram.ein(n, p)
	_kf(n, -4.0, 4.0, 0.0, 0.3, -2.6, 2.6, Color(0.16, 0.16, 0.17), Netz.BRETTER)
	Villa.band(n, -4.0, 4.0, 0.26, 2.66)
	var w := Color(0.95, 0.94, 0.92)
	# Korpus: geschwungen aus drei Stuecken
	_k(n, -0.8, 0.8, 0.95, 1.3, -0.2, 1.1, w, Netz.GLATT, Netz.LACK)
	_k(n, -0.8, 0.45, 0.95, 1.3, -1.0, -0.2, w, Netz.GLATT, Netz.LACK)
	n.kugel(Vector3(-0.25, 1.12, -1.0), Vector3(0.56, 0.18, 0.55), w, Netz.GLATT, Netz.LACK, 10, 5)
	_k(n, -0.74, 0.74, 1.1, 1.16, 1.05, 1.36, w, Netz.GLATT, Netz.LACK)
	_k(n, -0.68, 0.68, 1.16, 1.18, 1.12, 1.34, Color(0.97, 0.97, 0.95))
	for i in 17:
		if i % 7 in [0, 3]:
			continue
		_k(n.fuer_klein(), -0.64 + i * 0.077, -0.6 + i * 0.077, 1.18, 1.2, 1.12, 1.24, Color(0.08, 0.08, 0.08))
	n.kiste(Vector3(-0.34, 1.72, -0.1), Vector3(1.5, 0.04, 1.7), w, Netz.GLATT, Netz.LACK, 0.0, 0.0, false, Basis(Vector3.BACK, 0.62))
	for q in [Vector3(-0.65, 0.3, 0.85), Vector3(0.65, 0.3, 0.85), Vector3(-0.25, 0.3, -1.1)]:
		n.rolle(q, 0.05, 0.08, 0.68, w, Netz.GLATT, Netz.LACK, 7)
	_k(n, -0.4, 0.4, 0.72, 0.8, 1.65, 2.05, Color(0.12, 0.12, 0.13), Netz.STOFF)
	for x in [-0.34, 0.34]:
		for z in [1.7, 2.0]:
			_k(n.fuer_mittel(), x - 0.03, x + 0.03, 0.3, 0.72, z - 0.03, z + 0.03, Villa.GOLD, Netz.GLATT, Netz.METALL)
	n.fest_duenn(Vector3(0, 0.95, 0.0), Vector3(1.7, 1.3, 2.7))
	Kram.setze(n, alt)


# ---------------------------------------------------------------- Gehweg an der oberen Strasse

static func _strasse_oben(n: RefCounted, zelle: Vector2i, rng: RandomNumberGenerator) -> void:
	var u0 := (zelle.x + 4) * Plan.RASTER - HALB
	for i in 7:
		var x := u0 + Plan.STRASSE + 7.0 + i * 14.4
		if i % 2:
			Luxus.laterne(n, Vector3(x, C, -103.6))
		else:
			Baum.palme(n, Vector3(x, C - 0.1, -103.6), rng.randf_range(8.5, 11.0), rng)
			n.fuer_klein().rolle(Vector3(x, C, -103.6), 0.62, 0.62, 0.03, Color(0.5, 0.44, 0.36), Netz.KIES, Netz.MATT, 9)
	# an der Kreuzung oben: Poller statt Strasse
	var m := u0 + Plan.STRASSE * 0.5
	for i in 7:
		var x := m - 7.5 + i * 2.5
		n.rolle(Vector3(x, C - 0.1, -99.3), 0.16, 0.14, 0.95, Villa.DUNKEL, Netz.GLATT, Netz.METALL, 8)
		n.fuer_mittel().kugel(Vector3(x, C + 0.9, -99.3), Vector3(0.17, 0.15, 0.17), Villa.GOLD, Netz.GLATT, Netz.METALL, 7, 5)
		n.fest_duenn(Vector3(x, C + 0.45, -99.3), Vector3(0.3, 0.95, 0.3))
