extends RefCounted
## Der Rand, solange die Stadt hier endet: Boden, niedrige Betonsperre, ferne Haeuser.
## Verschwindet Stueck fuer Stueck, wenn neue Viertel dazukommen.

const Plan := preload("res://stadt/plan.gd")
const Netz := preload("res://bau/netz.gd")
const Baum := preload("res://stadt/baum.gd")
const Fluss := preload("res://stadt/fluss.gd")
const Schrift := preload("res://bau/schrift.gd")


static func baue(n: RefCounted) -> void:
	var r := Plan.grenze()
	var a := r.position
	var b := r.end
	var w := 700.0
	var boden := Color(0.4, 0.52, 0.27)
	var hx := Plan.HUEGEL_X
	var hz := Plan.HUEGEL_Z
	var ende := hz + Plan.HUEGEL_REIHEN * Plan.RASTER
	# Wiese im Westen (im Osten kommen der Huegel, die Schlucht und das Meer)
	for q: Rect2 in [Rect2(a.x - w, a.y - w, Plan.west(-1.0) - a.x + w, w), Rect2(a.x - w, b.y, Plan.west(1.0) - a.x + w, w), Rect2(a.x - w, a.y, w, r.size.y)]:
		n.platte(Vector3(q.position.x, 0, q.end.y), Vector3(q.end.x, 0, q.end.y), Vector3(q.end.x, 0, q.position.y), Vector3(q.position.x, 0, q.position.y), boden, Netz.GRAS)
	Fluss.draussen(n, ende, ende + 440.0)
	Fluss.draussen(n, -ende - 440.0, -ende)
	# ringsum eine Betonsperre oder Bojen, darueber eine unsichtbare Wand (eigene Ebene: haelt nur die Figur)
	var ox := Plan.HUEGEL_OST
	var beton := Color(0.7, 0.69, 0.65)
	n.kiste(Vector3(a.x, 0.5, 0), Vector3(0.6, 1.0, r.size.y), beton, Netz.BETON, Netz.MATT, 0.0)
	n.fest_kiste(Vector3(a.x, 295, 0), Vector3(0.6, 610, r.size.y))
	n.fest_kiste(Vector3(b.x, 295, 0), Vector3(0.6, 610, r.size.y))
	for s: float in [-1.0, 1.0]:
		var wx := Plan.west(s)
		if wx > a.x + 1.0:
			n.kiste(Vector3((a.x + wx) * 0.5, 0.5, s * hz), Vector3(wx - a.x, 1.0, 0.6), beton, Netz.BETON, Netz.MATT, 0.0)
			n.fest_kiste(Vector3((a.x + wx) * 0.5, 295, s * hz), Vector3(wx - a.x, 610, 0.6))
		n.fest_kiste(Vector3(wx, 295, s * (hz + ende) * 0.5), Vector3(0.6, 610, ende - hz))
		n.fest_kiste(Vector3((ox + wx) * 0.5, 295, s * ende), Vector3(ox - wx, 610, 0.6))
		n.fest_kiste(Vector3(ox, 295, s * (hz + ende) * 0.5), Vector3(0.6, 610, ende - hz))
		n.fest_kiste(Vector3((b.x + ox) * 0.5, 295, s * hz), Vector3(ox - b.x, 610, 0.6))
		var bx := Plan.fluss_x() + Plan.KAI_W + 3.0
		while bx < Plan.fluss_x() + Plan.WASSER_O:
			_boje(n, bx, s * ende)
			bx += 5.0
		bx = Plan.SAND_ENDE - 6.0
		while bx < ox:
			_boje(n, bx, s * ende)
			if bx > b.x:
				_boje(n, bx, s * hz)
			bx += 12.0
		var bz := hz + 8.0
		while bz < ende:
			_boje(n, ox, s * bz)
			bz += 12.0
	var bz := a.y + 6.0
	while bz < b.y:
		_boje(n, b.x, bz)
		bz += 12.0
	_huegel(n, 1.0)
	_huegel(n, -1.0)
	# hinter der Sperre: Haeuschen und Baeume, damit nichts leer ist
	var g := RandomNumberGenerator.new()
	g.seed = 7
	var mi := r.get_center()
	for reihe in [14.0, 40.0]:
		var aussen := r.grow(reihe)
		var umfang := (aussen.size.x + aussen.size.y) * 2.0
		var d := 0.0
		while d < umfang:
			var p := _am_rand(aussen, d)
			if absf(p.y - mi.y) > r.size.y * 0.5 and p.x > Plan.west(p.y) - 90.0 or Plan.im_nassen(p.x, 9.0) or p.x > Plan.meer_x() - 18.0:
				d += 12.0
				continue
			if g.randf() < 0.55:
				var breit := g.randf_range(7.0, 10.0)
				var hoch := g.randf_range(3.5, 6.5)
				var f := Color.html(["#c9b291", "#9a5540", "#8fb0c4", "#d9d2c0", "#a9c49a"][g.randi() % 5])
				n.kiste(Vector3(p.x, hoch * 0.5, p.y), Vector3(breit, hoch, breit), f, Netz.PUTZ, Netz.MATT, 0.0)
				n.kiste(Vector3(p.x, hoch + 0.6, p.y), Vector3(breit * 0.8, 1.2, breit * 0.8), Color(0.35, 0.22, 0.2), Netz.DACH, Netz.MATT, 0.0)
			else:
				Baum.pflanze(n, Vector3(p.x, 0, p.y), g.randf_range(6.0, 9.0), g)
			d += g.randf_range(11.0, 16.0)
	# ferne Haeuser als einfache Kulisse
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var mitte := r.get_center()
	for i in 90:
		var w2 := TAU * i / 90.0 + rng.randf_range(-0.02, 0.02)
		var d := maxf(r.size.x, r.size.y) * 0.5 * 1.42 + rng.randf_range(40.0, 260.0)
		var breit := rng.randf_range(22.0, 45.0)
		var hoch := rng.randf_range(20.0, 110.0)
		var p := Vector3(mitte.x + cos(w2) * d, hoch * 0.5, mitte.y + sin(w2) * d)
		if Plan.im_nassen(p.x, breit * 0.5 + 13.0) or absf(p.z) > Plan.HUEGEL_Z and p.x > Plan.west(p.z) - 160.0:
			continue
		var x0 := p.x - breit * 0.5
		var z0 := p.z - breit * 0.5
		var ecken := [Vector3(x0, 0, z0 + breit), Vector3(x0 + breit, 0, z0 + breit), Vector3(x0 + breit, 0, z0), Vector3(x0, 0, z0)]
		var farbe := Color.html(["#9a958c", "#7f8894", "#8c7a6c", "#a8a296"][rng.randi() % 4])
		for k in 4:
			n.fassade(ecken[k], ecken[(k + 1) % 4], 0.0, hoch, farbe, Netz.GLATT, 4, 6.0, 3.8)
		n.platte(Vector3(x0, hoch, z0 + breit), Vector3(x0 + breit, hoch, z0 + breit), Vector3(x0 + breit, hoch, z0), Vector3(x0, hoch, z0), farbe.darkened(0.4), Netz.DACH)
	_horizont(n, r)


## Der gruene Hang um den Huegel (seite 1 = Sueden, -1 = Norden), sein bewaldeter Ruecken und die Sperren oben an den Strassen.
static func _huegel(n: RefCounted, seite: float) -> void:
	var hx := Plan.HUEGEL_X
	var ende := Plan.HUEGEL_Z + Plan.HUEGEL_REIHEN * Plan.RASTER
	var wx := Plan.west(seite)
	var xs: Array[float] = []
	for i in 9:
		xs.append(wx - 130.0 + i * 16.25)
	while xs[-1] < -hx - 1.0:
		xs.append(minf(xs[-1] + 49.6, -hx))
	for i in range(1, 15):
		xs.append(-hx + i * 46.0)
	xs.erase(xs[-2])
	# nach Osten: Schlucht, Ruecken, Klippe, Strand (hinter der Stadt; davor bauen es die Zellen)
	xs.insert(xs.size() - 1, 268.0)
	xs.insert(xs.size() - 1, 284.0)
	xs.insert(xs.size() - 1, 303.0)
	for x in [326.0, 330.0, 390.0, 394.0, 397.0, 410.0, 430.0, 452.0, 480.0, 516.0, 533.0, 552.0, 571.0, 580.0, 588.0, 604.0, 621.0, 638.0, 656.0]:
		xs.append(x)
	var zs: Array[float] = []
	var z := Plan.HUEGEL_Z
	while z < ende - 1.0:
		zs.append(z)
		z += 24.8
	zs.append(ende)
	for i in range(1, 22):
		zs.append(ende + i * 20.0)
	var g := RandomNumberGenerator.new()
	g.seed = 12 if seite > 0.0 else 13
	for i in xs.size() - 1:
		for j in zs.size() - 1:
			if xs[i] >= wx - 0.1 and zs[j + 1] <= ende + 0.1 or xs[i] == 330.0:
				continue
			var abfall := absf(Plan.hang_roh(xs[i], zs[j + 1] * seite) - Plan.hang_roh(xs[i + 1], zs[j + 1] * seite)) / (xs[i + 1] - xs[i])
			var steil := abfall > 0.5 and xs[i] > 0.0
			var farbe := Color(0.36, 0.48, 0.24).lerp(Color(0.46, 0.5, 0.27), g.randf())
			var schicht := Netz.GRAS
			if steil:
				farbe = (Color(0.7, 0.57, 0.42) if seite < 0.0 else Color(0.47, 0.45, 0.42)).darkened(g.randf() * 0.12)
				schicht = Netz.FELS
			elif xs[i] >= Plan.KLIPPE_FUSS:
				farbe = (Color(0.9, 0.81, 0.62) if seite < 0.0 else Color(0.52, 0.49, 0.43)).darkened(g.randf() * 0.04)
				schicht = Netz.KIES
			var e := []
			for q in [[i, j + 1], [i + 1, j + 1], [i + 1, j], [i, j]]:
				var x: float = xs[q[0]]
				var y: float = zs[q[1]] * seite
				var nor := Vector3(Plan.hang_roh(x - 2.0, y) - Plan.hang_roh(x + 2.0, y), 4.0, Plan.hang_roh(x, y - 2.0) - Plan.hang_roh(x, y + 2.0)).normalized()
				if absf(y) <= ende + 0.1 and not steil and x > wx - 0.1:
					nor = Vector3.UP
				e.append(n._p(Vector3(x, Plan.hang_roh(x, y) + 0.02, y), nor, farbe, schicht, Netz.MATT))
			n.viereck(e[0], e[1], e[2], e[3])
	# Wald auf dem Ruecken und am Westhang: runde Kronen, von weitem zu sehen
	for i in 270:
		var p := Vector3(g.randf_range(wx - 60.0, hx - 8.0) if i < 210 else g.randf_range(430.0, 560.0), 0, ende + 26.0 + g.randf() * g.randf() * 200.0)
		if i % 4 == 0:
			p = Vector3(wx - g.randf_range(12.0, 70.0), 0, g.randf_range(Plan.HUEGEL_Z + 40.0, ende + 60.0))
		p.z *= seite
		if seite < 0.0 and absf(p.x) < 62.0 and p.z > -ende - 105.0:
			continue             # hier steht der Schriftzug
		p.y = Plan.hang_roh(p.x, p.z)
		if absf(p.y - Plan.hang_roh(p.x + 2.0, p.z)) > 1.0 and p.x > 0.0:
			continue             # nicht in der Felswand
		var r := g.randf_range(3.2, 5.4)
		n.rolle(p, 0.35, 0.25, r * 1.2, Color(0.34, 0.26, 0.19), Netz.BRETTER, Netz.MATT, 5, Basis(), false)
		n.kugel(p + Vector3(0, r * 1.6, 0), Vector3(r, r * 1.15, r), Color(0.22, 0.36, 0.15).lerp(Color(0.4, 0.46, 0.18), g.randf()), Netz.GRAS, Netz.MATT, 7, 5)
	# Sperren und unsichtbare Waende
	var beton := Color(0.62, 0.61, 0.57)
	var yo := Plan.hang(0.0, seite * (ende - 1.0))
	n.kiste(Vector3((hx + wx) * 0.5, yo + 0.5, seite * ende), Vector3(hx - wx, 1.0, 0.6), beton, Netz.BETON, Netz.MATT, 0.0)
	n.kiste(Vector3((Plan.SCHLUCHT_O + Plan.KLIPPE) * 0.5, yo + 0.5, seite * ende), Vector3(Plan.KLIPPE - Plan.SCHLUCHT_O, 1.0, 0.6), beton, Netz.BETON, Netz.MATT, 0.0)
	n.kiste(Vector3((Plan.KLIPPE_FUSS + Plan.SAND) * 0.5, 0.5, seite * ende), Vector3(Plan.SAND - Plan.KLIPPE_FUSS, 1.0, 0.6), beton, Netz.BETON, Netz.MATT, 0.0)
	for s in ([1.0] if seite < 0.0 else []):      # im Sueden steht dort der Koloss, im Norden zuerst die Kaskade
		for k in range(1, Plan.HUEGEL_REIHEN * 2):
			# je Reihe: steigendes Stueck, ebenes Stueck
			var za := Plan.HUEGEL_Z + (k / 2) * Plan.RASTER + (Plan.BLOCK if k % 2 else 0.0)
			var zb := za + (Plan.STRASSE if k % 2 else Plan.BLOCK)
			var ya := Plan.hang(0, za + 0.01)
			var yb := Plan.hang(0, zb - 0.01)
			var alt: Transform3D = n.basis
			n.basis = Transform3D(Basis(Vector3.RIGHT, Vector3.UP, Vector3(0, seite * (yb - ya) / (zb - za), 1)), Vector3(wx, (ya + yb) * 0.5, seite * (za + zb) * 0.5))
			n.kiste(Vector3(0, 0.5, 0), Vector3(0.6, 1.0, zb - za), beton, Netz.BETON, Netz.MATT, 0.0)
			n.basis = alt
	if seite < 0.0:
		_schriftzug(n, -ende - 62.0)


## Wie in Hollywood: grosse weisse Buchstaben am Berg ueber dem Reichenviertel, von ueberall zu sehen
static func _schriftzug(n: RefCounted, z: float) -> void:
	var x := -42.0
	for b in ["T", "O", "W", "N"]:
		var y := Plan.hang(x, z)
		for zug: String in Schrift.Z[b]:
			var teile := zug.split(" ")
			for k in range(0, teile.size() - 2, 2):
				var a := Vector2(float(teile[k]) - 2.0, float(teile[k + 1])) * 2.5
				var c := Vector2(float(teile[k + 2]) - 2.0, float(teile[k + 3])) * 2.5
				n.kiste(Vector3(x + (a.x + c.x) * 0.5, y + 3.0 + (a.y + c.y) * 0.5, z), Vector3(a.distance_to(c) + 2.6, 2.6, 0.7), Color(0.97, 0.97, 0.95), Netz.GLATT, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.BACK, (c - a).angle()))
		for s in [-3.6, 3.6]:
			n.kiste(Vector3(x + s, y + 3.0, z - 1.6), Vector3(0.35, 9.0, 0.35), Color(0.4, 0.4, 0.42), Netz.GLATT, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.RIGHT, 0.3))
		x += 28.0
	var m := Vector3(96.0, Plan.hang(96.0, z - 40.0), z - 40.0)
	for i in 6:
		n.kiste(m + Vector3(0, 4.0 + i * 8.0, 0), Vector3(1.6 - i * 0.22, 8.0, 1.6 - i * 0.22), Color(0.75, 0.2, 0.16) if i % 2 else Color(0.9, 0.9, 0.88), Netz.GLATT, Netz.MATT, 0.0)
	n.kugel(m + Vector3(0, 48.6, 0), Vector3(0.7, 0.7, 0.7), Color(1.0, 0.15, 0.1), Netz.GLATT, Netz.LEUCHT, 7, 5)


static func _boje(n: RefCounted, x: float, z: float) -> void:
	n.rolle(Vector3(x, Plan.WASSER_Y - 0.2, z), 0.5, 0.35, 0.9, Color(0.9, 0.35, 0.1), Netz.GLATT, Netz.LACK, 8)


## Weit draussen auf dem Meer: Windraeder, Schiffe, eine flache Insel.
static func _horizont(n: RefCounted, r: Rect2) -> void:
	var x0 := r.end.x
	var z0 := r.get_center().y
	var weiss := Color(0.88, 0.9, 0.92)
	for i in 9:
		var p := Vector3(x0 + 420.0 + (i % 3) * 110.0, Plan.WASSER_Y, z0 - 420.0 + i * 62.0)
		n.rolle(p, 2.4, 1.3, 74.0, weiss, Netz.GLATT, Netz.MATT, 8)
		n.kiste(p + Vector3(0, 75.0, 0), Vector3(6.0, 3.0, 3.0), weiss, Netz.GLATT, Netz.MATT, 0.0)
		for k in 3:
			var w := TAU * k / 3.0 + i * 0.7
			n.kiste(p + Vector3(-3.6, 75.0 + cos(w) * 18.0, sin(w) * 18.0), Vector3(0.5, 36.0, 2.0), weiss, Netz.GLATT, Netz.MATT, 0.0, 0.0, false, Basis(Vector3.RIGHT, w))
	for s in [[330.0, -160.0, 90.0, "#7d3026"], [560.0, 210.0, 120.0, "#23405c"], [250.0, 330.0, 60.0, "#3b4a44"]]:
		var p := Vector3(x0 + s[0], Plan.WASSER_Y, z0 + s[1])
		var l: float = s[2]
		var f := Color.html(s[3])
		n.kiste(p + Vector3(0, 4.0, 0), Vector3(l * 0.16, 8.0, l), f, Netz.GLATT, Netz.MATT, 0.0)
		n.kiste(p + Vector3(0, 13.0, l * 0.36), Vector3(l * 0.14, 12.0, l * 0.1), weiss, Netz.GLATT, Netz.MATT, 0.0)
		for i in 5:
			n.kiste(p + Vector3(0, 11.0, l * (-0.4 + i * 0.14)), Vector3(l * 0.14, 6.0 + (i * 7 % 3) * 2.4, l * 0.12), Color.html(["#b0452f", "#2f6a8c", "#c9a23a", "#8a8f94", "#3f7a55"][i]), Netz.BLECH, Netz.MATT, 0.0)
	for i in 7:
		var p := Vector3(x0 + 760.0 + (i % 2) * 40.0, Plan.WASSER_Y - 4.0, z0 + 150.0 + i * 62.0)
		n.kugel(p, Vector3(70.0, 16.0 + (i * 5 % 4) * 5.0, 62.0), Color(0.3, 0.42, 0.28), Netz.GRAS, Netz.MATT, 12, 5, 0.0)


## Punkt nach d Metern rings um das Rechteck.
static func _am_rand(r: Rect2, d: float) -> Vector2:
	if d < r.size.x:
		return r.position + Vector2(d, 0)
	d -= r.size.x
	if d < r.size.y:
		return Vector2(r.end.x, r.position.y + d)
	d -= r.size.y
	if d < r.size.x:
		return Vector2(r.end.x - d, r.end.y)
	return Vector2(r.position.x, r.end.y - (d - r.size.x))
