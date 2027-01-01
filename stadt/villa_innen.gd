extends RefCounted
## Innenraeume im Reichenviertel: sieben begehbare Villen, je ein fertiger Baustein (gebacken/innen.bin, stadt/innen.gd alle()).
## kern/haeuser.gd stellt sie auf, wenn ich nah bin. Koordinaten wie in villa.gd: Ursprung = Mitte des Hauses am Boden,
## +z = Aussicht (Pool), -z = Vorfahrt. Gespiegelte Haeuser (s = -1) nehmen denselben Baustein, an x gespiegelt.
## PLAN sagt, wo Waende, Fenster und Tueren sind: villa.gd baut danach die hohle Huelle, _huelle() die Waende von innen.

const Netz := preload("res://bau/netz.gd")
const Kram := preload("res://stadt/siedlung_kram.gd")
const Innen := preload("res://stadt/innen.gd")

const DICK := 0.3             # Dicke der Aussenwaende
const FENSTER := 0
const SCHIEBE := 1            # Glastuer, gleitet zur Seite
const TUER := 2               # Haustuer aus Holz
const BLIND := 3              # Fenster nur von aussen, innen ist Wand

## etagen: Kiste x0..x1, z0..z1 ab Hoehe y, boden = Fussboden ueber y, hoch = Hoehe der Aussenwand, decke = Decke ueber y.
## wand = [vorn, rechts, hinten, links], je Oeffnung [von, bis, Art, unten, oben] laengs x oder z (unten/oben ab y).
## loch = Treppe und Luftraum in diesem Boden (Rect2 x, z). bogen = Fenster zeichnet villa.gd selbst.
const PLAN := {
	"kubus": {"etagen": [
		{"x0": -13.0, "x1": 8.0, "z0": -5.5, "z1": 5.0, "y": 0.0, "boden": 0.12, "hoch": 3.5, "decke": 3.45, "loch": [], "wand": [
			[[-11.9, -3.0, 0, 0.1, 3.2], [-3.0, -1.3, 1, 0.1, 3.2], [-1.3, 7.0, 0, 0.1, 3.2]],
			[[-4.2, 3.7, 3, 0.1, 3.2]],
			[[-5.0, -2.5, 0, 0.1, 3.2], [-0.85, 0.85, 2, 0.1, 3.0]],
			[[-4.2, 3.7, 0, 0.1, 3.2]]]},
		{"x0": -4.0, "x1": 14.0, "z0": -4.0, "z1": 8.5, "y": 3.86, "boden": 0.1, "hoch": 3.3, "decke": 3.25, "loch": [Rect2(3.3, -3.7, 4.4, 1.4)], "wand": [
			[[-3.3, 7.7, 0, 0.1, 3.0], [8.3, 13.3, 0, 0.1, 3.0]],
			[[-3.2, -0.8, 0, 0.1, 3.0], [0.2, 4.1, 0, 0.1, 3.0]],
			[[3.5, 5.2, 0, 0.1, 3.0], [9.8, 12.2, 0, 0.1, 3.0]],
			[[-3.2, 0.6, 0, 0.1, 3.0], [0.6, 2.3, 1, 0.1, 3.0], [2.3, 4.1, 0, 0.1, 3.0]]]}]},
	"pavillon": {"etagen": [
		{"x0": -14.0, "x1": 14.0, "z0": -5.0, "z1": 5.0, "y": 0.0, "boden": 0.12, "hoch": 3.5, "decke": 3.45, "loch": [], "wand": [
			[[-13.4, 1.0, 0, 0.1, 3.2], [1.0, 2.8, 1, 0.1, 3.2], [2.8, 13.4, 0, 0.1, 3.2]],
			[[-4.4, 4.4, 0, 0.1, 3.2]],
			[[-12.3, -9.2, 0, 0.1, 3.2], [-8.9, -3.4, 3, 0.1, 3.2], [-2.45, -0.75, 2, 0.1, 3.0], [2.4, 3.4, 0, 0.1, 3.2], [6.6, 12.3, 0, 0.1, 3.2]],
			[[-4.4, 4.4, 3, 0.1, 3.2]]]},
		{"x0": -11.0, "x1": -1.0, "z0": -4.2, "z1": 3.4, "y": 3.9, "boden": 0.12, "hoch": 3.1, "decke": 3.05, "loch": [Rect2(-8.9, -3.9, 4.5, 1.35)], "wand": [
			[[-10.5, -6.6, 0, 0.1, 2.8], [-6.6, -4.9, 1, 0.1, 2.8], [-4.9, -1.5, 0, 0.1, 2.8]],
			[[-3.8, 0.4, 3, 0.1, 2.8]],
			[[-5.5, -3.0, 0, 0.1, 2.8]],
			[[-3.8, 0.4, 0, 0.1, 2.8]]]}]},
	"spanisch": {"bogen": true, "etagen": [
		{"x0": -8.0, "x1": 8.0, "z0": -5.5, "z1": 4.5, "y": 0.0, "boden": 0.12, "hoch": 3.5, "decke": 3.4, "loch": [], "wand": [
			[[-7.0, -5.6, 0, 0.3, 2.62], [-3.85, -2.45, 0, 0.3, 2.62], [-0.85, 0.85, 1, 0.1, 2.8], [2.45, 3.85, 0, 0.3, 2.62], [5.6, 7.0, 0, 0.3, 2.62]],
			[],
			[[-7.0, -5.6, 3, 1.0, 2.72], [-3.85, -2.45, 3, 1.0, 2.72], [-0.85, 0.85, 2, 0.1, 3.0], [2.45, 3.85, 0, 1.0, 2.72], [5.6, 7.0, 0, 1.0, 2.72]],
			[]]},
		{"x0": -8.0, "x1": 8.0, "z0": -5.5, "z1": 4.5, "y": 3.5, "boden": 0.1, "hoch": 3.65, "decke": 3.42, "loch": [Rect2(-6.6, -5.2, 3.8, 1.3), Rect2(-2.2, -3.6, 4.4, 3.2)], "wand": [
			[[-6.85, -5.75, 0, 1.5, 2.83], [-3.7, -2.6, 0, 1.5, 2.83], [-0.55, 0.55, 0, 1.5, 2.83], [2.6, 3.7, 0, 1.5, 2.83], [5.75, 6.85, 0, 1.5, 2.83]],
			[],
			[[-6.85, -5.75, 0, 0.8, 2.43], [-3.7, -2.6, 0, 0.8, 2.43], [-0.55, 0.55, 0, 0.8, 2.43], [2.6, 3.7, 0, 0.8, 2.43], [5.75, 6.85, 0, 0.8, 2.43]],
			[]]}]},
}

## Baustein -> [Plan, Leute darin]
const HAEUSER := {"villa_kubus": ["kubus", 4], "villa_block": ["kubus", 4], "villa_glas": ["pavillon", 4], "villa_party": ["pavillon", 9],
	"villa_club": ["pavillon", 7], "villa_casa": ["spanisch", 4], "villa_palma": ["spanisch", 4]}

const WEISS := Color(0.88, 0.87, 0.83)
const DUNKEL := Color(0.15, 0.15, 0.16)
const HOLZ := Color(0.5, 0.34, 0.2)
const NUSS := Color(0.3, 0.19, 0.12)
const MARMOR := Color(0.86, 0.85, 0.83)
const GOLD := Color(0.8, 0.62, 0.26)
const STAHL := Color(0.62, 0.63, 0.65)
const WARM := Color(1.0, 0.86, 0.62)


# ---------------------------------------------------------------- Huelle: gemeinsam fuer aussen (villa.gd), innen und Tueren

## Oeffnungen der Wand i in Wand-Koordinaten (wie Villa._wand), sortiert: [a, b, Art, unten, oben]
static func loecher(plan: String, e: int, i: int, s := 1.0) -> Array:
	var g: Dictionary = PLAN[plan].etagen[e]
	var aus := []
	for l: Array in g.wand[i if s > 0.0 or i % 2 == 0 else 4 - i]:
		var a: float = l[0]
		var b: float = l[1]
		var x0: float = g.x0
		var x1: float = g.x1
		if i % 2 == 0 and s < 0.0:
			var alt := a
			a = -b
			b = -alt
			x0 = -g.x1
			x1 = -g.x0
		match i:
			0: aus.append([a - x0, b - x0, l[2], l[3], l[4]])
			1: aus.append([g.z1 - b, g.z1 - a, l[2], l[3], l[4]])
			2: aus.append([x1 - b, x1 - a, l[2], l[3], l[4]])
			3: aus.append([a - g.z0, b - g.z0, l[2], l[3], l[4]])
	aus.sort_custom(func(p, q): return p[0] < q[0])
	return aus


## Rechteck r ohne die Loecher
static func ohne(r: Rect2, loecher_: Array) -> Array:
	var stuecke := [r]
	for l: Rect2 in loecher_:
		var neu := []
		for q: Rect2 in stuecke:
			var i := q.intersection(l)
			if i.size.x < 0.001 or i.size.y < 0.001:
				neu.append(q)
				continue
			for t: Rect2 in [Rect2(q.position.x, q.position.y, q.size.x, i.position.y - q.position.y), Rect2(q.position.x, i.end.y, q.size.x, q.end.y - i.end.y),
					Rect2(q.position.x, i.position.y, i.position.x - q.position.x, i.size.y), Rect2(i.end.x, i.position.y, q.end.x - i.end.x, i.size.y)]:
				if t.size.x > 0.001 and t.size.y > 0.001:
					neu.append(t)
		stuecke = neu
	return stuecke


## Loecher eines Bodens, gespiegelt
static func boden_loch(plan: String, e: int, s: float) -> Array:
	return PLAN[plan].etagen[e].loch.map(func(r: Rect2): return r if s > 0.0 else Rect2(-r.end.x, r.position.y, r.size.x, r.size.y))


## Raeume des Hauses als Kisten (bin ich drin?)
static func raeume(name: String, s: float) -> Array:
	var aus := []
	for g: Dictionary in PLAN[HAEUSER[name][0]].etagen:
		var x0: float = g.x0 if s > 0.0 else -g.x1
		aus.append(AABB(Vector3(x0 + 0.15, g.y - 0.3, g.z0 + 0.15), Vector3(g.x1 - g.x0 - 0.3, g.hoch + 0.3, g.z1 - g.z0 - 0.3)))
	return aus


## Tueren: [Lage (Angel links unten, z nach aussen), Breite, Hoehe, Art]
static func tueren(name: String, s: float) -> Array:
	var plan: String = HAEUSER[name][0]
	var aus := []
	for e in PLAN[plan].etagen.size():
		var g: Dictionary = PLAN[plan].etagen[e]
		var x0: float = g.x0 if s > 0.0 else -g.x1
		var x1: float = g.x1 if s > 0.0 else -g.x0
		var ecken := [Vector3(x0, g.y, g.z1), Vector3(x1, g.y, g.z1), Vector3(x1, g.y, g.z0), Vector3(x0, g.y, g.z0)]
		for i in 4:
			var x: Vector3 = (ecken[(i + 1) % 4] - ecken[i]).normalized()
			for l: Array in loecher(plan, e, i, s):
				if l[2] in [SCHIEBE, TUER]:
					aus.append([Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), ecken[i] + x * l[0] + Vector3(0, g.boden + 0.01, 0)), l[1] - l[0], l[4] - g.boden - 0.01, l[2]])
	aus.sort_custom(func(p, q): return p[3] > q[3])
	return aus


# ---------------------------------------------------------------- Waende von innen

static func _k(m: Dictionary, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT) -> void:
	Innen._k(m.n, x0, x1, y0, y1, z0, z1, farbe, schicht, art)


## f je Etage: [Wand, Boden, Schicht des Bodens, Decke, Akzent (Rueckwand)]
static func _huelle(m: Dictionary, plan: String, f: Array) -> void:
	var n: RefCounted = m.n
	var etagen: Array = PLAN[plan].etagen
	for e in etagen.size():
		var g: Dictionary = etagen[e]
		var x0: float = g.x0 + DICK
		var x1: float = g.x1 - DICK
		var z0: float = g.z0 + DICK
		var z1: float = g.z1 - DICK
		var unten: float = g.y + g.boden
		var oben: float = g.y + g.decke
		var c: Array = f[e]
		for i in 4:
			var hier: Array = g.wand[i].filter(func(l): return l[2] != BLIND)
			var liste := hier.map(func(l): return [l[0], l[1], g.y + l[3], g.y + l[4]])
			var farbe: Color = c[4] if i == 2 else c[0]
			for t: Array in Innen.stuecke(x0 if i % 2 == 0 else z0, x1 if i % 2 == 0 else z1, unten, oben, liste):
				if t[1] - t[0] < 0.001 or t[3] - t[2] < 0.001:
					continue
				match i:
					0: Innen._wz(n, z1, -1.0, t[0], t[1], t[2], t[3], farbe)
					1: Innen._wx(n, x1, -1.0, t[0], t[1], t[2], t[3], farbe)
					2: Innen._wz(n, z0, 1.0, t[0], t[1], t[2], t[3], farbe)
					3: Innen._wx(n, x0, 1.0, t[0], t[1], t[2], t[3], farbe)
		for r: Rect2 in ohne(Rect2(x0, z0, x1 - x0, z1 - z0), g.loch):
			Innen._wy(n, unten, 1.0, r.position.x, r.end.x, r.position.y, r.end.y, c[1], c[2])
		var hoeher: Array = etagen[e + 1].loch if e + 1 < etagen.size() else []
		for r: Rect2 in ohne(Rect2(x0, z0, x1 - x0, z1 - z0), hoeher):
			Innen._wy(n, oben, -1.0, r.position.x, r.end.x, r.position.y, r.end.y, c[3], Netz.PUTZ)
		if e + 1 < etagen.size():
			var y2: float = etagen[e + 1].y + etagen[e + 1].boden
			for l: Rect2 in hoeher:
				Innen._wz(n, l.position.y, 1.0, l.position.x, l.end.x, oben, y2, c[3])
				Innen._wz(n, l.end.y, -1.0, l.position.x, l.end.x, oben, y2, c[3])
				Innen._wx(n, l.position.x, 1.0, l.position.y, l.end.y, oben, y2, c[3])
				Innen._wx(n, l.end.x, -1.0, l.position.y, l.end.y, oben, y2, c[3])


## Trennwand, 12 cm dick. laengs "x" bei z = wo oder laengs "z" bei x = wo (Mitte), loch = [[von, bis]] bis Hoehe 2,3
static func _trenn(m: Dictionary, laengs: String, wo: float, a: float, b: float, hoch: float, loch: Array, farbe: Color, farbe2: Color) -> void:
	var n: RefCounted = m.n
	var h := 0.06
	for t: Array in Innen.stuecke(a, b, 0.0, hoch, loch.map(func(l): return [l[0], l[1], 0.0, 2.3])):
		if t[1] - t[0] < 0.001:
			continue
		if laengs == "x":
			Innen._wz(n, wo + h, 1.0, t[0], t[1], t[2], t[3], farbe)
			Innen._wz(n, wo - h, -1.0, t[0], t[1], t[2], t[3], farbe2)
			Innen._f(n, t[0], t[1], t[2], t[3], wo - h, wo + h)
		else:
			Innen._wx(n, wo + h, 1.0, t[0], t[1], t[2], t[3], farbe)
			Innen._wx(n, wo - h, -1.0, t[0], t[1], t[2], t[3], farbe2)
			Innen._f(n, wo - h, wo + h, t[2], t[3], t[0], t[1])
	var enden := [[a, -1.0, hoch], [b, 1.0, hoch]]
	for l: Array in loch:
		enden += [[l[0], 1.0, 2.3], [l[1], -1.0, 2.3]]
		if laengs == "x":
			Innen._wy(n, 2.3, -1.0, l[0], l[1], wo - h, wo + h, farbe, Netz.PUTZ)
		else:
			Innen._wy(n, 2.3, -1.0, wo - h, wo + h, l[0], l[1], farbe, Netz.PUTZ)
	for q: Array in enden:
		if laengs == "x":
			Innen._wx(n, q[0], q[1], wo - h, wo + h, 0.0, q[2], farbe)
		else:
			Innen._wz(n, q[0], q[1], wo - h, wo + h, 0.0, q[2], farbe)


## Massive Treppe von x0 (unten) nach x1 (oben), z0 = an der Wand, z1 = offene Seite mit Gelaender
static func _treppe(m: Dictionary, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, stufe: Color, wange: Color, griff: Color) -> void:
	var n: RefCounted = m.n
	var zahl := roundi((y1 - y0) / 0.183)
	var dx := (x1 - x0) / zahl
	var dy := (y1 - y0) / zahl
	for i in zahl:
		var a := x0 + i * dx
		var b := a + dx
		var y := y0 + (i + 1) * dy
		Innen._wx(n, a, -signf(dx), z0, z1, y - dy, y, wange)
		Innen._wy(n, y, 1.0, minf(a, b), maxf(a, b), z0, z1 - 0.03, stufe, Netz.BRETTER)
		Innen._wy(n, y, 1.0, minf(a, b), maxf(a, b), z1 - 0.03, z1, stufe.darkened(0.35), Netz.BRETTER)
		Innen._wz(n, z1, 1.0, minf(a, b), maxf(a, b), y0, y, wange)
	Innen._wx(n, x1, signf(dx), z0, z1, y0, y1 - 0.36, wange)
	n.fest_dach([Vector3(x0, y0 - 0.1, z0), Vector3(x0, y0 - 0.1, z1), Vector3(x0, y0 + 0.02, z0), Vector3(x0, y0 + 0.02, z1), Vector3(x1, y0 - 0.1, z0), Vector3(x1, y0 - 0.1, z1), Vector3(x1, y1, z0), Vector3(x1, y1, z1)])
	_brust(m, Vector3(x0, y0 + 0.1, z1 - 0.06), Vector3(x1, y1 + 0.02, z1 - 0.06), griff)


## Gelaender von a nach b: Stahl, Handlauf in "griff"
static func _brust(m: Dictionary, a: Vector3, b: Vector3, griff: Color) -> void:
	var n: RefCounted = m.n
	var L := Vector2(b.x - a.x, b.z - a.z).length()
	var hoch := Vector3.UP
	n.schlauch([a + hoch, b + hoch], 0.03, griff, Netz.MATT, 6)
	for y: float in [0.25, 0.5, 0.75]:
		n.schlauch([a + hoch * y, b + hoch * y], 0.008, STAHL, Netz.METALL, 4)
	var zahl := maxi(1, roundi(L / 0.95))
	for i in zahl + 1:
		var p := a.lerp(b, lerpf(0.015, 0.985, float(i) / zahl))
		n.schlauch([p, p + hoch], 0.016, STAHL, Netz.METALL, 5)
	var quer := Vector3(b.z - a.z, 0, a.x - b.x).normalized() * 0.04
	var ecken := PackedVector3Array()
	for p: Vector3 in [a, b]:
		for q: float in [-1.0, 1.0]:
			for y: float in [-0.05, 1.05]:
				ecken.append(n.basis * (p + quer * q + hoch * y))
	m.gel.append(ecken)


static func _lampe(m: Dictionary, p: Vector3) -> void:
	m.lampen.append(m.n.basis * p)


# ---------------------------------------------------------------- Moebel. Freistehend: Mitte x, z und Blickrichtung. An der Wand:
# eigene Lage mit _an(), Wand = z 0, Raum = +z.

static func _an(m: Dictionary, x: float, z: float, dreh: float) -> Transform3D:
	return Kram.ein(m.n, Vector3(x, 0, z), dreh)


static func _zurueck(m: Dictionary, alt: Transform3D) -> void:
	Kram.setze(m.n, alt)


static func _sofa(m: Dictionary, x: float, z: float, dreh: float, breit: float, farbe: Color, leute := 1, kissen := GOLD) -> void:
	var n: RefCounted = m.n
	var alt := _an(m, x, z, dreh)
	var h := breit * 0.5
	# vorn nicht tiefer als 0,22, sonst gehen die Beine hindurch
	_k(m, -h, h, 0.08, 0.36, -0.52, 0.19, farbe, Netz.STOFF)
	_k(m, -h, h, 0.36, 0.78, -0.56, -0.3, farbe.darkened(0.05), Netz.STOFF)
	for s: float in [-1.0, 1.0]:
		_k(m, s * (h + 0.1) - 0.1, s * (h + 0.1) + 0.1, 0.05, 0.58, -0.56, 0.22, farbe.darkened(0.12), Netz.STOFF)
	var zahl := maxi(1, roundi(breit / 0.9))
	var b := breit / zahl
	for i in zahl:
		var c := -h + (i + 0.5) * b
		_k(m, c - b * 0.5 + 0.01, c + b * 0.5 - 0.01, 0.36, 0.43, -0.3, 0.21, farbe.lightened(0.06), Netz.STOFF)
		_k(m, c - b * 0.5 + 0.02, c + b * 0.5 - 0.02, 0.43, 0.8, -0.3, -0.16, farbe.lightened(0.03), Netz.STOFF)
		if i < leute:
			n.platz("sitzen", Vector3(c, 0, 0))
		elif i == zahl - 1 and zahl > 1:
			n.kiste(Vector3(c, 0.6, -0.06), Vector3(0.4, 0.36, 0.12), kissen, Netz.STOFF, Netz.MATT, 0.05, 0.12, false, Basis(Vector3.RIGHT, -0.25))
	for s: float in [-1.0, 1.0]:
		for q: float in [-0.48, 0.12]:
			_k(m, s * (h - 0.1) - 0.025, s * (h - 0.1) + 0.025, 0.0, 0.08, q, q + 0.05, DUNKEL, Netz.GLATT, Netz.METALL)
	n.fest_duenn(Vector3(0, 0.2, -0.16), Vector3(breit + 0.4, 0.4, 0.76))
	n.fest_duenn(Vector3(0, 0.4, -0.43), Vector3(breit + 0.4, 0.8, 0.26))
	_zurueck(m, alt)


static func _tischchen(m: Dictionary, x: float, z: float, bx: float, bz: float, platte: Color) -> void:
	var n: RefCounted = m.n
	_k(m, x - bx * 0.5, x + bx * 0.5, 0.34, 0.4, z - bz * 0.5, z + bz * 0.5, platte, Netz.GLATT, Netz.LACK)
	_k(m, x - bx * 0.32, x + bx * 0.32, 0.03, 0.34, z - bz * 0.32, z + bz * 0.32, DUNKEL, Netz.GLATT, Netz.METALL)
	n.fest_duenn(Vector3(x, 0.2, z), Vector3(bx, 0.4, bz))
	# Buecher, Schale, zwei Glaeser
	_k(m, x - bx * 0.36, x - bx * 0.36 + 0.3, 0.4, 0.44, z - 0.12, z + 0.1, Color(0.2, 0.3, 0.36))
	_k(m, x - bx * 0.36 + 0.02, x - bx * 0.36 + 0.27, 0.44, 0.47, z - 0.1, z + 0.09, Color(0.75, 0.3, 0.2))
	n.rolle(Vector3(x + 0.06, 0.4, z), 0.07, 0.16, 0.08, GOLD, Netz.GLATT, Netz.METALL, 10)
	for i in 2:
		_glas(n, Vector3(x + bx * 0.3, 0.4, z - 0.12 + i * 0.22), Color(0.8, 0.62, 0.3))


static func _glas(n: RefCounted, p: Vector3, inhalt: Color) -> void:
	n.rolle(p, 0.034, 0.034, 0.006, Color(0.7, 0.74, 0.76), Netz.GLATT, Netz.METALL, 7)
	n.rolle(p, 0.005, 0.005, 0.09, Color(0.7, 0.74, 0.76), Netz.GLATT, Netz.METALL, 4)
	n.rolle(p + Vector3(0, 0.09, 0), 0.012, 0.036, 0.09, inhalt, Netz.GLATT, Netz.LACK, 7)


static func _flasche(n: RefCounted, p: Vector3, farbe: Color, etikett: Color) -> void:
	n.rolle(p, 0.038, 0.036, 0.19, farbe, Netz.GLATT, Netz.LACK, 7)
	n.rolle(p + Vector3(0, 0.19, 0), 0.034, 0.013, 0.05, farbe, Netz.GLATT, Netz.LACK, 7)
	n.rolle(p + Vector3(0, 0.24, 0), 0.013, 0.013, 0.07, etikett, Netz.GLATT, Netz.MATT, 5)
	n.rolle(p + Vector3(0, 0.05, 0), 0.045, 0.045, 0.08, etikett, Netz.GLATT, Netz.MATT, 7, Basis(), false)


static func _teppich(m: Dictionary, x: float, z: float, bx: float, bz: float, farbe: Color, rand: Color) -> void:
	_k(m, x - bx * 0.5, x + bx * 0.5, 0.0, 0.02, z - bz * 0.5, z + bz * 0.5, rand, Netz.STOFF)
	_k(m, x - bx * 0.5 + 0.15, x + bx * 0.5 - 0.15, 0.02, 0.03, z - bz * 0.5 + 0.15, z + bz * 0.5 - 0.15, farbe, Netz.STOFF)


## An der Wand: grosser Bildschirm ueber einem niedrigen Schrank
static func _tv(m: Dictionary, breit := 2.0, brett := true) -> void:
	var y := 1.05 if brett else 1.65
	if brett:
		Innen._m(m, -breit * 0.75, breit * 0.75, 0.1, 0.45, 0.0, 0.42, NUSS, Netz.BRETTER)
	_k(m, -breit * 0.5, breit * 0.5, y, y + breit * 0.56, 0.02, 0.08, Color(0.05, 0.05, 0.06), Netz.GLATT, Netz.LACK)
	_k(m, -breit * 0.5 + 0.03, breit * 0.5 - 0.03, y + 0.03, y + breit * 0.56 - 0.03, 0.08, 0.085, Color(0.16, 0.36, 0.56), Netz.GLATT, Netz.LEUCHT)
	_k(m, -breit * 0.5 + 0.03, breit * 0.5 - 0.03, y + 0.03, y + breit * 0.17, 0.085, 0.09, Color(0.75, 0.6, 0.36), Netz.GLATT, Netz.LEUCHT)
	m.n.kugel(Vector3(breit * 0.2, y + breit * 0.4, 0.085), Vector3(breit * 0.05, breit * 0.05, 0.008), Color(1.0, 0.85, 0.5), Netz.GLATT, Netz.LEUCHT, 10, 5)


## An der Wand: Kamin aus Stein bis zur Decke, darin brennt es
static func _kamin(m: Dictionary, hoch: float, stein: Color, schicht := Netz.STEINE, breit := 2.2) -> void:
	var n: RefCounted = m.n
	var h := breit * 0.5
	var t := 0.5
	_k(m, -h, -0.6, 0.0, 1.15, 0.0, t, stein, schicht)
	_k(m, 0.6, h, 0.0, 1.15, 0.0, t, stein, schicht)
	_k(m, -h, h, 1.15, hoch, 0.0, t, stein, schicht)
	_k(m, -0.6, 0.6, 0.0, 0.32, 0.0, t, stein.darkened(0.1), schicht)
	_k(m, -h - 0.1, h + 0.1, 1.2, 1.3, t - 0.02, t + 0.14, NUSS, Netz.BRETTER)
	Innen._wz(n, 0.03, 1.0, -0.6, 0.6, 0.32, 1.15, Color(0.05, 0.045, 0.04))
	for i in 3:
		n.schlauch([Vector3(-0.42, 0.4 + 0.07 * (i % 2), 0.16 + i * 0.09), Vector3(0.42, 0.4 + 0.07 * ((i + 1) % 2), 0.2 + i * 0.07)], 0.05, Color(0.16, 0.1, 0.07), Netz.MATT, 6)
	for i in 7:
		var x := -0.36 + i * 0.12
		var g := 0.2 + 0.16 * sin(i * 2.3) * sin(i * 2.3) + (0.16 if i == 3 else 0.0)
		n.kugel(Vector3(x, 0.42 + g * 0.6, 0.23 + 0.03 * (i % 2)), Vector3(0.07, g, 0.05), Color(1.0, 0.45, 0.1) if i % 2 else Color(1.0, 0.7, 0.25), Netz.GLATT, Netz.LEUCHT, 6, 5)
	n.fest_kiste(Vector3(0, hoch * 0.5, t * 0.5), Vector3(breit, hoch, t))
	n.platz("kamin", Vector3(0, 0.6, 0.4))
	_lampe(m, Vector3(0, 0.95, 1.0))
	# Vasen auf dem Sims
	for s: float in [-0.8, 0.75]:
		n.rolle(Vector3(s, 1.3, t + 0.05), 0.045, 0.07, 0.16, GOLD if s > 0.0 else WEISS, Netz.GLATT, Netz.LACK, 8)
		n.rolle(Vector3(s, 1.46, t + 0.05), 0.07, 0.03, 0.12, GOLD if s > 0.0 else WEISS, Netz.GLATT, Netz.LACK, 8)


## An der Wand: Kuechenzeile, L lang (Mitte = 0)
static func _zeile(m: Dictionary, L: float, farbe: Color, platte: Color) -> void:
	var n: RefCounted = m.n
	var h := L * 0.5
	Innen._m(m, -h + 1.3, h, 0.0, 0.9, 0.0, 0.62, farbe)
	_k(m, -h + 1.28, h + 0.02, 0.9, 0.94, 0.0, 0.66, platte, Netz.GLATT, Netz.LACK)
	# hohe Schraenke: Kuehlschrank und Backofen
	Innen._m(m, -h, -h + 1.28, 0.0, 2.3, 0.0, 0.66, STAHL, Netz.GLATT, Netz.METALL)
	_k(m, -h + 0.63, -h + 0.65, 0.05, 2.25, 0.66, 0.67, DUNKEL)
	for s: float in [-1.0, 1.0]:
		_k(m, -h + 0.64 + s * 0.09 - 0.015, -h + 0.64 + s * 0.09 + 0.015, 0.8, 1.6, 0.67, 0.71, DUNKEL, Netz.GLATT, Netz.METALL)
	var zahl := int((L - 1.3) / 0.7)
	var b := (L - 1.3) / zahl
	for i in zahl:
		var x := -h + 1.3 + i * b
		_k(m, x + 0.012, x + b - 0.012, 0.1, 0.86, 0.62, 0.64, farbe.lightened(0.05) if i % 2 else farbe.lightened(0.02))
		_k(m, x + 0.1, x + b - 0.1, 0.78, 0.8, 0.64, 0.66, GOLD, Netz.GLATT, Netz.METALL)
	# Rueckwand aus Stein, Haengeschraenke mit Lichtleiste, Herd, Spuele
	_k(m, -h + 1.28, h, 0.94, 1.5, 0.0, 0.03, platte.darkened(0.08), Netz.GLATT, Netz.LACK)
	_k(m, -h + 1.28, h, 1.5, 2.3, 0.0, 0.36, farbe.lightened(0.04))
	Innen._f(n, -h + 1.28, h, 1.5, 2.3, 0.0, 0.36)
	_k(m, -h + 1.4, h - 0.1, 1.48, 1.5, 0.2, 0.26, WARM, Netz.GLATT, Netz.LEUCHT)
	_k(m, 0.2, 1.0, 0.94, 0.95, 0.08, 0.58, Color(0.06, 0.06, 0.07), Netz.GLATT, Netz.LACK)
	n.rolle(Vector3(0.42, 0.95, 0.4), 0.12, 0.13, 0.15, STAHL, Netz.GLATT, Netz.METALL, 10)
	_k(m, h - 1.2, h - 0.6, 0.94, 0.945, 0.12, 0.52, STAHL.darkened(0.2), Netz.GLATT, Netz.METALL)
	n.schlauch([Vector3(h - 0.9, 0.94, 0.08), Vector3(h - 0.9, 1.26, 0.08), Vector3(h - 0.9, 1.26, 0.28), Vector3(h - 0.9, 1.18, 0.3)], 0.014, GOLD, Netz.METALL)
	_schale(m, Vector3(h - 0.3, 0.94, 0.3))
	for i in 3:
		_flasche(n, Vector3(-h + 1.5 + i * 0.12, 0.94, 0.14), [Color(0.12, 0.2, 0.1), Color(0.55, 0.45, 0.15), Color(0.35, 0.1, 0.1)][i], WEISS)


## Schale mit Obst
static func _schale(m: Dictionary, p: Vector3) -> void:
	var n: RefCounted = m.n
	n.rolle(p, 0.07, 0.17, 0.08, WEISS, Netz.GLATT, Netz.LACK, 10)
	for i in 6:
		n.kugel(p + Vector3(cos(i * 1.05) * 0.08, 0.1 + 0.03 * (i % 2), sin(i * 1.05) * 0.08), Vector3.ONE * 0.045, [Color(0.85, 0.5, 0.1), Color(0.75, 0.15, 0.1), Color(0.45, 0.65, 0.15)][i % 3], Netz.GLATT, Netz.LACK, 7, 5)


## Kochinsel laengs z mit Hockern auf der Seite -x
static func _insel(m: Dictionary, x: float, z: float, lang: float, farbe: Color, platte: Color, oben: float) -> void:
	var n: RefCounted = m.n
	Innen._m(m, x - 0.4, x + 0.45, 0.0, 0.9, z - lang * 0.5, z + lang * 0.5, farbe, Netz.BRETTER)
	_k(m, x - 0.62, x + 0.5, 0.9, 0.96, z - lang * 0.5 - 0.06, z + lang * 0.5 + 0.06, platte, Netz.GLATT, Netz.LACK)
	var zahl := int(lang / 0.85)
	for i in zahl:
		_hocker(m, x - 0.85, z + (i - (zahl - 1) * 0.5) * 0.85, farbe.darkened(0.2))
	_schale(m, Vector3(x + 0.1, 0.96, z + 0.5))
	for i in 2:
		_glas(n, Vector3(x - 0.25, 0.96, z - 0.5 - i * 0.25), Color(0.6, 0.1, 0.12))
	for s: float in [-0.5, 0.5]:
		_haenge(m, Vector3(x, 1.95, z + s * lang * 0.55), oben, s < 0.0)


static func _hocker(m: Dictionary, x: float, z: float, farbe: Color) -> void:
	var n: RefCounted = m.n
	n.rolle(Vector3(x, 0, z), 0.2, 0.18, 0.02, STAHL, Netz.GLATT, Netz.METALL, 10)
	n.rolle(Vector3(x, 0.02, z), 0.025, 0.025, 0.62, STAHL, Netz.GLATT, Netz.METALL, 6)
	n.rolle(Vector3(x, 0.64, z), 0.18, 0.19, 0.08, farbe, Netz.STOFF, Netz.MATT, 12)
	n.fest_duenn(Vector3(x, 0.36, z), Vector3(0.32, 0.72, 0.32))


## Haengelampe: Unterkante bei p, Decke bei oben. an = wirft wirklich Licht
static func _haenge(m: Dictionary, p: Vector3, oben: float, an := true) -> void:
	var n: RefCounted = m.n
	n.schlauch([p + Vector3(0, 0.3, 0), Vector3(p.x, oben, p.z)], 0.008, DUNKEL, Netz.MATT, 4)
	n.rolle(p + Vector3(0, 0.12, 0), 0.17, 0.05, 0.2, GOLD, Netz.GLATT, Netz.METALL, 12)
	n.kugel(p + Vector3(0, 0.1, 0), Vector3.ONE * 0.1, WARM, Netz.GLATT, Netz.LEUCHT, 10, 6)
	if an:
		_lampe(m, p + Vector3(0, -0.15, 0))


## Flache Deckenleuchte
static func _spot(m: Dictionary, x: float, z: float, oben: float, an := true) -> void:
	m.n.rolle(Vector3(x, oben - 0.045, z), 0.24, 0.24, 0.045, WARM, Netz.GLATT, Netz.LEUCHT, 14)
	if an:
		_lampe(m, Vector3(x, oben - 0.6, z))


static func _stuhl(m: Dictionary, x: float, z: float, dreh: float, farbe: Color, sitzt := false) -> void:
	var n: RefCounted = m.n
	var alt := _an(m, x, z, dreh)
	_k(m, -0.23, 0.23, 0.34, 0.42, -0.24, 0.2, farbe, Netz.STOFF)
	_k(m, -0.22, 0.22, 0.42, 0.92, -0.3, -0.24, farbe.darkened(0.06), Netz.STOFF)
	for sx: float in [-0.2, 0.17]:
		for sz: float in [-0.22, 0.14]:
			_k(m, sx, sx + 0.03, 0.0, 0.34, sz, sz + 0.03, NUSS)
	n.fest_duenn(Vector3(0, 0.21, -0.02), Vector3(0.46, 0.42, 0.46))
	if sitzt:
		n.platz("sitzen", Vector3.ZERO)
	_zurueck(m, alt)


## Esstisch laengs z, "paare" Stuehle je Seite, gedeckt
static func _esstisch(m: Dictionary, x: float, z: float, paare: int, holz: Color, stoff: Color, sitzen := 0) -> void:
	var n: RefCounted = m.n
	var lang := paare * 0.8 + 0.3
	_k(m, x - 0.52, x + 0.52, 0.7, 0.76, z - lang * 0.5, z + lang * 0.5, holz, Netz.BRETTER, Netz.LACK)
	for s: float in [-1.0, 1.0]:
		_k(m, x - 0.32, x + 0.32, 0.0, 0.7, z + s * (lang * 0.5 - 0.4) - 0.06, z + s * (lang * 0.5 - 0.4) + 0.06, holz.darkened(0.25), Netz.BRETTER)
	n.fest_duenn(Vector3(x, 0.38, z), Vector3(1.04, 0.76, lang))
	for i in paare:
		var q := z + (i - (paare - 1) * 0.5) * 0.8
		for s: float in [-1.0, 1.0]:
			_stuhl(m, x + s * 0.82, q, -s * PI * 0.5, stoff, sitzen > 0 and s < 0.0 and i == 0)
			n.rolle(Vector3(x + s * 0.32, 0.76, q), 0.1, 0.13, 0.012, WEISS, Netz.GLATT, Netz.LACK, 12)
			_glas(n, Vector3(x + s * 0.2, 0.76, q + 0.22), Color(0.6, 0.1, 0.12) if i % 2 else Color(0.85, 0.75, 0.4))
	n.rolle(Vector3(x, 0.76, z), 0.05, 0.08, 0.2, WEISS, Netz.GLATT, Netz.LACK, 9)
	for i in 7:
		n.kugel(Vector3(x + cos(i * 0.9) * 0.1, 1.02 + 0.03 * (i % 3), z + sin(i * 0.9) * 0.1), Vector3.ONE * 0.05, [Color(0.85, 0.25, 0.3), WEISS, Color(0.35, 0.5, 0.2)][i % 3], Netz.GLATT, Netz.MATT, 6, 4)


## Grosses Bett: Kopfende an der Wand (z = 0), Fuesse in den Raum
static func _bett(m: Dictionary, decke: Color, rahmen: Color) -> void:
	var n: RefCounted = m.n
	Innen._m(m, -1.05, 1.05, 0.08, 0.3, 0.08, 2.2, rahmen, Netz.BRETTER)
	_k(m, -1.4, 1.4, 0.0, 1.15, 0.0, 0.08, rahmen, Netz.STOFF)
	_k(m, -0.98, 0.98, 0.3, 0.5, 0.1, 2.14, WEISS, Netz.STOFF)
	n.kiste(Vector3(0, 0.53, 1.45), Vector3(2.02, 0.1, 1.42), decke, Netz.STOFF, Netz.MATT, 0.04)
	for s: float in [-0.5, 0.5]:
		n.kiste(Vector3(s, 0.6, 0.38), Vector3(0.72, 0.18, 0.46), WEISS, Netz.STOFF, Netz.MATT, 0.07, 0.0, false, Basis(Vector3.RIGHT, -0.3))
		n.kiste(Vector3(s * 0.8, 0.64, 0.66), Vector3(0.42, 0.14, 0.34), decke.darkened(0.25), Netz.STOFF, Netz.MATT, 0.06, 0.1, false, Basis(Vector3.RIGHT, -0.4))
	n.fest_duenn(Vector3(0, 0.3, 1.14), Vector3(2.0, 0.56, 2.1))
	for s: float in [-1.0, 1.0]:
		Innen._m(m, s * 1.4 - 0.25, s * 1.4 + 0.25, 0.0, 0.45, 0.1, 0.5, rahmen.darkened(0.1), Netz.BRETTER)
		n.rolle(Vector3(s * 1.4, 0.45, 0.3), 0.07, 0.02, 0.2, GOLD, Netz.GLATT, Netz.METALL, 8)
		n.rolle(Vector3(s * 1.4, 0.66, 0.3), 0.14, 0.09, 0.2, WARM, Netz.GLATT, Netz.LEUCHT, 10)


## Freistehende Wanne laengs z
static func _wanne(m: Dictionary, x: float, z: float) -> void:
	var n: RefCounted = m.n
	var ring := func(y: float, a: float, b: float) -> Array:
		return range(16).map(func(i): return Vector3(x + cos(TAU * i / 16.0) * a, y, z + sin(TAU * i / 16.0) * b))
	var u: Array = ring.call(0.0, 0.3, 0.66)
	var o: Array = ring.call(0.58, 0.44, 0.9)
	var i1: Array = ring.call(0.58, 0.38, 0.84)
	var w: Array = ring.call(0.46, 0.35, 0.8)
	for i in 16:
		var j := (i + 1) % 16
		n.platte(u[j], u[i], o[i], o[j], WEISS, Netz.GLATT, Netz.LACK)
		n.platte(o[j], o[i], i1[i], i1[j], WEISS, Netz.GLATT, Netz.LACK)
		n.platte(i1[j], i1[i], w[i], w[j], WEISS.darkened(0.1), Netz.GLATT, Netz.LACK)
		n.platte(w[j], w[i], Vector3(x, 0.46, z), Vector3(x, 0.46, z), Color(0.35, 0.6, 0.66), Netz.GLATT, Netz.METALL)
	for i in 9:
		n.kugel(Vector3(x + 0.16 * sin(i * 2.1), 0.47, z + 0.3 + 0.2 * cos(i * 1.7)), Vector3(0.11, 0.05, 0.11), WEISS, Netz.GLATT, Netz.MATT, 7, 4)
	n.schlauch([Vector3(x, 0, z - 1.02), Vector3(x, 0.95, z - 1.02), Vector3(x, 0.95, z - 0.78)], 0.018, GOLD, Netz.METALL)
	n.fest_duenn(Vector3(x, 0.29, z), Vector3(0.8, 0.58, 1.7))


## An der Wand: Doppelwaschtisch mit Spiegel
static func _waschtisch(m: Dictionary, holz: Color) -> void:
	var n: RefCounted = m.n
	Innen._m(m, -0.95, 0.95, 0.35, 0.8, 0.0, 0.48, holz, Netz.BRETTER)
	_k(m, -0.98, 0.98, 0.8, 0.85, 0.0, 0.52, MARMOR, Netz.GLATT, Netz.LACK)
	for s: float in [-0.48, 0.48]:
		n.rolle(Vector3(s, 0.85, 0.27), 0.12, 0.2, 0.13, WEISS, Netz.GLATT, Netz.LACK, 12)
		n.schlauch([Vector3(s, 0.85, 0.05), Vector3(s, 1.1, 0.05), Vector3(s, 1.08, 0.18)], 0.013, GOLD, Netz.METALL)
	_k(m, -0.95, 0.95, 1.2, 2.1, 0.0, 0.03, GOLD, Netz.GLATT, Netz.METALL)
	_k(m, -0.92, 0.92, 1.23, 2.07, 0.03, 0.035, Color(0.62, 0.7, 0.74), Netz.GLATT, Netz.METALL)
	_k(m, -0.8, 0.8, 2.16, 2.2, 0.0, 0.08, WARM, Netz.GLATT, Netz.LEUCHT)


static func _wc(m: Dictionary) -> void:
	var n: RefCounted = m.n
	_k(m, -0.19, 0.19, 0.0, 0.95, 0.0, 0.16, WEISS, Netz.GLATT, Netz.LACK)
	n.rolle(Vector3(0, 0, 0.42), 0.13, 0.2, 0.4, WEISS, Netz.GLATT, Netz.LACK, 12)
	n.rolle(Vector3(0, 0.4, 0.42), 0.21, 0.21, 0.035, DUNKEL, Netz.GLATT, Netz.LACK, 12)
	n.fest_duenn(Vector3(0, 0.3, 0.33), Vector3(0.4, 0.6, 0.64))


## Konzertfluegel, Tasten nach -z (in eigener Lage), mit Bank
static func _fluegel(m: Dictionary, x: float, z: float, dreh: float, lack := Color(0.05, 0.05, 0.055)) -> void:
	var n: RefCounted = m.n
	var alt := _an(m, x, z, dreh)
	var form := [Vector2(-0.75, -0.8), Vector2(0.75, -0.8), Vector2(0.75, 0.1), Vector2(0.45, 0.5), Vector2(0.1, 0.72), Vector2(-0.1, 1.1), Vector2(-0.45, 1.25), Vector2(-0.75, 1.1)]
	for t: Array in [[0.62, 0.92]]:
		for i in form.size():
			var a: Vector2 = form[i]
			var b: Vector2 = form[(i + 1) % form.size()]
			n.platte(Vector3(b.x, t[0], b.y), Vector3(a.x, t[0], a.y), Vector3(a.x, t[1], a.y), Vector3(b.x, t[1], b.y), lack, Netz.GLATT, Netz.LACK)
			for y: float in t:
				if i > 0 and i < form.size() - 1:
					Innen._v(n, Vector3(form[0].x, y, form[0].y), Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(b.x, y, b.y), Vector3(0, 1.0 if y > 0.8 else -1.0, 0), lack if y < 0.8 else Color(0.45, 0.3, 0.14), Netz.GLATT)
	# offener Deckel, von beiden Seiten
	var hoch := func(p: Vector2, d: float) -> Vector3:
		return Vector3(p.x, 0.94 + (p.x + 0.75) * 0.62 + d, p.y)
	for i in range(2, form.size() - 1):
		for d: float in [0.0, 0.025]:
			var p0: Vector3 = hoch.call(form[7], d)
			var p1: Vector3 = hoch.call(form[i - 1], d)
			var p2: Vector3 = hoch.call(form[i], d)
			if form[i - 1].y < -0.5:
				p1 = hoch.call(Vector2(0.75, -0.35), d)
			Innen._v(n, p0, p1, p2, p2, Vector3(0, 1.0 if d > 0.0 else -1.0, 0), lack, Netz.GLATT)
	Innen._v(n, hoch.call(form[7], 0.0), hoch.call(Vector2(-0.75, -0.35), 0.0), hoch.call(Vector2(0.75, -0.35), 0.0), hoch.call(Vector2(0.75, -0.35), 0.0), Vector3.DOWN, lack, Netz.GLATT)
	Innen._v(n, hoch.call(form[7], 0.025), hoch.call(Vector2(-0.75, -0.35), 0.025), hoch.call(Vector2(0.75, -0.35), 0.025), hoch.call(Vector2(0.75, -0.35), 0.025), Vector3.UP, lack, Netz.GLATT)
	n.schlauch([Vector3(0.66, 0.92, 0.0), Vector3(0.66, 1.8, 0.02)], 0.012, GOLD, Netz.METALL)
	# Tasten
	_k(m, -0.75, 0.75, 0.62, 0.68, -1.02, -0.8, lack, Netz.GLATT, Netz.LACK)
	_k(m, -0.66, 0.66, 0.68, 0.7, -1.0, -0.81, WEISS, Netz.GLATT, Netz.LACK)
	for i in 25:
		if i % 7 != 2 and i % 7 != 6:
			_k(m, -0.63 + i * 0.051, -0.605 + i * 0.051, 0.7, 0.712, -0.92, -0.81, lack)
	for p: Vector3 in [Vector3(-0.62, 0, -0.7), Vector3(0.62, 0, -0.7), Vector3(-0.35, 0, 0.95)]:
		n.rolle(p, 0.04, 0.06, 0.62, lack, Netz.GLATT, Netz.LACK, 8)
	n.fest_duenn(Vector3(0, 0.47, -0.2), Vector3(1.5, 0.94, 1.7))
	n.fest_duenn(Vector3(-0.35, 0.47, 0.8), Vector3(0.7, 0.94, 0.7))
	_k(m, -0.4, 0.4, 0.36, 0.44, -1.62, -1.28, lack.lightened(0.05), Netz.STOFF)
	for s: float in [-0.36, 0.32]:
		_k(m, s, s + 0.04, 0.0, 0.36, -1.58, -1.32, lack)
	n.fest_duenn(Vector3(0, 0.22, -1.45), Vector3(0.8, 0.44, 0.34))
	n.platz("klavier", Vector3(0, 0.9, 0))
	_zurueck(m, alt)


## An der Wand: Buecherregal
static func _buecher(m: Dictionary, breit: float, hoch: float, holz: Color) -> void:
	var rng: RandomNumberGenerator = m.rng
	var h := breit * 0.5
	Innen._steht(m, -h, h, 0.0, hoch, 0.0, 0.36)
	_k(m, -h + 0.01, h - 0.01, 0.0, hoch - 0.005, 0.0, 0.03, holz.darkened(0.3), Netz.BRETTER)
	var faecher := roundi(hoch / 0.4)
	for i in faecher + 1:
		var y := lerpf(0.02, hoch - 0.04, float(i) / faecher)
		_k(m, -h + 0.01, h - 0.01, y, y + 0.035, 0.03, 0.36, holz, Netz.BRETTER)
		if i == faecher:
			break
		var x := -h + 0.06
		while x < h - 0.12:
			if rng.randf() < 0.12:
				m.n.kugel(Vector3(x + 0.12, y + 0.13, 0.2), Vector3(0.08, 0.1, 0.08), GOLD, Netz.GLATT, Netz.METALL, 8, 5)
				x += 0.28
				continue
			var b := rng.randf_range(0.05, 0.16)
			_k(m, x, minf(x + b, h - 0.04), y + 0.035, y + rng.randf_range(0.22, 0.32), 0.05, rng.randf_range(0.24, 0.31), Color.html(["#5a2020", "#22384a", "#2f4a34", "#c9b98a", "#7a5a2a", "#3a3036", "#a8482a"][rng.randi() % 7]))
			x += b + 0.004
	for x: float in [-h, h - 0.04]:
		_k(m, x, x + 0.04, 0.0, hoch, 0.02, 0.37, holz, Netz.BRETTER)


## An der Wand: Bild, Mitte bei x, y
static func _bild(m: Dictionary, x: float, y: float, b: float, h: float, nr: int, z := 0.0) -> void:
	var toene: Array = [["#e9e2d4", "#c8482a", "#1d2f45", "#d9a83a"], ["#16222e", "#e0b04a", "#3f7a86", "#e8e0d0"], ["#efe9dc", "#1b1b1d", "#b0202a", "#8a8a88"], ["#d7c6a4", "#35604a", "#e07a3a", "#203038"]][nr % 4].map(func(q): return Color.html(q))
	_k(m, x - b * 0.5, x + b * 0.5, y - h * 0.5, y + h * 0.5, z, z + 0.04, NUSS if nr % 2 else DUNKEL)
	_k(m, x - b * 0.5 + 0.05, x + b * 0.5 - 0.05, y - h * 0.5 + 0.05, y + h * 0.5 - 0.05, z + 0.04, z + 0.045, toene[0])
	var r := RandomNumberGenerator.new()
	r.seed = nr * 77 + 5
	for i in 5:
		var w := r.randf_range(0.12, 0.38) * b
		var t := r.randf_range(0.1, 0.36) * h
		var c := x + r.randf_range(-0.5, 0.5) * (b - 0.12 - w)
		var d := y + r.randf_range(-0.5, 0.5) * (h - 0.12 - t)
		var v := z + 0.05 + i * 0.005
		if (i + nr) % 2:
			m.n.rolle(Vector3(c, d, v - 0.004), minf(w, t) * 0.5, minf(w, t) * 0.5, 0.004, toene[1 + i % 3], Netz.GLATT, Netz.MATT, 14, Basis(Vector3.RIGHT, PI * 0.5))
		else:
			_k(m, c - w * 0.5, c + w * 0.5, d - t * 0.5, d + t * 0.5, v - 0.004, v, toene[1 + i % 3])


static func _pflanze(m: Dictionary, x: float, z: float, hoch: float, topf := WEISS) -> void:
	var n: RefCounted = m.n
	n.rolle(Vector3(x, 0, z), 0.18, 0.24, 0.42, topf, Netz.GLATT, Netz.LACK, 12)
	n.rolle(Vector3(x, 0.38, z), 0.2, 0.2, 0.045, Color(0.16, 0.11, 0.08), Netz.GLATT, Netz.MATT, 10)
	for i in 13:
		var w := i * 2.4 + x
		var r := Vector3(cos(w), 0, sin(w))
		var q := Vector3(-r.z, 0, r.x) * 0.09
		var h := 0.42 + (hoch - 0.6) * (0.35 + 0.65 * fposmod(i * 0.37, 1.0))
		var fuss := Vector3(x, 0.4, z)
		var a := fuss + r * 0.12 + Vector3.UP * (h - 0.42)
		var b := a + r * 0.42 + Vector3.UP * (0.2 - 0.02 * (i % 4))
		n.schlauch([fuss, a], 0.01, Color(0.25, 0.36, 0.14), Netz.MATT, 3)
		var f := Color(0.16, 0.36, 0.14).lightened(0.05 * (i % 4))
		for s: float in [1.0, -1.0]:
			Innen._v(n, a, a.lerp(b, 0.5) + q, b, a.lerp(b, 0.5) - q, Vector3.UP * s, f if s > 0.0 else f.darkened(0.25), Netz.GLATT)
	n.fest_duenn(Vector3(x, 0.3, z), Vector3(0.42, 0.6, 0.42))


static func _statue(m: Dictionary, x: float, z: float, farbe := GOLD) -> void:
	var n: RefCounted = m.n
	Innen._m(m, x - 0.22, x + 0.22, 0.0, 0.95, z - 0.22, z + 0.22, WEISS, Netz.GLATT, Netz.LACK)
	n.rolle(Vector3(x, 0.95, z), 0.13, 0.05, 0.12, farbe, Netz.GLATT, Netz.METALL, 10)
	var p := []
	for i in 13:
		var w := i * 0.75
		p.append(Vector3(x + cos(w) * 0.13, 1.05 + i * 0.05, z + sin(w) * 0.13))
	n.schlauch(p, 0.045, farbe, Netz.METALL, 6)
	n.kugel(Vector3(x, 1.78, z), Vector3.ONE * 0.1, farbe, Netz.GLATT, Netz.METALL, 10, 6)
	n.fest_duenn(Vector3(x, 1.4, z), Vector3(0.36, 0.9, 0.36))


## Billardtisch laengs x
static func _billard(m: Dictionary, x: float, z: float, oben: float) -> void:
	var n: RefCounted = m.n
	_k(m, x - 1.3, x + 1.3, 0.5, 0.78, z - 0.72, z + 0.72, NUSS, Netz.BRETTER, Netz.LACK)
	_k(m, x - 1.16, x + 1.16, 0.78, 0.785, z - 0.58, z + 0.58, Color(0.08, 0.36, 0.24), Netz.STOFF)
	for q: Array in [[-1.3, 1.3, -0.72, -0.58], [-1.3, 1.3, 0.58, 0.72], [-1.3, -1.16, -0.58, 0.58], [1.16, 1.3, -0.58, 0.58]]:
		_k(m, x + q[0], x + q[1], 0.78, 0.84, z + q[2], z + q[3], NUSS.lightened(0.05), Netz.BRETTER, Netz.LACK)
	for sx: float in [-1.12, 1.12]:
		for sz: float in [-0.54, 0.54]:
			_k(m, x + sx - 0.08, x + sx + 0.08, 0.0, 0.5, z + sz - 0.08, z + sz + 0.08, NUSS.darkened(0.2), Netz.BRETTER)
	for i in 12:
		var p := Vector3(x + 0.45 + 0.055 * (i % 4) * 1.6, 0.814, z - 0.13 + 0.09 * (i / 4) + 0.03 * (i % 4)) if i < 9 else Vector3(x - 0.7 + 0.31 * (i - 9), 0.814, z + 0.3 - 0.27 * (i - 9))
		n.kugel(p, Vector3.ONE * 0.029, [WEISS, Color(0.8, 0.6, 0.1), Color(0.1, 0.2, 0.6), Color(0.7, 0.1, 0.1), Color(0.35, 0.1, 0.4), Color(0.05, 0.05, 0.05)][(i + 6 - 9) % 6], Netz.GLATT, Netz.LACK, 7, 5)
	n.schlauch([Vector3(x - 1.25, 0.86, z - 0.2), Vector3(x - 0.1, 0.83, z + 0.1)], 0.011, HOLZ, Netz.LACK, 5)
	n.fest_duenn(Vector3(x, 0.42, z), Vector3(2.6, 0.84, 1.44))
	for s: float in [-0.7, 0.7]:
		_haenge(m, Vector3(x + s, 1.95, z), oben, s < 0.0)


## Bar an der Wand (z = 0): Flaschenwand mit Licht, davor der Tresen mit Hockern, dahinter jemand
static func _bar(m: Dictionary, L: float, oben: float, farbe: Color, platte: Color, licht := WARM) -> void:
	var n: RefCounted = m.n
	var h := L * 0.5
	Innen._m(m, -h, h, 0.0, 0.9, 0.0, 0.38, farbe, Netz.BRETTER)
	_k(m, -h, h, 0.9, 2.5, 0.0, 0.04, farbe.darkened(0.35), Netz.BRETTER)
	for y: float in [1.25, 1.65, 2.05]:
		_k(m, -h, h, y, y + 0.03, 0.04, 0.3, platte, Netz.GLATT, Netz.LACK)
		_k(m, -h + 0.02, h - 0.02, y - 0.03, y, 0.04, 0.07, licht, Netz.GLATT, Netz.LEUCHT)
	var zahl := int(L / 0.14)
	for r in 4:
		for i in zahl:
			if (i * 5 + r * 3) % 7 != 0:
				_flasche(n, Vector3(-h + 0.09 + i * 0.14, [0.9, 1.28, 1.68, 2.08][r], 0.18), Color.html(["#1f3a22", "#7a4a14", "#a8a49a", "#5a1418", "#22405a", "#c09030"][(i * 3 + r) % 6]), [WEISS, GOLD, DUNKEL][(i + r) % 3])
	Innen._m(m, -h, h, 0.0, 1.05, 1.5, 1.95, farbe, Netz.BRETTER)
	_k(m, -h - 0.06, h + 0.06, 1.05, 1.11, 1.42, 2.12, platte, Netz.GLATT, Netz.LACK)
	_k(m, -h + 0.05, h - 0.05, 0.12, 0.16, 1.95, 1.99, licht, Netz.GLATT, Netz.LEUCHT)
	var hocker := int(L / 1.0)
	for i in hocker:
		_hocker(m, (i - (hocker - 1) * 0.5) * 0.95, 2.4, farbe.darkened(0.3))
	for i in 5:
		_glas(n, Vector3(-h + 0.4 + i * (L - 0.8) / 4.0, 1.11, 1.8), [Color(0.85, 0.75, 0.4), Color(0.7, 0.2, 0.25), Color(0.3, 0.55, 0.6)][i % 3])
	for i in 2:
		_haenge(m, Vector3((i - 0.5) * L * 0.6, 2.0, 1.8), oben, i == 0)
	n.platz("verkauf", Vector3(0.2, 0, 0.95), 0.0)


## Offener Kleiderschrank an der Wand
static func _kleider(m: Dictionary, breit: float, hoch: float) -> void:
	var rng: RandomNumberGenerator = m.rng
	var h := breit * 0.5
	Innen._steht(m, -h, h, 0.0, hoch, 0.0, 0.58)
	_k(m, -h + 0.01, h - 0.01, 0.0, hoch - 0.005, 0.0, 0.03, NUSS.darkened(0.2), Netz.BRETTER)
	for y: float in [0.0, 0.42, hoch - 0.4, hoch - 0.04]:
		_k(m, -h + 0.01, h - 0.01, y + 0.005, y + 0.035, 0.03, 0.58, NUSS, Netz.BRETTER)
	for x: float in [-h, -0.02, h - 0.04]:
		_k(m, x, x + 0.04, 0.0, hoch, 0.02, 0.59, NUSS, Netz.BRETTER)
	m.n.schlauch([Vector3(-h, hoch - 0.5, 0.3), Vector3(h, hoch - 0.5, 0.3)], 0.013, GOLD, Netz.METALL)
	_k(m, -h + 0.05, h - 0.05, hoch - 0.43, hoch - 0.4, 0.5, 0.54, WARM, Netz.GLATT, Netz.LEUCHT)
	var x := -h + 0.1
	while x < h - 0.14:
		if absf(x + 0.03) > 0.1:
			var lang := rng.randf_range(0.7, 1.15)
			_k(m, x, x + 0.055, hoch - 0.54 - lang, hoch - 0.54, 0.09, 0.5, Color.html(["#16171a", "#e6e2da", "#2a3a56", "#6a1c26", "#b8a27a", "#4a4a4e", "#7c8a6a"][rng.randi() % 7]), Netz.STOFF)
		x += 0.085
	for i in int(breit / 0.3):
		var q := -h + 0.1 + i * 0.29
		if absf(q + 0.1) > 0.16:
			for s: float in [0.0, 0.11]:
				_k(m, q + s, q + s + 0.09, 0.46, 0.54, 0.18, 0.46, [WEISS, DUNKEL, Color(0.6, 0.12, 0.12), HOLZ][i % 4], Netz.GLATT, Netz.LACK)


## Offener Tresor an der Wand: Goldbarren und Geld
static func _tresor(m: Dictionary) -> void:
	var n: RefCounted = m.n
	var g := Color(0.26, 0.28, 0.3)
	_k(m, -0.42, 0.42, 0.0, 1.2, 0.0, 0.06, g, Netz.GLATT, Netz.METALL)
	for q: Array in [[-0.42, -0.34, 0.0, 1.2], [0.34, 0.42, 0.0, 1.2], [-0.34, 0.34, 0.0, 0.1], [-0.34, 0.34, 1.1, 1.2], [-0.34, 0.34, 0.58, 0.61]]:
		_k(m, q[0], q[1], q[2], q[3], 0.06, 0.6, g, Netz.GLATT, Netz.METALL)
	Innen._steht(m, -0.42, 0.42, 0.0, 1.2, 0.0, 0.6)
	for i in 12:
		var r := i / 4
		_k(m, -0.28 + (i % 4) * 0.15, -0.15 + (i % 4) * 0.15, 0.1 + r * 0.06, 0.155 + r * 0.06, 0.14, 0.42, Color(0.95, 0.72, 0.2), Netz.GLATT, Netz.METALL)
	for i in 15:
		var r := i / 5
		_k(m, -0.31 + (i % 5) * 0.125, -0.2 + (i % 5) * 0.125, 0.61 + r * 0.05, 0.655 + r * 0.05, 0.16, 0.4, Color(0.42, 0.56, 0.38))
		_k(m, -0.27 + (i % 5) * 0.125, -0.24 + (i % 5) * 0.125, 0.603 + r * 0.05, 0.663 + r * 0.05, 0.155, 0.405, WEISS)
	# Tuer steht offen
	_k(m, 0.42, 0.5, 0.04, 1.16, 0.6, 1.36, g.lightened(0.05), Netz.GLATT, Netz.METALL)
	n.rolle(Vector3(0.5, 0.62, 0.98), 0.13, 0.13, 0.03, STAHL, Netz.GLATT, Netz.METALL, 10, Basis(Vector3.BACK, -PI * 0.5))
	n.fest_duenn(Vector3(0.46, 0.6, 0.98), Vector3(0.1, 1.2, 0.76))
	_k(m, -0.3, 0.3, 1.07, 1.1, 0.5, 0.54, WARM, Netz.GLATT, Netz.LEUCHT)


## Weinregal an der Wand
static func _wein(m: Dictionary, breit: float, hoch: float) -> void:
	var h := breit * 0.5
	Innen._steht(m, -h, h, 0.0, hoch, 0.0, 0.36)
	_k(m, -h + 0.01, h - 0.01, 0.0, hoch - 0.005, 0.0, 0.03, NUSS.darkened(0.35), Netz.BRETTER)
	for y in 7:
		var q := 0.1 + y * 0.36
		_k(m, -h, h, q - 0.04, q, 0.03, 0.34, NUSS, Netz.BRETTER)
		for i in int(breit / 0.13):
			if (i * 7 + y * 5) % 9 != 0:
				m.n.rolle(Vector3(-h + 0.1 + i * 0.13, q + 0.045, 0.05), 0.04, 0.04, 0.2, Color(0.1, 0.16, 0.09), Netz.GLATT, Netz.LACK, 6, Basis(Vector3.RIGHT, PI * 0.5))
				m.n.rolle(Vector3(-h + 0.1 + i * 0.13, q + 0.045, 0.25), 0.036, 0.013, 0.1, Color.html(["#6a1c26", "#c09030", "#e6e2da"][(i + y) % 3]), Netz.GLATT, Netz.MATT, 6, Basis(Vector3.RIGHT, PI * 0.5))
	for x: float in [-h, 0.0, h]:
		_k(m, x - 0.03, x + 0.03, 0.0, hoch + 0.01, 0.02, 0.37, NUSS, Netz.BRETTER)
	_k(m, -h, h, hoch - 0.06, hoch, 0.03, 0.35, NUSS, Netz.BRETTER)
	_k(m, -h + 0.03, h - 0.03, hoch - 0.09, hoch - 0.06, 0.28, 0.32, WARM, Netz.GLATT, Netz.LEUCHT)


## Vorhaenge links und rechts eines Fensters an der Wand
static func _vorhang(m: Dictionary, a: float, b: float, hoch: float, farbe: Color) -> void:
	for s: Array in [[a, a + 0.5], [b - 0.5, b]]:
		for i in 6:
			var x0 := lerpf(s[0], s[1], i / 6.0)
			var x1 := lerpf(s[0], s[1], (i + 1) / 6.0)
			var z0 := 0.08 + 0.05 * (i % 2)
			var z1 := 0.08 + 0.05 * ((i + 1) % 2)
			for r: float in [-1.0, 1.0]:
				Innen._v(m.n, Vector3(x0, 0.02, z0), Vector3(x1, 0.02, z1), Vector3(x1, hoch, z1), Vector3(x0, hoch, z0), Vector3(0, 0, r), farbe.darkened(0.12 * (i % 2)), Netz.STOFF)
	m.n.schlauch([Vector3(a - 0.05, hoch + 0.02, 0.1), Vector3(b + 0.05, hoch + 0.02, 0.1)], 0.018, GOLD, Netz.METALL)


## Boxenturm
static func _box(m: Dictionary, x: float, z: float, dreh: float) -> void:
	var alt := _an(m, x, z, dreh)
	Innen._m(m, -0.36, 0.36, 0.0, 1.9, -0.35, 0.3, Color(0.07, 0.07, 0.08))
	for q: Array in [[0.45, 0.27], [1.08, 0.27], [1.6, 0.14]]:
		m.n.rolle(Vector3(0, q[0], 0.3), q[1], q[1], 0.02, Color(0.2, 0.2, 0.22), Netz.GLATT, Netz.METALL, 14, Basis(Vector3.RIGHT, PI * 0.5))
		m.n.rolle(Vector3(0, q[0], 0.32), q[1] * 0.82, q[1] * 0.3, 0.02, Color(0.03, 0.03, 0.03), Netz.GLATT, Netz.MATT, 14, Basis(Vector3.RIGHT, PI * 0.5))
	_zurueck(m, alt)


## Pult mit zwei Plattentellern, dahinter der DJ (Blick +z)
static func _dj(m: Dictionary, x: float, z: float, dreh: float) -> void:
	var n: RefCounted = m.n
	var alt := _an(m, x, z, dreh)
	Innen._m(m, -1.1, 1.1, 0.0, 1.0, -0.3, 0.35, Color(0.08, 0.08, 0.1), Netz.GLATT, Netz.LACK)
	for i in 5:
		_k(m, -1.0 + i * 0.41, -0.65 + i * 0.41, 0.15, 0.85, 0.35, 0.36, [Color(1.0, 0.2, 0.6), Color(0.3, 0.6, 1.0)][i % 2], Netz.GLATT, Netz.LEUCHT)
	for s: float in [-0.6, 0.6]:
		_k(m, s - 0.26, s + 0.26, 1.0, 1.06, -0.24, 0.24, Color(0.25, 0.25, 0.27), Netz.GLATT, Netz.METALL)
		n.rolle(Vector3(s, 1.06, 0), 0.2, 0.2, 0.02, Color(0.03, 0.03, 0.03), Netz.GLATT, Netz.LACK, 16)
		n.rolle(Vector3(s, 1.08, 0), 0.06, 0.06, 0.006, Color(1.0, 0.3, 0.5), Netz.GLATT, Netz.LEUCHT, 10)
	_k(m, -0.28, 0.28, 1.0, 1.08, -0.24, 0.24, Color(0.12, 0.12, 0.13))
	for i in 12:
		_k(m, -0.22 + (i % 4) * 0.13, -0.18 + (i % 4) * 0.13, 1.08, 1.1, -0.17 + (i / 4) * 0.13, -0.13 + (i / 4) * 0.13, [Color(0.3, 1.0, 0.5), Color(1.0, 0.7, 0.2), Color(1.0, 0.2, 0.3)][(i * 5) % 3], Netz.GLATT, Netz.LEUCHT)
	n.platz("tanzen", Vector3(0, 0, -0.75), 0.0)
	n.platz("musik", Vector3(0, 1.0, 0))
	_zurueck(m, alt)


## Tanzflaeche aus leuchtenden Platten
static func _tanz(m: Dictionary, x: float, z: float, nx: int, nz: int) -> void:
	var a := x - nx * 0.4
	var b := z - nz * 0.4
	_k(m, a - 0.08, x + nx * 0.4 + 0.08, 0.0, 0.03, b - 0.08, z + nz * 0.4 + 0.08, Color(0.06, 0.06, 0.07), Netz.GLATT, Netz.LACK)
	for i in nx:
		for j in nz:
			_k(m, a + i * 0.8 + 0.02, a + i * 0.8 + 0.78, 0.03, 0.045, b + j * 0.8 + 0.02, b + j * 0.8 + 0.78, [Color(0.75, 0.12, 0.45), Color(0.12, 0.3, 0.75), Color(0.45, 0.14, 0.7), Color(0.1, 0.5, 0.55)][(i * 3 + j * 5 + i * j) % 4], Netz.GLATT, Netz.LEUCHT)


## Laufband (Blick +z)
static func _laufband(m: Dictionary, x: float, z: float) -> void:
	_k(m, x - 0.4, x + 0.4, 0.04, 0.2, z - 0.9, z + 0.8, DUNKEL, Netz.GLATT, Netz.LACK)
	_k(m, x - 0.27, x + 0.27, 0.2, 0.21, z - 0.88, z + 0.6, Color(0.2, 0.2, 0.21), Netz.STOFF)
	for s: float in [-0.36, 0.36]:
		m.n.schlauch([Vector3(x + s, 0.2, z + 0.68), Vector3(x + s, 1.15, z + 0.78), Vector3(x + s, 0.95, z + 0.2)], 0.025, STAHL, Netz.METALL)
	_k(m, x - 0.36, x + 0.36, 1.1, 1.42, z + 0.76, z + 0.8, DUNKEL)
	_k(m, x - 0.2, x + 0.2, 1.16, 1.38, z + 0.755, z + 0.76, Color(0.25, 0.7, 0.6), Netz.GLATT, Netz.LEUCHT)
	m.n.fest_duenn(Vector3(x, 0.1, z - 0.05), Vector3(0.8, 0.2, 1.7))
	m.n.fest_duenn(Vector3(x, 0.7, z + 0.78), Vector3(0.8, 1.4, 0.12))


static func _hanteln(m: Dictionary, breit: float) -> void:
	Innen._m(m, -breit * 0.5, breit * 0.5, 0.3, 0.36, 0.05, 0.45, DUNKEL, Netz.GLATT, Netz.METALL)
	_k(m, -breit * 0.5, breit * 0.5, 0.7, 0.76, 0.05, 0.4, DUNKEL, Netz.GLATT, Netz.METALL)
	Innen._steht(m, -breit * 0.5, breit * 0.5, 0.0, 0.9, 0.05, 0.45)
	for s: float in [-1.0, 1.0]:
		_k(m, s * (breit * 0.5 - 0.05) - 0.04, s * (breit * 0.5 - 0.05) + 0.04, 0.0, 0.7, 0.1, 0.4, DUNKEL.lightened(0.06), Netz.GLATT, Netz.METALL)
	for r in 2:
		var zahl := int(breit / 0.34)
		for i in zahl:
			var x := -breit * 0.5 + 0.2 + i * 0.33
			var y: float = [0.36, 0.76][r] + 0.075
			for z: float in [0.08, 0.28]:
				m.n.rolle(Vector3(x, y, z), 0.075, 0.075, 0.1, Color(0.2, 0.2, 0.22), Netz.GLATT, Netz.MATT, 8, Basis(Vector3.RIGHT, PI * 0.5))
			m.n.rolle(Vector3(x, y, 0.18), 0.018, 0.018, 0.1, STAHL, Netz.GLATT, Netz.METALL, 6, Basis(Vector3.RIGHT, PI * 0.5), false)


## Kronleuchter, Mitte bei p, Decke bei oben
static func _krone(m: Dictionary, p: Vector3, oben: float) -> void:
	var n: RefCounted = m.n
	n.schlauch([p + Vector3(0, 0.3, 0), Vector3(p.x, oben, p.z)], 0.015, GOLD, Netz.METALL)
	n.rolle(p, 0.05, 0.05, 0.35, GOLD, Netz.GLATT, Netz.METALL, 8)
	for i in 10:
		var w := TAU * i / 10.0
		var r := Vector3(cos(w), 0, sin(w)) * (0.62 if i % 2 else 0.42)
		n.schlauch([p + Vector3(0, 0.1, 0), p + r * 0.6 - Vector3(0, 0.06, 0), p + r + Vector3(0, 0.06, 0)], 0.014, GOLD, Netz.METALL, 4)
		n.kugel(p + r + Vector3(0, 0.15, 0), Vector3(0.035, 0.07, 0.035), WARM, Netz.GLATT, Netz.LEUCHT, 6, 5)
	_lampe(m, p + Vector3(0, -0.2, 0))


# ---------------------------------------------------------------- Die Haeuser

static func baue(name: String) -> Dictionary:
	var m := Innen._neu(900 + HAEUSER.keys().find(name))
	match name:
		"villa_kubus": _kubus(m, Color(0.88, 0.87, 0.84), Color(0.62, 0.48, 0.33), Color(0.76, 0.74, 0.7), Color(0.24, 0.34, 0.38))
		"villa_block": _kubus(m, Color(0.62, 0.58, 0.52), Color(0.32, 0.23, 0.16), Color(0.24, 0.24, 0.26), Color(0.5, 0.16, 0.13))
		"villa_glas": _pavillon(m, "glas")
		"villa_party": _pavillon(m, "party")
		"villa_club": _pavillon(m, "club")
		"villa_casa": _spanisch(m, Color(0.9, 0.84, 0.72), Color(0.62, 0.3, 0.18), Color(0.24, 0.34, 0.5))
		"villa_palma": _spanisch(m, Color(0.86, 0.72, 0.58), Color(0.44, 0.27, 0.16), Color(0.2, 0.42, 0.32))
	Kram.setze(m.n, Transform3D())
	return m


static func _auf(m: Dictionary, y: float) -> void:
	Kram.setze(m.n, Transform3D(Basis(), Vector3(0, y, 0)))


static func _kubus(m: Dictionary, wand: Color, holz: Color, stein: Color, akzent: Color) -> void:
	var n: RefCounted = m.n
	_huelle(m, "kubus", [[wand, stein, Netz.BETON, WEISS, wand.darkened(0.08)], [wand, holz, Netz.BRETTER, WEISS, wand.darkened(0.08)]])
	# --- unten
	_auf(m, 0.12)
	var oben := 3.33
	_trenn(m, "x", -3.75, 1.9, 7.7, oben, [], akzent, NUSS)
	Kram.setze(n, Transform3D())
	_treppe(m, 1.95, 7.7, -3.69, -2.3, 0.12, 3.96, holz.lightened(0.1), WEISS, NUSS)
	_auf(m, 0.12)
	# Weinkeller hinter der Treppe
	var alt := _an(m, 5.0, -5.2, 0.0)
	_wein(m, 4.8, 2.7)
	_zurueck(m, alt)
	_spot(m, 3.4, -4.4, oben)
	_spot(m, 6.4, -4.4, oben, false)
	# Kueche rechts
	alt = _an(m, 7.7, 1.3, -PI * 0.5)
	_zeile(m, 6.0, Color(0.2, 0.25, 0.26) if akzent.b > 0.3 else Color(0.8, 0.78, 0.73), MARMOR if akzent.b > 0.3 else DUNKEL)
	_zurueck(m, alt)
	_insel(m, 5.2, 1.4, 2.8, holz.darkened(0.15), MARMOR, oben)
	n.platz("verkauf", Vector3(6.3, 0, 1.2), -PI * 0.5)
	_esstisch(m, 1.6, 2.3, 3, NUSS, akzent)
	_haenge(m, Vector3(1.6, 1.85, 1.7), oben)
	_haenge(m, Vector3(1.6, 1.85, 2.9), oben, false)
	# Wohnzimmer mit Kamin
	alt = _an(m, -8.2, -5.2, 0.0)
	_kamin(m, oben, Color(0.5, 0.48, 0.45) if akzent.b > 0.3 else Color(0.2, 0.2, 0.21), Netz.STEINE, 2.6)
	_zurueck(m, alt)
	alt = _an(m, -8.2, -4.7, 0.0)
	_tv(m, 1.9, false)
	_zurueck(m, alt)
	_teppich(m, -8.2, -2.2, 4.6, 3.4, akzent.lerp(WEISS, 0.55), akzent)
	_sofa(m, -8.2, -0.7, PI, 3.2, Color(0.7, 0.67, 0.6) if akzent.b > 0.3 else Color(0.22, 0.22, 0.24), 2, akzent)
	_sofa(m, -10.9, -2.4, PI * 0.5, 1.8, Color(0.7, 0.67, 0.6) if akzent.b > 0.3 else Color(0.22, 0.22, 0.24), 0, akzent)
	_sofa(m, -5.7, -2.4, -PI * 0.5, 0.9, akzent, 0)
	_tischchen(m, -8.2, -2.4, 1.3, 0.8, MARMOR)
	_fluegel(m, -10.0, 2.4, 0.5)
	_spot(m, -9.8, 1.4, oben)
	_spot(m, -5.6, 0.6, oben)
	_spot(m, -0.6, -3.0, oben)
	_pflanze(m, -12.2, 4.2, 1.9)
	_pflanze(m, -4.0, 4.2, 1.6, DUNKEL)
	_pflanze(m, 7.2, 4.2, 1.5, GOLD)
	_statue(m, -2.0, -4.6)
	_statue(m, 1.4, -4.6, STAHL)
	alt = _an(m, -5.9, -5.2, 0.0)
	_bild(m, 0.0, 1.75, 1.1, 1.5, 0)
	_zurueck(m, alt)
	n.platz("sekt", Vector3(-3.4, 0, 1.0), 2.2)
	n.platz("handy", Vector3(-0.6, 0, 3.6), 0.0)
	# --- oben
	_auf(m, 3.96)
	oben = 3.15
	_brust(m, Vector3(3.3, 0.02, -2.26), Vector3(7.7, 0.02, -2.26), NUSS)
	_brust(m, Vector3(3.26, 0.02, -3.68), Vector3(3.26, 0.02, -2.26), NUSS)
	_trenn(m, "x", -0.4, 8.06, 13.7, oben, [], akzent, MARMOR.darkened(0.06))
	_trenn(m, "z", 9.2, -3.7, -0.46, oben, [[-2.6, -1.5]], MARMOR.darkened(0.06), wand)
	_trenn(m, "z", 8.0, -0.46, 8.2, oben, [[5.2, 6.7]], wand, wand)
	# Bad
	_wanne(m, 12.7, -2.1)
	alt = _an(m, 10.7, -0.46, PI)
	_waschtisch(m, NUSS)
	_zurueck(m, alt)
	alt = _an(m, 9.26, -3.1, PI * 0.5)
	_wc(m)
	_zurueck(m, alt)
	_teppich(m, 11.4, -2.1, 1.1, 1.6, WEISS, WEISS.darkened(0.1))
	_spot(m, 11.2, -2.0, oben)
	# Schlafzimmer
	alt = _an(m, 11.2, -0.34, 0.0)
	_bett(m, akzent, NUSS)
	_bild(m, 0.0, 2.0, 1.9, 0.9, 1)
	_zurueck(m, alt)
	_teppich(m, 11.2, 2.1, 3.4, 2.0, akzent.lerp(WEISS, 0.6), WEISS.darkened(0.12))
	alt = _an(m, 8.06, 2.6, PI * 0.5)
	_kleider(m, 3.6, 2.5)
	_zurueck(m, alt)
	alt = _an(m, 8.06, 7.4, PI * 0.5)
	_tresor(m)
	_zurueck(m, alt)
	_sofa(m, 12.6, 6.6, -PI * 0.5 - 0.5, 0.9, akzent, 0)
	_pflanze(m, 13.2, 4.9, 1.7)
	_spot(m, 11.0, 3.4, oben)
	_spot(m, 9.6, 6.6, oben)
	# Spielzimmer
	_billard(m, 0.6, 5.4, oben)
	alt = _an(m, -0.6, -3.7, 0.0)
	_buecher(m, 5.6, 2.6, NUSS)
	_zurueck(m, alt)
	_teppich(m, 4.9, 1.2, 3.6, 3.0, akzent.lerp(WEISS, 0.45), akzent)
	_sofa(m, 4.9, 0.0, 0.0, 2.4, akzent.lerp(DUNKEL, 0.3), 1)
	_tischchen(m, 4.9, 1.5, 1.1, 0.7, MARMOR)
	alt = _an(m, 7.94, 2.2, -PI * 0.5)
	_bild(m, 0.0, 1.7, 1.8, 1.2, 2)
	_zurueck(m, alt)
	_spot(m, 5.0, 2.4, oben)
	_spot(m, 0.0, -1.0, oben)
	_spot(m, 8.6, -2.0, oben, false)
	_pflanze(m, 7.4, 7.6, 1.8, DUNKEL)
	_pflanze(m, -3.2, 7.6, 1.8)
	n.platz("sekt", Vector3(2.6, 0, 6.6), -2.6)


static func _pavillon(m: Dictionary, art: String) -> void:
	var n: RefCounted = m.n
	var party := art == "party"
	var club := art == "club"
	var wand: Color = {"glas": Color(0.86, 0.85, 0.8), "party": Color(0.4, 0.34, 0.5), "club": Color(0.24, 0.32, 0.27)}[art]
	var boden: Color = {"glas": Color(0.6, 0.45, 0.3), "party": Color(0.42, 0.4, 0.46), "club": Color(0.42, 0.27, 0.16)}[art]
	var decke: Color = {"glas": Color(0.7, 0.52, 0.34), "party": Color(0.3, 0.27, 0.38), "club": WEISS}[art]
	var stoff: Color = {"glas": Color(0.72, 0.68, 0.58), "party": Color(0.5, 0.12, 0.3), "club": Color(0.34, 0.17, 0.1)}[art]
	var schicht := Netz.BETON if party else Netz.BRETTER
	_huelle(m, "pavillon", [[wand, boden, schicht, decke, wand], [wand, boden, Netz.BRETTER, WEISS if not party else decke, wand.darkened(0.06)]])
	if party:
		m.licht = []
	_auf(m, 0.12)
	var oben := 3.33
	# Schrankwand hinter der Treppe
	_k(m, -8.9, -2.95, 0.0, oben, -4.7, -3.9, NUSS if not party else DUNKEL, Netz.BRETTER)
	Innen._f(n, -8.9, -2.95, 0.0, oben, -4.7, -3.9)
	Kram.setze(n, Transform3D())
	_treppe(m, -3.0, -8.9, -3.9, -2.55, 0.12, 4.02, boden.lightened(0.12) if not party else Color(0.4, 0.4, 0.44), wand.lightened(0.04), NUSS if not party else STAHL)
	_auf(m, 0.12)
	# Kamin aus Naturstein (steht auch draussen)
	var alt := _an(m, 5.0, -4.7, 0.0)
	_kamin(m, oben, Color(0.55, 0.48, 0.4), Netz.STEINE, 2.6)
	_zurueck(m, alt)
	for x: float in [-13.2, 13.2]:
		_pflanze(m, x, 4.2, 2.0, DUNKEL if party else WEISS)
	_pflanze(m, -0.2, 4.2, 1.6, GOLD)
	alt = _an(m, 0.8, -4.7, 0.0)
	_bild(m, 0.2, 1.75, 1.3, 1.6, 3 if club else 1)
	_zurueck(m, alt)
	match art:
		"glas":
			alt = _an(m, -13.7, 0.0, PI * 0.5)
			_zeile(m, 6.6, Color(0.42, 0.5, 0.44), MARMOR)
			_zurueck(m, alt)
			_insel(m, -10.9, 0.2, 3.0, NUSS, MARMOR, oben)
			n.platz("verkauf", Vector3(-12.3, 0, 0.6), PI * 0.5)
			_esstisch(m, -6.0, 1.6, 4, NUSS, Color(0.24, 0.3, 0.28), 1)
			_haenge(m, Vector3(-6.0, 1.85, 0.8), oben)
			_haenge(m, Vector3(-6.0, 1.85, 2.4), oben, false)
			_teppich(m, 5.0, -1.4, 5.0, 3.8, Color(0.76, 0.72, 0.62), Color(0.36, 0.42, 0.36))
			_sofa(m, 5.0, 0.5, PI, 3.2, stoff, 2, Color(0.3, 0.42, 0.34))
			_sofa(m, 2.2, -1.5, PI * 0.5, 1.8, stoff, 0, Color(0.3, 0.42, 0.34))
			_sofa(m, 7.9, -1.5, -PI * 0.5, 0.9, Color(0.32, 0.42, 0.35), 1)
			_tischchen(m, 5.0, -1.5, 1.4, 0.8, NUSS)
			_fluegel(m, 11.0, 1.2, -2.3)
			_statue(m, 9.6, -4.1)
			n.platz("sekt", Vector3(9.2, 0, 3.4), 0.4)
			for q: Array in [[-1.6, -2.8, true], [5.0, 2.4, true], [10.6, -1.6, true], [0.0, 2.0, true]]:
				_spot(m, q[0], q[1], oben, q[2])
		"party":
			alt = _an(m, -13.7, 0.4, PI * 0.5)
			_bar(m, 6.0, oben, Color(0.1, 0.1, 0.12), Color(0.75, 0.2, 0.55), Color(1.0, 0.35, 0.7))
			_zurueck(m, alt)
			_tanz(m, 8.0, 0.0, 7, 8)
			_dj(m, 12.2, 0.0, -PI * 0.5)
			for z: float in [-2.6, 2.6]:
				_box(m, 12.9, z, -PI * 0.5)
			_sofa(m, -7.6, 3.9, PI, 3.2, stoff, 2, STAHL)
			_sofa(m, -4.0, 3.9, PI, 2.2, stoff, 1, STAHL)
			_tischchen(m, -7.6, 2.5, 1.5, 0.7, DUNKEL)
			_tischchen(m, -4.0, 2.5, 1.1, 0.7, DUNKEL)
			_sofa(m, 2.2, -2.4, PI * 0.5, 1.8, stoff, 0, STAHL)
			for i in 14:
				_flasche(n, Vector3(-8.2 + (i % 7) * 0.12 + (3.6 if i > 6 else 0.0), 0.4, 2.32 + 0.09 * (i % 3)), [Color(0.12, 0.2, 0.1), Color(0.5, 0.4, 0.12), Color(0.7, 0.72, 0.74)][i % 3], [GOLD, WEISS][i % 2])
			# Diskokugel und bunte Lichter
			n.schlauch([Vector3(8.0, 2.9, 0), Vector3(8.0, oben, 0)], 0.012, STAHL, Netz.METALL)
			n.kugel(Vector3(8.0, 2.65, 0), Vector3.ONE * 0.3, Color(0.85, 0.87, 0.9), Netz.GLATT, Netz.METALL, 14, 9)
			for i in 20:
				var w := i * 2.4
				var h := 0.9 - 1.8 * i / 19.0
				var r := sqrt(1.0 - h * h)
				n.kugel(Vector3(8.0, 2.65, 0) + Vector3(cos(w) * r, h, sin(w) * r) * 0.29, Vector3.ONE * 0.03, WEISS, Netz.GLATT, Netz.LEUCHT, 4, 3)
			for z: float in [-3.2, 3.2]:
				_k(m, 3.0, 13.0, oben - 0.08, oben - 0.03, z - 0.03, z + 0.03, Color(1.0, 0.25, 0.65) if z < 0.0 else Color(0.3, 0.55, 1.0), Netz.GLATT, Netz.LEUCHT)
			_k(m, -13.0, -9.5, oben - 0.08, oben - 0.03, 3.6, 3.66, Color(0.7, 0.3, 1.0), Netz.GLATT, Netz.LEUCHT)
			for p: Vector3 in [Vector3(6.4, 2.6, -1.8), Vector3(9.8, 2.6, 1.8), Vector3(-6.0, 2.6, 2.0), Vector3(-1.4, 2.6, -1.6)]:
				_lampe(m, p)
			for p: Array in [[6.2, -1.4, 0.8], [7.4, 1.3, 2.6], [8.9, -0.6, -1.9], [9.7, 1.9, 1.2], [6.6, 0.4, -0.6]]:
				n.platz("tanzen", Vector3(p[0], 0.045, p[1]), p[2])
			n.platz("sekt", Vector3(-10.4, 0, -1.2), 1.2)
			n.platz("sekt", Vector3(-9.6, 0, -0.8), -1.9)
			# Becher und Konfetti am Boden
			for i in 60:
				var p := Vector3(m.rng.randf_range(-9.0, 12.0), 0.052 + 0.0005 * i, m.rng.randf_range(-2.0, 4.0))
				var w: float = m.rng.randf() * TAU
				var a := Vector3(cos(w), 0, sin(w)) * 0.035
				var b := Vector3(-a.z, 0, a.x)
				n.platte(p - a - b, p + b - a, p + a + b, p + a - b, [Color(1, 0.3, 0.6), Color(0.3, 0.7, 1), GOLD, WEISS][i % 4])
		"club":
			alt = _an(m, -13.7, 0.4, PI * 0.5)
			_bar(m, 6.0, oben, NUSS, Color(0.16, 0.2, 0.17))
			_zurueck(m, alt)
			# Empfang
			Innen._m(m, 1.0, 1.7, 0.0, 1.05, -3.4, -1.0, NUSS, Netz.BRETTER)
			_k(m, 0.92, 1.78, 1.05, 1.11, -3.48, -0.92, MARMOR, Netz.GLATT, Netz.LACK)
			_k(m, 1.2, 1.24, 1.11, 1.45, -2.6, -2.1, DUNKEL)
			n.platz("verkauf", Vector3(2.3, 0, -2.2), -PI * 0.5)
			_teppich(m, 6.4, -1.2, 5.4, 3.8, Color(0.5, 0.2, 0.14), GOLD.darkened(0.2))
			_sofa(m, 6.4, 0.7, PI, 3.2, stoff, 2, Color(0.24, 0.36, 0.28))
			_sofa(m, 9.2, -1.4, -PI * 0.5, 1.8, stoff, 1, Color(0.24, 0.36, 0.28))
			_tischchen(m, 6.4, -1.4, 1.4, 0.8, NUSS)
			_billard(m, -6.0, 1.6, oben)
			n.platz("handy", Vector3(-3.9, 0, 2.6), -2.0)
			n.platz("sekt", Vector3(-10.2, 0, 1.8), 2.6)
			n.platz("sekt", Vector3(-9.5, 0, 1.2), -0.8)
			# Vitrine mit Pokalen
			alt = _an(m, 13.7, 0.0, -PI * 0.5)
			Innen._m(m, -2.6, 2.6, 0.0, 0.8, 0.0, 0.5, NUSS, Netz.BRETTER)
			for i in 9:
				var x := -2.3 + i * 0.575
				var g := 0.26 + 0.08 * ((i * 5) % 4)
				var f := GOLD if i % 3 else STAHL
				_k(m, x - 0.1, x + 0.1, 0.8, 0.88, 0.14, 0.34, DUNKEL)
				n.rolle(Vector3(x, 0.88, 0.24), 0.07, 0.02, g * 0.4, f, Netz.GLATT, Netz.METALL, 8)
				n.rolle(Vector3(x, 0.88 + g * 0.4, 0.24), 0.03, 0.12, g, f, Netz.GLATT, Netz.METALL, 10)
			_zurueck(m, alt)
			_statue(m, 12.0, -4.1)
			for q: Array in [[-1.6, -2.8, true], [6.4, 1.6, true], [11.0, -1.0, true], [0.0, 2.2, true], [-9.4, 3.6, false]]:
				_spot(m, q[0], q[1], oben, q[2])
	# --- oben
	_auf(m, 4.02)
	oben = 2.93
	_brust(m, Vector3(-8.9, 0.02, -2.51), Vector3(-4.4, 0.02, -2.51), NUSS if not party else STAHL)
	_brust(m, Vector3(-4.36, 0.02, -3.88), Vector3(-4.36, 0.02, -2.51), NUSS if not party else STAHL)
	if club:
		for i in 3:
			_laufband(m, -9.6 + i * 1.3, 1.6)
		alt = _an(m, -1.3, -0.6, -PI * 0.5)
		_k(m, -2.6, 2.6, 0.2, 2.4, 0.0, 0.03, Color(0.6, 0.68, 0.72), Netz.GLATT, Netz.METALL)
		_zurueck(m, alt)
		alt = _an(m, -1.25, -0.6, -PI * 0.5)
		_hanteln(m, 4.0)
		_zurueck(m, alt)
		_teppich(m, -4.2, 0.2, 2.6, 2.2, Color(0.14, 0.14, 0.15), Color(0.2, 0.2, 0.22))
		_k(m, -4.45, -4.1, 0.34, 0.46, -0.5, 0.8, Color(0.5, 0.12, 0.1), Netz.STOFF)
		_k(m, -4.34, -4.2, 0.03, 0.34, -0.3, 0.6, STAHL, Netz.GLATT, Netz.METALL)
		n.fest_duenn(Vector3(-4.27, 0.24, 0.15), Vector3(0.4, 0.46, 1.3))
		for p: Array in [[-8.3, 0.0], [-4.0, 1.6], [-2.6, -2.4]]:
			_spot(m, p[0], p[1], oben)
		n.platz("handy", Vector3(-6.0, 0, 0.6), 0.5)
	else:
		alt = _an(m, -1.3, 0.4, -PI * 0.5)
		_bett(m, stoff.lerp(Color(0.2, 0.3, 0.28), 0.5 if not party else 0.0), NUSS if not party else DUNKEL)
		_bild(m, 0.0, 2.05, 1.9, 0.85, 2)
		_zurueck(m, alt)
		_teppich(m, -3.4, 0.4, 2.2, 3.2, WEISS, WEISS.darkened(0.2))
		_wanne(m, -9.7, 0.9)
		_teppich(m, -8.7, 1.0, 0.8, 1.5, WEISS, WEISS.darkened(0.1))
		alt = _an(m, -2.4, -3.9, 0.0)
		_kleider(m, 2.0, 2.4)
		_zurueck(m, alt)
		_sofa(m, -7.2, -1.9, 0.0, 1.8, stoff, 1 if party else 0)
		_pflanze(m, -10.3, 2.6, 1.7)
		_pflanze(m, -1.7, 2.7, 1.6)
		for p: Array in [[-8.6, 0.2], [-3.6, 1.2], [-3.4, -2.8]]:
			_spot(m, p[0], p[1], oben)
	if party:
		# erst die Farben fuer den Kamin, dann der Tanzboden
		m.licht = [Color(1.0, 0.6, 0.3)]
		var bunt := [Color(1.0, 0.75, 0.9), Color(1.0, 0.75, 0.9), Color(1.0, 0.3, 0.7), Color(0.35, 0.5, 1.0), Color(0.75, 0.4, 1.0), Color(0.5, 0.6, 1.0)]
		for i in range(1, m.lampen.size()):
			m.licht.append(bunt[mini(i, bunt.size()) - 1] if i <= bunt.size() else Color(1.0, 0.7, 0.85))


static func _spanisch(m: Dictionary, wand: Color, fliese: Color, akzent: Color) -> void:
	var n: RefCounted = m.n
	var holz := Color(0.36, 0.22, 0.13)
	_huelle(m, "spanisch", [[wand, fliese, Netz.STEINE, WEISS, wand.lightened(0.05)], [wand, holz.lightened(0.12), Netz.BRETTER, WEISS, wand.lightened(0.05)]])
	_treppe(m, -1.5, -6.6, -5.2, -3.9, 0.12, 3.6, holz.lightened(0.1), wand.lightened(0.08), holz)
	_auf(m, 0.12)
	var oben := 3.28
	# dunkle Deckenbalken
	for x: float in [-7.2, 2.9, 4.4, 5.9, 7.3]:
		_k(m, x - 0.1, x + 0.1, oben - 0.2, oben + 0.03, -5.2 if x > 0.0 else -3.8, 4.2, holz, Netz.BRETTER)
	for x: float in [-5.4, -3.6]:
		_k(m, x - 0.1, x + 0.1, oben - 0.2, oben + 0.03, -3.8, 4.2, holz, Netz.BRETTER)
	# Salon links mit Kamin
	var alt := _an(m, -7.7, 0.6, PI * 0.5)
	_kamin(m, oben - 0.02, WEISS, Netz.PUTZ, 2.0)
	_bild(m, 0.0, 2.1, 1.2, 0.9, 3, 0.5)
	_zurueck(m, alt)
	_teppich(m, -5.0, 0.6, 3.4, 3.6, akzent.lerp(WEISS, 0.3), Color(0.6, 0.24, 0.16))
	_sofa(m, -3.4, 0.6, -PI * 0.5, 2.4, Color(0.72, 0.62, 0.48), 1, akzent)
	_sofa(m, -5.2, -1.5, 0.0, 1.8, akzent, 1)
	_sofa(m, -5.2, 3.2, PI, 0.9, akzent, 0)
	_tischchen(m, -5.2, 0.6, 0.8, 1.3, holz)
	# Esszimmer und Kueche rechts
	alt = _an(m, 7.7, -0.6, -PI * 0.5)
	_zeile(m, 6.2, akzent.lerp(WEISS, 0.15), Color(0.85, 0.78, 0.64))
	_zurueck(m, alt)
	_esstisch(m, 4.3, 0.8, 4, holz.lightened(0.05), Color(0.62, 0.5, 0.36), 1)
	_haenge(m, Vector3(4.3, 1.9, 0.0), oben)
	_haenge(m, Vector3(4.3, 1.9, 1.7), oben, false)
	n.platz("verkauf", Vector3(6.4, 0, -1.6), -1.2)
	alt = _an(m, 1.75, -5.2, 0.0)
	_bild(m, 0.0, 1.8, 0.9, 1.2, 0)
	_zurueck(m, alt)
	_statue(m, 4.7, -4.7)
	_pflanze(m, -7.1, -3.0, 1.7, fliese)
	_pflanze(m, 1.5, 3.8, 1.6, fliese)
	_pflanze(m, -1.6, 3.8, 1.6, fliese)
	_teppich(m, 0.0, -1.6, 2.2, 4.2, Color(0.55, 0.16, 0.12), GOLD.darkened(0.15))
	n.platz("sekt", Vector3(1.3, 0, 1.6), -1.0)
	_spot(m, 0.0, 2.2, oben)
	_spot(m, -4.6, 2.2, oben)
	# --- oben: Galerie um die Halle
	_auf(m, 3.6)
	oben = 3.32
	_krone(m, Vector3(0, 0.3, -2.0), oben)
	_brust(m, Vector3(-6.6, 0.02, -3.86), Vector3(-2.76, 0.02, -3.86), holz)
	_brust(m, Vector3(-2.76, 0.02, -5.18), Vector3(-2.76, 0.02, -3.86), holz)
	for q: Array in [[-2.24, -3.64, 2.24, -3.64], [2.24, -3.64, 2.24, -0.36], [2.24, -0.36, -2.24, -0.36], [-2.24, -0.36, -2.24, -3.64]]:
		_brust(m, Vector3(q[0], 0.02, q[1]), Vector3(q[2], 0.02, q[3]), holz)
	for x: float in [-6.4, -4.4, -2.4, 0.0, 2.4]:
		_k(m, x - 0.11, x + 0.11, oben - 0.24, oben + 0.03, -5.2, 4.2, holz, Netz.BRETTER)
	# Schlafzimmer
	_trenn(m, "z", 4.7, -5.2, 4.2, oben, [[1.4, 2.7]], wand.lightened(0.05), wand)
	alt = _an(m, 7.7, -1.0, -PI * 0.5)
	_bett(m, Color(0.6, 0.24, 0.16), holz)
	_bild(m, 0.0, 2.0, 1.6, 0.9, 1)
	_zurueck(m, alt)
	_teppich(m, 6.0, 2.1, 1.8, 2.2, akzent.lerp(WEISS, 0.5), WEISS)
	alt = _an(m, 4.76, -2.8, PI * 0.5)
	_kleider(m, 3.0, 2.4)
	_zurueck(m, alt)
	alt = _an(m, 7.7, 3.2, -PI * 0.5)
	_tresor(m)
	_zurueck(m, alt)
	_spot(m, 6.2, 0.6, oben)
	# Bibliothek und Musik
	alt = _an(m, -7.7, 0.4, PI * 0.5)
	_buecher(m, 6.0, 2.6, holz.lightened(0.04))
	_zurueck(m, alt)
	_fluegel(m, -4.6, 1.2, PI)
	_sofa(m, 0.4, 3.75, PI, 1.8, Color(0.72, 0.62, 0.48), 1, akzent)
	_teppich(m, 0.4, 2.2, 2.4, 1.8, akzent.lerp(WEISS, 0.3), Color(0.6, 0.24, 0.16))
	_tischchen(m, 0.4, 2.2, 1.0, 0.7, holz)
	_pflanze(m, -7.0, 3.8, 1.8, fliese)
	_pflanze(m, 4.2, 3.8, 1.6, fliese)
	_spot(m, -4.6, 1.6, oben)
	_spot(m, 2.0, 1.8, oben)
	n.platz("handy", Vector3(3.4, 0, -4.4), -1.0)


# ---------------------------------------------------------------- Tuerblaetter: Angel links unten bei 0, z nach aussen

static func blatt(name: String, breit: float, hoch: float, art: int, ziel: RefCounted = null) -> Dictionary:
	var m := Innen._neu(950)
	if ziel:
		m.n = ziel
	var n: RefCounted = m.n
	if art == TUER:
		var f: Color = {"villa_kubus": Color(0.46, 0.31, 0.19), "villa_block": Color(0.2, 0.2, 0.21), "villa_glas": Color(0.62, 0.2, 0.12), "villa_party": Color(0.62, 0.2, 0.12), "villa_club": Color(0.62, 0.2, 0.12)}.get(name, Color(0.36, 0.2, 0.11))
		_k(m, 0.01, breit - 0.01, 0.004, hoch - 0.01, -0.1, -0.03, f, Netz.BRETTER)
		for z: Array in [[-0.03, -0.015], [-0.115, -0.1]]:
			_k(m, 0.12, 0.2, 0.1, hoch - 0.1, z[0], z[1], f.darkened(0.3), Netz.BRETTER)
			_k(m, breit * 0.5 - 0.04, breit * 0.5 + 0.04, 0.1, hoch - 0.1, z[0], z[1], f.darkened(0.3), Netz.BRETTER)
		for z: float in [0.05, -0.18]:
			n.schlauch([Vector3(breit - 0.2, 0.7, z), Vector3(breit - 0.2, 2.1, z)], 0.02, STAHL, Netz.METALL, 6)
			for y: float in [0.8, 2.0]:
				n.schlauch([Vector3(breit - 0.2, y, z), Vector3(breit - 0.2, y, -0.03 if z > 0.0 else -0.1)], 0.014, STAHL, Netz.METALL, 5)
		return m
	# Glastuer: innen schaut man durch, von aussen spiegelt sie dunkel
	for q: Array in [[0.0, 0.07, 0.0, hoch], [breit - 0.07, breit, 0.0, hoch], [0.07, breit - 0.07, 0.0, 0.08], [0.07, breit - 0.07, hoch - 0.08, hoch]]:
		_k(m, q[0], q[1], q[2], q[3], -0.275, -0.235, DUNKEL, Netz.GLATT, Netz.METALL)
	n.platte(Vector3(0.07, 0.08, -0.25), Vector3(breit - 0.07, 0.08, -0.25), Vector3(breit - 0.07, hoch - 0.08, -0.25), Vector3(0.07, hoch - 0.08, -0.25), Color(0.13, 0.2, 0.26), Netz.GLATT, Netz.METALL)
	_k(m, 0.02, 0.05, 0.85, 1.35, -0.235, -0.2, STAHL, Netz.GLATT, Netz.METALL)
	_k(m, 0.02, 0.05, 0.85, 1.35, -0.31, -0.275, STAHL, Netz.GLATT, Netz.METALL)
	return m


static func alle() -> Dictionary:
	var aus := {}
	for name: String in HAEUSER:
		aus[name] = baue(name)
		var i := 0
		for t: Array in tueren(name, 1.0):
			aus["blatt_%s_%d" % [name, i]] = blatt(name, t[1], t[2], t[3])
			i += 1
	return aus
