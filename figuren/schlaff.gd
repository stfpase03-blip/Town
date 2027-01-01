extends RefCounted
## Schlaffer Koerper (tot oder bewusstlos): 16 Punkte mit festen Abstaenden, die fallen, rutschen und an
## Kanten haengen bleiben. Setzt die Knochen direkt, die Animation steht dabei still. Benutzt von figuren/mensch.gd.

const Plan := preload("res://stadt/plan.gd")
const KNOCHEN := ["pelvis", "spine_03", "neck_01", "Head", "upperarm_l", "lowerarm_l", "hand_l", "upperarm_r", "lowerarm_r", "hand_r",
	"thigh_l", "calf_l", "foot_l", "thigh_r", "calf_r", "foot_r"]
const DICK := [0.12, 0.13, 0.08, 0.1, 0.08, 0.05, 0.05, 0.08, 0.05, 0.05, 0.1, 0.06, 0.06, 0.1, 0.06, 0.06]
# feste Abstaende
const STAB := [[0, 1], [1, 2], [1, 4], [1, 7], [2, 4], [2, 7], [4, 7], [0, 10], [0, 13], [10, 13], [1, 10], [1, 13], [2, 3],
	[4, 5], [5, 6], [7, 8], [8, 9], [10, 11], [11, 12], [13, 14], [14, 15]]
# [a, b, mindestens, hoechstens] (Anteil am Abstand im Stand)
const GRENZE := [[0, 2, 0.86, 1.0], [1, 3, 0.8, 1.02], [4, 3, 0.75, 1.3], [7, 3, 0.75, 1.3], [4, 10, 0.86, 1.1], [7, 13, 0.86, 1.1], [4, 6, 0.4, 1.0], [7, 9, 0.4, 1.0],
	[10, 12, 0.42, 1.0], [13, 15, 0.42, 1.0], [1, 11, 0.5, 1.2], [1, 14, 0.5, 1.2], [11, 14, 0.7, 5.0], [12, 15, 0.7, 5.0], [6, 1, 0.3, 5.0], [9, 1, 0.3, 5.0]]
const SCHWERE := 20.0

var welt: Node3D
var sk: Skeleton3D
var p := PackedVector3Array()
var v := PackedVector3Array()
var wach := true
var halter := Vector3.INF           # hier haengt er am Arm
var nass := false
var schnell := 0.0                  # Tempo des schnellsten Punkts
var _stab_a := PackedInt32Array()
var _stab_b := PackedInt32Array()
var _lang := PackedFloat32Array()
var _gr_a := PackedInt32Array()
var _gr_b := PackedInt32Array()
var _gr_min := PackedFloat32Array()
var _gr_max := PackedFloat32Array()
var _auf_o := PackedVector3Array()  # worauf jeder Punkt zuletzt lag (Normale ZERO = auf nichts)
var _raus := PackedVector3Array()      # wohin ein Punkt gerade aus dem Boden geschoben wurde
var _auf_n := PackedVector3Array()
var _von := PackedVector3Array()       # hier war der Punkt, als er zuletzt nach Boden und Waenden gefragt hat
var _bild := randi() % 12
var _frage := PhysicsRayQueryParameters3D.new()
var _still := 0.0
var _seit := 0.0
var _nr := {}                       # Name -> Knochen
var _ruhe := {}                     # Name -> Basis im Stand
var _rahmen_b: Basis                # Becken und Brust im Stand
var _rahmen_o: Basis
var _mass := 1.0


func beginne(w: Node3D, s: Skeleton3D, tempo: Vector3, dreh := Vector3.ZERO) -> void:
	welt = w
	sk = s
	_mass = sk.global_basis.y.length()
	for n: String in KNOCHEN + ["spine_01", "spine_02", "clavicle_l", "clavicle_r"]:
		_nr[n] = sk.find_bone(n)
		_ruhe[n] = sk.get_bone_global_rest(_nr[n]).basis.orthonormalized()
	var stand := PackedVector3Array()
	for i in KNOCHEN.size():
		var t := _stellung(_nr[KNOCHEN[i]])
		var g := sk.get_bone_global_rest(_nr[KNOCHEN[i]])
		var weiter := Vector3(0, 0.15, 0.02) if i == 3 else Vector3.ZERO
		p.append(sk.global_transform * (t.origin + t.basis.orthonormalized() * _ruhe[KNOCHEN[i]].inverse() * weiter))
		stand.append(sk.global_basis * (g.origin + weiter))
	for i in p.size():
		v.append((tempo + dreh.cross(p[i] - p[1])).limit_length(45.0))
	for a in STAB:
		_stab_a.append(a[0])
		_stab_b.append(a[1])
		_lang.append(stand[a[0]].distance_to(stand[a[1]]))
	for a in GRENZE:
		var l := stand[a[0]].distance_to(stand[a[1]])
		if a[0] in [4, 7] and a[1] in [6, 9]:
			l = stand[a[0]].distance_to(stand[a[0] + 1]) + stand[a[0] + 1].distance_to(stand[a[1]])
		_gr_a.append(a[0])
		_gr_b.append(a[1])
		_gr_min.append(l * a[2])
		_gr_max.append(l * a[3])
	_auf_o.resize(p.size())
	_auf_n.resize(p.size())
	_raus.resize(p.size())
	_von = p.duplicate()
	schnell = tempo.length()
	_rahmen_b = _rahmen(sk.get_bone_global_rest(_nr.pelvis).origin, sk.get_bone_global_rest(_nr.spine_03).origin, sk.get_bone_global_rest(_nr.thigh_l).origin, sk.get_bone_global_rest(_nr.thigh_r).origin)
	_rahmen_o = _rahmen(sk.get_bone_global_rest(_nr.spine_03).origin, sk.get_bone_global_rest(_nr.neck_01).origin, sk.get_bone_global_rest(_nr.upperarm_l).origin, sk.get_bone_global_rest(_nr.upperarm_r).origin)


## Stellung eines Knochens, von Hand gerechnet (das Skelett selbst liefert manchmal alte Werte)
func _stellung(b: int) -> Transform3D:
	var t := Transform3D()
	while b >= 0:
		t = sk.get_bone_pose(b) * t
		b = sk.get_bone_parent(b)
	return t


static func _rahmen(unten: Vector3, oben: Vector3, l: Vector3, r: Vector3) -> Basis:
	var hoch := (oben - unten).normalized()
	var links := (l - r).slide(hoch).normalized()
	if links.length_squared() < 0.5:
		links = hoch.cross(Vector3.FORWARD).normalized() if absf(hoch.z) < 0.9 else hoch.cross(Vector3.RIGHT).normalized()
	return Basis(links, hoch, links.cross(hoch))


## Stoss auf den ganzen Koerper; "wo" (Punkt) bekommt am meisten ab.
func stoss(s: Vector3, wo := 1) -> void:
	wach = true
	_still = 0.0
	_seit = 0.0
	for i in v.size():
		v[i] = (v[i] + s * (1.0 if i == wo else 0.75) * randf_range(0.8, 1.1)).limit_length(45.0)
	schnell = maxf(schnell, s.length())


## Alles versetzen (z. B. wenn der Arm ihn packt).
func setze(weg: Vector3) -> void:
	for i in p.size():
		p[i] += weg
	_von = p.duplicate()


## Ein Stueck Zeit. Zurueck: der haerteste neue Aufprall {ort, n, tempo, k} oder leer.
## Laeuft fuer viele Tote zugleich: alles in lokalen Feldern, ohne Unteraufrufe; wer kaum noch rutscht, prueft
## die Welt nur jedes dritte Mal und merkt sich dazwischen die Flaeche, auf der er liegt.
func schritt(dt: float) -> Dictionary:
	_seit += dt
	dt = minf(dt, 0.034)
	_bild += 1
	var alt := p
	var q := p.duplicate()
	var u := v
	var zahl := q.size()
	for i in zahl:
		var w := u[i]
		w.y = maxf(w.y - SCHWERE * dt, -42.0)
		var o := q[i]
		if o.y < Plan.WASSER_Y + 0.05 and (nass or welt.wasser.im_wasser(Vector3(o.x, Plan.WASSER_Y - 0.1, o.z))):
			nass = true
			w.y += (SCHWERE + clampf((Plan.WASSER_Y - 0.1 - o.y) * 30.0, 0.0, 14.0)) * dt
			w *= 1.0 - minf(1.0, 3.0 * dt)
		u[i] = w
		q[i] = o + w * dt
	var haelt := halter.is_finite()
	if haelt:
		q[1] = halter
	# viele zugleich: eher liegen bleiben, das sieht im Getuemmel keiner
	var viele: bool = welt.menschen.wache > 2
	var stab_a := _stab_a
	var stab_b := _stab_b
	var lang := _lang
	var gr_a := _gr_a
	var gr_b := _gr_b
	var gr_min := _gr_min
	var gr_max := _gr_max
	var staebe := stab_a.size()
	var grenzen := gr_a.size()
	for runde in (6 if haelt or schnell > 5.0 else 4):
		for k in staebe:
			var a := stab_a[k]
			var b := stab_b[k]
			var w := q[b] - q[a]
			var ist := w.length()
			if ist < 0.0001:
				continue
			w *= (ist - lang[k]) / ist
			if haelt and a == 1:
				q[b] -= w
			elif haelt and b == 1:
				q[a] += w
			else:
				w *= 0.5
				q[a] += w
				q[b] -= w
		for k in grenzen:
			var a := gr_a[k]
			var b := gr_b[k]
			var w := q[b] - q[a]
			var ist := w.length_squared()
			var soll := gr_min[k]
			if ist >= soll * soll:
				soll = gr_max[k]
				if ist <= soll * soll:
					continue
			if ist < 0.00000001:
				continue
			ist = sqrt(ist)
			w *= (ist - soll) / ist
			if haelt and a == 1:
				q[b] -= w
			elif haelt and b == 1:
				q[a] += w
			else:
				w *= 0.5
				q[a] += w
				q[b] -= w
		if runde % 2 == 0:
			p = q
			_gelenke()
			q = p
	# Boden und Waende
	var hart := {}
	_raus.fill(Vector3.ZERO)
	var raum := sk.get_world_3d().direct_space_state
	for i in zahl:
		if haelt and i == 1:
			continue
		var o := q[i]
		var dick: float = DICK[i]
		var n := _auf_n[i]
		var auf := _auf_o[i]
		var liegt := n != Vector3.ZERO
		var k: Object = null
		var geprueft := false
		# die Strahlen sind das Teure hier: Schnelle fragen jedes zweite Mal, dafuer den ganzen Weg seit dem letzten Mal
		if (_bild + i) % 3 == 0 or haelt or (_bild + i) % 2 == 0 and u[i].length_squared() > 2.2:
			geprueft = true
			liegt = false
			var w := o - _von[i]
			var l := w.length()
			var h := {}
			if l > 0.02:
				_frage.from = _von[i]
				_frage.to = o + w / l * dick
				_frage.collision_mask = 1 | 8 | 16 | 64
				h = raum.intersect_ray(_frage)
			if h.is_empty():
				# am Hang von der Flaeche aus suchen, auf der er eben lag: sonst beginnt der Strahl schon darunter
				if n != Vector3.ZERO and n.y < 0.97:
					_frage.from = o + n * 0.3
					_frage.to = o - n * (dick + 0.03)
				else:
					_frage.from = o + Vector3.UP * 0.1
					_frage.to = o - Vector3.UP * dick
				_frage.collision_mask = 1 | 8 | 16
				h = raum.intersect_ray(_frage)
			if not h.is_empty() and h.normal != Vector3.ZERO:      # ZERO: der Strahl begann in etwas drin
				liegt = true
				n = h.normal
				auf = h.position
				k = h.collider
			elif i > 0 and not haelt and o.y < q[0].y - 0.2 and _steckt(raum, q[0], o):
				# ein Fuss oder eine Hand ist durch den Boden geraten, das Becken liegt darueber: wieder herauf
				liegt = true
				n = _frage_n
				auf = _frage_o
			elif (_bild + i) % 4 == 0 and not nass:
				# Notnetz: nie unter die Karte. Nur, wenn wirklich nichts mehr unter ihm ist: Plan.boden ist an
				# manchen Haengen hoeher als der sichtbare Boden, dann schwebte und zappelte er.
				var tief: float = Plan.boden(o.x, o.z, o.y + 0.5)
				if o.y < tief + dick and welt.menschen.strahl(o + Vector3.UP * 0.1, o - Vector3.UP * 12.0, 1).is_empty():
					liegt = true
					n = Vector3.UP
					auf = Vector3(o.x, tief, o.z)
			_auf_n[i] = n if liegt else Vector3.ZERO
			_auf_o[i] = auf
			_von[i] = o
		if not liegt:
			continue
		var tempo := -u[i].dot(n)
		if tempo > 4.0 and (hart.is_empty() or tempo > hart.tempo):
			hart = {"ort": auf, "n": n, "tempo": tempo, "k": k}
		var tief_drin := minf(0.0, (o - auf).dot(n) - dick)
		if tief_drin < 0.0:
			o -= n * tief_drin
			_raus[i] = n
		# rutscht noch ein Stueck
		q[i] = o - (o - alt[i]).slide(n) * minf(1.0, (0.35 if tempo > 3.0 else 0.2) * dt * 60.0)
		if geprueft:
			_von[i] = q[i]
	var schnellste := 0.0
	var bremse := 1.0 - minf(0.5, (2.2 if haelt else 0.5) * dt)
	for i in zahl:
		var w := ((q[i] - alt[i]) / dt).limit_length(45.0)
		# herausgeschoben werden gibt keinen Schwung: sonst huepft er am Hang endlos
		var ab := w.dot(_raus[i])
		if ab > 0.0:
			w -= _raus[i] * ab
		u[i] = w * bremse
		schnellste = maxf(schnellste, w.length_squared())
	p = q
	v = u
	schnell = sqrt(schnellste)
	# je laenger er schon liegt, desto weniger Zappeln reicht zum Einschlafen
	var ruhig := 0.3 if _seit < 1.5 else 0.8 if _seit < 3.0 else 2.0
	_still = _still + dt if schnell < ruhig else 0.0
	if not haelt and (_still > (0.15 if viele else 0.3) or _seit > (3.5 if viele else 7.0) and schnell < 5.0 or _seit > 14.0):
		wach = false
	zeige()
	return hart


var _frage_n: Vector3
var _frage_o: Vector3


## Liegt zwischen der Hoehe des Beckens und diesem Punkt eine Flaeche?
func _steckt(raum: PhysicsDirectSpaceState3D, becken: Vector3, o: Vector3) -> bool:
	_frage.from = Vector3(o.x, becken.y + 0.1, o.z)
	_frage.to = o
	_frage.collision_mask = 1
	var h := raum.intersect_ray(_frage)
	if h.is_empty() or h.normal.y < 0.5:
		return false
	_frage_n = h.normal
	_frage_o = h.position
	return true


## Knie und Ellbogen knicken nur in ihre Richtung.
func _gelenke() -> void:
	var vor := _rahmen(p[0], p[1], p[10], p[13]).z
	for i: int in [10, 13]:
		var k := (p[i + 1] - (p[i] + p[i + 2]) * 0.5).dot(vor)
		if k < 0.0:
			p[i + 1] -= vor * k * 0.5
			p[i + 2] += vor * k * 0.25
	vor = _rahmen(p[1], p[2], p[4], p[7]).z
	for i: int in [4, 7]:
		var k := (p[i + 1] - (p[i] + p[i + 2]) * 0.5).dot(vor)
		if k > 0.0:
			p[i + 1] -= vor * k * 0.2


## Knochen nach den Punkten ausrichten.
func zeige() -> void:
	var zu := sk.global_transform.affine_inverse()
	var q := PackedVector3Array()
	for o in p:
		q.append(zu * o)
	var becken := _rahmen(q[0], q[1], q[10], q[13]) * _rahmen_b.inverse()
	var brust := _rahmen(q[1], q[2], q[4], q[7]) * _rahmen_o.inverse()
	var g := {}
	var wurzel := sk.get_bone_parent(_nr.pelvis)
	var w := _stellung(wurzel)
	_setze("pelvis", becken, w.basis.orthonormalized(), g)
	var qb := becken.get_rotation_quaternion()
	var qo := brust.get_rotation_quaternion()
	_setze("spine_01", Basis(qb.slerp(qo, 0.33)), g.pelvis, g)
	_setze("spine_02", Basis(qb.slerp(qo, 0.66)), g.spine_01, g)
	_setze("spine_03", brust, g.spine_02, g)
	# die Wirbelsaeule biegt sich etwas anders als die Punkte: den halben Fehler uebernimmt das Becken, sonst
	# sinken Brust und Arme in den Boden
	var mitte := q[0]
	var davor := "pelvis"
	for n in ["spine_01", "spine_02", "spine_03"]:
		mitte += (g[davor] as Basis) * sk.get_bone_pose_position(_nr[n])
		davor = n
	sk.set_bone_pose_position(_nr.pelvis, w.affine_inverse() * (q[0] + ((q[1] - mitte) * 0.6).limit_length(0.15)))
	var kopf := _nach(brust, Vector3(0, 0.95, 0.1).normalized(), q[3] - q[2])
	_setze("neck_01", Basis(qo.slerp(kopf.get_rotation_quaternion(), 0.5)), g.spine_03, g)
	_setze("Head", kopf, g.neck_01, g)
	for s in 2:
		var e: String = ["_l", "_r"][s]
		var seite := Vector3.RIGHT if s == 0 else Vector3.LEFT
		_setze("clavicle" + e, brust, g.spine_03, g)
		var i := 4 + s * 3
		var o := _nach(brust, seite, q[i + 1] - q[i])
		_setze("upperarm" + e, o, g["clavicle" + e], g)
		var u := _nach(o, seite, q[i + 2] - q[i + 1])
		_setze("lowerarm" + e, u, g["upperarm" + e], g)
		_setze("hand" + e, u, g["lowerarm" + e], g)
		i = 10 + s * 3
		o = _nach(becken, Vector3.DOWN, q[i + 1] - q[i])
		_setze("thigh" + e, o, g.pelvis, g)
		u = _nach(o, Vector3.DOWN, q[i + 2] - q[i + 1])
		_setze("calf" + e, u, g["thigh" + e], g)
		_setze("foot" + e, u * Basis(Vector3.RIGHT, 0.45), g["calf" + e], g)


## d so weiterdrehen, dass die Richtung "stand" nach "hin" zeigt
static func _nach(d: Basis, stand: Vector3, hin: Vector3) -> Basis:
	var ist := d * stand
	hin = hin.normalized()
	if ist.dot(hin) < -0.999 or hin.length_squared() < 0.5:
		return d
	return Basis(Quaternion(ist.normalized(), hin)) * d


func _setze(name: String, d: Basis, eltern: Basis, g: Dictionary) -> void:
	var b: Basis = (d * _ruhe[name]).orthonormalized()
	g[name] = b
	sk.set_bone_pose_rotation(_nr[name], (eltern.inverse() * b).get_rotation_quaternion())
