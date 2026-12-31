extends RefCounted
## Die Kueste der Insel: rundherum ein Ring aus Zellen, jede passt zur Gegend dahinter.
## Norden: feiner Privatstrand, Kiefernbucht mit dem Felsen, Badestrand. Westen: Fischerdorf vor der Altstadt.
## Sueden: Betonkueste hinter dem Koloss, Schrottstrand hinter der Siedlung. Muendung des Flusses mit Molen und Steg.
## Gebaut wird in Ortskoordinaten: x = Meter ab der Stadtkante zum Meer (d), z = laengs der Kueste (s), -62..62.
## Hoehen: Plan.hang_roh (Querschnitt Plan.kueste).

const Plan := preload("res://stadt/plan.gd")
const Netz := preload("res://bau/netz.gd")
const Hang := preload("res://stadt/schlucht.gd")
const Kram := preload("res://stadt/siedlung_kram.gd")
const Luxus := preload("res://stadt/villen_kram.gd")
const Villa := preload("res://stadt/villa.gd")
const Garten := preload("res://stadt/wohngarten.gd")
const Baum := preload("res://stadt/baum.gd")
const Schrift := preload("res://bau/schrift.gd")
const Fluss := preload("res://stadt/fluss.gd")
const Schiffe := preload("res://stadt/schiffe.gd")
const Strand := preload("res://stadt/strand.gd")
const Schrott := preload("res://stadt/schrottstrand.gd")
const Kai := preload("res://stadt/kai.gd")

const WEISS := Color(0.95, 0.94, 0.91)
const HOLZ := Color(0.55, 0.43, 0.31)
const BETON := Color(0.56, 0.55, 0.51)
const FELS := Color(0.68, 0.57, 0.43)
const BUNT := ["#d8433a", "#f2f0e8", "#2f7fc0", "#f0b429", "#38a08a", "#e8784a"]
const D_HANG := [0.0, 1.0, 10.0, 19.0, 28.0, 37.0, 46.0, 54.5]
const D_SAND := [60.0, 70.0, 80.0, 89.0, 96.0, 102.0, 112.0]
const NEIG := 6.0 / 52.0

# Farben je Gegend: Hang, Hang 2, Schicht, Weg, Schicht, Sand
const FARBEN := {
	"fein": [Color(0.52, 0.55, 0.33), Color(0.72, 0.62, 0.46), Netz.GRAS, Color(0.9, 0.87, 0.8), Netz.STEINE, Color(0.95, 0.9, 0.78)],
	"kiefer": [Color(0.4, 0.47, 0.25), Color(0.55, 0.5, 0.32), Netz.GRAS, Color(0.72, 0.62, 0.46), Netz.KIES, Color(0.92, 0.83, 0.64)],
	"bad": [Color(0.5, 0.52, 0.3), Color(0.68, 0.58, 0.42), Netz.GRAS, Color(0.83, 0.77, 0.67), Netz.STEINE, Color(0.91, 0.82, 0.63)],
	"fischer": [Color(0.52, 0.52, 0.32), Color(0.64, 0.57, 0.42), Netz.GRAS, Color(0.6, 0.56, 0.5), Netz.STEINE, Color(0.74, 0.69, 0.59)],
	"beton": [Color(0.5, 0.49, 0.46), Color(0.42, 0.42, 0.37), Netz.BETON, Color(0.5, 0.49, 0.46), Netz.BETON, Color(0.56, 0.53, 0.47)],
	"schrott": [Color(0.44, 0.38, 0.28), Color(0.42, 0.44, 0.26), Netz.KIES, Color(0.48, 0.43, 0.35), Netz.KIES, Color(0.62, 0.56, 0.45)],
}


static func gegend(z: Vector2i) -> String:
	if z.y == -5:
		return "fein" if z.x <= -3 else "kiefer" if z.x <= 3 else "bad"
	if z.y == 5:
		return "beton" if z.x <= -3 else "schrott"
	return "fein" if z.y <= -3 else "beton" if z.y >= 3 else "fischer"


static func ecke(z: Vector2i) -> bool:
	return z.x == -5 and absi(z.y) == 5


## Lage der Zelle: Ursprung auf der Stadtkante, x zum Meer
static func lage(z: Vector2i) -> Transform3D:
	if ecke(z):
		return Transform3D(Basis(Vector3.UP, PI * 0.75 * (1.0 if z.y < 0 else -1.0)), Vector3(Plan.KUESTE_X, 0, signf(z.y) * Plan.KUESTE_Z))
	if absi(z.y) == 5:
		return Transform3D(Basis(Vector3.UP, PI * 0.5 if z.y < 0 else -PI * 0.5), Vector3(z.x * Plan.RASTER - 12.0, 0, signf(z.y) * Plan.KUESTE_Z))
	return Transform3D(Basis(Vector3.UP, PI), Vector3(Plan.KUESTE_X, 0, z.y * Plan.RASTER - 12.0))


static func _k(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	Kram._k(n, x0, x1, y0, y1, z0, z1, farbe, schicht, art)


static func _kf(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	Hang._kf(n, x0, x1, y0, y1, z0, z1, farbe, schicht, art)


## Punkt auf dem Boden (nur, solange n.basis = lage der Zelle ist)
static func _p(n: RefCounted, d: float, s: float, auf := 0.0) -> Vector3:
	var w: Vector3 = n.basis * Vector3(d, 0, s)
	return Vector3(d, Plan.hang_roh(w.x, w.z) + auf, s)


static func baue(n: RefCounted, zelle: Vector2i, _m: Vector3, rng: RandomNumberGenerator) -> void:
	var g := gegend(zelle)
	var T := lage(zelle)
	var stiege := _stiege(zelle)
	Kram.setze(n, Transform3D())
	_boden(n, zelle, T, g, stiege, rng)
	if absi(zelle.y) == 5 and zelle.x == Plan.FLUSS_SPALTE:
		_muendung(n, zelle, rng)
		Kram.setze(n, T)
		_muendung_ufer(n, zelle, g, rng)
		Kram.setze(n, Transform3D())
		n.nimm_mittel()
		return
	Kram.setze(n, T)
	if ecke(zelle):
		if zelle.y < 0:
			_kap(n, rng)
		else:
			_ruine(n, rng)
	else:
		_kante(n, zelle, g, stiege, rng)
		_bewuchs(n, zelle, g, stiege, rng)
		match g:
			"fein": _fein(n, zelle, rng)
			"kiefer": _kiefer(n, zelle, rng)
			"bad": _bad(n, zelle, rng)
			"fischer": _fischer(n, zelle, rng)
			"beton": _beton(n, zelle, rng)
			"schrott": _schrott(n, zelle, rng)
		if stiege < 900.0:
			var stein: Color = {"fein": WEISS, "kiefer": HOLZ, "bad": Color(0.86, 0.81, 0.72)}.get(g, BETON)
			_treppe(n, stiege, stein, Luxus.STAHL if zelle.y < 0 else Kram.ROST)
	Kram.setze(n, Transform3D())
	n.nimm_mittel()


## Hier (s) fuehrt eine Treppe von der obersten Strasse hinunter, 999 = keine
static func _stiege(z: Vector2i) -> float:
	if ecke(z) or z.x == 3 or z.x == 5 or z.x == 0:
		return 999.0
	if absi(z.y) == 5:
		return 999.0 if z.y > 0 and z.x < -2 else 20.0 if z.x % 2 else -24.0
	return 50.0 if z.y == -3 else 999.0


## Hier faengt die Kueste einer Zelle an (s): im Suedwesten reicht sie eine Strassenbreite weiter bis zur Ecke
static func _anfang(z: Vector2i) -> float:
	return -86.0 if z == Vector2i(-5, 4) else -62.0


# ---------------------------------------------------------------- Boden

static func _boden(n: RefCounted, zelle: Vector2i, T: Transform3D, g: String, stiege: float, rng: RandomNumberGenerator) -> void:
	var f: Array = FARBEN[g]
	# weiche Flecken statt Karos: grosse Wellen, unten trockener
	var fleck := func(w: Vector3, d: float) -> float:
		return clampf(0.3 + 0.2 * sin(w.x * 0.045 + sin(w.z * 0.06) * 1.6) + 0.12 * sin(w.z * 0.11 + w.x * 0.07) + d * 0.006 + rng.randf() * 0.1, 0.0, 1.0)
	var hang := func(d: float, s: float) -> Color:
		var w := T * Vector3(d, 0, s)
		if Plan.felsnase(w.x, w.z) > 3.0:
			return FELS.darkened(rng.randf() * 0.16)
		return (f[0] as Color).lerp(f[1], fleck.call(w, d))
	var weg := func(_d: float, _s: float) -> Color: return (f[3] as Color).darkened(rng.randf() * 0.05)
	var sand := func(d: float, _s: float) -> Color: return (f[5] as Color).darkened(rng.randf() * 0.035 + (0.0 if d < 94.0 else 0.2))
	var rauh := func(d: float, s: float) -> float:
		var w := T * Vector3(d, 0, s)
		if d < 2.0 or d > 53.0 or absf(s - stiege) < 5.0:
			return 0.0
		return 2.4 if Plan.felsnase(w.x, w.z) > 4.0 else 0.28 if absf(w.z) > 330.0 else 0.0
	if ecke(zelle):
		var ort := func(d: float, s: float) -> Vector3:
			var a := lerpf(PI, PI * 0.5, s) if zelle.y < 0 else lerpf(PI * 1.5, PI, s)
			return Vector3(Plan.KUESTE_X + cos(a) * d, 0, signf(zelle.y) * Plan.KUESTE_Z - sin(a) * d)
		var bogen := []
		for i in 11:
			bogen.append(i / 10.0)
		var flach := func(_d: float, _s: float) -> float: return 0.0
		_flaeche(n, ort, D_HANG, bogen, func(d: float, s: float) -> Color: return (f[0] as Color).lerp(f[1], fleck.call(ort.call(d, s), d)), f[2], 0.02, 6.0, flach)
		_flaeche(n, ort, [54.5, 60.0], bogen, weg, f[4], 0.03, 2.0, flach)
		_flaeche(n, ort, D_SAND, bogen, sand, Netz.KIES, 0.03, 3.0, flach)
		return
	var ort := func(d: float, s: float) -> Vector3: return T * Vector3(d, 0, s)
	# Stuetzstellen laengs der Kueste (in der Welt), an den Knicken des Gelaendes dichter
	var laengs := absi(zelle.y) == 5
	var mitte := T.origin.x if laengs else T.origin.z
	var richtung := (1.0 if zelle.y < 0 else -1.0) if laengs else -1.0
	var stellen := []
	for i in 11:
		stellen.append(mitte - 62.0 + i * 12.4)
	if laengs:
		match zelle.x:
			0, -1, 1:
				stellen = []
				for i in 21:
					stellen.append(mitte - 62.0 + i * 6.2)
			3: stellen = [298.0, 303.0, 308.0, 314.0, 320.0, 326.0, 330.0]
			5: stellen = [546.0, 552.0, 558.0, 564.5, 571.0, 577.5, 584.5, 588.0, 598.4]
	elif absf(mitte) > 322.0:
		stellen += [signf(mitte) * 422.0, signf(mitte) * 546.0]
	if zelle == Vector2i(-5, 4):
		stellen += [558.0, 570.0]
	var teile := [stellen]
	if laengs and zelle.x == 3:
		teile.append([390.0, 393.0, 397.0, 401.0, 406.0, 411.0, 416.0, 422.0])
	for t: Array in teile:
		var ss := []
		for w: float in t:
			var s := (w - mitte) * richtung
			if s > _anfang(zelle) - 0.01 and s < 62.01 and not ss.any(func(q: float) -> bool: return absf(q - s) < 1.0):
				ss.append(s)
		ss.sort()
		var fest := not (laengs and zelle.x >= 2)
		_flaeche(n, ort, D_HANG if zelle.x or not laengs else [0.0, 1.0, 6.0, 11.0, 16.0, 21.0, 27.0, 32.0, 36.5, 41.0, 45.5, 50.0, 54.5], ss, hang, Netz.FELS if zelle.x == 5 or laengs and zelle.x == 0 else f[2], 0.02, 6.0, rauh)
		_flaeche(n, ort, [54.5, 60.0], ss, weg, f[4], 0.03, 2.0, rauh, not fest)
		_flaeche(n, ort, D_SAND, ss, sand, Netz.KIES, 0.03, 3.0, rauh, not fest)
		if fest:
			for q in [[54.5, 60.0, 0.03, 0.03], [60.0, 112.0, 0.03, -5.97]]:
				var e := []
				for s: float in [ss[0], ss[-1]]:
					for y: float in [0.0, -3.0]:
						e.append(T * Vector3(q[0], q[2] + y, s))
						e.append(T * Vector3(q[1], q[3] + y, s))
				n.fest_dach(e)
	if laengs and zelle.x == 5:
		# der Sand vom Oststrand laeuft um die Ecke
		var ss := []
		for w: float in [598.4, 604.0, 612.0, 621.0, 630.0, 637.0, 643.0, 656.0]:
			ss.append((w - mitte) * richtung)
		ss.sort()
		_flaeche(n, ort, [0.0, 15.0, 30.0, 45.0, 60.0] + D_SAND.slice(1), ss, func(d: float, s: float) -> Color:
			var tief := maxf(d - 60.0, s * richtung + mitte - 604.0)
			return (f[5] as Color).darkened(rng.randf() * 0.035 + (0.0 if tief < 34.0 else 0.2)), Netz.KIES, 0.03, 3.0, rauh)


## Gelaende als sichtbare und feste Flaeche. ort: (d, s) -> Welt, die Hoehe kommt aus dem Plan.
static func _flaeche(n: RefCounted, ort: Callable, ds: Array, ss: Array, farbe: Callable, schicht: int, hoch: float, dick: float, rauh: Callable, fest := true) -> void:
	for i in ds.size() - 1:
		for j in ss.size() - 1:
			var e: Array[Vector3] = []
			for q in [[i, j + 1], [i + 1, j + 1], [i + 1, j], [i, j]]:
				var p: Vector3 = ort.call(ds[q[0]], ss[q[1]])
				p.y = Plan.hang_roh(p.x, p.z) + hoch
				var r: float = rauh.call(ds[q[0]], ss[q[1]])
				if r > 0.0:
					var w := sin(p.x * 12.9898 + p.z * 78.233) * 43758.5453
					p.y += (w - floorf(w) - 0.5) * 2.0 * r
				e.append(p)
			var f: Color = farbe.call((ds[i] + ds[i + 1]) * 0.5, (ss[j] + ss[j + 1]) * 0.5)
			if e[0].distance_to(e[3]) < 0.01:
				n.platte(e[0], e[1], e[2], e[2], f, schicht)
				if fest:
					Hang.koerper(n, [e[0], e[1], e[2]], dick)
			elif absf((e[0].y + e[2].y) - (e[1].y + e[3].y)) < 0.02:
				n.platte(e[0], e[1], e[2], e[3], f, schicht)
				if fest:
					Hang.koerper(n, e, dick)
			else:
				for d in [[e[0], e[1], e[2]], [e[0], e[2], e[3]]]:
					n.platte(d[0], d[1], d[2], d[2], f, schicht)
					if fest:
						Hang.koerper(n, d, dick)


## Bruestung oben an der Stadtkante, mit Luecke an der Treppe
static func _kante(n: RefCounted, zelle: Vector2i, g: String, stiege: float, rng: RandomNumberGenerator) -> void:
	if g == "fischer" or zelle.x == 5 or zelle.x == -5 and not (zelle.y == -4 or zelle.y == -3):
		return
	var s := _anfang(zelle)
	while s < 61.9:
		var bis := minf(s + 6.2, 62.0)
		var a := s
		s = bis
		# in Zelle (-5, -3) endet nur die Querstrasse oben offen
		if zelle.y == -3 and bis < 37.0:
			continue
		for t: Array in Hang.ohne(a, bis, [[stiege - 1.35, stiege + 1.35]]):
			var ya := _p(n, 0.4, t[0]).y
			var yb := _p(n, 0.4, t[1]).y
			var p := []
			var fein := zelle.y < 0
			var o := 1.08 if fein else 0.95
			for y: float in [-0.4, o]:
				p += [Vector3(0.12, yb + y, t[1]), Vector3(0.5, yb + y, t[1]), Vector3(0.5, ya + y, t[0]), Vector3(0.12, ya + y, t[0])]
			var f := WEISS.darkened(0.04 + rng.randf() * 0.04) if fein else BETON.darkened(rng.randf() * 0.12)
			n.platte(p[4], p[5], p[6], p[7], f, Netz.BETON)
			for i in 4:
				n.platte(p[i], p[(i + 1) % 4], p[(i + 1) % 4 + 4], p[i + 4], f, Netz.BETON)
			n.fest_dach(p)
			if fein and t[1] - t[0] > 3.0:
				_k(n, 0.02, 0.6, ya - 0.3, ya + 1.3, t[0] - 0.05, t[0] + 0.5, WEISS, Netz.BETON)


## Treppe von der Strasse zum Weg am Strand: liegt auf dem Hang, mit Platte und Gelaender
static func _treppe(n: RefCounted, s: float, farbe: Color, stahl: Color) -> void:
	var oben := _p(n, 0.9, s, 0.16)
	var unten := Vector3(55.6, 0.04, s)
	oben.x = 0.5
	var zahl := roundi((oben.y - unten.y) / 0.17)
	var d := (unten.x - oben.x) / zahl
	var h := (oben.y - unten.y) / zahl
	var b := 1.3
	for i in zahl - 1:
		var y := oben.y - (i + 1) * h
		_k(n, oben.x + i * d, oben.x + (i + 1) * d + 0.02, y - 0.24, y, s - b, s + b, farbe.darkened(0.07 * (i % 2)), Netz.BETON)
	var weg := unten - oben
	n.kiste((oben + unten) * 0.5 + Vector3(0, -0.5, 0), Vector3(weg.length(), 0.6, b * 2.0 - 0.1), farbe.darkened(0.14), Netz.BETON, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.BACK, atan2(weg.y, weg.x)))
	var e := []
	for q: float in [-b, b]:
		for y: float in [0.0, -1.0]:
			e += [Vector3(oben.x, oben.y + y, s + q), Vector3(unten.x, unten.y + y, s + q)]
	n.fest_dach(e)
	for q: float in [-b + 0.06, b - 0.06]:
		n.schlauch([oben + Vector3(0, 0.98, q), unten + Vector3(0, 0.98, q)], 0.04, stahl, Netz.METALL)
		var g := []
		for y: float in [0.0, 1.0]:
			for z: float in [-0.05, 0.05]:
				g += [Vector3(oben.x, oben.y + y, s + q + z), Vector3(unten.x, unten.y + y, s + q + z)]
		n.fest_dach(g)
		for i in 25:
			var p := oben.lerp(unten, i / 24.0)
			_k(n.fuer_mittel(), p.x - 0.03, p.x + 0.03, p.y - 0.15, p.y + 0.98, s + q - 0.03, s + q + 0.03, stahl, Netz.GLATT, Netz.METALL)
	# Kiesbett unten und eine Laterne
	Luxus.laterne(n, Vector3(54.2, 0.02, s + 2.6))


## Pflanzen, Felsen und Muell auf dem Hang
static func _bewuchs(n: RefCounted, zelle: Vector2i, g: String, stiege: float, rng: RandomNumberGenerator) -> void:
	if g == "fischer":
		return
	var kiefern: int = {"fein": 5, "kiefer": 26, "bad": 10, "beton": 0, "schrott": 5}[g]
	for i in 74:
		var s := rng.randf_range(-60.0, 60.0)
		var d := rng.randf_range(3.0, 52.0)
		if absf(s - stiege) < 3.6 or zelle.x == 5 and s * signf(-zelle.y) > -23.0:
			continue
		var p := _p(n, d, s, -0.25)
		var fels := Plan.felsnase((n.basis * p).x, (n.basis * p).z) > 2.0
		if fels:
			if i % 2:
				Hang.fels(n, p, rng.randf_range(0.8, 2.4), FELS, rng, d > 40.0)
			elif i % 4 == 0 and absf((n.basis * p).x) > 60.0:
				Baum.busch(n, p, rng.randf_range(0.6, 1.3), rng)
			continue
		if i < kiefern:
			Baum.pflanze(n, p, rng.randf_range(6.5, 11.0), rng)
			continue
		match g:
			"fein":
				match i % 6:
					0: Luxus.zypresse(n, p, rng.randf_range(4.0, 7.0))
					1: Luxus.agave(n, p + Vector3(0, 0.2, 0), rng.randf_range(0.7, 1.2), rng)
					2: Hang.fels(n, p, rng.randf_range(0.6, 1.5), WEISS.darkened(0.15), rng)
					_:
						Baum.busch(n, p, rng.randf_range(0.7, 1.5), rng)
						Luxus.blueten(n, p + Vector3(0.3, 0.5, 0), 1.0, rng)
			"kiefer", "bad":
				if i % 4 == 0:
					Hang.fels(n, p, rng.randf_range(0.6, 1.8), FELS, rng)
				else:
					Baum.busch(n, p, rng.randf_range(0.6, 1.4), rng)
			"beton":
				if i % 4 == 0:
					Baum.busch(n, p, rng.randf_range(0.4, 0.9), rng)       # waechst aus den Fugen
				elif i % 7 == 1:
					Kram.reifen(n, p + Vector3(0, 0.2, 0), 1)
			"schrott":
				match i % 5:
					0, 1: Baum.busch(n, p, rng.randf_range(0.5, 1.1), rng)
					2: Hang.fels(n, p, rng.randf_range(0.5, 1.3), Color(0.5, 0.44, 0.34), rng)
					3: Kram.reifen(n, p + Vector3(0, 0.15, 0), 1)
					_: n.kiste(p + Vector3(0, 0.25, 0), Vector3(rng.randf_range(0.5, 1.4), 0.4, rng.randf_range(0.5, 1.1)), Color.html(Schrott.ROT[i % 6]), Netz.BLECH, Netz.MATT, 0.0, rng.randf() * 3.0, false, Basis(Vector3.BACK, -0.5))
	if g == "beton":
		# grosse Betonplatten mit Rippen, dazwischen Schmierereien
		for i in 9:
			var s := -56.0 + i * 14.0
			var a := _p(n, 2.0, s)
			var b := _p(n, 53.0, s)
			if a.y > 6.0:
				var w := b - a
				n.kiste((a + b) * 0.5, Vector3(w.length(), 1.0, 0.9), BETON.lightened(0.06), Netz.BETON, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.BACK, atan2(w.y, w.x)))


static func _weg_licht(n: RefCounted, rng: RandomNumberGenerator, palmen: bool, bank_alle := 24.8) -> void:
	for i in 10:
		var s := -56.0 + i * 12.4
		if palmen:
			Baum.palme(n, Vector3(60.9, -0.15, s), rng.randf_range(8.0, 12.0), rng)
		if i % 2:
			Luxus.laterne(n, Vector3(59.5, 0.02, s + 4.0))
	var s := -50.0
	while s < 55.0:
		var alt := Kram.ein(n, Vector3(55.6, -0.12, s), PI * 0.5)
		load("res://stadt/moebel.gd").bank(n, 0.0, 0.0)
		Kram.setze(n, alt)
		s += bank_alle


## Schirme mit Liegen oder Handtuechern, locker verteilt. voll = wie viele Plaetze besetzt sind, frei = [[s0, s1], ...] bleibt leer
static func _schirme(n: RefCounted, reihen: Array, abstand: float, farben: Array, liegen: float, voll: float, frei: Array, rng: RandomNumberGenerator) -> void:
	var nr := rng.randi() % 5
	for d: float in reihen:
		var s := -58.0 + rng.randf() * 4.0
		while s < 58.0:
			if not frei.any(func(q: Array) -> bool: return s > q[0] - 3.0 and s < q[1] + 3.0) and rng.randf() < 0.85:
				var p := _p(n, d + rng.randf_range(-0.8, 0.8), s, 0.03)
				Strand._schirm(n, p, Color.html(farben[nr % farben.size()]), rng)
				for k: float in [-1.25, 1.25]:
					var q := _p(n, p.x + 0.4, s + k, 0.07)
					if rng.randf() < liegen:
						Luxus.liege(n, q + Vector3(0, 0.06, 0), PI * 0.5 + rng.randf_range(-0.1, 0.1), rng, rng.randf() < voll)
					else:
						Strand._handtuch(n, q, rng.randf_range(-0.2, 0.2), Color.html(BUNT[(nr + 2) % 6]), rng.randf() < voll)
				if nr % 4 == 1:
					n.ding("ball", p + Vector3(2.4, 0.1, 0.6), 0.0)
				nr += 1
			s += rng.randf_range(abstand, abstand * 1.35)


## Holzsteg auf Pfaehlen hinaus ins Wasser
static func _steg(n: RefCounted, s: float, d0: float, d1: float, breit: float, farbe: Color, kaputt := false) -> void:
	var y := 0.35
	var b := breit * 0.5
	var dunkel := farbe.darkened(0.35)
	n.platte(Vector3(d0 - 2.5, 0.03, s + b), Vector3(d0, y, s + b), Vector3(d0, y, s - b), Vector3(d0 - 2.5, 0.03, s - b), farbe, Netz.DIELEN)
	n.fest_dach([Vector3(d0 - 2.5, 0.03, s + b), Vector3(d0, y, s + b), Vector3(d0, y, s - b), Vector3(d0 - 2.5, 0.03, s - b), Vector3(d0, -0.3, s + b), Vector3(d0, -0.3, s - b)])
	n.platte(Vector3(d0, y, s + b), Vector3(d1, y, s + b), Vector3(d1, y, s - b), Vector3(d0, y, s - b), farbe, Netz.DIELEN)
	n.platte(Vector3(d0, y - 0.3, s - b), Vector3(d1, y - 0.3, s - b), Vector3(d1, y - 0.3, s + b), Vector3(d0, y - 0.3, s + b), dunkel, Netz.BRETTER)
	n.fest_kiste(Vector3((d0 + d1) * 0.5, y - 0.15, s), Vector3(d1 - d0, 0.3, breit))
	for q: float in [-b, b]:
		_k(n, d0 - 0.05, d1 + 0.05, y - 0.4, y + 0.08, s + q - 0.1, s + q + 0.1, farbe.darkened(0.15), Netz.BRETTER)
	_k(n, d1 - 0.05, d1 + 0.15, y - 0.4, y + 0.08, s - b, s + b, farbe.darkened(0.15), Netz.BRETTER)
	var d := d0 + 3.0
	var i := 0
	while d < d1:
		var g := maxf(_p(n, d, s).y, Plan.GRUND) - 1.0
		var o := y + (0.95 if i % 2 else -0.2)
		for q: float in [-b - 0.2, b + 0.2]:
			n.rolle(Vector3(d, g, s + q), 0.19, 0.17, o - g, dunkel, Netz.BRETTER, Netz.MATT, 7)
			n.fest_duenn(Vector3(d, (g + o) * 0.5, s + q), Vector3(0.34, o - g, 0.34))
		_k(n, d - 0.1, d + 0.1, y - 0.62, y - 0.32, s - b - 0.2, s + b + 0.2, dunkel, Netz.BRETTER)
		if i % 4 == 1 and not kaputt:
			n.rolle(Vector3(d, y + 0.9, s - b - 0.2), 0.05, 0.05, 2.2, Kai.EISEN, Netz.GLATT, Netz.METALL, 6)
			n.kugel(Vector3(d, y + 3.2, s - b - 0.2), Vector3(0.17, 0.2, 0.17), Color(1.0, 0.9, 0.65), Netz.GLATT, Netz.LEUCHT, 7, 5)
		d += 4.6
		i += 1


# ---------------------------------------------------------------- Reichenviertel: weisser Privatstrand

static func _fein(n: RefCounted, zelle: Vector2i, rng: RandomNumberGenerator) -> void:
	_weg_licht(n, rng, true)
	var frei := []
	if zelle == Vector2i(-4, -5):
		frei = [[-16.0, 18.0]]
		_strandklub(n, rng)
	elif zelle == Vector2i(-5, -4):
		frei = [[-10.0, 10.0]]
		_yachtsteg(n, rng)
	# Zelte mit Vorhaengen
	var s := -54.0
	var i := 0
	while s < 56.0:
		if not frei.any(func(q: Array) -> bool: return s > q[0] - 4.0 and s < q[1] + 4.0):
			_zelt(n, _p(n, 69.0, s, 0.04), i % 3 == 0, rng)
		s += 12.0
		i += 1
	_schirme(n, [79.0, 88.0], 8.4, ["#f4f1ea", "#e9dcc0"], 1.0, 0.45, frei, rng)
	if zelle.y == -3:
		var alt := Kram.ein(n, _p(n, 64.0, 8.0, 0.02), PI * 0.5)
		Luxus.skulptur(n, Vector3.ZERO, rng)
		Kram.setze(n, alt)
	if zelle.x == -3:
		Strand._turm(n, _p(n, 90.0, 40.0), 3)


## Weisses Strandzelt mit zwei Liegen
static func _zelt(n: RefCounted, p: Vector3, belegt: bool, rng: RandomNumberGenerator) -> void:
	_kf(n, p.x - 1.9, p.x + 1.9, p.y - 0.9, p.y + 0.16, p.z - 2.0, p.z + 2.0, HOLZ.lightened(0.16), Netz.DIELEN)
	var y := p.y + 0.16
	for a: float in [-1.75, 1.75]:
		for c: float in [-1.85, 1.85]:
			_k(n, p.x + a - 0.06, p.x + a + 0.06, y, y + 2.5, p.z + c - 0.06, p.z + c + 0.06, WEISS, Netz.BRETTER)
			n.fest_duenn(Vector3(p.x + a, y + 1.25, p.z + c), Vector3(0.12, 2.5, 0.12))
			_k(n.fuer_mittel(), p.x + a - 0.11, p.x + a + 0.11, y + 0.1, y + 2.4, p.z + c * 0.93 - 0.14, p.z + c * 0.93 + 0.14, WEISS, Netz.STOFF)
	var o := Vector3(p.x, y + 3.2, p.z)
	var e := [Vector3(p.x - 2.0, y + 2.5, p.z + 2.1), Vector3(p.x + 2.0, y + 2.5, p.z + 2.1), Vector3(p.x + 2.0, y + 2.5, p.z - 2.1), Vector3(p.x - 2.0, y + 2.5, p.z - 2.1)]
	for i in 4:
		n.platte(e[i], e[(i + 1) % 4], o, o, WEISS, Netz.STOFF)
		n.platte(e[(i + 1) % 4], e[i], o, o, WEISS.darkened(0.22), Netz.STOFF)
	n.fest_dach(e + [o])
	for c: float in [-0.85, 0.85]:
		Luxus.liege(n, Vector3(p.x + 0.1, y + 0.02, p.z + c), PI * 0.5, rng, belegt and c > 0.0)


static func _strandklub(n: RefCounted, rng: RandomNumberGenerator) -> void:
	_kf(n, 60.2, 76.0, -2.4, 0.24, -13.0, 15.0, HOLZ.lightened(0.14), Netz.DIELEN)
	for i in 3:
		_kf(n, 76.0 + i * 0.45, 76.45 + i * 0.45, -2.6, 0.24 - (i + 1) * 0.5, -13.0, 15.0, HOLZ, Netz.DIELEN)
	var alt := Kram.ein(n, Vector3(63.4, 0.26, 1.0), PI * 0.5)
	Luxus.bar(n, Vector3.ZERO, rng)
	Kram.setze(n, alt)
	for s: float in [-8.6, 10.6]:
		Luxus.lounge(n, Vector3(69.0, 0.26, s), rng)
	for d: float in [61.0, 75.2]:
		for s: float in [-12.2, 1.0, 14.2]:
			n.rolle(Vector3(d, 0.2, s), 0.07, 0.05, 4.0, WEISS, Netz.GLATT, Netz.MATT, 6)
			n.fest_duenn(Vector3(d, 2.2, s), Vector3(0.14, 4.0, 0.14))
	for d: float in [61.0, 75.2]:
		Luxus.lichterkette(n, Vector3(d, 4.1, -12.2), Vector3(d, 4.1, 1.0))
		Luxus.lichterkette(n, Vector3(d, 4.1, 1.0), Vector3(d, 4.1, 14.2))
	for s: float in [-12.2, 1.0, 14.2]:
		Luxus.lichterkette(n, Vector3(61.0, 4.1, s), Vector3(75.2, 4.1, s))
	for q: Array in [["sekt", 71.5, 0.0, 1.6], ["sekt", 72.8, 1.4, -1.8], ["tanzen", 70.6, 3.6, 0.4], ["tanzen", 72.6, -2.6, 2.6], ["handy", 74.6, 6.0, 1.5]]:
		n.platz(q[0], Vector3(q[1], 0.25, q[2]), q[3])
	# Schild am Weg
	for s: float in [-9.0, -4.6]:
		_kf(n, 60.4, 60.6, 0.2, 3.5, s - 0.1, s + 0.1, WEISS, Netz.BRETTER)
	_kf(n, 60.42, 60.58, 2.5, 3.4, -9.0, -4.6, Color(0.1, 0.24, 0.3), Netz.BRETTER)
	alt = Kram.ein(n, Vector3(60.38, 2.72, -6.8), -PI * 0.5)
	Schrift.schreibe(n, Vector3.ZERO, "LAGUNE", 0.5, Color(1.0, 0.86, 0.5), Netz.LEUCHT, 0.05)
	Kram.setze(n, alt)


static func _yachtsteg(n: RefCounted, rng: RandomNumberGenerator) -> void:
	_steg(n, 0.0, 63.0, 150.0, 4.0, HOLZ.lightened(0.2))
	var T: Transform3D = n.basis
	var liegen := [[118.0, -9.5, 0], [118.0, 9.5, 1], [141.0, -8.5, 1], [141.0, 9.0, 2]]
	for q: Array in liegen:
		Kram.setze(n, T * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(q[0], 0, q[1])))
		if q[2] == 2:
			Schiffe.segler(n, Color(0.12, 0.24, 0.36))
		else:
			yacht(n, 18.0 if q[2] == 0 else 14.0, WEISS if q[2] == 0 else Color(0.14, 0.2, 0.28), rng)
		Kram.setze(n, T)
		# Gangway
		var seite := signf(q[1])
		_kf(n, q[0] - 0.5, q[0] + 0.5, 0.22, 0.34, minf(seite * 1.9, q[1] - seite * 2.4), maxf(seite * 1.9, q[1] - seite * 2.4), HOLZ.lightened(0.1), Netz.DIELEN)
	n.platz("sekt", Vector3(147.0, 0.37, 0.6), 1.4)
	n.platz("handy", Vector3(128.0, 0.37, -1.0), 2.4)


## Weisse Motoryacht, Bug nach -z, in der Wasserlinie des Meeres (auch fuer kern/seefahrt.gd)
static func yacht(n: RefCounted, lang: float, farbe: Color, _rng: RandomNumberGenerator) -> void:
	var d := -2.9
	var b := lang * 0.27
	Fluss._rumpf(n, 0, 0, b, lang, d, farbe)
	var w := b * 0.36
	_kf(n, -w, w, d, d + 1.35, -lang * 0.2, lang * 0.24, WEISS)
	_k(n, -w - 0.05, w + 0.05, d + 0.5, d + 1.05, -lang * 0.2 - 0.05, lang * 0.2, Schiffe.GLAS, Netz.GLATT, Netz.METALL)
	_kf(n, -w - 0.25, w + 0.25, d + 1.35, d + 1.5, -lang * 0.16, lang * 0.32, WEISS)
	_kf(n, -w * 0.8, w * 0.8, d + 1.5, d + 2.2, -lang * 0.08, lang * 0.1, WEISS)
	_k(n, -w * 0.84, w * 0.84, d + 1.62, d + 2.05, -lang * 0.085, lang * 0.06, Schiffe.GLAS, Netz.GLATT, Netz.METALL)
	for s: float in [-1.0, 1.0]:
		n.rolle(Vector3(s * w * 0.7, d + 1.4, lang * 0.2), 0.05, 0.05, 2.0, WEISS, Netz.GLATT, Netz.MATT, 5)
	_k(n, -w * 0.9, w * 0.9, d + 3.3, d + 3.42, -lang * 0.02, lang * 0.24, WEISS)
	_k(n.fuer_mittel(), -w, w, d + 0.02, d + 0.42, lang * 0.28, lang * 0.36, Color(0.82, 0.76, 0.66), Netz.STOFF)


## Nordwestecke: weisser Rundtempel auf einer Plattform am Meer
static func _kap(n: RefCounted, rng: RandomNumberGenerator) -> void:
	for i in 46:
		var d := rng.randf_range(8.0, 52.0)
		var s := rng.randf_range(-0.7, 0.7) * d
		var p := _p(n, d, s, -0.2)
		match i % 5:
			0, 1: Luxus.zypresse(n, p, rng.randf_range(4.0, 7.5))
			2: Luxus.agave(n, p + Vector3(0, 0.2, 0), 1.0, rng)
			_:
				Baum.busch(n, p, rng.randf_range(0.8, 1.5), rng)
				Luxus.blueten(n, p + Vector3(0.2, 0.5, 0), 1.0, rng)
	var m := Vector3(74.0, -3.2, 0.0)
	Schiffe.rund(n, m, 8.6, 8.2, 3.7, WEISS.darkened(0.08), Netz.STEINE, 22)
	_kf(n, 59.6, 67.0, -2.0, 0.42, -2.0, 2.0, WEISS.darkened(0.06), Netz.STEINE)
	var y := 0.5
	n.platte(Vector3(58.4, 0.03, 2.0), Vector3(59.7, 0.42, 2.0), Vector3(59.7, 0.42, -2.0), Vector3(58.4, 0.03, -2.0), WEISS.darkened(0.1), Netz.STEINE)
	n.fest_dach([Vector3(58.4, 0.03, 2.0), Vector3(59.7, 0.42, 2.0), Vector3(59.7, 0.42, -2.0), Vector3(58.4, 0.03, -2.0), Vector3(59.7, -0.3, 2.0), Vector3(59.7, -0.3, -2.0)])
	for i in 10:
		var a := TAU * (i + 0.5) / 10.0
		var q := Vector3(m.x + cos(a) * 5.2, y, sin(a) * 5.2)
		n.rolle(q, 0.42, 0.34, 5.0, WEISS, Netz.BETON, Netz.MATT, 10)
		n.fest_kiste(q + Vector3(0, 2.5, 0), Vector3(0.7, 5.0, 0.7))
	Schiffe.rund(n, Vector3(m.x, y + 5.0, 0), 6.0, 6.0, 0.9, WEISS, Netz.BETON, 22)
	n.kugel(Vector3(m.x, y + 5.85, 0), Vector3(5.2, 3.6, 5.2), Color(0.32, 0.55, 0.52), Netz.BLECH, Netz.MATT, 18, 7, 0.0)
	n.rolle(Vector3(m.x, y + 9.3, 0), 0.12, 0.04, 1.6, Color(0.9, 0.7, 0.3), Netz.GLATT, Netz.METALL, 6)
	for q: Array in [["handy", 79.4, 1.6, 1.6], ["sekt", 74.0, 2.2, 2.8], ["sekt", 75.2, 0.6, -1.2]]:
		n.platz(q[0], Vector3(q[1], y + 0.02, q[2]), q[3])
	for s: float in [-30.0, 30.0]:
		for d: float in [92.0, 97.0, 101.0]:
			Hang.fels(n, _p(n, d - absf(s) * 0.12, s + rng.randf_range(-5.0, 5.0), 0.2), rng.randf_range(1.0, 2.2), WEISS.darkened(0.2), rng)
	for s: float in [-22.0, 22.0]:
		_zelt(n, _p(n, 66.0, s, 0.04), s > 0.0, rng)


# ---------------------------------------------------------------- Norden: Kiefernbucht und Badestrand

static func _kiefer(n: RefCounted, zelle: Vector2i, rng: RandomNumberGenerator) -> void:
	_weg_licht(n, rng, false, 31.0)
	# Duenen mit Gras
	for i in 60:
		var p := _p(n, rng.randf_range(61.0, 72.0), rng.randf_range(-60.0, 60.0), 0.0)
		if i % 3 == 0:
			n.kugel(p - Vector3(0, 0.25, 0), Vector3(rng.randf_range(1.6, 3.0), rng.randf_range(0.6, 1.1), rng.randf_range(2.0, 4.0)), Color(0.93, 0.85, 0.67), Netz.KIES, Netz.MATT, 9, 4, 0.0)
		else:
			Garten._gras(n.fuer_mittel(), p, rng)
	# Treibholz
	for i in 5:
		var p := _p(n, rng.randf_range(80.0, 95.0), rng.randf_range(-58.0, 58.0), 0.12)
		n.rolle(p, 0.2, 0.12, rng.randf_range(2.0, 4.4), Color(0.6, 0.54, 0.46), Netz.BRETTER, Netz.MATT, 6, Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.BACK, -PI * 0.5 - 0.05))
	var frei := []
	match zelle.x:
		-2:
			_lager(n, _p(n, 78.0, 6.0, 0.03), rng)
			frei = [[0.0, 12.0]]
		-1:
			Strand._turm(n, _p(n, 86.0, 0.0), 1)
			frei = [[-6.0, 6.0]]
		0:
			# Brocken vor dem Felsen, bis ins Wasser
			for i in 44:
				var s := rng.randf_range(-46.0, 46.0)
				Hang.fels(n, _p(n, rng.randf_range(58.0, 106.0 - absf(s) * 0.7), s, 0.15), rng.randf_range(0.8, 2.8), FELS, rng)
			frei = [[-50.0, 50.0]]
		1:
			Strand._volleyball(n, _p(n, 80.0, -8.0), rng)
			frei = [[-16.0, 0.0]]
		2:
			_steg(n, 10.0, 64.0, 128.0, 3.0, HOLZ)
			n.platz("handy", Vector3(126.0, 0.37, 10.6), 1.5)
			for q: float in [104.0, 114.0]:
				_ruderboot(n, Vector3(q, Plan.WASSER_Y, 13.4), PI * 0.5, Color.html(BUNT[int(q) % 5]))
			frei = [[4.0, 17.0]]
	_schirme(n, [76.0, 87.0], 17.0, BUNT, 0.15, 0.6, frei, rng)


## Lagerfeuer mit Baumstaemmen
static func _lager(n: RefCounted, p: Vector3, _rng: RandomNumberGenerator) -> void:
	Kram.feuertonne(n, p)
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		var q := p + Vector3(cos(a) * 3.0, 0, sin(a) * 3.0)
		q.y = p.y - cos(a) * 3.0 * NEIG
		n.kiste(q + Vector3(0, 0.2, 0), Vector3(0.45, 0.45, 2.0), Color(0.45, 0.36, 0.26), Netz.BRETTER, Netz.MATT, 0.1, -a)
		n.fest_duenn(q + Vector3(0, 0.2, 0), Vector3(0.45, 0.45, 2.0), -a)
		n.platz("feuer", p + Vector3(cos(a + 0.75) * 1.7, -cos(a + 0.75) * 1.7 * NEIG, sin(a + 0.75) * 1.7), atan2(-cos(a + 0.75), -sin(a + 0.75)))


static func _ruderboot(n: RefCounted, p: Vector3, dreh: float, f: Color) -> void:
	var alt := Kram.ein(n, Vector3(p.x, 0, p.z), dreh)
	Fluss._rumpf(n, 0, 0, 1.6, 4.4, Plan.WASSER_Y + 0.14, f)
	_k(n.fuer_mittel(), -0.7, 0.7, Plan.WASSER_Y + 0.3, Plan.WASSER_Y + 0.36, -0.3, 0.1, HOLZ, Netz.BRETTER)
	Kram.setze(n, alt)


static func _bad(n: RefCounted, zelle: Vector2i, rng: RandomNumberGenerator) -> void:
	if zelle.x == 5:
		# Ecke zum Oststrand: hier ist rechts alles Sand
		for i in 26:
			var s := rng.randf_range(-60.0, 34.0)
			Hang.fels(n, _p(n, rng.randf_range(94.0, 106.0), s, 0.1), rng.randf_range(0.7, 1.7), FELS, rng)
		for q: Array in [[20.0, 22.0], [36.0, 26.0], [50.0, 21.0], [64.0, 20.0], [76.0, 6.0], [80.0, -12.0], [74.0, -26.0]]:
			var p := _p(n, q[0], q[1], 0.03)
			Strand._schirm(n, p, Color.html(BUNT[int(q[0]) % 6]), rng)
			n.ding("ball", p + Vector3(-2.4, 0.3, 0.6), 0.0)
		return
	_weg_licht(n, rng, true)
	# Badehaeuschen in einer bunten Reihe
	for i in 13:
		var s := -40.0 + i * 3.1
		var f := Color.html(BUNT[i % 6])
		var y := -0.35
		_kf(n, 63.0, 65.2, y - 0.8, y + 2.3, s - 1.15, s + 1.15, f, Netz.BRETTER)
		for k: float in [-1.0, 1.0]:
			n.platte(Vector3(62.6 if k > 0.0 else 65.6, y + 2.25, s + k * 1.35), Vector3(65.6 if k > 0.0 else 62.6, y + 2.25, s + k * 1.35), Vector3(65.6 if k > 0.0 else 62.6, y + 3.2, s), Vector3(62.6 if k > 0.0 else 65.6, y + 3.2, s), WEISS, Netz.BRETTER)
		n.fest_dach([Vector3(62.7, y + 2.3, s - 1.3), Vector3(62.7, y + 2.3, s + 1.3), Vector3(65.5, y + 2.3, s - 1.3), Vector3(65.5, y + 2.3, s + 1.3), Vector3(62.7, y + 3.2, s), Vector3(65.5, y + 3.2, s)])
		n.platte(Vector3(65.22, y + 2.3, s + 1.15), Vector3(65.22, y + 2.3, s - 1.15), Vector3(65.22, y + 3.1, s), Vector3(65.22, y + 3.1, s), f, Netz.BRETTER)
		n.platte(Vector3(62.98, y + 2.3, s - 1.15), Vector3(62.98, y + 2.3, s + 1.15), Vector3(62.98, y + 3.1, s), Vector3(62.98, y + 3.1, s), f, Netz.BRETTER)
		_k(n, 65.18, 65.29, y + 0.05, y + 1.95, s - 0.5, s + 0.5, WEISS, Netz.BRETTER)
	Strand._bude(n, Vector3(62.4, -0.1, 14.0), "POMMES", Color.html("#d8433a"), PI)
	Strand._bude(n, Vector3(62.4, -0.1, 24.0), "EIS", Color.html("#e79ab0"), PI)
	Strand._turm(n, _p(n, 88.0, -20.0), 9)
	_schirme(n, [72.0, 80.0, 88.0], 8.0, BUNT, 0.45, 0.6, [[-27.0, -13.0]], rng)


# ---------------------------------------------------------------- Westen: Fischerdorf vor der Stadtmauer

static func _fischer(n: RefCounted, zelle: Vector2i, rng: RandomNumberGenerator) -> void:
	_weg_licht(n, rng, false, 40.0)
	var platz := zelle.y == 0
	var farben := ["#f0ece0", "#7fa6b4", "#e3c27a", "#c8745a", "#a9bfa0", "#dcd3c2", "#5f87a0"]
	# Haeuser in zwei Reihen, die Gasse dazwischen; vor dem Tor ein Platz
	var nr := absi(zelle.y) * 3 + (2 if zelle.y < 0 else 0)
	for reihe in 2:
		for i in 6:
			var s := -51.0 + i * 20.4 + (6.0 if reihe else 0.0)
			if s > 58.0 or platz and absf(s - 50.0) < 13.0 or absi(zelle.y) == 2 and (i + reihe) % 2 == 0:
				continue
			_haus(n, Vector3((15.0 if reihe else 39.0) + rng.randf_range(-2.2, 2.6), 0.02, s + rng.randf_range(-2.0, 2.0)), Color.html(farben[nr % 7]), nr, rng)
			nr += 1
	# Gasse aus Pflaster und Wege zum Strand
	for q: Array in [[25.0, 29.0, -62.0, 62.0], [29.0, 54.5, -42.6, -38.6], [29.0, 54.5, 18.6, 22.6]]:
		if platz and q[2] > 0.0:
			continue
		n.platte(Vector3(q[0], 0.05, q[3]), Vector3(q[1], 0.05, q[3]), Vector3(q[1], 0.05, q[2]), Vector3(q[0], 0.05, q[2]), Color(0.6, 0.56, 0.5), Netz.STEINE)
	if platz:
		n.platte(Vector3(0.0, 0.055, 59.0), Vector3(54.5, 0.055, 59.0), Vector3(54.5, 0.055, 41.0), Vector3(0.0, 0.055, 41.0), Color(0.64, 0.6, 0.54), Netz.STEINE)
		_dorfplatz(n, rng)
	# Gaerten, Netze, Kisten zwischen den Haeusern
	for i in 9:
		var s := rng.randf_range(-58.0, 34.0 if platz else 58.0)
		Baum.pflanze(n, Vector3(rng.randf_range(4.0, 8.0), 0.0, s), rng.randf_range(4.5, 7.0), rng)
		Garten._gras(n.fuer_mittel(), Vector3(rng.randf_range(47.0, 53.0), 0.0, s + 3.0), rng)
	for i in 4:
		Kai._netz(n, 51.0, -48.0 + i * 24.0 + (4.0 if i == 3 else 0.0), rng)
	for i in 5:
		n.ding("kiste", Vector3(53.0, 0.42, -56.0 + i * 24.0), rng.randf_range(-0.3, 0.3))
	for i in 5:
		# Beete, Waesche, Hecken zwischen den Haeusern
		var s := -61.0 + i * 20.4 + 20.4
		if platz and s > 34.0 or s > 52.0:
			continue
		match (i + absi(zelle.y)) % 3:
			0:
				_kf(n, 32.0, 36.0, -0.2, 0.22, s - 0.8, s + 0.8, HOLZ, Netz.BRETTER)
				_k(n, 32.15, 35.85, 0.1, 0.26, s - 0.65, s + 0.65, Color(0.33, 0.25, 0.18), Netz.KIES)
				for k in 6:
					n.fuer_mittel().kugel(Vector3(32.5 + k * 0.6, 0.4, s), Vector3(0.26, 0.26, 0.36), Color(0.32, 0.52, 0.22), Netz.GRAS, Netz.MATT, 6, 4)
			1: Kram.waesche(n, Vector3(35.0, 0.0, s), PI * 0.5, 5.0, rng)
			2: Baum.busch(n, Vector3(33.0, 0.0, s), 1.4, rng)
	# Boote auf dem Strand
	var bootsfarben := ["#2f6f86", "#a8402c", "#3c7a5a", "#d0a040", "#2c3f66"]
	for i in 8:
		var s := -54.0 + i * 15.0 + rng.randf_range(-2.0, 2.0)
		if platz and s > 40.0:
			continue
		var f := Color.html(bootsfarben[(i + nr) % 5])
		if i % 3 == 2:
			var p := _p(n, 72.0, s)
			n.kugel(p, Vector3(2.4, 0.85, 0.95), f, Netz.BRETTER, Netz.LACK, 10, 5, 0.0)
			n.fest_kiste(p + Vector3(0, 0.25, 0), Vector3(3.8, 0.95, 1.3))
		else:
			_strandboot(n, _p(n, rng.randf_range(80.0, 90.0), s), rng.randf_range(-0.25, 0.25), f)
	# Findlinge am Wasser
	for i in 22:
		Hang.fels(n, _p(n, rng.randf_range(93.0, 106.0), rng.randf_range(-60.0, 60.0), 0.1), rng.randf_range(0.5, 1.5), Color(0.5, 0.49, 0.46), rng)
	n.platz("rauchen", Vector3(57.0, 0.04, -20.0), PI * 0.5)
	n.platz("handy", Vector3(58.5, 0.04, 14.0), PI * 0.5)
	if zelle.y == 1:
		_werkstatt(n, rng)


## Kleines Fischerhaus, die Tuer zum Meer
static func _haus(n: RefCounted, p: Vector3, f: Color, nr: int, rng: RandomNumberGenerator) -> void:
	var alt := Kram.ein(n, p, PI * 0.5 + rng.randf_range(-0.09, 0.09))
	var b := 4.4 + (nr % 3) * 0.5
	var hoch := 2.9
	var stoff := Netz.BRETTER if nr % 2 else Netz.PUTZ
	var fenster := [[[0.1, 0.34], [0.66, 0.9]], [[0.35, 0.6]], [[0.2, 0.4], [0.6, 0.8]], [[0.35, 0.6]]]
	_kf(n, -b - 0.1, b + 0.1, -0.5, 0.14, -4.1, 4.1, BETON, Netz.STEINE)
	Villa.geschoss(n, -b, b, -4.0, 4.0, 0.14, hoch, f, fenster, rng, stoff, WEISS)
	var y := hoch + 0.14
	if nr % 3 == 0:
		Villa.geschoss(n, -b, b, -4.0, 4.0, y, hoch, f, fenster, rng, stoff, WEISS)
		y += hoch
	Villa.walm(n, -b, b, -4.0, 4.0, y, 2.5, [Color(0.55, 0.28, 0.2), Color(0.36, 0.38, 0.42), Color(0.46, 0.32, 0.24)][nr % 3], 0.55)
	# Tuer, Stufe, Bank
	var t := Color.html(["#2f5f7a", "#8a3a2c", "#3a6a4a"][nr % 3])
	_k(n, -0.5, 0.5, 0.14, 2.3, 4.0, 4.09, t, Netz.BRETTER)
	_k(n, -0.62, 0.62, 2.3, 2.44, 4.0, 4.14, WEISS, Netz.BRETTER)
	_kf(n, -0.8, 0.8, -0.2, 0.13, 4.1, 4.9, BETON, Netz.STEINE)
	_kf(n, b - 1.6, b - 0.9, y + 0.6, y + 3.1, -0.9, -0.2, Color(0.55, 0.34, 0.27), Netz.ZIEGEL)
	match nr % 4:
		0: Garten.sitz(n, Vector3(2.4, 0.02, 5.0), 0.0, 1.5, Color.html("#3f7f9a"))
		1:
			for i in 5:
				n.fuer_mittel().kugel(Vector3(-b + 0.6 + i * 0.42, 2.0 - absf(i - 2.0) * 0.07, 4.12), Vector3(0.18, 0.22, 0.18), Color.html(["#e8661e", "#e8e4da"][i % 2]), Netz.GLATT, Netz.LACK, 7, 4)
		2: Garten._kuebel(n, Vector3(1.6, 0.02, 4.7), 0.35, rng)
		3: n.platz("rauchen", Vector3(1.6, 0.04, 5.0), 0.2)
	Kram.setze(n, alt)


## Boot auf dem Sand, Bug zum Meer
static func _strandboot(n: RefCounted, p: Vector3, dreh: float, f: Color) -> void:
	var o := Netz.new()
	o.klein = Netz.new()
	Fluss._rumpf(o, 0, 0, 2.1, 6.4, Plan.WASSER_Y + 0.55, f)
	_k(o, -0.85, 0.85, Plan.WASSER_Y + 0.7, Plan.WASSER_Y + 0.78, -0.6, -0.2, HOLZ, Netz.BRETTER)
	_k(o, -0.8, 0.8, Plan.WASSER_Y + 0.7, Plan.WASSER_Y + 0.78, 1.2, 1.6, HOLZ, Netz.BRETTER)
	var T: Transform3D = n.basis
	var t := T * Transform3D(Basis(Vector3.BACK, -atan(NEIG)) * Basis(Vector3.UP, -PI * 0.5 + dreh), p) * Transform3D(Basis(Vector3.BACK, 0.09), Vector3(0, -Plan.WASSER_Y + 0.1, 0))
	Kram.setze(n, Transform3D())
	Hang.schief(n, o, t)
	Kram.setze(n, T)


## Vor dem Stadttor: Fischstaende, Kneipe, Steg mit Kuttern und das kleine Leuchtfeuer
static func _dorfplatz(n: RefCounted, rng: RandomNumberGenerator) -> void:
	for i in 3:
		var alt := Kram.ein(n, Vector3(12.0 + i * 9.0, 0.0, 57.0), PI)
		Kai._fischstand(n, Color.html(BUNT[[0, 2, 4][i]]), rng)
		Kram.setze(n, alt)
	var alt := Kram.ein(n, Vector3(46.0, 0.0, 38.0), 0.0)
	Kai._haeuschen(n, 0.0, 0.0, 12.0, 6.0, Color("#3d6f82"), "ZUR FLUNDER")
	Kram.setze(n, alt)
	for i in 3:
		Kai._tisch(n, 40.0 + i * 3.6, 45.0, rng)
		n.platz("trinken", Vector3(40.9 + i * 3.6, 0.07, 45.6), -1.0 + i)
	for i in 4:
		Kai._baumtrog(n, 8.0 + i * 13.0, 42.6 if i < 2 else 58.4, rng)
	# Steg mit Kuttern
	_steg(n, 50.0, 63.0, 142.0, 4.0, HOLZ)
	var T: Transform3D = n.basis
	var namen := ["SEEROSE", "HANNE", "MÖWE 3"]
	for i in 3:
		Kram.setze(n, T * Transform3D(Basis(Vector3.UP, PI * 0.5 if i % 2 else -PI * 0.5), Vector3(116.0 + (i / 2) * 18.0, 0, 50.0 + (5.6 if i % 2 else -5.6))))
		Schiffe.kutter(n, Color.html(["#2f6f86", "#a8402c", "#3c7a5a"][i]), namen[i])
	# Leuchtfeuer auf einem Steinsockel am Ende
	Kram.setze(n, T)
	Schiffe.rund(n, Vector3(147.5, Plan.GRUND - 0.5, 50.0), 7.5, 5.6, 7.0, Color(0.5, 0.49, 0.46), Netz.STEINE, 14)
	Schiffe.rund(n, Vector3(148.4, 0.6, 50.0), 1.7, 1.2, 7.6, WEISS, Netz.PUTZ, 14)
	Schiffe.rund(n, Vector3(148.4, 5.2, 50.0), 1.5, 1.4, 1.3, Color("#b3362a"), Netz.PUTZ, 14)
	Schiffe.rund(n, Vector3(148.4, 8.2, 50.0), 1.6, 1.8, 0.35, WEISS, Netz.BETON, 14)
	n.rolle(Vector3(148.4, 8.5, 50.0), 0.65, 0.65, 1.4, Color(1.0, 0.86, 0.5), Netz.GLATT, Netz.LEUCHT, 10)
	Schiffe.rund(n, Vector3(148.4, 9.9, 50.0), 1.1, 0.2, 0.8, Color("#b3362a"), Netz.GLATT, 12)
	n.platz("handy", Vector3(146.0, 0.62, 47.6), 1.8)


## Bootswerft im Kleinen: ein Kutter auf Boecken, Bretterstapel
static func _werkstatt(n: RefCounted, rng: RandomNumberGenerator) -> void:
	var alt := Kram.ein(n, Vector3(74.0, 0.0, -30.0), 0.0)
	Kai._haeuschen(n, 0.0, 9.0, 9.0, 6.0, Color("#6d4a38"), "BOOTSBAU")
	_kf(n, -5.2, 5.2, -2.5, 0.0, 5.0, 13.0, BETON, Netz.STEINE)
	Kram.setze(n, alt)
	for i in 4:
		_k(n, 66.0, 69.4, -0.9 + i * 0.18, -0.75 + i * 0.18, -27.0 + i * 0.1, -25.2, HOLZ.lightened(rng.randf() * 0.15), Netz.BRETTER)
	n.fest_kiste(Vector3(67.7, -0.7, -26.0), Vector3(3.4, 0.9, 1.8))


# ---------------------------------------------------------------- hinter dem Koloss: Betonkueste

static func _beton(n: RefCounted, zelle: Vector2i, rng: RandomNumberGenerator) -> void:
	# Weg: Laternen (viele kaputt), Muell
	for i in 5:
		Kram.laterne(n, Vector3(54.0, 0.0, -50.0 + i * 25.0), PI * 0.5, i % 3 != 0)
		Kram.streu(n, Vector3(58.0, 0.05, -44.0 + i * 25.0), 2.0, 9, rng, 6.0)
	for s: float in [-30.0, 26.0]:
		Kram.bank(n, Vector3(55.8, 0.03, s), PI * 0.5, rng.randf() < 0.4)
	# niedrige Ufermauer mit Bildern, dahinter der Strand
	var s := _anfang(zelle)
	while s < 61.0:
		if absf(s - 6.0) > 8.0 and rng.randf() < 0.86:
			_kf(n, 60.0, 60.7, -0.8, 0.95, s, s + 7.6, BETON.darkened(rng.randf() * 0.14), Netz.BETON)
			if rng.randf() < 0.5:
				var alt := Kram.ein(n, Vector3(60.72, -0.35, s + 3.8), PI * 0.5)
				Kram.bild(n, 0.0, 0.3, 0.9, rng)
				Kram.setze(n, alt)
		s += 7.8
	# Wellenbrecher: Tetrapoden in zwei Reihen, Buhnen aus Beton
	for i in range(-6 if _anfang(zelle) < -70.0 else 0, 34):
		Schrott._tetrapod(n, _p(n, 92.0 + (absi(i) % 2) * 2.6 + rng.randf_range(-0.6, 0.6), -61.0 + i * 3.6 + rng.randf_range(-0.6, 0.6), 0.7), rng)
	for t: float in [-46.0, 42.0]:
		for i in 9:
			var d := 74.0 + i * 5.4
			Hang.brocken(n, _p(n, d, t, 0.2), Vector3(5.2, 2.6, 2.6), Basis(Vector3.BACK, -atan(NEIG) + rng.randf_range(-0.05, 0.05)) * Basis(Vector3.RIGHT, rng.randf_range(-0.07, 0.07)), BETON.darkened(rng.randf() * 0.15))
	# Abflussrohr vom Heizwerk
	if zelle.x == -5:
		for i in 6:
			var a := _p(n, 48.0 + i * 7.0, 14.0, 0.9)
			n.rolle(a, 0.85, 0.85, 7.05, Kram.ROST.darkened(0.1 * (i % 2)), Netz.BLECH, Netz.MATT, 12, Basis(Vector3.BACK, -PI * 0.5 - (atan(NEIG) if i > 1 else 0.0)))
			if i % 2:
				_kf(n, a.x - 0.4, a.x + 0.4, a.y - 2.2, a.y - 0.5, 12.9, 15.1, BETON.darkened(0.2), Netz.BETON)
		n.fest_dach(_rohrkoerper(n, 14.0))
	# Gezeitenbecken: ein altes Schwimmbad im Meer, oder Truemmer
	if zelle == Vector2i(-4, 5):
		_becken(n, rng)
	elif zelle == Vector2i(-5, 3):
		_betonturm(n, _p(n, 76.0, -14.0), rng)
	if zelle == Vector2i(-5, 3):
		# Stuetzmauer am Ende der Gasse zwischen Stadtmauer und Koloss: sonst sieht man dort unter den Hang
		for i in 8:
			var t := 18.0 + i * 3.0
			_kf(n, -0.25, 0.35, -1.2, _p(n, 0.5, t).y + 0.45, t, t + 3.02, BETON.darkened(rng.randf() * 0.1), Netz.BETON)
	for i in 14:
		Hang.brocken(n, _p(n, rng.randf_range(64.0, 88.0), rng.randf_range(-38.0, 36.0), 0.1), Vector3(rng.randf_range(0.8, 2.6), rng.randf_range(0.4, 0.9), rng.randf_range(0.8, 2.0)), Basis(Vector3.UP, rng.randf() * 3.0) * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3)), BETON.darkened(rng.randf() * 0.2))
	var f := _p(n, 70.0, 30.0, 0.03)
	Kram.feuertonne(n, f)
	n.platz("feuer", f + Vector3(-1.5, 0.15, 0.2), PI * 0.5)
	n.platz("feuer", f + Vector3(0.3, 0.0, 1.5), PI)
	n.platz("hocken", Vector3(59.2, 0.04, -12.0), PI * 0.5)
	n.platz("rauchen", Vector3(58.6, 0.04, 4.0), PI * 0.5)
	n.platz("trinken", Vector3(56.8, 0.04, 28.0), PI * 0.5)
	Kram.einkaufswagen(n, _p(n, 74.0, -26.0, 0.03), 0.6, true, rng)
	Kram.saecke(n, Vector3(54.6, 0.03, 12.0), 7, rng)


static func _rohrkoerper(n: RefCounted, s: float) -> Array:
	var e := []
	for d: float in [62.0, 90.0]:
		var p := _p(n, d, s, 0.9)
		for y: float in [-0.75, 0.75]:
			for z: float in [-0.7, 0.7]:
				e.append(Vector3(d, p.y + y, s + z))
	return e


## Altes Meerwasserbecken aus Beton, halb verfallen
static func _becken(n: RefCounted, rng: RandomNumberGenerator) -> void:
	var o := -2.6
	for q: Array in [[86.0, 88.0, -16.0, 24.0], [120.0, 122.0, -16.0, 24.0], [88.0, 120.0, -18.0, -16.0], [88.0, 120.0, 24.0, 26.0]]:
		_kf(n, q[0], q[1], Plan.GRUND - 0.6, o + rng.randf_range(0.0, 0.05), q[2], q[3], BETON.lightened(0.08), Netz.BETON)
		_k(n, q[0] - 0.03, q[1] + 0.03, Plan.GRUND, Plan.WASSER_Y + 0.6, q[2] - 0.03, q[3] + 0.03, Color(0.24, 0.29, 0.2), Netz.STEINE)
	# Sprungturm
	for z: float in [2.0, 6.0]:
		_kf(n, 114.0, 114.8, Plan.GRUND, 2.4, z - 0.3, z + 0.3, BETON, Netz.BETON)
		_kf(n, 118.6, 119.4, Plan.GRUND, 2.4, z - 0.3, z + 0.3, BETON, Netz.BETON)
	_kf(n, 108.0, 120.0, 2.4, 2.75, 1.6, 6.4, BETON.lightened(0.05), Netz.BETON)
	_kf(n, 113.0, 120.0, -0.4, -0.1, 2.31, 5.69, BETON.lightened(0.05), Netz.BETON)
	var alt := Kram.ein(n, Vector3(87.0, o, 4.0), -PI * 0.5)
	Kram.setze(n, alt)


## Gekippter Beobachtungsbunker
static func _betonturm(n: RefCounted, p: Vector3, rng: RandomNumberGenerator) -> void:
	var b := Basis(Vector3.BACK, -0.13) * Basis(Vector3.RIGHT, 0.08)
	Hang.brocken(n, p + Vector3(0, 1.4, 0), Vector3(8.0, 5.0, 10.0), b, BETON.darkened(0.06))
	Hang.brocken(n, p + b * Vector3(0.2, 4.6, 0.4), Vector3(9.2, 0.9, 11.2), b, BETON)
	n.kiste(p + b * Vector3(4.0, 2.6, 0.0), Vector3(0.14, 0.7, 7.0), Color(0.05, 0.05, 0.05), Netz.GLATT, Netz.MATT, 0.0, 0.0, false, b)
	var T: Transform3D = n.basis
	Kram.setze(n, T * Transform3D(b * Basis(Vector3.UP, -PI * 0.5), p + b * Vector3(-4.04, -0.4, 0.0)))
	Kram.bild(n, 0.0, 1.0, 2.0, rng)
	Kram.setze(n, T)


## Suedwestecke: gesprengter Kuestenbunker
static func _ruine(n: RefCounted, rng: RandomNumberGenerator) -> void:
	_betonturm(n, _p(n, 72.0, 4.0), rng)
	for i in 34:
		var a := rng.randf_range(-0.7, 0.7)
		var d := rng.randf_range(62.0, 92.0)
		var w := Vector3(cos(a) * d, 0, sin(a) * d)
		if absf(w.z - 4.0) < 9.0 and w.x < 82.0:
			continue
		Hang.brocken(n, _p(n, w.x, w.z, 0.1), Vector3(rng.randf_range(1.0, 4.4), rng.randf_range(0.5, 1.3), rng.randf_range(1.0, 3.2)), Basis(Vector3.UP, rng.randf() * 3.0) * Basis(Vector3.RIGHT, rng.randf_range(-0.4, 0.4)), BETON.darkened(rng.randf() * 0.2))
	for i in 40:
		var a := -0.74 + i * 0.038
		var d := 94.0 + (i % 2) * 2.6
		Schrott._tetrapod(n, _p(n, cos(a) * d, sin(a) * d, 0.7), rng)
	for i in 12:
		var a := rng.randf_range(-0.6, 0.6)
		var d := rng.randf_range(10.0, 50.0)
		Baum.busch(n, _p(n, cos(a) * d, sin(a) * d, -0.2), rng.randf_range(0.5, 1.0), rng)


# ---------------------------------------------------------------- hinter der Siedlung: Schrottstrand

static func _schrott(n: RefCounted, zelle: Vector2i, rng: RandomNumberGenerator) -> void:
	if zelle.x == 5:
		for i in 30:
			var p := _p(n, rng.randf_range(66.0, 100.0), rng.randf_range(-34.0, 58.0), 0.6)
			if i % 3:
				Hang.fels(n, p - Vector3(0, 0.5, 0), rng.randf_range(0.6, 1.5), BETON, rng)
			else:
				Schrott._tetrapod(n, p, rng)
		Kram.feuertonne(n, _p(n, 30.0, -26.0, 0.03))
		n.platz("feuer", _p(n, 31.4, -26.0, 0.03), -PI * 0.5)
		return
	for i in 4:
		Kram.laterne(n, Vector3(54.2, 0.0, -46.0 + i * 31.0), PI * 0.5, i % 2 == 0)
	var frei := []
	match zelle.x:
		-2:
			_bolzplatz(n, rng)
			frei = [[-34.0, 26.0]]
		-1:
			_wrack(n, _p(n, 92.0, -20.0), 0, rng)
			_wrack(n, _p(n, 84.0, 34.0), 1, rng)
		0:
			_steg(n, 0.0, 64.0, 108.0, 2.6, Color(0.42, 0.34, 0.26), true)
			_wrack(n, _p(n, 90.0, -28.0), 2, rng)
			n.platz("gebeugt", Vector3(104.0, 0.37, 0.4), 1.4)
			frei = [[-5.0, 5.0]]
		1:
			for i in 3:
				var art: String = ["kombi", "limousine", "pickup"][i] if i < 2 else "kombi"
				Kram.auto(n, _p(n, 74.0 + i * 3.0, -30.0 + i * 9.0, 0.02), 0.5 + i * 1.3, art, Color.html(Schrott.ROT[i + 1]), false)
			_wrack(n, _p(n, 90.0, 36.0), 3, rng)
			frei = [[-40.0, -6.0]]
		4:
			_wrack(n, _p(n, 88.0, 10.0), 1, rng)
	# Huetten am Weg
	var s := -52.0
	var i := absi(zelle.x) * 3 + (1 if zelle.x < 0 else 0)
	while s < 56.0:
		if not frei.any(func(q: Array) -> bool: return s > q[0] - 5.0 and s < q[1] + 5.0):
			_huette(n, _p(n, 66.5, s, 0.0), i, rng)
		s += 17.0 + rng.randf_range(0.0, 5.0)
		i += 1
	for k in 6:
		Kram.streu(n, _p(n, rng.randf_range(74.0, 90.0), -50.0 + k * 20.0, 0.05), 3.0, 9, rng, 6.0)
		Hang.fels(n, _p(n, rng.randf_range(88.0, 104.0), rng.randf_range(-58.0, 58.0), 0.1), rng.randf_range(0.6, 1.5), BETON, rng)
	for k in 5:
		Schrott._tetrapod(n, _p(n, rng.randf_range(92.0, 104.0), rng.randf_range(-58.0, 58.0), 0.7), rng)


## Huette aus Blech und Brettern, auf einem Podest, die Tuer zum Weg
static func _huette(n: RefCounted, p: Vector3, i: int, rng: RandomNumberGenerator) -> void:
	var y := 0.06
	_kf(n, p.x - 3.6, p.x + 2.2, y - 2.0, y, p.z - 3.4, p.z + 3.4, Color(0.42, 0.36, 0.28), Netz.BRETTER)
	var alt := Kram.ein(n, Vector3(p.x, y, p.z), 0.0)
	var f := Color.html(Schrott.ROT[i % 6])
	_k(n, -1.9, 1.9, 0.0, 2.5, -2.8, 2.8, f, Netz.BLECH)
	n.fest_kiste(Vector3(0, 1.25, 0), Vector3(3.8, 2.5, 5.6))
	for k in 5:
		_k(n, -1.98, -1.9, 0.02, 2.4 - rng.randf() * 0.4, -2.6 + k * 1.05, -1.8 + k * 1.05, Color.html(Schrott.ROT[(i + k) % 6]).lerp(Color(0.45, 0.38, 0.3), 0.5), Netz.BRETTER)
	_k(n, -2.06, -1.98, 0.0, 2.0, 0.5, 1.4, Color(0.2, 0.17, 0.15), Netz.BRETTER)
	_k(n, -2.05, -1.98, 1.1, 1.8, -1.9, -0.9, Color(1.0, 0.75, 0.4) if i % 2 else Color(0.12, 0.13, 0.14), Netz.GLATT, Netz.LEUCHT if i % 2 else Netz.METALL)
	# schiefes Dach
	n.kiste(Vector3(-0.2, 2.62, 0), Vector3(5.0, 0.08, 6.4), Color(0.5, 0.45, 0.4), Netz.BLECH, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.BACK, 0.06))
	n.fest_schraeg(Vector3(-0.2, 2.6, 0), Vector3(5.0, 0.12, 6.4), Basis(Vector3.BACK, 0.06))
	Kram.reifen(n, Vector3(0.6, 2.68, -1.2), 1)
	var w := Kram.ein(n, Vector3(1.92, 0, 0), PI * 0.5)
	Kram.bild(n, 0.0, 0.7, 1.2, rng)
	Kram.setze(n, w)
	Kram.setze(n, alt)
	match i % 4:
		0:
			Kram.feuertonne(n, Vector3(57.6, 0.03, p.z + 5.4))
			n.platz("feuer", Vector3(57.6, 0.04, p.z + 3.9), 0.0)
			n.platz("feuer", Vector3(56.1, 0.04, p.z + 5.4), PI * 0.5)
		1:
			Kram.waesche(n, Vector3(p.x - 2.6, y, p.z + 6.4), 0.0, 5.0, rng)
			n.platz("hocken", Vector3(p.x - 2.9, y + 0.01, p.z - 1.6), -PI * 0.5)
		2:
			Kram.sperrmuell(n, Vector3(56.8, 0.03, p.z + 5.8), 0.0, rng)
			n.platz("rauchen", Vector3(p.x - 2.8, y + 0.01, p.z + 2.0), -PI * 0.5)
		3:
			Kram.sofa(n, Vector3(57.0, 0.03, p.z + 4.8), PI * 0.5, rng)
			n.platz("trinken", Vector3(p.x - 2.8, y + 0.01, p.z + 2.0), -1.2)


## Gestrandeter Kutter, schief und verrostet
static func _wrack(n: RefCounted, p: Vector3, nr: int, _rng: RandomNumberGenerator) -> void:
	var o := Netz.new()
	o.klein = Netz.new()
	Schiffe.kutter(o, Color.html(["#5a7a86", "#8a4a34", "#6a6a5a", "#7a6a8a"][nr]), "")
	var T: Transform3D = n.basis
	var t := T * Transform3D(Basis(Vector3.UP, 0.7 + nr * 1.7) * Basis(Vector3.BACK, 0.3 if nr % 2 else -0.26), p + Vector3(0, 5.0, 0))
	Kram.setze(n, Transform3D())
	Hang.schief(n, o, t, func(c: Color, _s: int) -> Color:
		var neu := c.lerp(Color(0.42, 0.33, 0.26), 0.5)
		neu.a = c.a
		return neu)
	Kram.setze(n, T)


## Fussballfeld im Sand: Tore aus Latten, Linien aus Tau
static func _bolzplatz(n: RefCounted, _rng: RandomNumberGenerator) -> void:
	for s: float in [-32.0, 24.0]:
		var hin := signf(s + 4.0)
		for d: float in [70.6, 77.4]:
			var g := _p(n, d, s).y
			_k(n, d - 0.07, d + 0.07, g - 0.5, 1.4, s - 0.07, s + 0.07, HOLZ, Netz.BRETTER)
			n.fest_duenn(Vector3(d, (g + 1.4) * 0.5, s), Vector3(0.16, 1.4 - g, 0.16))
			n.schlauch([Vector3(d, 1.35, s), Vector3(d, g, s + hin * 1.8)], 0.04, HOLZ)
		_k(n, 70.5, 77.5, 1.3, 1.44, s - 0.07, s + 0.07, HOLZ, Netz.BRETTER)
		for i in 15:
			var d := 70.6 + i * 0.486
			n.fuer_klein().schlauch([Vector3(d, 1.35, s), Vector3(d, _p(n, d, s).y + 0.1, s + hin * 1.7)], 0.012, WEISS, Netz.MATT, 3)
	for d: float in [64.0, 84.0]:
		n.schlauch([_p(n, d, -32.0, 0.05), _p(n, d, 24.0, 0.05)], 0.05, Color(0.8, 0.76, 0.66), Netz.MATT, 4)
	for s: float in [-32.0, -4.0, 24.0]:
		n.schlauch([_p(n, 64.0, s, 0.05), _p(n, 84.0, s, 0.05)], 0.05, Color(0.8, 0.76, 0.66), Netz.MATT, 4)
	n.ding("ball", _p(n, 74.0, -4.0, 0.3), 0.0)
	n.ding("ball", _p(n, 72.0, 12.0, 0.3), 0.0)
	Kram.bank(n, Vector3(56.0, 0.03, -14.0), PI * 0.5, false)
	Kram.bank(n, Vector3(56.0, 0.03, 6.0), PI * 0.5, false)


# ---------------------------------------------------------------- Muendung des Flusses

static func _muendung(n: RefCounted, zelle: Vector2i, rng: RandomNumberGenerator) -> void:
	var nord := zelle.y < 0
	var fx := Plan.fluss_x()
	var z0 := -694.0 if nord else 570.0
	var z1 := -570.0 if nord else 694.0
	Fluss._setze(n, Transform3D(Basis(), Vector3(fx, 0, 0)))
	Fluss._mauern(n, z0, z1)
	Kram.setze(n, Transform3D())
	var stein := Color(0.6, 0.55, 0.47) if nord else BETON.darkened(0.08)
	var aussen := z0 if nord else z1
	var innen := z1 if nord else z0
	var a := minf(aussen, innen + (58.0 if not nord else -58.0))
	var b := maxf(aussen, innen + (58.0 if not nord else -58.0))
	for q: Array in [[325.0, 329.93], [390.07, 395.0]]:
		_kf(n, q[0], q[1], Plan.GRUND - 0.6, 0.3, a, b, stein.lightened(0.08), Netz.STEINE)
		# Rampe vom Weg auf die Mole
		var za := innen + (54.5 if not nord else -54.5)
		var zb := innen + (58.0 if not nord else -58.0)
		var e := [Vector3(q[0], 0.03, za), Vector3(q[1], 0.03, za), Vector3(q[1], 0.3, zb), Vector3(q[0], 0.3, zb)]
		if nord:
			n.platte(e[0], e[1], e[2], e[3], stein, Netz.STEINE)
		else:
			n.platte(e[3], e[2], e[1], e[0], stein, Netz.STEINE)
		Hang.koerper(n, e, 1.0)
		# Feuer am Molenkopf, Felsen aussen
		var m := (float(q[0]) + float(q[1])) * 0.5
		var k := aussen + (3.0 if nord else -3.0)
		var licht := Color(0.4, 1.0, 0.5) if q[0] < 350.0 else Color(1.0, 0.3, 0.2)
		n.rolle(Vector3(m, 0.3, k), 0.6, 0.4, 5.0, licht.lerp(Color(0.3, 0.3, 0.3), 0.45), Netz.GLATT, Netz.LACK, 10)
		n.kugel(Vector3(m, 5.6, k), Vector3(0.4, 0.45, 0.4), licht, Netz.GLATT, Netz.LEUCHT, 8, 5)
		n.fest_duenn(Vector3(m, 2.8, k), Vector3(1.0, 5.0, 1.0))
		for i in 26:
			var z := lerpf(innen + (64.0 if not nord else -64.0), aussen, i / 25.0)
			var x: float = q[0] - rng.randf_range(0.2, 2.2) if q[0] < 350.0 else q[1] + rng.randf_range(0.2, 2.2)
			var p := Vector3(x, maxf(Plan.hang_roh(x, z) + 0.5, -4.7), z)
			if nord or i % 3:
				Hang.fels(n, p, rng.randf_range(0.8, 1.7), stein, rng)
			else:
				Schrott._tetrapod(n, p, rng)
	# Ende des unteren Kais und der Mauer davor
	_kf(n, 330.0, 338.1, Plan.GRUND - 0.5, Plan.KAI_Y + 0.12, aussen - 0.4, aussen + 0.4, stein, Netz.STEINE)
	_bruecke(n, innen + (57.0 if not nord else -57.0), nord, rng)


## Steg fuer Fussgaenger ueber die Muendung: im Norden ein weisser Bogen, im Sueden rostiges Fachwerk
static func _bruecke(n: RefCounted, z: float, nord: bool, _rng: RandomNumberGenerator) -> void:
	var x0 := 322.0
	var x1 := 398.0
	var hoch := func(x: float) -> float:
		var u := (x - 360.0) / 38.0
		return 0.05 + 3.0 * (1.0 - u * u) if nord else 0.05 + 2.4 * minf((1.0 - absf(u)) / 0.35, 1.0)
	var f := WEISS if nord else Kram.ROST
	var belag := HOLZ.lightened(0.12) if nord else BETON.darkened(0.1)
	var zahl := 20
	for i in zahl:
		var a := lerpf(x0, x1, float(i) / zahl)
		var b := lerpf(x0, x1, float(i + 1) / zahl)
		var ya: float = hoch.call(a)
		var yb: float = hoch.call(b)
		n.platte(Vector3(a, ya, z + 1.6), Vector3(b, yb, z + 1.6), Vector3(b, yb, z - 1.6), Vector3(a, ya, z - 1.6), belag, Netz.DIELEN if nord else Netz.BETON)
		n.platte(Vector3(a, ya - 0.5, z - 1.6), Vector3(b, yb - 0.5, z - 1.6), Vector3(b, yb - 0.5, z + 1.6), Vector3(a, ya - 0.5, z + 1.6), f.darkened(0.3), Netz.BLECH)
		var e := []
		for y: float in [0.0, -0.45]:
			for s: float in [-1.7, 1.7]:
				e += [Vector3(a, ya + y, z + s), Vector3(b, yb + y, z + s)]
		n.fest_dach(e)
		for s: float in [-1.66, 1.66]:
			n.schlauch([Vector3(a, ya - 0.25, z + s), Vector3(b, yb - 0.25, z + s)], 0.24, f, Netz.MATT, 5)
			n.schlauch([Vector3(a, ya + 1.05, z + s), Vector3(b, yb + 1.05, z + s)], 0.06, f, Netz.MATT, 5)
			n.schlauch([Vector3(a, ya - 0.1, z + s), Vector3(a, ya + 1.05, z + s)], 0.05, f, Netz.MATT, 4)
			if not nord:
				n.schlauch([Vector3(a, ya, z + s), Vector3(b, yb + 1.05, z + s)], 0.05, f, Netz.MATT, 4)
			else:
				for y: float in [0.35, 0.7]:
					n.fuer_mittel().schlauch([Vector3(a, ya + y, z + s), Vector3(b, yb + y, z + s)], 0.02, f, Netz.METALL, 3)
			var g := []
			for y: float in [-0.1, 1.05]:
				for q: float in [-0.05, 0.05]:
					g += [Vector3(a, ya + y, z + s + q), Vector3(b, yb + y, z + s + q)]
			n.fest_dach(g)
	for x: float in [346.0, 374.0]:
		_kf(n, x - 0.6, x + 0.6, Plan.GRUND - 0.4, hoch.call(x) - 0.45, z - 1.5, z + 1.5, (WEISS if nord else BETON).darkened(0.1), Netz.BETON)


static func _muendung_ufer(n: RefCounted, zelle: Vector2i, _g: String, rng: RandomNumberGenerator) -> void:
	var nord := zelle.y < 0
	for i in 40:
		var s := rng.randf_range(16.0, 60.0) * (1.0 if i % 2 else -1.0)
		var d := rng.randf_range(3.0, 52.0)
		var p := _p(n, d, s, -0.2)
		var x: float = (n.basis * p).x
		if x > 308.0 and x < 412.0:
			continue
		if i % 5 == 0 and nord:
			Baum.pflanze(n, p, rng.randf_range(6.0, 9.0), rng)
		elif i % 5 == 1:
			Hang.fels(n, p, rng.randf_range(0.7, 1.6), FELS if nord else BETON, rng)
		else:
			Baum.busch(n, p, rng.randf_range(0.6, 1.2), rng)
	n.platz("handy" if nord else "hocken", Vector3(59.0, 0.04, 40.0), PI * 0.5)
	n.platz("sonnen" if nord else "trinken", _p(n, 72.0, -48.0, 0.06), PI * 0.5)
