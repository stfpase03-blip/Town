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
var _lang: Array = []
var _grenz: Array = []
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
		_lang.append(stand[a[0]].distance_to(stand[a[1]]))
	for a in GRENZE:
		var l := stand[a[0]].distance_to(stand[a[1]])
		if a[0] in [4, 7] and a[1] in [6, 9]:
			l = stand[a[0]].distance_to(stand[a[0] + 1]) + stand[a[0] + 1].distance_to(stand[a[1]])
		_grenz.append(Vector2(l * a[2], l * a[3]))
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


## Alles versetzen (z. B. wenn der Arm ihn packt).
func setze(weg: Vector3) -> void:
	for i in p.size():
		p[i] += weg


## Ein Stueck Zeit. Zurueck: der haerteste neue Aufprall {ort, n, tempo, k} oder leer.
func schritt(dt: float) -> Dictionary:
	dt = minf(dt, 0.034)
	_seit += dt
	var alt := p.duplicate()
	for i in p.size():
		v[i].y = maxf(v[i].y - SCHWERE * dt, -42.0)
		if p[i].y < Plan.WASSER_Y + 0.05 and (nass or welt.wasser.im_wasser(Vector3(p[i].x, Plan.WASSER_Y - 0.1, p[i].z))):
			nass = true
			v[i].y += (SCHWERE + clampf((Plan.WASSER_Y - 0.1 - p[i].y) * 30.0, 0.0, 14.0)) * dt
			v[i] *= 1.0 - minf(1.0, 3.0 * dt)
		p[i] += v[i] * dt
	if halter.is_finite():
		p[1] = halter
	var haelt := halter.is_finite()
	for runde in 6:
		for k in STAB.size():
			_halte(STAB[k][0], STAB[k][1], _lang[k], haelt)
		for k in GRENZE.size():
			var a: int = GRENZE[k][0]
			var b: int = GRENZE[k][1]
			var l := p[a].distance_to(p[b])
			var g: Vector2 = _grenz[k]
			if l < g.x or l > g.y:
				_halte(a, b, clampf(l, g.x, g.y), haelt)
		if runde % 2 == 0:
			_gelenke()
	# Boden und Waende
	var hart := {}
	for i in p.size():
		if haelt and i == 1:
			continue
		var h := _stoesst(alt[i], p[i], DICK[i])
		if h.is_empty():
			var tief: float = Plan.boden(p[i].x, p[i].z, p[i].y + 0.5) + DICK[i]
			if p[i].y < tief and not nass:
				h = {"position": Vector3(p[i].x, tief - DICK[i], p[i].z), "normal": Vector3.UP, "collider": null}
		if h.is_empty():
			continue
		var n: Vector3 = h.normal
		var schnell := -v[i].dot(n)
		if schnell > 4.0 and (hart.is_empty() or schnell > hart.tempo):
			hart = {"ort": h.position, "n": n, "tempo": schnell, "k": h.collider}
		var q := p[i] - n * minf(0.0, (p[i] - h.position).dot(n) - DICK[i])
		# rutscht noch ein Stueck
		var weg := (q - alt[i]).slide(n)
		q -= weg * minf(1.0, (0.35 if schnell > 3.0 else 0.2) * dt * 60.0)
		p[i] = q
	var schnellste := 0.0
	for i in p.size():
		var neu := ((p[i] - alt[i]) / dt).limit_length(45.0)
		v[i] = neu * (1.0 - minf(0.5, (2.2 if haelt else 0.5) * dt))
		schnellste = maxf(schnellste, neu.length_squared())
	_still = _still + dt if schnellste < 0.09 or _seit > 5.0 and schnellste < 1.0 else 0.0
	if not haelt and (_still > 0.35 or _seit > 14.0):
		wach = false
	zeige()
	return hart


func _halte(a: int, b: int, l: float, haelt: bool) -> void:
	var w := p[b] - p[a]
	var ist := w.length()
	if ist < 0.0001:
		return
	w *= (ist - l) / ist
	if haelt and a == 1:
		p[b] -= w
	elif haelt and b == 1:
		p[a] += w
	else:
		p[a] += w * 0.5
		p[b] -= w * 0.5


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


func _stoesst(a: Vector3, b: Vector3, dick: float) -> Dictionary:
	var w := b - a
	var l := w.length()
	if l > 0.02:
		var h: Dictionary = welt.menschen.strahl(a, b + w / l * dick, 1 | 8 | 16 | 64)
		if not h.is_empty():
			return h
	return welt.menschen.strahl(b + Vector3.UP * 0.1, b - Vector3.UP * dick, 1 | 8 | 16)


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
	sk.set_bone_pose_position(_nr.pelvis, w.affine_inverse() * q[0])
	_setze("pelvis", becken, w.basis.orthonormalized(), g)
	var qb := becken.get_rotation_quaternion()
	var qo := brust.get_rotation_quaternion()
	_setze("spine_01", Basis(qb.slerp(qo, 0.33)), g.pelvis, g)
	_setze("spine_02", Basis(qb.slerp(qo, 0.66)), g.spine_01, g)
	_setze("spine_03", brust, g.spine_02, g)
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
