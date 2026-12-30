extends RefCounted
## Flussviertel. Von Westen: Promenade (oben) - Ufermauer - unterer Kai mit Booten - Wasser -
## Ufermauer - Ladekai - alte Backstein-Speicher.
## Koordinaten: x ab Mitte der Zelle, z = Welt.

const Netz := preload("res://bau/netz.gd")
const Plan := preload("res://stadt/plan.gd")
const Baum := preload("res://stadt/baum.gd")
const Moebel := preload("res://stadt/moebel.gd")
const Bruecke := preload("res://stadt/bruecke.gd")
const Schrift := preload("res://bau/schrift.gd")

const Y := 0.15
const W := Plan.MAUER_W
const K := Plan.KAI_W
const O := Plan.WASSER_O
const SPEICHER := 26.0          # hier fangen die Speicher an
const MAUER := Color(0.62, 0.58, 0.51)
const PFLASTER := Color(0.66, 0.6, 0.52)
const EISEN := Color(0.11, 0.13, 0.12)
const WEISS := Color(0.9, 0.89, 0.84)
const ZIEGEL := ["#8a4030", "#a3563c", "#74382c", "#96604a", "#7d4a3c", "#a86a4c"]
const NAMEN := ["RÖSTEREI", "ANKER", "GALERIE", "SEGEL", "TEEHAUS", "ATELIER", "FISCHE", "WERFT"]


static func _k(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	n.kiste(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0), farbe, schicht, art, 0.0)


static func _fest(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	n.fest_kiste(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0))


static func _flach(n: RefCounted, x0: float, z0: float, x1: float, z1: float, y: float, farbe: Color, schicht: int) -> void:
	n.platte(Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y, z0), Vector3(x0, y, z0), farbe, schicht)


static func _setze(n: RefCounted, t: Transform3D) -> void:
	n.basis = t
	n.klein.basis = t


static func baue(n: RefCounted, zelle: Vector2i, m: Vector3, oben: float, unten_offen: bool, rng: RandomNumberGenerator) -> void:
	var t := Transform3D(Basis(), Vector3(m.x, 0, 0))
	_setze(n, t)
	var h := Plan.BLOCK * 0.5
	var z0 := m.z - h
	var z1 := m.z + h
	# Streifen oben: Bruecke oder freies Ufer
	if Plan.BRUECKEN.has(zelle.y):
		_mauern(n, oben, z0)
		_setze(n, t * Transform3D(Basis(), Vector3(0, 0, oben)))
		Bruecke.baue(n, Plan.BRUECKEN[zelle.y])
		_setze(n, t)
	else:
		_uferplatz(n, oben, z0)
	if unten_offen:
		_uferplatz(n, z1, z1 + Plan.STRASSE)
	_mauern(n, z0, z1)
	_promenade(n, z0, z1, rng)
	_kai(n, z0, z1, rng)
	_speicherseite(n, t, zelle, z0, z1, rng)
	_boote(n, zelle, z0, z1, rng)
	_setze(n, Transform3D())


## Der tiefe Teil: Ufermauern und unterer Kai (laeuft auch unter den Bruecken durch).
static func _mauern(n: RefCounted, z0: float, z1: float) -> void:
	n.platte(Vector3(W, Plan.KAI_Y, z1), Vector3(W, Plan.KAI_Y, z0), Vector3(W, 0.14, z0), Vector3(W, 0.14, z1), MAUER, Netz.STEINE)
	_flach(n, W, z0, K, z1, Plan.KAI_Y, PFLASTER.darkened(0.12), Netz.STEINE)
	_fest(n, W, K, Plan.GRUND - 1.0, Plan.KAI_Y, z0, z1)
	n.platte(Vector3(K, Plan.WASSER_Y - 0.4, z1), Vector3(K, Plan.WASSER_Y - 0.4, z0), Vector3(K, Plan.KAI_Y - 0.05, z0), Vector3(K, Plan.KAI_Y - 0.05, z1), MAUER.darkened(0.3), Netz.STEINE)
	_k(n, K - 0.45, K + 0.06, Plan.KAI_Y - 0.25, Plan.KAI_Y + 0.12, z0, z1, MAUER.lightened(0.1), Netz.BETON)
	n.platte(Vector3(O, Plan.WASSER_Y - 0.4, z0), Vector3(O, Plan.WASSER_Y - 0.4, z1), Vector3(O, 0.14, z1), Vector3(O, 0.14, z0), MAUER.darkened(0.12), Netz.STEINE)
	# dunkler Algenstreifen ueber dem Wasser, Holzfender
	_k(n, O - 0.05, O + 0.2, Plan.WASSER_Y - 0.4, Plan.WASSER_Y + 0.45, z0, z1, Color(0.2, 0.25, 0.18), Netz.STEINE)
	var k: RefCounted = n.fuer_klein()
	var z := z0 + 3.0
	while z < z1:
		_k(k, O - 0.3, O, Plan.WASSER_Y - 0.4, -0.3, z - 0.16, z + 0.16, Color(0.27, 0.2, 0.14), Netz.BRETTER)
		z += 5.0


## Streifen in Strassenbreite ohne Bruecke: die Strasse endet am Ufer mit einem Aussichtsplatz.
static func _uferplatz(n: RefCounted, z0: float, z1: float) -> void:
	_mauern(n, z0, z1)
	for r in [[-50.0, W], [O, 50.0]]:
		_flach(n, r[0], z0, r[1], z1, Y, PFLASTER, Netz.STEINE)
		_fest(n, r[0], r[1], 0.0, Y, z0, z1)
	n.platte(Vector3(-50, 0, z0), Vector3(-50, 0, z1), Vector3(-50, Y, z1), Vector3(-50, Y, z0), MAUER, Netz.BETON)
	n.platte(Vector3(50, 0, z1), Vector3(50, 0, z0), Vector3(50, Y, z0), Vector3(50, Y, z1), MAUER, Netz.BETON)
	_bruestung(n, W, z0, z1)
	_gelaender(n, O, z0, z1)
	var mz := (z0 + z1) * 0.5
	for z in [mz - 5.0, mz + 5.0]:
		_bank(n, -44.2, z)
		_bank(n, 19.8, z, true)
	# rundes Beet mit Baum
	var rng := RandomNumberGenerator.new()
	rng.seed = int(z0) + 5
	n.rolle(Vector3(33, Y, mz), 2.6, 2.6, 0.5, MAUER, Netz.STEINE, Netz.MATT, 12)
	n.fest_duenn(Vector3(33, Y + 0.25, mz), Vector3(4.4, 0.5, 4.4))
	Baum.pflanze(n, Vector3(33, 0.6, mz), 7.5, rng)
	for i in 6:
		var w := TAU * i / 6.0
		Baum.busch(n, Vector3(33 + cos(w) * 1.7, 0.6, mz + sin(w) * 1.7), 0.45, rng)


## Steinbruestung an der Ufermauer (x = Kante zum Fluss).
static func _bruestung(n: RefCounted, x: float, z0: float, z1: float) -> void:
	if z1 - z0 < 0.3:
		return
	_k(n, x - 0.4, x - 0.04, Y - 0.1, 0.95, z0, z1, MAUER, Netz.STEINE)
	_k(n, x - 0.48, x + 0.05, 0.95, 1.1, z0, z1, MAUER.lightened(0.15), Netz.BETON)
	n.fest_duenn(Vector3(x - 0.22, 0.62, (z0 + z1) * 0.5), Vector3(0.45, 0.96, z1 - z0))


static func _gelaender(n: RefCounted, x: float, z0: float, z1: float) -> void:
	var k: RefCounted = n.fuer_klein()
	for y in [0.7, 1.15]:
		_k(n, x + 0.22, x + 0.28, y, y + 0.06, z0, z1, EISEN, Netz.GLATT, Netz.METALL)
	var z := z0 + 0.2
	while z < z1:
		_k(k, x + 0.21, x + 0.29, Y, 1.15, z, z + 0.08, EISEN, Netz.GLATT, Netz.METALL)
		z += 1.6
	n.fest_duenn(Vector3(x + 0.25, 0.68, (z0 + z1) * 0.5), Vector3(0.1, 1.05, z1 - z0))


## Bank mit Blick aufs Wasser (sonst: Moebel stehen laengs zur Strasse).
static func _bank(n: RefCounted, x: float, z: float, nach_westen := false) -> void:
	var alt: Transform3D = n.basis
	_setze(n, alt * Transform3D(Basis(Vector3.UP, -PI * 0.5 if nach_westen else PI * 0.5), Vector3(x, 0, z)))
	Moebel.bank(n, 0.0, 0.0)
	_setze(n, alt)


static func _laterne(n: RefCounted, x: float, y: float, z: float) -> void:
	var alt: Transform3D = n.basis
	_setze(n, alt * Transform3D(Basis(), Vector3(x, y - Y, z + 0.55)))
	Moebel.laterne(n, 0.0)
	_setze(n, alt)


## Steintreppe entlang einer Mauer: von (z_oben, y_oben) hinunter nach +z. x0..x1 = Breite.
static func _treppe(n: RefCounted, x0: float, x1: float, z_oben: float, y_oben: float, y_unten: float, podest: float, fuss: float) -> float:
	var stufen := int(ceil((y_oben - y_unten) / 0.18))
	var lauf := stufen * 0.3
	if podest > 0.0:
		_k(n, x0, x1, fuss, y_oben, z_oben - podest, z_oben, MAUER, Netz.STEINE)
		_fest(n, x0, x1, fuss, y_oben, z_oben - podest, z_oben)
	for i in stufen - 1:
		var y := y_oben - (i + 1) * (y_oben - y_unten) / stufen
		var ein := 0.03 * (i % 2)      # abwechselnd etwas schmaler: Seiten nie genau aufeinander
		_k(n, x0 + ein, x1 - ein, fuss, y, z_oben + i * 0.3, z_oben + (i + 1) * 0.3 + 0.04, MAUER.lightened(0.06 if i % 2 else 0.0), Netz.BETON)
	# schraege Flaeche zum Laufen (laeuft laengs: Netz drehen, +x zeigt dann nach +z)
	var alt: Transform3D = n.basis
	n.basis = alt * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3((x0 + x1) * 0.5, 0, 0))
	var a := Vector3(z_oben, y_oben, 0)
	var b := Vector3(z_oben + lauf, y_unten, 0)
	var weg := b - a
	var kipp := atan2(weg.y, weg.x)
	n.fest_rampe((a + b) * 0.5 - Vector3(-sin(kipp), cos(kipp), 0) * 0.25, Vector3(weg.length() + 0.1, 0.5, x1 - x0), kipp)
	n.basis = alt
	# auch von der Seite fest: ein Keil unter den Stufen
	var keil := y_oben - 0.06
	var ende := z_oben + lauf * (keil - y_unten) / (y_oben - y_unten) - 0.06
	n.fest_dach([Vector3(x0, keil, z_oben), Vector3(x1, keil, z_oben), Vector3(x0, y_unten, ende), Vector3(x1, y_unten, ende),
			Vector3(x0, fuss, z_oben), Vector3(x1, fuss, z_oben), Vector3(x0, fuss, ende), Vector3(x1, fuss, ende)])
	return z_oben + lauf


## Oben an der Weststrasse: Baeume, Laternen, Baenke, gruene Buecherkaesten auf der Mauer.
static func _promenade(n: RefCounted, z0: float, z1: float, rng: RandomNumberGenerator) -> void:
	_flach(n, -50.0, z0, W, z1, Y, PFLASTER, Netz.STEINE)
	_fest(n, -50.0, W, 0.0, Y, z0, z1)
	var k: RefCounted = n.fuer_klein()
	# zwei Treppen hinunter zum Kai, dort ist die Bruestung offen
	var auf := [z0 + 14.0, z0 + 66.0]
	var von := z0
	for z: float in auf:
		_bruestung(n, W, von, z - 1.7)
		von = z
		_treppe(n, W, W + 2.2, z, Y, Plan.KAI_Y, 1.7, Plan.KAI_Y - 0.1)
		# Handlauf aussen
		n.schlauch([Vector3(W + 0.1, Y + 1.0, z - 1.62), Vector3(W + 2.1, Y + 1.0, z - 1.62), Vector3(W + 2.1, Y + 1.0, z), Vector3(W + 2.1, Plan.KAI_Y + 1.0, z + 6.0)], 0.04, EISEN, Netz.METALL)
		k.schlauch([Vector3(W + 2.1, Y, z - 1.62), Vector3(W + 2.1, Y + 1.0, z - 1.62)], 0.03, EISEN, Netz.METALL)
		n.fest_duenn(Vector3(W + 1.1, Y + 0.5, z - 1.62), Vector3(2.0, 1.0, 0.1))
		for i in 5:
			var u := i / 4.0
			var p := Vector3(W + 2.1, lerpf(Y, Plan.KAI_Y, u), z + 6.0 * u)
			k.schlauch([p, p + Vector3(0, 1.0, 0)], 0.03, EISEN, Netz.METALL)
	_bruestung(n, W, von, z1)
	var i := 0
	var z := z0 + 5.0
	while z < z1 - 3.0:
		if i % 3 == 1:
			_laterne(n, -43.6, Y, z)
		else:
			_k(n, -47.35, -46.05, Y - 0.05, Y + 0.03, z - 0.65, z + 0.65, Color(0.2, 0.19, 0.18), Netz.BLECH)
			Baum.pflanze(n, Vector3(-46.7, Y, z), rng.randf_range(6.0, 8.0), rng)
		var frei := true
		for t: float in auf:
			frei = frei and absf(z + 3.0 - t + 0.8) > 3.0
		if frei:
			if i % 4 == 2:
				_buecher(n, z + 3.0, rng)
			elif i % 2 == 0:
				_bank(n, -43.9, z + 3.0)
		z += 6.0
		i += 1
	# Litfasssaeulen
	for lz in [z0 + 41.0, z0 + 88.0]:
		n.rolle(Vector3(-48.6, Y, lz), 0.75, 0.75, 0.35, MAUER.darkened(0.3), Netz.BETON, Netz.MATT, 12)
		n.rolle(Vector3(-48.6, Y + 0.35, lz), 0.66, 0.66, 2.5, Color.from_hsv(rng.randf(), 0.45, 0.75), Netz.PUTZ, Netz.MATT, 12)
		n.rolle(Vector3(-48.6, Y + 2.85, lz), 0.85, 0.1, 0.55, Color(0.16, 0.3, 0.24), Netz.GLATT, Netz.MATT, 12)
		for s in 3:
			var w := TAU * s / 3.0 + 0.4
			k.kiste(Vector3(-48.6 + sin(w) * 0.64, Y + 1.6, lz + cos(w) * 0.64), Vector3(0.75, 1.1, 0.14), Color.from_hsv(rng.randf(), 0.6, 0.85), Netz.GLATT, Netz.MATT, 0.0, w)
		n.fest_duenn(Vector3(-48.6, Y + 1.5, lz), Vector3(1.2, 3.0, 1.2))


static func _buecher(n: RefCounted, z: float, rng: RandomNumberGenerator) -> void:
	var gruen := Color(0.13, 0.32, 0.22)
	var k: RefCounted = n.fuer_klein()
	for i in 2:
		var a := z - 2.1 + i * 2.15
		_k(n, W - 1.05, W - 0.5, 0.85, 1.2, a, a + 2.0, gruen, Netz.BRETTER)
		# offener Deckel
		_k(n, W - 0.5, W - 0.42, 1.2, 1.9, a, a + 2.0, gruen.darkened(0.15), Netz.BRETTER)
		for x in [W - 1.0, W - 0.6]:
			_k(k, x, x + 0.06, Y, 0.85, a + 0.1, a + 0.16, EISEN)
			_k(k, x, x + 0.06, Y, 0.85, a + 1.84, a + 1.9, EISEN)
		var b := a + 0.1
		while b < a + 1.85:
			var d := rng.randf_range(0.1, 0.22)
			_k(k, W - 0.98, W - 0.6, 1.15, 1.2 + rng.randf_range(0.08, 0.22), b, b + d - 0.02, Color.from_hsv(rng.randf(), 0.55, 0.7))
			b += d
	n.fest_duenn(Vector3(W - 0.75, 0.7, z), Vector3(0.6, 1.1, 4.3))


## Unterer Kai: Tische mit Schirmen, Poller, Treppe ins Wasser.
static func _kai(n: RefCounted, z0: float, z1: float, rng: RandomNumberGenerator) -> void:
	var y := Plan.KAI_Y
	var k: RefCounted = n.fuer_klein()
	var holz := Color(0.5, 0.36, 0.23)
	var ton := rng.randf()
	for i in 6:
		var z := z0 + 32.0 + i * 5.0
		var x := -39.2 if i % 2 else -37.2
		n.rolle(Vector3(x, y + 0.7, z), 0.55, 0.55, 0.05, WEISS, Netz.GLATT, Netz.LACK, 10)
		n.rolle(Vector3(x, y, z), 0.045, 0.045, 2.6, holz, Netz.GLATT, Netz.MATT, 6)
		n.rolle(Vector3(x, y + 2.25, z), 1.55, 0.06, 0.55, Color.from_hsv(fposmod(ton + 0.08 * (i % 3), 1.0), 0.6, 0.8), Netz.STOFF, Netz.MATT, 8)
		n.fest_duenn(Vector3(x, y + 0.4, z), Vector3(0.9, 0.8, 0.9))
		for s in [-1.0, 1.0]:
			_k(k, x - 0.22, x + 0.22, y + 0.42, y + 0.48, z + s * 0.95 - 0.22, z + s * 0.95 + 0.22, holz, Netz.BRETTER)
			_k(k, x - 0.22, x + 0.22, y + 0.48, y + 0.95, z + s * 1.15 - 0.03, z + s * 1.15 + 0.03, holz, Netz.BRETTER)
			for d in [-0.18, 0.18]:
				_k(k, x + d - 0.025, x + d + 0.025, y, y + 0.42, z + s * 0.95 - 0.2, z + s * 0.95 + 0.2, holz.darkened(0.3))
	var z := z0 + 4.0
	while z < z1:
		n.rolle(Vector3(K - 0.8, y, z), 0.2, 0.16, 0.5, EISEN, Netz.GLATT, Netz.METALL, 8)
		n.rolle(Vector3(K - 0.8, y + 0.5, z), 0.26, 0.2, 0.14, EISEN, Netz.GLATT, Netz.METALL, 8)
		n.fest_duenn(Vector3(K - 0.8, y + 0.3, z), Vector3(0.4, 0.62, 0.4))
		z += 9.0
	for lz in [z0 + 26.0, z0 + 60.0, z0 + 95.0]:
		_laterne(n, W + 0.8, y, lz)
	n.ding("muelleimer", Vector3(W + 0.6, y + 0.55, z0 + 29.0))
	n.ding("muelleimer", Vector3(W + 0.6, y + 0.55, z0 + 80.0))
	# ins Wasser und wieder heraus
	_treppe(n, K + 0.02, K + 2.6, z0 + 80.0, y, Plan.GRUND, 1.6, Plan.GRUND)


## Ostufer: Ladekai, Kran, Speicherhaeuser.
static func _speicherseite(n: RefCounted, t: Transform3D, zelle: Vector2i, z0: float, z1: float, rng: RandomNumberGenerator) -> void:
	var k: RefCounted = n.fuer_klein()
	_flach(n, O, z0, SPEICHER, z1, Y, Color(0.55, 0.53, 0.5), Netz.STEINE)
	_fest(n, O, 50.0, 0.0, Y, z0, z1)
	_k(n, O - 0.12, O + 0.5, Y - 0.35, Y + 0.13, z0, z1, MAUER.lightened(0.1), Netz.BETON)
	# Kranschienen im Pflaster
	for x in [19.3, 23.7]:
		_k(n, x - 0.06, x + 0.06, Y - 0.05, Y + 0.04, z0, z1, Color(0.42, 0.37, 0.33), Netz.GLATT, Netz.METALL)
	var z := z0 + 6.0
	while z < z1:
		n.rolle(Vector3(O + 0.9, Y, z), 0.22, 0.18, 0.5, EISEN, Netz.GLATT, Netz.METALL, 8)
		n.rolle(Vector3(O + 0.9, Y + 0.5, z), 0.3, 0.22, 0.14, EISEN, Netz.GLATT, Netz.METALL, 8)
		n.fest_duenn(Vector3(O + 0.9, Y + 0.3, z), Vector3(0.45, 0.62, 0.45))
		z += 11.0
	var kran := posmod(zelle.y, 2) == 1
	if kran:
		_kran(n, z0 + rng.randf_range(42.0, 58.0))
	for lz in [z0 + 8.0, z0 + 33.0, z0 + 70.0, z0 + 93.0]:
		_laterne(n, 24.9, Y, lz)
	# Stapel zum Werfen
	for i in 5:
		var pz := z0 + 14.0 + i * 18.0 + rng.randf_range(-3.0, 3.0)
		if kran and absf(pz - z0 - 50.0) < 13.0:
			continue
		if i % 2 == 0:
			for q in [[0.0, 0.0], [0.0, 0.8], [0.8, 0.1], [0.8, 0.9]]:
				n.ding("kiste", Vector3(21.2 + q[0], Y + 0.35, pz + q[1]), rng.randf_range(-0.08, 0.08))
			n.ding("kiste", Vector3(21.6, Y + 1.05, pz + 0.45), 0.3)
		else:
			n.ding("container", Vector3(21.8, Y + 0.725, pz), 0.05, [Color(0.15, 0.3, 0.42), Color(0.5, 0.2, 0.12)][i / 2 % 2])
	# Wasser-Treppe an der Ostseite
	_treppe(n, O - 2.4, O - 0.02, z0 + 76.0, Y, Plan.GRUND, 1.6, Plan.GRUND)
	# acht schmale Speicher nebeneinander
	var breit := (z1 - z0) / 8.0
	var alt := -1
	for i in 8:
		var stock := rng.randi_range(3, 5)
		if stock == alt:
			stock = 3 + (stock - 2) % 3
		alt = stock
		_speicher(n, t, z0 + i * breit, z0 + (i + 1) * breit, stock, Color.html(ZIEGEL[(i + zelle.y * 3 + 12) % 6]), i, rng)
	_setze(n, t)
	# lose Seile an der Kaimauer
	for i in 4:
		var rz := z0 + 11.5 + i * 22.0
		k.schlauch([Vector3(O + 0.2, 0.2, rz), Vector3(O - 0.1, -1.2, rz + 0.3), Vector3(O - 0.1, -3.0, rz + 0.2)], 0.05, Color(0.6, 0.5, 0.34), Netz.MATT, 4)


## Ein Speicher von z0 bis z1: Ziegel, Treppengiebel zum Wasser und zur Strasse, Ladeluken mit Kranbalken.
static func _speicher(n: RefCounted, t: Transform3D, z0: float, z1: float, stock: int, farbe: Color, nr: int, rng: RandomNumberGenerator) -> void:
	var x0 := SPEICHER
	var x1 := 50.0
	var trauf := 6.0 + stock * 3.8
	var b := z1 - z0
	var first := trauf + 4.2
	var mz := (z0 + z1) * 0.5
	var stein := Color(0.7, 0.65, 0.56)
	var laden := Color.html(["#2f4f45", "#5b2f25", "#2e4257", "#5a4a2c"][rng.randi() % 4])
	_setze(n, t)
	_fest(n, x0, x1, Y, trauf, z0, z1)
	# Seitenwaende (ueber dem Nachbarn sichtbar; an der Strasse mit Fenstern) und Dach
	if nr != 7:
		n.platte(Vector3(x0, 0, z1), Vector3(x1, 0, z1), Vector3(x1, trauf, z1), Vector3(x0, trauf, z1), farbe.darkened(0.1), Netz.ZIEGEL)
	if nr != 0:
		n.platte(Vector3(x1, 0, z0), Vector3(x0, 0, z0), Vector3(x0, trauf, z0), Vector3(x1, trauf, z0), farbe.darkened(0.1), Netz.ZIEGEL)
	var dach := Color.html(["#5a3b33", "#4a4038", "#6a4236"][nr % 3])
	n.platte(Vector3(x0, trauf, z1), Vector3(x1, trauf, z1), Vector3(x1, first, mz), Vector3(x0, first, mz), dach, Netz.DACH)
	n.platte(Vector3(x1, trauf, z0), Vector3(x0, trauf, z0), Vector3(x0, first, mz), Vector3(x1, first, mz), dach, Netz.DACH)
	n.fest_dach([Vector3(x0, trauf, z0), Vector3(x0, trauf, z1), Vector3(x1, trauf, z0), Vector3(x1, trauf, z1), Vector3(x0, first, mz), Vector3(x1, first, mz)])
	if nr == 0 or nr == 7:
		_seitenwand(n, t * (Transform3D(Basis(Vector3.UP, PI), Vector3(x1, 0, z0)) if nr == 0 else Transform3D(Basis(), Vector3(x0, 0, z1))), x1 - x0, trauf, farbe, stein, laden)
	var klein: RefCounted = n.fuer_klein()
	for seite in 2:
		# Wand-Koordinaten: x entlang, z nach vorn. 0 = Wasser, 1 = Strasse
		_setze(n, t * (Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(x0, 0, z0)) if seite == 0 else Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x1, 0, z1))))
		n.platte(Vector3(0, 0, 0), Vector3(b, 0, 0), Vector3(b, 6.0, 0), Vector3(0, 6.0, 0), farbe.darkened(0.12), Netz.ZIEGEL)
		n.fassade(Vector3.ZERO, Vector3(b, 0, 0), 6.0, trauf, farbe, Netz.ZIEGEL, 6, 6.0, 3.8)
		# Sockel, Gesims, Ecklisenen
		_k(n, 0.05, b - 0.05, 0.0, 0.7, -0.1, 0.1, stein.darkened(0.25), Netz.STEINE)
		_k(n, 0.05, b - 0.05, 5.55, 5.9, -0.1, 0.18, stein, Netz.BETON)
		_k(n, 0.03, 0.45, 0.7, trauf, -0.1, 0.12, farbe.darkened(0.22), Netz.ZIEGEL)
		_k(n, b - 0.45, b - 0.03, 0.7, trauf, -0.1, 0.12, farbe.darkened(0.22), Netz.ZIEGEL)
		# Treppengiebel
		for i in 4:
			var halb := b * 0.5 * (1.0 - i * 0.24)
			var y := trauf + i * 1.32
			_k(n, b * 0.5 - halb + 0.03, b * 0.5 + halb - 0.03, y - 0.05, y + 1.3, -0.5, 0.09, farbe, Netz.ZIEGEL)
			for s in [-1.0, 1.0]:
				var ende: float = b * 0.5 + s * (halb - b * 0.06)
				_k(n, ende - b * 0.06, ende + b * 0.06, y + 1.27, y + 1.42, -0.56, 0.16, stein, Netz.BETON)
			n.fest_kiste(Vector3(b * 0.5, y + 0.65, -0.2), Vector3(halb * 2.0, 1.4, 0.55))
		_k(n, b * 0.5 - 0.9, b * 0.5 + 0.9, trauf + 5.2, trauf + 5.4, -0.56, 0.16, stein, Netz.BETON)
		n.rolle(Vector3(b * 0.5, trauf + 2.6, 0.06), 0.75, 0.75, 0.1, stein, Netz.BETON, Netz.MATT, 12, Basis(Vector3.RIGHT, PI * 0.5))
		n.rolle(Vector3(b * 0.5, trauf + 2.6, 0.12), 0.55, 0.55, 0.09, Color(0.12, 0.17, 0.22), Netz.GLATT, Netz.METALL, 12, Basis(Vector3.RIGHT, PI * 0.5))
		# Ladeluken uebereinander, Kranbalken mit Haken
		for e in stock:
			var y := 6.0 + e * 3.8 + 0.25
			_k(n, b * 0.5 - 1.25, b * 0.5 + 1.25, y - 0.1, y + 2.75, -0.05, 0.08, stein.darkened(0.1), Netz.BETON)
			for s in [-1.0, 1.0]:
				_k(n, b * 0.5 + s * 0.53 - 0.5, b * 0.5 + s * 0.53 + 0.5, y, y + 2.5, 0.0, 0.16, laden, Netz.BRETTER)
			_k(klein, b * 0.5 - 1.1, b * 0.5 + 1.1, y - 0.22, y - 0.1, 0.0, 0.45, stein, Netz.BETON)
		_k(n, b * 0.5 - 0.14, b * 0.5 + 0.14, trauf + 0.75, trauf + 1.05, -0.3, 1.9, Color(0.25, 0.18, 0.13), Netz.BRETTER)
		klein.schlauch([Vector3(b * 0.5, trauf + 0.75, 1.7), Vector3(b * 0.5, trauf - 1.6, 1.7)], 0.03, EISEN, Netz.MATT, 4)
		_k(klein, b * 0.5 - 0.1, b * 0.5 + 0.1, trauf - 1.95, trauf - 1.6, 1.6, 1.8, EISEN, Netz.GLATT, Netz.METALL)
		# Erdgeschoss: grosses Tor oder Laden
		var ist_laden := seite == 1 and nr % 2 == 0 or seite == 0 and nr % 4 == 1
		if ist_laden:
			for f in [[1.0, 5.2], [b - 5.2, b - 1.0]]:
				n.scheibe(f[0], f[1], 0.8, 4.0, 0.05, rng.randf())
				for x in [f[0], f[1] - 0.12]:
					_k(n, x, x + 0.12, 0.7, 4.1, 0.0, 0.14, laden)
				_k(n, f[0], f[1], 4.0, 4.15, 0.0, 0.15, laden)
				_k(n, f[0], f[1], 0.68, 0.8, 0.0, 0.17, laden)
			_k(n, b * 0.5 - 0.75, b * 0.5 + 0.75, 0.1, 3.0, -0.05, 0.14, laden, Netz.BRETTER)
			_k(n, 1.0, b - 1.0, 4.35, 5.25, 0.0, 0.14, laden.darkened(0.3))
			Schrift.schreibe(klein, Vector3(b * 0.5, 4.8, 0.19), NAMEN[(nr + rng.randi() % 8) % 8], 0.5, Color(0.95, 0.88, 0.7), Netz.MATT)
		else:
			_k(n, b * 0.5 - 2.1, b * 0.5 + 2.1, 0.05, 4.4, -0.05, 0.14, stein.darkened(0.15), Netz.BETON)
			for s in [-1.0, 1.0]:
				_k(n, b * 0.5 + s * 0.88 - 0.85, b * 0.5 + s * 0.88 + 0.85, 0.08, 3.9, 0.0, 0.2, laden, Netz.BRETTER)
				for y in [0.9, 2.9]:
					_k(klein, b * 0.5 + s * 0.88 - 0.8, b * 0.5 + s * 0.88 + 0.8, y, y + 0.12, 0.15, 0.27, EISEN, Netz.GLATT, Netz.METALL)
				var fx: float = b * 0.5 + s * 4.1
				_k(n, fx - 0.75, fx + 0.75, 1.5, 3.4, -0.05, 0.08, stein, Netz.BETON)
				_k(n, fx - 0.6, fx + 0.6, 1.65, 3.25, 0.0, 0.13, Color(0.12, 0.17, 0.22), Netz.GLATT, Netz.METALL)
				for d in [-0.2, 0.2]:
					_k(klein, fx + d - 0.02, fx + d + 0.02, 1.58, 3.32, 0.1, 0.19, EISEN)


## Die Seite eines Eckhauses zur Querstrasse: Fenster, Simse, Pfeiler, unten kleine Fenster und ein Tor.
static func _seitenwand(n: RefCounted, t: Transform3D, b: float, trauf: float, farbe: Color, stein: Color, laden: Color) -> void:
	_setze(n, t)
	var k: RefCounted = n.fuer_klein()
	n.platte(Vector3(0, 0, 0), Vector3(b, 0, 0), Vector3(b, 6.0, 0), Vector3(0, 6.0, 0), farbe.darkened(0.12), Netz.ZIEGEL)
	n.fassade(Vector3.ZERO, Vector3(b, 0, 0), 6.0, trauf, farbe, Netz.ZIEGEL, 6, 6.0, 3.8)
	_k(n, 0.05, b - 0.05, 0.0, 0.7, -0.1, 0.1, stein.darkened(0.25), Netz.STEINE)
	_k(n, 0.05, b - 0.05, 5.55, 5.9, -0.1, 0.18, stein, Netz.BETON)
	_k(n, 0.05, b - 0.05, trauf - 0.4, trauf - 0.05, -0.1, 0.22, stein, Netz.BETON)
	for x in [0.03, b - 0.45]:
		_k(n, x, x + 0.42, 0.7, trauf - 0.4, -0.1, 0.12, farbe.darkened(0.22), Netz.ZIEGEL)
	# Mitte: Tor mit Vordach, links und rechts Fenster mit Laeden
	var m := b * 0.5
	_k(n, m - 1.6, m + 1.6, 0.05, 3.9, -0.05, 0.14, stein.darkened(0.15), Netz.BETON)
	for s in [-1.0, 1.0]:
		_k(n, m + s * 0.68 - 0.65, m + s * 0.68 + 0.65, 0.08, 3.4, 0.0, 0.2, laden, Netz.BRETTER)
		_k(k, m + s * 0.68 - 0.6, m + s * 0.68 + 0.6, 1.0, 1.12, 0.15, 0.27, EISEN, Netz.GLATT, Netz.METALL)
	_k(n, m - 2.0, m + 2.0, 4.1, 4.25, -0.1, 1.3, EISEN, Netz.BLECH)
	n.fest_huelle(Vector3(m, 4.17, 0.6), Vector3(4.0, 0.15, 1.4))
	for fx: float in [2.6, 6.2, b - 6.2, b - 2.6]:
		_k(n, fx - 0.75, fx + 0.75, 1.5, 3.6, -0.05, 0.08, stein, Netz.BETON)
		_k(n, fx - 0.6, fx + 0.6, 1.65, 3.45, 0.0, 0.13, Color(0.12, 0.17, 0.22), Netz.GLATT, Netz.METALL)
		_k(k, fx - 0.03, fx + 0.03, 1.58, 3.52, 0.1, 0.19, WEISS)
		for s in [-1.0, 1.0]:
			_k(k, fx + s * 1.08 - 0.29, fx + s * 1.08 + 0.29, 1.55, 3.55, 0.0, 0.12, laden, Netz.BRETTER)


## Alter Hafenkran auf Schienen, Ausleger ueber dem Wasser.
static func _kran(n: RefCounted, z: float) -> void:
	var gelb := Color("#c98a1e")
	var k: RefCounted = n.fuer_klein()
	for x in [19.3, 23.7]:
		for d in [-2.4, 2.4]:
			_k(n, x - 0.25, x + 0.25, Y + 0.5, 9.0, z + d - 0.25, z + d + 0.25, gelb, Netz.BLECH)
			_k(n, x - 0.3, x + 0.3, Y, Y + 0.55, z + d - 0.6, z + d + 0.6, EISEN, Netz.BLECH)
			_fest(n, x - 0.25, x + 0.25, Y, 9.0, z + d - 0.25, z + d + 0.25)
		n.schlauch([Vector3(x, 1.0, z - 2.4), Vector3(x, 8.6, z + 2.4)], 0.09, gelb)
		n.schlauch([Vector3(x, 1.0, z + 2.4), Vector3(x, 8.6, z - 2.4)], 0.09, gelb)
	_k(n, 18.8, 24.2, 8.7, 9.3, z - 2.9, z + 2.9, gelb.darkened(0.2), Netz.BLECH)
	_fest(n, 18.8, 24.2, 8.7, 9.3, z - 2.9, z + 2.9)
	# Drehkranz, Haus mit Fenstern, Gegengewicht
	n.rolle(Vector3(21.5, 9.3, z), 1.6, 1.6, 0.5, EISEN, Netz.GLATT, Netz.METALL, 12)
	_k(n, 19.9, 24.4, 9.8, 12.6, z - 1.5, z + 1.5, gelb, Netz.BLECH)
	_fest(n, 19.9, 24.4, 9.3, 12.8, z - 1.5, z + 1.5)
	_k(n, 19.8, 21.2, 11.0, 12.1, z - 1.56, z + 1.56, Color(0.12, 0.17, 0.22), Netz.GLATT, Netz.METALL)
	_k(n, 19.7, 24.6, 12.6, 12.85, z - 1.7, z + 1.7, gelb.darkened(0.35), Netz.DACH)
	_k(n, 24.4, 25.6, 10.0, 11.8, z - 1.2, z + 1.2, Color(0.4, 0.4, 0.4), Netz.BETON)
	# Ausleger als Gitter
	var fuss := Vector3(20.4, 12.6, z)
	var spitze := Vector3(3.5, 22.0, z)
	for d in [-0.7, 0.7]:
		n.schlauch([fuss + Vector3(0, 0, d), spitze + Vector3(0, 0, d * 0.4)], 0.12, gelb)
		n.schlauch([fuss + Vector3(0.6, 1.2, d), spitze + Vector3(0, 0.3, d * 0.4)], 0.09, gelb)
	for i in 11:
		var a := fuss.lerp(spitze, i / 11.0)
		var b := fuss.lerp(spitze, (i + 1) / 11.0)
		var br := lerpf(0.7, 0.28, i / 11.0)
		k.schlauch([a + Vector3(0, 0, br), b + Vector3(0, 0.6, -br), a + Vector3(0, 0, -br)], 0.045, gelb, Netz.MATT, 4)
	var weg := fuss - spitze
	n.fest_rampe((fuss + spitze) * 0.5 + Vector3(0, 0.3, 0), Vector3(weg.length(), 0.5, 1.0), atan2(weg.y, weg.x))
	n.schlauch([Vector3(23.5, 12.8, z), Vector3(23.0, 17.5, z), spitze], 0.05, EISEN)
	n.schlauch([spitze, Vector3(3.5, 3.0, z)], 0.04, EISEN)
	_k(n, 3.1, 3.9, 2.3, 3.0, z - 0.25, z + 0.25, gelb.darkened(0.3))


## Rumpf mit spitzem Bug nach -z. x = Mitte, breit/lang in Metern, deck = Hoehe des Decks.
static func _rumpf(n: RefCounted, x: float, z: float, breit: float, lang: float, deck: float, farbe: Color) -> void:
	var w := breit * 0.5
	var l := lang * 0.5
	var rand := [Vector2(0, -l), Vector2(w * 0.55, -l * 0.84), Vector2(w * 0.92, -l * 0.6), Vector2(w, -l * 0.3), Vector2(w, l * 0.88), Vector2(w * 0.75, l),
		Vector2(-w * 0.75, l), Vector2(-w, l * 0.88), Vector2(-w, -l * 0.3), Vector2(-w * 0.92, -l * 0.6), Vector2(-w * 0.55, -l * 0.84)]
	var m := Vector3(x, deck, z)
	for i in rand.size():
		var a: Vector2 = rand[i]
		var b: Vector2 = rand[(i + 1) % rand.size()]
		var ao := Vector3(x + a.x, deck + 0.35, z + a.y)
		var bo := Vector3(x + b.x, deck + 0.35, z + b.y)
		var au := Vector3(x + a.x * 0.88, Plan.WASSER_Y - 0.3, z + a.y * 0.95)
		var bu := Vector3(x + b.x * 0.88, Plan.WASSER_Y - 0.3, z + b.y * 0.95)
		n.platte(bu, au, ao, bo, farbe)
		# Reling innen und heller Rand
		var ad := Vector3(x + a.x * 0.9, deck, z + a.y * 0.95)
		var bd := Vector3(x + b.x * 0.9, deck, z + b.y * 0.95)
		n.platte(ad, bd, bo, ao, farbe.darkened(0.25))
		var ueber := (bo - ao).normalized() * 0.04
		n.schlauch([ao - ueber, bo + ueber], 0.07, WEISS, Netz.MATT, 4)
		n.platte(m, bd, ad, ad, Color(0.55, 0.42, 0.29), Netz.BRETTER)
	_fest(n, x - w * 0.95, x + w * 0.95, Plan.GRUND, deck, z - l * 0.62, z + l * 0.97)
	_fest(n, x - w * 0.5, x + w * 0.5, Plan.GRUND, deck, z - l * 0.93, z - l * 0.6)


static func _boote(n: RefCounted, zelle: Vector2i, z0: float, z1: float, rng: RandomNumberGenerator) -> void:
	var art := posmod(zelle.y, 3)
	# am Westkai
	_hausboot(n, K + 2.6, z0 + 17.0, rng)
	if art == 0:
		_ausflug(n, K + 3.1, z0 + 52.0)
	else:
		_hausboot(n, K + 2.6, z0 + 41.0, rng)
		_hausboot(n, K + 2.6, z0 + 64.0, rng)
	# am Ostkai ein Lastkahn
	if art != 1:
		_lastkahn(n, O - 3.5, z0 + 40.0, rng)
	else:
		_schlepper(n, O - 2.8, z0 + 24.0)
	# kleine Ruderboote
	for i in 2:
		_rumpf(n, K + 1.3, z0 + 90.5 + i * 5.0, 1.5, 3.8, Plan.WASSER_Y + 0.12, Color.from_hsv(rng.randf(), 0.6, 0.6))


static func _hausboot(n: RefCounted, x: float, z: float, rng: RandomNumberGenerator) -> void:
	var f := Color.html(["#3f6b6e", "#8c3b33", "#c9a24a", "#4d5f8a", "#5f7a4a"][rng.randi() % 5])
	var d := Plan.WASSER_Y + 0.85
	_rumpf(n, x, z, 4.4, 17.0, d, f.darkened(0.45))
	_k(n, x - 1.5, x + 1.5, d, d + 2.3, z - 3.0, z + 6.6, f, Netz.BRETTER)
	_fest(n, x - 1.5, x + 1.5, d, d + 2.5, z - 3.0, z + 6.6)
	_k(n, x - 1.75, x + 1.75, d + 2.3, d + 2.48, z - 3.3, z + 6.9, WEISS)
	for s in [-1.0, 1.0]:
		for i in 4:
			var wz := z - 1.8 + i * 2.2
			_k(n, x + s * 1.5 - 0.06, x + s * 1.5 + 0.06, d + 0.95, d + 1.85, wz - 0.6, wz + 0.6, WEISS)
			_k(n, x + s * 1.5 - 0.1, x + s * 1.5 + 0.1, d + 1.03, d + 1.77, wz - 0.5, wz + 0.5, Color(0.14, 0.22, 0.3), Netz.GLATT, Netz.METALL)
	# Dachgarten, Ofenrohr
	_k(n, x - 1.1, x + 1.1, d + 2.45, d + 2.8, z + 3.0, z + 5.5, Color(0.45, 0.3, 0.2), Netz.BRETTER)
	for i in 3:
		Baum.busch(n, Vector3(x - 0.6 + i * 0.6, d + 2.7, z + 3.6 + (i % 2) * 1.2), 0.5, rng)
	n.rolle(Vector3(x + 0.9, d + 2.4, z - 1.8), 0.11, 0.11, 1.1, EISEN, Netz.GLATT, Netz.METALL, 6)
	var k: RefCounted = n.fuer_klein()
	k.schlauch([Vector3(x - 1.9, d + 0.3, z - 5.0), Vector3(K - 0.8, Plan.KAI_Y + 0.4, z - 6.5)], 0.03, Color(0.7, 0.62, 0.45), Netz.MATT, 4)
	k.schlauch([Vector3(x - 1.9, d + 0.3, z + 7.0), Vector3(K - 0.8, Plan.KAI_Y + 0.4, z + 8.5)], 0.03, Color(0.7, 0.62, 0.45), Netz.MATT, 4)


## Weisses Ausflugsschiff mit Glasdach und Lichterkette
static func _ausflug(n: RefCounted, x: float, z: float) -> void:
	var d := Plan.WASSER_Y + 1.0
	_rumpf(n, x, z, 5.6, 34.0, d, Color(0.86, 0.87, 0.86))
	_k(n, x - 2.1, x + 2.1, d, d + 0.9, z - 8.0, z + 11.0, WEISS)
	_k(n, x - 2.0, x + 2.0, d + 0.9, d + 2.3, z - 7.9, z + 10.9, Color(0.16, 0.27, 0.34), Netz.GLATT, Netz.METALL)
	for i in 9:
		var pz := z - 8.0 + i * 2.36
		_k(n, x - 2.08, x + 2.08, d + 0.85, d + 2.35, pz, pz + 0.14, WEISS)
	_k(n, x - 2.3, x + 2.3, d + 2.3, d + 2.5, z - 8.4, z + 11.3, Color(0.62, 0.2, 0.16))
	_fest(n, x - 2.1, x + 2.1, d, d + 2.5, z - 8.0, z + 11.0)
	_k(n, x - 1.1, x + 1.1, d + 2.45, d + 4.3, z - 6.5, z - 4.0, WEISS)
	_k(n, x - 1.15, x + 1.15, d + 3.3, d + 4.0, z - 6.6, z - 4.6, Color(0.14, 0.22, 0.3), Netz.GLATT, Netz.METALL)
	_fest(n, x - 1.1, x + 1.1, d + 2.5, d + 4.3, z - 6.5, z - 4.0)
	Schrift.schreibe(n.fuer_klein(), Vector3(x, d + 1.6, z + 11.03), "MÖWE", 0.6, Color(0.1, 0.2, 0.4), Netz.MATT)
	var k: RefCounted = n.fuer_klein()
	n.rolle(Vector3(x, d + 2.4, z + 9.0), 0.06, 0.04, 3.4, WEISS, Netz.GLATT, Netz.MATT, 6)
	for i in 12:
		var u := i / 11.0
		var p := Vector3(x, lerpf(d + 4.2, d + 5.7, u) - sin(u * PI) * 0.7, lerpf(z - 4.0, z + 9.0, u))
		k.kugel(p, Vector3(0.09, 0.09, 0.09), Color(1.0, 0.82, 0.45), Netz.GLATT, Netz.LEUCHT, 5, 3)


static func _lastkahn(n: RefCounted, x: float, z: float, rng: RandomNumberGenerator) -> void:
	var d := Plan.WASSER_Y + 1.1
	_rumpf(n, x, z, 6.4, 38.0, d, Color(0.17, 0.19, 0.22))
	# Laderaum mit Ladung, hinten das Steuerhaus
	_k(n, x - 2.3, x + 2.3, d, d + 0.7, z - 10.0, z + 8.0, Color(0.45, 0.2, 0.14), Netz.BLECH)
	_fest(n, x - 2.3, x + 2.3, d, d + 0.7, z - 10.0, z + 8.0)
	for i in 4:
		n.ding("container", Vector3(x - 1.0 + (i % 2) * 2.0, d + 0.74 + 0.725, z - 7.5 + i * 3.3), 0.0, [Color(0.6, 0.25, 0.15), Color(0.2, 0.36, 0.5), Color(0.55, 0.5, 0.2), Color(0.25, 0.4, 0.3)][i])
	for i in 5:
		n.ding("kiste", Vector3(x - 1.4 + (i % 3) * 1.0, d + 0.74 + 0.35, z + 5.2 + (i / 3) * 1.0), rng.randf_range(-0.1, 0.1))
	_k(n, x - 1.8, x + 1.8, d, d + 2.4, z + 11.5, z + 16.5, WEISS)
	_k(n, x - 1.85, x + 1.85, d + 1.2, d + 2.0, z + 11.4, z + 14.5, Color(0.14, 0.22, 0.3), Netz.GLATT, Netz.METALL)
	_k(n, x - 2.0, x + 2.0, d + 2.4, d + 2.58, z + 11.2, z + 16.8, Color(0.3, 0.32, 0.36))
	_fest(n, x - 1.8, x + 1.8, d, d + 2.58, z + 11.5, z + 16.5)


static func _schlepper(n: RefCounted, x: float, z: float) -> void:
	var d := Plan.WASSER_Y + 1.3
	_rumpf(n, x, z, 4.8, 13.0, d, Color(0.6, 0.16, 0.12))
	_k(n, x - 1.3, x + 1.3, d, d + 2.2, z - 2.5, z + 2.0, WEISS)
	_k(n, x - 1.0, x + 1.0, d + 2.2, d + 4.0, z - 2.2, z + 0.2, WEISS)
	_k(n, x - 1.06, x + 1.06, d + 2.9, d + 3.6, z - 2.3, z - 0.1, Color(0.14, 0.22, 0.3), Netz.GLATT, Netz.METALL)
	_fest(n, x - 1.3, x + 1.3, d, d + 2.2, z - 2.5, z + 2.0)
	_fest(n, x - 1.0, x + 1.0, d + 2.2, d + 4.0, z - 2.2, z + 0.2)
	n.rolle(Vector3(x, d + 2.2, z + 1.1), 0.5, 0.42, 2.6, Color(0.75, 0.5, 0.12), Netz.GLATT, Netz.LACK, 10)
	n.rolle(Vector3(x, d + 4.4, z + 1.1), 0.47, 0.45, 0.5, EISEN, Netz.GLATT, Netz.LACK, 10)
	for i in 5:
		for s in [-1.0, 1.0]:
			n.fuer_klein().rolle(Vector3(x + s * 2.42, d - 0.45, z - 2.0 + i * 1.7), 0.36, 0.36, 0.22, EISEN, Netz.GLATT, Netz.MATT, 8, Basis(Vector3.BACK, PI * 0.5))


## Der Fluss ausserhalb der Stadt: Boeschung, Ufermauer, eine ferne Bruecke.
static func draussen(n: RefCounted, z0: float, z1: float) -> void:
	var fx := Plan.fluss_x()
	n.platte(Vector3(fx + K, Plan.WASSER_Y - 0.4, z1), Vector3(fx + K, Plan.WASSER_Y - 0.4, z0), Vector3(fx + W, 0, z0), Vector3(fx + W, 0, z1), Color(0.38, 0.48, 0.26), Netz.GRAS)
	n.platte(Vector3(fx + O, Plan.WASSER_Y - 0.4, z0), Vector3(fx + O, Plan.WASSER_Y - 0.4, z1), Vector3(fx + O, 0, z1), Vector3(fx + O, 0, z0), MAUER, Netz.STEINE)
	# ferne Steinbruecke als Abschluss
	var weit := z1 - 170.0 if z1 < 0.0 else z0 + 146.0
	n.platte(Vector3(fx - 90, 0.02, weit + 24), Vector3(fx + 70, 0.02, weit + 24), Vector3(fx + 70, 0.02, weit), Vector3(fx - 90, 0.02, weit), Color(0.4, 0.4, 0.4), Netz.ASPHALT)
	var alt: Transform3D = n.basis
	_setze(n, Transform3D(Basis(), Vector3(fx, 0, weit)))
	Bruecke._stein(n)
	_setze(n, alt)
