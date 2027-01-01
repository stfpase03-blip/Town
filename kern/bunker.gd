extends Node3D
## Mein Bunker: eine Garage im Armenviertel, zu der nur ich den Schluessel habe. Ist das Tor von innen zu,
## faehrt der ganze Garagenboden als Aufzug hinunter in eine grosse Halle. Ort und Masse: stadt/plan.gd (BUNKER).
## Unten steht die Werkbank (_werkstatt): dort wechselt er, was in seinem Geraet steckt (kern/geraet.gd).
## Die restliche Einrichtung bestimmt er selbst.
## Alles hat eigene Netze (nicht in gebacken/). Lokal: 0 = Mitte des Garagenbodens, Tor bei -z.

const Plan := preload("res://stadt/plan.gd")
const Netz := preload("res://bau/netz.gd")
const Material_ := preload("res://bau/material.gd")
const Kram := preload("res://stadt/siedlung_kram.gd")
const Schrift := preload("res://bau/schrift.gd")

const X := 3.13                 # Schacht, halb (wie Plan.SCHACHT)
const Z := 2.55
const T := Plan.BUNKER_TIEF
const DECKE := -T + Plan.HALLE_HOCH
const TOR_HOCH := 2.12
const TOR_BREIT := 5.7
const TOR_ROT := Color(0.36, 0.07, 0.09)
const BETON := Color(0.56, 0.56, 0.54)
const STAHL := Color(0.24, 0.25, 0.27)
const SCHNELL := 2.7
const VOR_GARAGE := Vector3(0.7, 0.1, -6.2)     # hier fange ich an und wache ich auf, Blick aufs Tor
const BANK_Z := 8.0              # Rueckwand der Halle, genau vor mir, wenn ich unten ankomme
const EBENE := 1

var welt: Node3D
var innen := false              # bin ich in der geschlossenen Garage oder darunter? (dann ist die Stadt unsichtbar)
var hoehe := 0.0                # Aufzug: 0 = oben, -T = unten
var faehrt := false
var tor := 0.0                  # 0 = zu, 1 = offen
var tor_soll := 0.0
var _unten := false             # wohin der Aufzug will
var _v := 0.0
var _gleich := 0.0              # so lange noch, dann faehrt er von selbst los
var _schloss := 0.0             # der Schluessel dreht sich gerade
var _tor_danach := false        # oben angekommen das Tor oeffnen (ich stehe draussen)
var _buehne: Node3D
var _tor: Node3D
var _griff: Node3D
var _tor_form: CollisionShape3D
var _lichter: Array = []        # [Licht, unten?]
var _fahrton: AudioStreamPlayer
var _luft: AudioStreamPlayer
var _teile := {}                # was an der Werkbank ausgestellt ist: Name -> Knoten (weg, wenn ich es trage)
var _gezeigt := ""
var _tief := 0.0               # wie weit unter Tage das Licht gerade ist


func _ready() -> void:
	position = Plan.BUNKER
	Material_.laden()
	_garage()
	_schacht()
	_halle()
	_werkstatt()
	_aufzug()
	_tor_bauen()
	_fahrton = _dauerton("aufzug")
	_luft = _dauerton("bunker")
	_licht_schalten()


func _dauerton(name: String) -> AudioStreamPlayer:
	var a := AudioStreamPlayer.new()
	var s: AudioStreamOggVorbis = load("res://ton/%s_1.ogg" % name)
	s.loop = true
	a.stream = s
	a.volume_db = -60.0
	add_child(a)
	return a


# ---------------------------------------------------------------- Bauen

static func _k(n: RefCounted, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, farbe: Color, schicht := Netz.GLATT, art := Netz.MATT, fest := false) -> void:
	var m := Vector3(x0 + x1, y0 + y1, z0 + z1) * 0.5
	var gr := Vector3(x1 - x0, y1 - y0, z1 - z0)
	n.kiste(m, gr, farbe, schicht, art, 0.0)
	if fest:
		n.fest_kiste(m, gr)


## Wand nach innen: von a nach b (von innen gesehen links nach rechts)
static func _innenwand(n: RefCounted, a: Vector2, b: Vector2, y0: float, y1: float, farbe: Color, schicht := Netz.BETON) -> void:
	n.platte(Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y), farbe, schicht)


static func _flach(n: RefCounted, x0: float, x1: float, z0: float, z1: float, y: float, farbe: Color, oben: bool, schicht := Netz.BETON) -> void:
	if oben:
		n.platte(Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y, z0), Vector3(x0, y, z0), farbe, schicht)
	else:
		n.platte(Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1), farbe, schicht)


## Rechteck um den Schacht herum, als vier Stuecke [x0, x1, z0, z1]
static func _ringsum(x0: float, x1: float, z0: float, z1: float) -> Array:
	return [[x0, -X, z0, z1], [X, x1, z0, z1], [-X, X, z0, -Z], [-X, X, Z, z1]]


func _haenge_an(n: RefCounted, wohin: Node3D, schatten := false) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = n.netz(Material_.welt)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if schatten else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wohin.add_child(mi)
	for e in [[n.kisten, EBENE], [n.duenn.filter(func(k): return k[1].y > 1.2), 8], [n.duenn.filter(func(k): return k[1].y <= 1.2), 16]]:
		if e[0].is_empty():
			continue
		var fest := StaticBody3D.new()
		fest.collision_layer = e[1]
		fest.collision_mask = 0
		for k in e[0]:
			var form := CollisionShape3D.new()
			form.shape = BoxShape3D.new()
			form.shape.size = k[1]
			form.position = k[0]
			form.rotation.y = k[2]
			fest.add_child(form)
		wohin.add_child(fest)


func _lampe(ort: Vector3, weit: float, kraft: float, farbe: Color, unten: bool, wohin: Node3D = self) -> void:
	var l := OmniLight3D.new()
	l.position = ort
	l.omni_range = weit
	l.light_energy = kraft
	l.light_color = farbe
	l.light_specular = 0.2
	l.shadow_enabled = false
	wohin.add_child(l)
	_lichter.append([l, unten])


## Die Garage selbst: von aussen wie die anderen in der Reihe
func _garage() -> void:
	var n := Netz.new()
	var stein := Color(0.5, 0.45, 0.4)
	for s in [-1.0, 1.0]:
		_k(n, minf(s * X, s * 3.27), maxf(s * X, s * 3.27), -0.1, 2.5, -2.68, 2.68, stein, Netz.ZIEGEL)
		n.fest_kiste(Vector3(s * (X + 0.12), 1.2, 0), Vector3(0.24, 2.6, 5.4))
		# Pfosten neben dem Tor
		_k(n, minf(s * 2.86, s * 3.25), maxf(s * 2.86, s * 3.25), -0.1, 2.5, -2.72, -2.52, stein, Netz.ZIEGEL)
		n.fest_kiste(Vector3(s * 3.05, 1.2, -2.62), Vector3(0.4, 2.6, 0.2))
	_k(n, -3.27, 3.27, -0.1, 2.5, 2.56, 2.7, stein, Netz.ZIEGEL)
	n.fest_kiste(Vector3(0, 1.2, 2.68), Vector3(6.5, 2.6, 0.26))
	_k(n, -3.27, 3.27, TOR_HOCH + 0.03, 2.5, -2.72, -2.52, stein, Netz.ZIEGEL)       # Sturz
	n.fest_kiste(Vector3(0, 2.33, -2.62), Vector3(6.5, 0.36, 0.2))
	_k(n, -3.27, 3.27, 2.34, 2.49, -2.7, 2.7, Color(0.44, 0.43, 0.41), Netz.BETON)
	n.fest_kiste(Vector3(0, 2.42, 0), Vector3(6.5, 0.16, 5.4))
	# Schienen fuer das Tor unter der Decke, Leuchte, Steckdose mit Kabel
	for s in [-1.0, 1.0]:
		_k(n, s * 2.95 - 0.03, s * 2.95 + 0.03, 2.2, 2.26, -2.5, -0.2, STAHL, Netz.GLATT, Netz.METALL)
	_k(n, -0.7, 0.7, 2.27, 2.335, 0.9, 1.05, Color(0.8, 0.8, 0.78))
	_k(n, -0.62, 0.62, 2.245, 2.27, 0.93, 1.02, Color(1.0, 0.93, 0.78), Netz.GLATT, Netz.LEUCHT)
	_k(n, -3.13, -3.09, 1.1, 1.2, 1.2, 1.3, Color(0.85, 0.84, 0.8))
	n.schlauch([Vector3(-3.11, 1.2, 1.25), Vector3(-3.11, 2.31, 1.25), Vector3(-0.7, 2.31, 0.98)], 0.012, Color(0.1, 0.1, 0.1))
	_haenge_an(n, self, true)
	_lampe(Vector3(0, 1.95, 0.6), 6.5, 1.3, Color("#ffe3b8"), false)


func _schacht() -> void:
	var n := Netz.new()
	# rohe Betonringe mit dunklen Fugen
	var y := -0.02
	var i := 0
	while y > DECKE + 0.01:
		var u := maxf(DECKE, y - 1.75)
		var f := BETON.darkened(0.12 + 0.07 * (i % 3))
		var ecken := [Vector2(-X, -Z), Vector2(-X, Z), Vector2(X, Z), Vector2(X, -Z)]
		for k in 4:
			var a: Vector2 = ecken[k]
			var b: Vector2 = ecken[(k + 1) % 4]
			# von innen gesehen laeuft es andersherum
			_innenwand(n, b, a, u + 0.05, y, f)
			_innenwand(n, b, a, u, u + 0.05, Color(0.12, 0.12, 0.12))
		# Lampen links und rechts: sie ziehen beim Fahren vorbei
		if i % 2 == 0:
			for s in [-1.0, 1.0]:
				_k(n, s * (X - 0.015) - 0.012, s * (X - 0.015) + 0.012, y - 0.95, y - 0.75, -0.9, 0.9, Color(1.0, 0.88, 0.66), Netz.GLATT, Netz.LEUCHT)
		y = u
		i += 1
	for e in [[-X - 0.3, -X, -Z - 0.3, Z + 0.3], [X, X + 0.3, -Z - 0.3, Z + 0.3], [-X, X, -Z - 0.3, -Z], [-X, X, Z, Z + 0.3]]:
		var oben := -0.02
		n.fest_kiste(Vector3((e[0] + e[1]) * 0.5, (DECKE + oben) * 0.5, (e[2] + e[3]) * 0.5), Vector3(e[1] - e[0], oben - DECKE, e[3] - e[2]))
	_haenge_an(n, self)


func _halle() -> void:
	var n := Netz.new()
	var h: Rect2 = Plan.HALLE
	var x0 := h.position.x
	var x1 := h.end.x
	var z0 := h.position.y
	var z1 := h.end.y
	var u := -T + 0.05
	n.basis = Transform3D(Basis(), Vector3(0, -T, 0))      # im Netz ist 0 der Hallenboden (gemalter Schatten unten)
	var hoch := Plan.HALLE_HOCH
	# Boden und Decke in Feldern: die Lampen sollen weich darauf liegen
	for t in _ringsum(x0, x1, z0, z1):
		_flach(n, t[0], t[1], t[2], t[3], 0.05, Color(0.47, 0.47, 0.46), true)
		_flach(n, t[0], t[1], t[2], t[3], hoch, BETON.darkened(0.2), false)
		var m := Vector3((t[0] + t[1]) * 0.5, 0, (t[2] + t[3]) * 0.5)
		var gr := Vector3(t[1] - t[0], 1.0, t[3] - t[2])
		n.fest_kiste(m + Vector3(0, 0.05 - 0.5, 0), gr)
		n.fest_kiste(m + Vector3(0, hoch + 0.24, 0), Vector3(gr.x, 0.48, gr.z))
	# Grube unter dem Aufzug
	_flach(n, -X, X, -Z, Z, -0.32, Color(0.2, 0.2, 0.2), true)
	n.fest_kiste(Vector3(0, -0.82, 0), Vector3(X * 2.0 + 0.2, 1.0, Z * 2.0 + 0.2))
	var ecken := [Vector2(-X, -Z), Vector2(-X, Z), Vector2(X, Z), Vector2(X, -Z)]
	for k in 4:
		_innenwand(n, ecken[(k + 1) % 4], ecken[k], -0.32, 0.05, Color(0.25, 0.25, 0.25))
	# Waende
	ecken = [Vector2(x0, z0), Vector2(x0, z1), Vector2(x1, z1), Vector2(x1, z0)]
	for k in 4:
		_innenwand(n, ecken[(k + 1) % 4], ecken[k], 0.05, 1.3, BETON.darkened(0.32))
		_innenwand(n, ecken[(k + 1) % 4], ecken[k], 1.3, hoch, BETON.darkened(0.05))
	for e in [[x0 - 0.5, x0, z0, z1], [x1, x1 + 0.5, z0, z1], [x0, x1, z0 - 0.5, z0], [x0, x1, z1, z1 + 0.5]]:
		n.fest_kiste(Vector3((e[0] + e[1]) * 0.5, hoch * 0.5, (e[2] + e[3]) * 0.5), Vector3(e[1] - e[0], hoch + 1.0, e[3] - e[2]))
	# Pfeiler und Unterzuege
	var z := z0 + 4.5
	while z < -Z - 1.0:
		for x in [-8.6, 8.6]:
			_k(n, x - 0.5, x + 0.5, 0.0, hoch - 0.6, z - 0.5, z + 0.5, BETON.darkened(0.05), Netz.BETON, Netz.MATT, true)
			_k(n, x - 0.56, x + 0.56, 0.0, 0.35, z - 0.56, z + 0.56, BETON.darkened(0.35), Netz.BETON)
		_k(n, x0, x1, hoch - 0.62, hoch + 0.02, z - 0.4, z + 0.4, BETON.darkened(0.18), Netz.BETON)
		n.fest_kiste(Vector3(0, hoch - 0.3, z), Vector3(x1 - x0, 0.64, 0.8))
		z += 9.0
	# Aufzug: vier Stahlsaeulen, Rahmen an Decke und Boden
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_k(n, sx * 3.3 - 0.12, sx * 3.3 + 0.12, 0.0, hoch, sz * 2.72 - 0.12, sz * 2.72 + 0.12, STAHL, Netz.BLECH, Netz.METALL)
			n.fest_duenn(Vector3(sx * 3.3, hoch * 0.5, sz * 2.72), Vector3(0.24, hoch, 0.24))
	for r in [[0.055, 0.07, Color(0.72, 0.56, 0.1)], [hoch - 0.25, hoch + 0.02, STAHL]]:
		for s in [-1.0, 1.0]:
			_k(n, -3.42, 3.42, r[0], r[1], s * 2.72 - 0.15, s * 2.72 + 0.15, r[2])
			_k(n, s * 3.3 - 0.15, s * 3.3 + 0.15, r[0], r[1], -2.57, 2.57, r[2])
	# Leuchtstoffroehren in zwei Reihen
	for x in [-5.2, 5.2]:
		z = z0 + 9.0
		while z < z1:
			_k(n, x - 0.16, x + 0.16, hoch - 0.5, hoch - 0.42, z - 1.6, z + 1.6, Color(0.6, 0.6, 0.6))
			_k(n, x - 0.1, x + 0.1, hoch - 0.54, hoch - 0.5, z - 1.5, z + 1.5, Color(1.0, 0.96, 0.88), Netz.GLATT, Netz.LEUCHT)
			for d in [-1.2, 1.2]:
				n.rolle(Vector3(x, hoch - 0.42, z + d), 0.01, 0.01, 0.44, STAHL)
			z += 9.0
	# Lueftungsrohr an der Seite
	n.rolle(Vector3(x0 + 0.75, hoch - 1.15, z0), 0.38, 0.38, z1 - z0, Color(0.5, 0.52, 0.53), Netz.BLECH, Netz.METALL, 12, Basis(Vector3.RIGHT, PI * 0.5), false)
	_haenge_an(n, self)
	for p in [Vector3(-5.2, 0, z0 + 9.0), Vector3(5.2, 0, z0 + 9.0), Vector3(-5.2, 0, z0 + 22.5), Vector3(5.2, 0, z0 + 22.5), Vector3(0, 0, -5.5), Vector3(-4.6, 0, 4.7), Vector3(4.6, 0, 4.7)]:
		_lampe(Vector3(p.x, u + hoch - 1.6, p.z), 17.0, 1.5, Color("#fff0d6"), true)


## Werkbank an der Rueckwand, dem Aufzug gegenueber. Links haengen die Greifarme, rechts steht der Anzug.
func _werkstatt() -> void:
	var n := Netz.new()
	n.basis = Transform3D(Basis(), Vector3(0, -T + 0.05, 0))
	var w := BANK_Z
	var blech := Color(0.34, 0.36, 0.39)
	var holz := Color(0.42, 0.29, 0.18)
	# Bank: dicke Holzplatte mit Stahlkante auf Stahlschraenken, in der Mitte frei
	_k(n, -2.3, 2.3, 0.86, 0.95, w - 0.92, w - 0.06, holz, Netz.BRETTER)
	_k(n, -2.33, 2.33, 0.84, 0.965, w - 0.965, w - 0.925, STAHL, Netz.BLECH, Netz.METALL)
	for s in [-1.0, 1.0]:
		_k(n, minf(s * 1.0, s * 2.2), maxf(s * 1.0, s * 2.2), 0.06, 0.85, w - 0.85, w - 0.1, blech, Netz.BLECH, Netz.LACK)
		for i in 4:
			var y := 0.14 + i * 0.18
			_k(n, minf(s * 1.05, s * 2.15), maxf(s * 1.05, s * 2.15), y, y + 0.155, w - 0.885, w - 0.86, blech.lightened(0.08), Netz.BLECH, Netz.LACK)
			_k(n, s * 1.6 - 0.16, s * 1.6 + 0.16, y + 0.1, y + 0.12, w - 0.92, w - 0.893, Color(0.7, 0.7, 0.72), Netz.GLATT, Netz.METALL)
	_k(n, -0.96, 0.96, 0.2, 0.24, w - 0.8, w - 0.12, STAHL, Netz.BLECH)
	_k(n, -0.8, -0.25, 0.24, 0.52, w - 0.7, w - 0.3, Color(0.3, 0.33, 0.3))
	_k(n, 0.0, 0.62, 0.24, 0.46, w - 0.68, w - 0.3, Color(0.4, 0.08, 0.09), Netz.BLECH)
	n.fest_kiste(Vector3(0, 0.48, w - 0.49), Vector3(4.66, 0.96, 0.95))
	# Werkzeugwand mit roten Streifen, darueber eine Roehre
	_k(n, -2.3, 2.3, 1.12, 2.35, w - 0.08, w - 0.03, Color(0.38, 0.39, 0.42), Netz.BLECH)
	_k(n, -2.36, 2.36, 2.35, 2.42, w - 0.11, w - 0.02, TOR_ROT.lightened(0.05), Netz.GLATT, Netz.LACK)
	_k(n, -1.5, 1.5, 2.66, 2.72, w - 0.62, w - 0.5, Color(0.5, 0.5, 0.5))
	_k(n, -1.45, 1.45, 2.63, 2.66, w - 0.6, w - 0.52, Color(1.0, 0.95, 0.86), Netz.GLATT, Netz.LEUCHT)
	for x in [-1.3, 1.3]:
		_k(n, x - 0.02, x + 0.02, 2.72, 2.76, w - 0.58, w, STAHL)
	# Hammer, Schluessel, Zangen, Saege
	var z := w - 0.11
	for i in 6:
		var x := -2.05 + i * 0.16
		var l := 0.5 - i * 0.05
		n.rolle(Vector3(x, 2.15 - l, z), 0.011, 0.011, l, Color(0.62, 0.63, 0.66), Netz.GLATT, Netz.METALL, 6)
		_k(n, x - 0.032, x + 0.032, 2.13 - l, 2.19 - l, z - 0.012, z + 0.012, Color(0.62, 0.63, 0.66), Netz.GLATT, Netz.METALL)
		_k(n, x - 0.028, x + 0.028, 2.14, 2.2, z - 0.012, z + 0.012, Color(0.62, 0.63, 0.66), Netz.GLATT, Netz.METALL)
	for i in 3:
		var x := -0.85 + i * 0.3
		n.rolle(Vector3(x, 1.62, z), 0.017, 0.02, 0.42, holz.lightened(0.15), Netz.GLATT, Netz.MATT, 7)
		_k(n, x - 0.09, x + 0.07, 2.02, 2.1, z - 0.03, z + 0.03, Color(0.3, 0.31, 0.33), Netz.GLATT, Netz.METALL)
	for i in 4:
		var x := 0.25 + i * 0.2
		n.rolle(Vector3(x, 1.72, z), 0.022, 0.018, 0.16, [Color(0.6, 0.08, 0.1), Color(0.15, 0.15, 0.16)][i % 2], Netz.GLATT, Netz.LACK, 7)
		n.rolle(Vector3(x, 1.88, z), 0.008, 0.008, 0.22, Color(0.65, 0.66, 0.68), Netz.GLATT, Netz.METALL, 5)
	n.rolle(Vector3(1.65, 1.95, z - 0.02), 0.2, 0.2, 0.02, Color(0.6, 0.61, 0.63), Netz.BLECH, Netz.METALL, 14, Basis(Vector3.RIGHT, PI * 0.5))
	n.rolle(Vector3(1.65, 1.95, z - 0.045), 0.05, 0.05, 0.03, Color(0.2, 0.2, 0.21), Netz.GLATT, Netz.METALL, 10, Basis(Vector3.RIGHT, PI * 0.5))
	# auf der Bank: Schraubstock, Ersatzgeraet im Halter, Platten, Dose mit Stiften
	_k(n, -1.95, -1.6, 0.95, 1.03, w - 0.85, w - 0.6, Color(0.2, 0.28, 0.36), Netz.GLATT, Netz.LACK)
	_k(n, -1.9, -1.65, 1.03, 1.16, w - 0.84, w - 0.78, Color(0.2, 0.28, 0.36), Netz.GLATT, Netz.LACK)
	_k(n, -1.9, -1.65, 1.03, 1.16, w - 0.7, w - 0.64, Color(0.2, 0.28, 0.36), Netz.GLATT, Netz.LACK)
	n.rolle(Vector3(-1.775, 1.07, w - 0.98), 0.014, 0.014, 0.2, Color(0.65, 0.66, 0.68), Netz.GLATT, Netz.METALL, 6, Basis(Vector3.RIGHT, PI * 0.5))
	_k(n, -0.2, 0.2, 0.95, 0.99, w - 0.62, w - 0.34, STAHL, Netz.BLECH)
	var schraeg := Basis(Vector3.RIGHT, -0.9)
	n.rolle(Vector3(0, 1.1, w - 0.47), 0.12, 0.12, 0.05, Color(0.3, 0.32, 0.36), Netz.BLECH, Netz.METALL, 16, schraeg)
	n.rolle(Vector3(0, 1.1, w - 0.47) + schraeg.y * 0.05, 0.085, 0.075, 0.02, Color(0.55, 0.57, 0.62), Netz.GLATT, Netz.METALL, 16, schraeg)
	n.rolle(Vector3(0, 1.1, w - 0.47) + schraeg.y * 0.071, 0.035, 0.03, 0.012, Color(1.0, 0.12, 0.08), Netz.GLATT, Netz.NEON, 10, schraeg)
	_k(n, -0.02, 0.02, 0.98, 1.1, w - 0.48, w - 0.44, STAHL)
	for i in 3:
		n.kiste(Vector3(1.0 + i * 0.05, 0.965 + i * 0.03, w - 0.5), Vector3(0.42, 0.024, 0.3), Color(0.6, 0.62, 0.66), Netz.BLECH, Netz.METALL, 0.0, 0.2 * i)
	n.rolle(Vector3(1.75, 0.95, w - 0.35), 0.06, 0.06, 0.13, Color(0.16, 0.16, 0.17), Netz.GLATT, Netz.LACK, 10)
	for i in 4:
		n.rolle(Vector3(1.73 + i * 0.015, 1.0, w - 0.36 + 0.015 * (i % 2)), 0.006, 0.006, 0.2, [Color(0.8, 0.6, 0.1), Color(0.6, 0.61, 0.63)][i % 2], Netz.GLATT, Netz.MATT, 5, Basis(Vector3.BACK, 0.1 * (i - 1.5)))
	# Podest fuer den Anzug (rechts von mir gesehen: -x) und Schiene fuer die Arme
	n.rolle(Vector3(-3.7, 0.0, w - 1.0), 0.62, 0.58, 0.14, Color(0.26, 0.27, 0.29), Netz.BLECH, Netz.METALL, 20)
	n.rolle(Vector3(-3.7, 0.0, w - 1.0), 0.645, 0.645, 0.05, TOR_ROT.lightened(0.05), Netz.GLATT, Netz.LACK, 20)
	n.rolle(Vector3(-3.7, 0.1, w - 0.72), 0.035, 0.035, 1.75, STAHL, Netz.GLATT, Netz.METALL, 8)
	n.fest_kiste(Vector3(-3.7, 0.95, w - 0.95), Vector3(0.95, 1.9, 0.95))
	# daneben das grosse fuer den Riesen
	n.rolle(Vector3(-7.0, 0.0, w - 1.5), 1.0, 0.95, 0.14, Color(0.26, 0.27, 0.29), Netz.BLECH, Netz.METALL, 24)
	n.rolle(Vector3(-7.0, 0.0, w - 1.5), 1.03, 1.03, 0.05, TOR_ROT.lightened(0.05), Netz.GLATT, Netz.LACK, 24)
	n.fest_kiste(Vector3(-7.0, 1.6, w - 1.5), Vector3(1.5, 3.2, 1.3))
	_k(n, -4.5, -2.9, 0.05, 2.6, w - 0.07, w - 0.02, Color(0.36, 0.37, 0.4), Netz.BLECH)
	_k(n, 2.9, 4.5, 0.05, 2.6, w - 0.07, w - 0.02, Color(0.36, 0.37, 0.4), Netz.BLECH)
	_k(n, 2.95, 4.45, 2.2, 2.3, w - 0.34, w - 0.04, STAHL, Netz.BLECH, Netz.METALL)
	n.fest_duenn(Vector3(3.7, 1.2, w - 0.22), Vector3(1.5, 2.3, 0.44))
	_haenge_an(n, self)
	# die Greifarme: haengen leicht gebogen an der Schiene
	n = Netz.new()
	var quer := Basis(Vector3.RIGHT, PI)
	for i in 4:
		var x := 3.16 + i * 0.36
		for j in 9:
			var a := Vector3(x + 0.035 * sin(j * 0.5 + i), 2.2 - j * 0.155, w - 0.22 - 0.03 * sin(j * 0.45))
			n.rolle(a, 0.047, 0.04, 0.155, Color(0.3, 0.32, 0.36), Netz.BLECH, Netz.METALL, 8, quer, false)
			n.rolle(a, 0.062, 0.062, 0.035, Color(0.55, 0.57, 0.62), Netz.GLATT, Netz.METALL, 8, quer)
		var h := Vector3(x + 0.035 * sin(4.5 + i), 0.8, w - 0.25)
		n.rolle(h, 0.045, 0.088, 0.12, Color(0.3, 0.32, 0.36), Netz.BLECH, Netz.METALL, 8, quer)
		n.rolle(h - Vector3(0, 0.12, 0), 0.092, 0.092, 0.03, Color(0.55, 0.57, 0.62), Netz.GLATT, Netz.METALL, 8, quer)
		for f in 3:
			var d := Basis(Vector3.UP, TAU * f / 3.0)
			n.kiste(h + d * Vector3(0, -0.22, 0.075), Vector3(0.045, 0.16, 0.036), Color(0.3, 0.32, 0.36), Netz.BLECH, Netz.METALL, 0.0, 0.0, false, d * Basis(Vector3.RIGHT, -0.3))
			n.kiste(h + d * Vector3(0, -0.34, 0.07), Vector3(0.034, 0.13, 0.03), Color(0.55, 0.57, 0.62), Netz.GLATT, Netz.METALL, 0.0, 0.0, false, d * Basis(Vector3.RIGHT, 0.45))
	_teile.arme = Node3D.new()
	_teile.arme.position.y = -T + 0.05
	add_child(_teile.arme)
	_haenge_an(n, _teile.arme)


## Der Anzug auf seinem Staender: ein eigenes stilles Skelett in ruhiger Haltung. Erst wenn es meine Figur gibt.
func _stelle_anzug(name_ := "anzug", ort := Vector3(-3.7, -T + 0.05 + 0.14, BANK_Z - 1.0)) -> void:
	var riese := name_ == "riese"
	var figur: Node3D = welt.spieler.figur
	var mein: Skeleton3D = figur.find_children("*", "Skeleton3D", true, false)[0]
	var a: Animation = figur.anim.get_animation("x/schlag1")
	var sk := Skeleton3D.new()
	for i in mein.get_bone_count():
		sk.add_bone(mein.get_bone_name(i))
	for i in mein.get_bone_count():
		sk.set_bone_parent(i, mein.get_bone_parent(i))
		sk.set_bone_rest(i, mein.get_bone_rest(i))
	var halter := Node3D.new()
	_teile[name_] = halter
	add_child(halter)
	halter.position = ort
	halter.rotation.y = PI - 0.25
	halter.scale = Vector3.ONE * 1.06       # so gross wie ich (figuren/ich.gd)
	halter.add_child(sk)
	sk.reset_bone_poses()              # (Haltungen gelten erst, wenn es im Baum haengt)
	for s in ["l", "r"]:            # Arme haengen herunter, leicht abgespreizt
		var w := sk.find_bone("upperarm_" + s)
		var oben := sk.get_bone_global_rest(sk.get_bone_parent(w)).basis.orthonormalized()
		var dreh := Basis(Vector3.BACK, 1.22 * (-1.0 if s == "l" else 1.0))
		sk.set_bone_pose_rotation(w, (oben.inverse() * dreh * sk.get_bone_global_rest(w).basis.orthonormalized()).get_rotation_quaternion())
		for k in ["upperarm_", "thigh_"]:
			sk.set_bone_pose_position(sk.find_bone(k + s), mein.get_bone_pose_position(mein.find_bone(k + s)))
	for t in a.get_track_count():      # Haende locker zur Faust
		var name := str(a.track_get_path(t).get_concatenated_subnames())
		if a.track_get_type(t) == Animation.TYPE_ROTATION_3D and ["index", "middle", "ring", "pinky", "thumb"].any(func(x): return name.begins_with(x)):
			sk.set_bone_pose_rotation(sk.find_bone(name), mein.get_bone_rest(sk.find_bone(name)).basis.get_rotation_quaternion().slerp(a.rotation_track_interpolate(t, 0.0), 0.45))
	var bau: GDScript = preload("res://figuren/riese.gd") if riese else preload("res://figuren/anzug.gd")
	if riese:
		bau.wachse(halter, sk, 1.0)
	var mi: MeshInstance3D = bau.haenge_an(mein.get_node("SuperHero_Male"), mein, sk)
	var mat: ShaderMaterial = bau.material().duplicate()
	mat.set_shader_parameter("ab", 0)
	mat.set_shader_parameter("offen", 1.0)
	mat.set_shader_parameter("blut", 0.0)
	mi.set_surface_override_material(0, mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Nur was gerade nicht in meinem Geraet steckt, liegt hier.
func _zeige_teile() -> void:
	if not _teile.has("anzug"):
		_stelle_anzug()
		_stelle_anzug("riese", Vector3(-7.0, -T + 0.05 + 0.14, BANK_Z - 1.5))
	_gezeigt = welt.geraet.teil
	for t in _teile:
		_teile[t].visible = t != _gezeigt


## Der Garagenboden mit allem, was darauf steht
func _aufzug() -> void:
	_buehne = Node3D.new()
	_buehne.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON     # wie meine Figur, sonst zittert sie beim Fahren
	add_child(_buehne)
	var n := Netz.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	_k(n, -X + 0.03, X - 0.03, -0.24, 0.05, -Z + 0.03, Z - 0.03, Color(0.4, 0.39, 0.37), Netz.BETON)
	n.fest_kiste(Vector3(0, -0.09, 0), Vector3(X * 2.0 - 0.04, 0.3, Z * 2.0 - 0.04))
	n.basis = Transform3D(Basis(), Vector3(0, 0.06, 0))
	n.platte(Vector3(0.35, 0.012, 0.1), Vector3(1.1, 0.012, 0.35), Vector3(1.25, 0.012, -0.5), Vector3(0.6, 0.012, -0.75), Color(0.2, 0.19, 0.18), Netz.BETON)      # Oelfleck
	var holz := Color(0.45, 0.33, 0.21)
	# Regal an der Rueckwand
	for x in [-1.9, -0.7, 0.5]:
		_k(n, x - 0.03, x + 0.03, 0.0, 1.9, 2.0, 2.48, STAHL, Netz.BLECH)
	for i in 4:
		_k(n, -1.93, 0.53, 0.16 + i * 0.55, 0.2 + i * 0.55, 2.0, 2.48, holz, Netz.BRETTER)
	n.fest_kiste(Vector3(-0.7, 0.95, 2.24), Vector3(2.5, 1.9, 0.5))       # auch die Kamera bleibt davor
	var farben := [Color(0.55, 0.42, 0.27), Color(0.6, 0.47, 0.32), Color(0.3, 0.36, 0.42), Color(0.45, 0.14, 0.1), Color(0.25, 0.33, 0.24)]
	for i in 3:
		var x := -1.8
		while x < 0.2:
			var b := rng.randf_range(0.18, 0.5)
			var hoch := rng.randf_range(0.14, 0.4)
			if rng.randf() < 0.3:
				n.rolle(Vector3(x + 0.1, 0.2 + i * 0.55, 2.22), 0.09, 0.09, 0.24, farben[rng.randi() % 5], Netz.GLATT, Netz.LACK, 9)       # Farbdose
				b = 0.2
			else:
				n.kiste(Vector3(x + b * 0.5, 0.2 + i * 0.55 + hoch * 0.5, 2.24), Vector3(b, hoch, 0.36), farben[rng.randi() % 5], Netz.GLATT, Netz.MATT, 0.0, rng.randf_range(-0.08, 0.08))
			x += b + rng.randf_range(0.04, 0.14)
	# Werkbank links mit Schraubstock und Werkzeugkasten
	_k(n, -3.02, -2.42, 0.82, 0.89, -0.5, 1.5, holz.lightened(0.1), Netz.BRETTER)
	for z in [-0.42, 1.42]:
		for x in [-2.98, -2.5]:
			_k(n, x, x + 0.07, 0.0, 0.82, z - 0.035, z + 0.035, holz.darkened(0.2), Netz.BRETTER)
	_k(n, -3.0, -2.46, 0.28, 0.32, -0.45, 1.45, holz, Netz.BRETTER)
	n.fest_duenn(Vector3(-2.72, 0.45, 0.5), Vector3(0.62, 0.9, 2.02))
	_k(n, -2.9, -2.6, 0.89, 1.08, 0.85, 1.35, Color(0.5, 0.1, 0.08), Netz.BLECH)
	_k(n, -2.77, -2.73, 1.08, 1.13, 0.95, 1.25, STAHL)
	_k(n, -2.62, -2.44, 0.89, 1.02, -0.3, -0.18, STAHL, Netz.BLECH)
	_k(n, -2.62, -2.44, 0.89, 1.02, -0.12, -0.04, STAHL, Netz.BLECH)
	_k(n, -2.95, -2.6, 0.32, 0.6, -0.3, 0.2, farben[1])
	_k(n, -2.92, -2.55, 0.32, 0.55, 0.4, 0.95, farben[0])
	# rechts hinten: Reifen, Kartons, zusammengerollter Teppich, Besen
	Kram.reifen(n, Vector3(2.55, 0, 2.0), 4)
	Kram.reifen(n, Vector3(1.75, 0, 2.08), 2)
	for t in [[2.68, 0.25, 0.7, 0.7, 0.5, 0.6, 0.1], [2.72, 0.68, 0.72, 0.5, 0.36, 0.5, -0.2], [2.72, 0.2, -0.1, 0.55, 0.4, 0.6, 0.06]]:
		n.kiste(Vector3(t[0], t[1], t[2]), Vector3(t[3], t[4], t[5]), farben[1].darkened(0.1 * t[1]), Netz.GLATT, Netz.MATT, 0.0, t[6])
	n.fest_duenn(Vector3(2.7, 0.43, 0.7), Vector3(0.74, 0.86, 0.66))
	n.fest_duenn(Vector3(2.72, 0.2, -0.1), Vector3(0.6, 0.4, 0.64))
	n.rolle(Vector3(1.15, 0, 2.2), 0.13, 0.13, 1.7, Color(0.42, 0.2, 0.17), Netz.STOFF, Netz.MATT, 9, Basis(Vector3.RIGHT, 0.1))
	n.fest_duenn(Vector3(1.15, 0.85, 2.3), Vector3(0.28, 1.7, 0.36))
	n.rolle(Vector3(-2.3, 0, 2.25), 0.018, 0.018, 1.45, holz.lightened(0.15), Netz.GLATT, Netz.MATT, 5, Basis(Vector3.RIGHT, 0.12))
	_k(n, -2.5, -2.1, 0.0, 0.12, 2.2, 2.28, Color(0.3, 0.2, 0.12))
	_haenge_an(n, _buehne)
	_lampe(Vector3(0, 2.1, 0), 7.0, 0.9, Color("#ffe3b8"), true, _buehne)


func _tor_bauen() -> void:
	# Schwingtor: oben laeuft es in den Schienen nach hinten, unten schwingt es heraus
	_tor = Node3D.new()
	add_child(_tor)
	var n := Netz.new()
	var b := TOR_BREIT * 0.5
	_k(n, -b, b, -TOR_HOCH, 0.0, -0.025, 0.025, TOR_ROT, Netz.BLECH, Netz.LACK)
	for i in 19:                 # Sicken
		var x := -b + 0.15 + i * (TOR_BREIT - 0.3) / 18.0
		_k(n, x - 0.05, x + 0.05, -TOR_HOCH + 0.1, -0.1, -0.045, 0.045, TOR_ROT.darkened(0.08), Netz.BLECH, Netz.LACK)
	for y in [-TOR_HOCH + 0.05, -0.05]:
		_k(n, -b, b, y - 0.05, y + 0.05, -0.05, 0.05, TOR_ROT.darkened(0.25), Netz.BLECH, Netz.LACK)
	_k(n, 1.75, 2.25, -0.62, -0.24, -0.06, -0.05, Color(0.8, 0.78, 0.7))        # Schild mit der Nummer
	n.basis = Transform3D(Basis(Vector3.UP, PI), Vector3(2.0, -0.43, -0.062))
	Schrift.schreibe(n, Vector3.ZERO, "7", 0.24, Color(0.1, 0.1, 0.1))
	n.basis = Transform3D()
	_k(n, -0.09, 0.09, -1.22, -0.98, -0.065, -0.045, STAHL, Netz.GLATT, Netz.METALL)
	_haenge_an(n, _tor, true)
	_griff = Node3D.new()
	_griff.position = Vector3(0, -1.1, -0.075)
	_tor.add_child(_griff)
	n = Netz.new()
	_k(n, -0.022, 0.022, -0.12, 0.12, -0.03, 0.0, Color(0.7, 0.7, 0.72), Netz.GLATT, Netz.METALL)
	_haenge_an(n, _griff)
	var fest := StaticBody3D.new()
	fest.collision_layer = EBENE
	fest.collision_mask = 0
	_tor_form = CollisionShape3D.new()
	_tor_form.shape = BoxShape3D.new()
	_tor_form.shape.size = Vector3(TOR_BREIT + 0.1, TOR_HOCH + 0.1, 0.16)
	_tor_form.position = Vector3(0, TOR_HOCH * 0.5, -2.62)
	fest.add_child(_tor_form)
	add_child(fest)
	_stelle_tor()


func _stelle_tor() -> void:
	var u := smoothstep(0.0, 1.0, tor)
	_tor.position = Vector3(0, TOR_HOCH + 0.03, -2.62 + u * (TOR_HOCH - 0.1))
	_tor.rotation.x = u * PI * 0.5
	_griff.rotation.z = PI * 0.5 * clampf(_schloss * 4.0 if _schloss > 0.0 else 0.0, 0.0, 1.0)
	_tor_form.set_deferred("disabled", tor > 0.45)


# ---------------------------------------------------------------- Knoepfe

func _ich() -> Vector3:
	return welt.spieler.global_position - position


## Stehe ich auf dem Aufzug?
func _drauf(p: Vector3) -> bool:
	return absf(p.x) < X and absf(p.z) < Z and p.y > hoehe - 0.3 and p.y < hoehe + 2.3


## Was ich hier tun kann: [[Name, Text], ...]
func knoepfe() -> Array:
	var p := _ich()
	if absf(p.x) > 20.0 or absf(p.z) > 40.0 or faehrt or _gleich > 0.0 or _schloss > 0.0 or tor != tor_soll:
		return []
	if p.y > -2.0:
		if p.y > 2.2 or absf(p.x) > 4.2 or p.z < -8.5 or p.z > Z:
			return []
		if tor_soll > 0.5:
			return [["tor", "Tor zu"]]
		if p.z > -Z:
			return [["tor", "Tor auf"], ["fahr", "Runter"]] if _drauf(p) else []
		return [["tor", "Tor auf"]]
	if absf(p.x) < 4.6 and p.z > BANK_Z - 3.2 and p.y < -T + 2.5:
		return [["werkbank", "Werkbank"]]
	if _drauf(p):
		return [["fahr", "Hoch"]]
	if hoehe > -T + 0.1 and p.y < DECKE and Vector2(p.x, p.z).length() < 8.0:
		return [["fahr", "Rufen"]]
	return []


func tor_knopf() -> void:
	if faehrt or _schloss > 0.0:
		return
	if tor_soll > 0.5:
		_schliesse()
	elif tor <= 0.0:
		_schloss = 0.45
		welt.klang.kurz("schloss", 1.0)


func fahr_knopf() -> void:
	var p := _ich()
	if faehrt or tor > 0.0 or tor_soll > 0.0:
		return
	if _drauf(p):
		_los(hoehe > -T * 0.5)
	elif p.y < DECKE:
		_los(true)


func _schliesse() -> void:
	tor_soll = 0.0
	welt.klang.kurz("tor_zu", -9.0)


func _los(unten: bool) -> void:
	_unten = unten
	faehrt = true
	_v = 0.0
	_gleich = 0.0
	_raeume_leute()
	welt.klang.kurz("aufzug_halt", -10.0, 1.12)


## Wen ich trage oder wer in der Garage ist, kommt nicht mit: er steht wieder vor dem Tor.
func _raeume_leute() -> void:
	var weg := Vector3(-2.0, 0.6, -5.0)
	var getragen: Node3D = welt.arme.traegt
	if getragen in welt.menschen.liste:
		getragen.global_position = position + weg
		welt.arme.lass_los()
	for m in welt.menschen.liste:
		var p: Vector3 = m.global_position - position
		if absf(p.x) < X and absf(p.z) < Z and p.y > -1.0 and p.y < 2.4:
			m.verlasse_platz()
			m.global_position = position + weg + Vector3(randf_range(-1.0, 4.0), -0.5, 0)


# ---------------------------------------------------------------- Takt (ruft kern/spiel.gd vor meiner Bewegung auf)

func schritt(delta: float) -> void:
	var p := _ich()
	var nah := absf(p.x) < 60.0 and absf(p.z) < 60.0
	if _gezeigt != welt.geraet.teil:
		_zeige_teile()
	if _schloss > 0.0:
		_schloss -= delta
		if _schloss <= 0.0:
			_schloss = 0.0
			if hoehe < -0.01:
				_tor_danach = true
				_los(false)
			else:
				_oeffne()
		_stelle_tor()
	if tor != tor_soll:
		var alt := tor
		# niemanden einklemmen: steht etwas im Tor, geht es wieder auf
		if tor_soll < tor and tor < 0.75 and tor > 0.35 and _im_tor(p):
			_oeffne()
		tor = move_toward(tor, tor_soll, delta / 1.5)
		_stelle_tor()
		if tor == 0.0 and alt > 0.0:
			welt.klang.kurz("aufzug_halt", -9.0, 1.35)
			welt.kamera.stoss(0.03 if nah else 0.0)
			if _drauf(p):
				_gleich = 0.8       # Tor zu: gleich geht es hinunter
	elif tor > 0.0 and (Vector2(p.x, p.z).length() > 16.0 or p.y > 12.0):
		_schliesse()               # vergessen: es geht hinter mir zu
	if _gleich > 0.0:
		_gleich -= delta
		if _gleich <= 0.0 and hoehe >= -0.01 and _drauf(p):
			_los(true)
	if faehrt:
		_fahre(delta, p)
	var drin := tor <= 0.0 and tor_soll <= 0.0 and (absf(p.x) < X + 0.1 and absf(p.z) < Z + 0.1 and p.y < 2.5 and p.y > -T - 2.0 or p.y < DECKE and Plan.im_bunker(p.x + position.x, p.z + position.z))
	if drin != innen:
		innen = drin
		welt.stadt.verstecke(innen, welt.spieler.global_position)
		welt.rand.visible = not innen       # ihre Wiese liegt auch unter dem Huegel, quer durch den Schacht
		_licht_schalten()
		if innen and not _luft.playing:
			_luft.play()
	if nah:
		var k := smoothstep(-0.5, -5.0, p.y) if innen else 0.0
		if k != _tief:
			_tief = k
			welt.himmel.unter_tage(k)
			for n in [welt.menschen, welt.banden, welt.verkehr, welt.wracks, welt.pools, welt.riesenrad, welt.seefahrt, welt.feuer, welt.wasser]:      # von hier unten sieht man oben niemanden
				n.visible = k < 0.99
		_luft.volume_db = lerpf(_luft.volume_db, -20.0 if innen and p.y < -4.0 else -60.0, minf(1.0, delta * 2.0))
		welt.klang.um.volume_db = lerpf(welt.klang.um.volume_db, -45.0 if innen and p.y < -2.0 else (-20.0 if innen else -10.0 - 13.0 * welt.haeuser.dumpf), minf(1.0, delta * 2.5))
		if not innen and _luft.playing and _luft.volume_db < -50.0:
			_luft.stop()
		_fahrton.volume_db = lerpf(_fahrton.volume_db, -10.0 if faehrt and _v > 0.2 else -60.0, minf(1.0, delta * (4.0 if faehrt else 7.0)))
		_fahrton.pitch_scale = 0.75 + 0.25 * _v / SCHNELL
		if faehrt and not _fahrton.playing:
			_fahrton.volume_db = -30.0
			_fahrton.play()
		elif not faehrt and _fahrton.playing and _fahrton.volume_db < -50.0:
			_fahrton.stop()



func _oeffne() -> void:
	tor_soll = 1.0
	_licht_schalten()
	welt.klang.kurz("tor_auf", -9.0)


func _im_tor(p: Vector3) -> bool:
	if absf(p.x) < 3.2 and absf(p.z + 2.75) < 0.75 and p.y > -0.5 and p.y < 2.0:
		return true
	var frage := PhysicsShapeQueryParameters3D.new()
	frage.shape = BoxShape3D.new()
	frage.shape.size = Vector3(TOR_BREIT, 1.4, 0.5)
	frage.transform = Transform3D(Basis(), position + Vector3(0, 0.95, -2.75))
	frage.collision_mask = 16
	return not get_world_3d().direct_space_state.intersect_shape(frage, 1).is_empty()


func _fahre(delta: float, p: Vector3) -> void:
	var ziel := -T if _unten else 0.0
	# ich stehe darunter: anhalten, bis ich weg bin
	if _unten and absf(p.x) < X + 0.25 and absf(p.z) < Z + 0.25 and p.y < hoehe - 0.3 and p.y > -T - 1.0:
		_v = 0.0
		return
	var rest := absf(ziel - hoehe)
	_v = minf(minf(_v + 1.6 * delta, SCHNELL), sqrt(2.0 * 1.5 * rest) + 0.04)
	var neu := move_toward(hoehe, ziel, _v * delta)
	var dy := neu - hoehe
	var mit: bool = _drauf(p) and (welt.spieler.am_boden or p.y < hoehe + 0.6) and not welt.arme.steuert()
	hoehe = neu
	_buehne.position.y = hoehe
	_buehne.force_update_transform()
	if mit or _drauf(p) and dy > 0.0 and p.y < hoehe + 0.06:
		welt.spieler.position.y += dy
		welt.spieler.spitze = welt.spieler.position.y      # keine Fallhoehe
	# was auf dem Boden liegt, faehrt mit
	for d in get_tree().get_nodes_in_group("wurfding") + welt.wracks.lose:
		if not d.gehalten and not (d.get("fliegt") == true) and _drauf(d.global_position - position):
			d.global_position.y += dy
	if hoehe == ziel:
		faehrt = false
		_v = 0.0
		welt.klang.kurz("aufzug_halt", -5.0)
		welt.kamera.stoss(0.05)
		if _tor_danach and not _unten:
			_oeffne()
		_tor_danach = false


func _licht_schalten() -> void:
	for l in _lichter:
		l[0].visible = innen or not l[1] and tor + tor_soll > 0.0
