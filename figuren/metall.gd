extends Node3D
## Metall am Koerper der Anfuehrer (figuren/schlaeger.gd, kern/banden.gd), im Stil meiner Greifarme.
## "klingen": zwei lange Klingen statt der Haende. "sprung": Beine aus Metall mit Federklingen statt der Fuesse.
## "kette": rechte Hand an einer Kette, sie schiesst heraus (Ablauf: schlaeger.gd _kette_laeuft). "halb": rechte Koerperhaelfte.
## "arm": dicker rechter Arm mit Greifhand. "beine": sechs Spinnenbeine statt Beine, jeder Fuss haelt seinen Platz,
## bis er umgreift. Alle Beine zusammen = zwei MultiMeshes.

const Netz := preload("res://bau/netz.gd")
const Stoffe := preload("res://bau/material.gd")
const DUNKEL := Color(0.3, 0.32, 0.36)
const HELL := Color(0.55, 0.57, 0.62)
const LICHT := Color(1.0, 0.42, 0.05)
const WEISS := Color(0.75, 0.9, 1.0)
const GRUEN := Color(0.2, 1.0, 0.42)
const GLIED := 0.13              # Abstand der Kettenglieder
const HUB := 0.42                # so viel hoeher sitzt er auf den Spinnenbeinen
const HUB_FEDER := 0.13
const WEG := {"arm": ["hand_r"], "beine": ["thigh_l", "thigh_r"], "klingen": ["hand_l", "hand_r"], "sprung": ["foot_l", "foot_r"], "kette": ["hand_r"], "halb": ["hand_r", "foot_r"]}
const BEINE := 6
const WINKEL := [0.55, -0.55, 1.6, -1.6, 2.6, -2.6]      # vorn links, vorn rechts, ...
const OBEN := 0.8
const UNTEN := 1.72

static var _netze := {}

var m: Node3D                    # der Mensch (schlaeger.gd)
var art := ""
var hub := 0.0
var fehlt := {}                  # abgerissene Beine
var heil := 3                    # so viele Konter mit der Faust haelt der Arm aus
var _ober: MultiMesh
var _unter: MultiMesh
var _mi: Array = []
var _fuss := PackedVector3Array()
var _von := PackedVector3Array()
var _nach := PackedVector3Array()
var _zug := PackedFloat32Array()
var _alt := Vector3.ZERO
var _tempo := Vector3.ZERO
var _boden := 0.0
var _bild := 0
var _ton := 0.0
var _st_t := -1.0                # Stich: laeuft seit
var _st_los := 0.5               # ... und trifft dann
var _st_bein := 0
var _t := 0.0
var _hand: MeshInstance3D        # Kettenhand: sitzt am Arm ...
var _flug: MeshInstance3D        # ... oder fliegt
var _glieder: MultiMesh
var _draussen := false
var _ort := Vector3.ZERO


func baue(wer: Node3D, welche: String) -> void:
	m = wer
	art = welche
	process_priority = 5
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var sk: Skeleton3D = m.skelett()
	if art == "arm":
		_an(sk, "upperarm_r", "lowerarm_r", _hole("ober_arm"))
		_an(sk, "lowerarm_r", "hand_r", _hole("unter_arm"))
		set_process(false)
		return
	if art == "halb":
		_an(sk, "upperarm_r", "lowerarm_r", _hole("halb_ober"))
		_an(sk, "lowerarm_r", "hand_r", _hole("halb_unter"))
		_an(sk, "thigh_r", "calf_r", _hole("halb_schenkel"))
		_an(sk, "calf_r", "foot_r", _hole("halb_wade"))
		_an(sk, "spine_03", "", _hole("halb_brust"))
		_an(sk, "spine_01", "", _hole("halb_bauch"))
		_an(sk, "Head", "", _hole("halb_kopf"))
		set_process(false)
		return
	if art == "kette":
		_an(sk, "upperarm_r", "lowerarm_r", _hole("ketten_ober"))
		_an(sk, "lowerarm_r", "hand_r", _hole("ketten_unter"))
		_hand = _an(sk, "lowerarm_r", "hand_r", _hole("ketten_hand"))
		_flug = MeshInstance3D.new()
		_flug.mesh = _hole("ketten_hand_frei")
		_flug.top_level = true
		_flug.visible = false
		add_child(_flug)
		_glieder = MultiMesh.new()
		_glieder.transform_format = MultiMesh.TRANSFORM_3D
		_glieder.mesh = _hole("glied")
		_glieder.instance_count = 96
		_glieder.visible_instance_count = 0
		var mk := MultiMeshInstance3D.new()
		mk.multimesh = _glieder
		mk.top_level = true
		mk.custom_aabb = AABB(Vector3(-14, -4, -14), Vector3(28, 8, 28))
		add_child(mk)
		_mi.append(mk)
		return
	if art == "klingen":
		for s in ["_l", "_r"]:
			_an(sk, "lowerarm" + s, "hand" + s, _hole("klinge_arm"))
		set_process(false)
		return
	if art == "sprung":
		for s in ["_l", "_r"]:
			_an(sk, "thigh" + s, "calf" + s, _hole("feder_ober"))
			_an(sk, "calf" + s, "foot" + s, _hole("feder_unter"))
		return
	_an(sk, "pelvis", "", _hole("huefte"))
	for name in ["ober_bein", "unter_bein"]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _hole(name)
		mm.instance_count = BEINE
		for i in BEINE:
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.top_level = true
		mi.custom_aabb = AABB(Vector3(-4, -3, -4), Vector3(8, 8, 8))
		mi.visibility_range_end = 95.0
		add_child(mi)
		_mi.append(mi)
	_ober = _mi[0].multimesh
	_unter = _mi[1].multimesh
	_fuss.resize(BEINE)
	_von.resize(BEINE)
	_nach.resize(BEINE)
	_zug.resize(BEINE)


## Ein Stueck an einen Knochen: z zeigt zum naechsten Gelenk und ist dort genau 1 (ohne "bis": aufrecht)
func _an(sk: Skeleton3D, knochen: String, bis: String, netz: Mesh) -> MeshInstance3D:
	var b := BoneAttachment3D.new()
	b.name = "Metall_" + knochen
	b.bone_name = knochen
	sk.add_child(b)
	var mi := MeshInstance3D.new()
	mi.mesh = netz
	mi.visibility_range_end = 95.0
	var ruhe := sk.get_bone_global_rest(sk.find_bone(knochen))
	var mass := 1.0 / _mass(sk)
	var dreh := Basis.from_scale(Vector3.ONE * mass)
	if bis != "":
		var z := sk.get_bone_global_rest(sk.find_bone(bis)).origin - ruhe.origin
		var x := Vector3.UP.cross(z.normalized()).normalized()
		dreh = Basis(x * mass, z.normalized().cross(x) * mass, z)
	mi.transform = ruhe.affine_inverse() * Transform3D(dreh, ruhe.origin)
	b.add_child(mi)
	return mi


func _mass(sk: Skeleton3D) -> float:
	var auf := Basis()
	var k: Node = sk
	while k != m.figur and k is Node3D:
		auf = (k as Node3D).transform.basis * auf
		k = k.get_parent()
	return auf.get_scale().y


## Alles wieder dran (er steht neu da).
func neu() -> void:
	fehlt.clear()
	heil = 3
	var sk: Skeleton3D = m.skelett()
	for name in WEG[art]:
		sk.set_bone_pose_scale(sk.find_bone(name), Vector3.ONE * 0.001)
	if art in ["arm", "klingen", "halb"]:
		return
	if art == "kette":
		_dock()
		return
	hub = HUB if art == "beine" else HUB_FEDER
	m._achse.position.y = m.MITTE + hub
	if art == "sprung":
		return
	_st_t = -1.0
	_alt = m.position
	_tempo = Vector3.ZERO
	for i in BEINE:
		_nach[i] = _platz(i, 1.0)
		_fuss[i] = _nach[i]
		_zug[i] = 1.0


static func _hole(name: String) -> ArrayMesh:
	if _netze.has(name):
		return _netze[name]
	var n := Netz.new()
	var quer := Basis(Vector3.RIGHT, PI / 2.0)
	match name:
		"ober_arm":
			n.kugel(Vector3(0, 0, 0.02), Vector3(0.135, 0.135, 0.3), HELL, Netz.GLATT, Netz.METALL, 10, 6)
			n.rolle(Vector3(0, 0, 0.12), 0.1, 0.078, 0.8, DUNKEL, Netz.BLECH, Netz.METALL, 8, quer)
			n.rolle(Vector3(0, 0, 0.45), 0.1, 0.1, 0.12, HELL, Netz.GLATT, Netz.METALL, 8, quer)
			for s in [-1.0, 1.0]:
				n.rolle(Vector3(s * 0.085, 0.06, 0.1), 0.022, 0.022, 0.85, HELL, Netz.GLATT, Netz.METALL, 5, quer)
		"unter_arm":
			n.kugel(Vector3.ZERO, Vector3(0.1, 0.1, 0.36), HELL, Netz.GLATT, Netz.METALL, 10, 6)
			n.rolle(Vector3(0, 0, 0.1), 0.082, 0.118, 0.78, DUNKEL, Netz.BLECH, Netz.METALL, 8, quer)
			n.rolle(Vector3(0, 0, 0.3), 0.108, 0.108, 0.1, HELL, Netz.GLATT, Netz.METALL, 8, quer)
			n.rolle(Vector3(0, 0, 0.86), 0.128, 0.128, 0.16, HELL, Netz.GLATT, Netz.METALL, 8, quer)
			n.rolle(Vector3(0, 0, 1.02), 0.05, 0.045, 0.05, LICHT, Netz.GLATT, Netz.NEON, 8, quer)
			for i in 4:
				# dicke Finger: auf der Handflaeche drei, einer gegenueber
				var d := Basis(Vector3.BACK, [-0.6, 0.0, 0.6, PI][i])
				n.kiste(d * Vector3(0, 0.088, 1.24), Vector3(0.058, 0.055, 0.5), DUNKEL, Netz.BLECH, Netz.METALL, 0.0, 0.0, false, d * Basis(Vector3.RIGHT, -0.06))
				n.kiste(d * Vector3(0, 0.062, 1.56), Vector3(0.046, 0.07, 0.24), HELL, Netz.GLATT, Netz.METALL, 0.0, 0.0, false, d * Basis(Vector3.RIGHT, 0.1))
		"ketten_ober":
			n.kugel(Vector3(0, 0, 0.02), Vector3(0.115, 0.115, 0.24), HELL, Netz.GLATT, Netz.METALL, 10, 6)
			n.rolle(Vector3(0, 0, 0.12), 0.088, 0.07, 0.82, DUNKEL, Netz.BLECH, Netz.METALL, 8, quer)
			n.rolle(Vector3(0, 0, 0.5), 0.088, 0.088, 0.1, HELL, Netz.GLATT, Netz.METALL, 8, quer)
		"ketten_unter":
			# Unterarm mit Kettentrommel quer darauf, vorn die offene Muendung
			n.kugel(Vector3.ZERO, Vector3(0.088, 0.088, 0.32), HELL, Netz.GLATT, Netz.METALL, 10, 6)
			n.rolle(Vector3(0, 0, 0.08), 0.074, 0.084, 0.8, DUNKEL, Netz.BLECH, Netz.METALL, 8, quer)
			n.rolle(Vector3(0, 0, 0.84), 0.1, 0.1, 0.15, HELL, Netz.GLATT, Netz.METALL, 8, quer)
			for k in 3:
				n.rolle(Vector3(-0.07, 0.09, 0.3 + k * 0.17), 0.045, 0.045, 0.14, Color(0.44, 0.46, 0.5), Netz.BLECH, Netz.METALL, 8, Basis(Vector3.BACK, -PI / 2.0))
			n.rolle(Vector3(0, 0, 0.985), 0.06, 0.06, 0.02, GRUEN, Netz.GLATT, Netz.NEON, 8, quer)
		"ketten_hand", "ketten_hand_frei":
			# vier Krallen, am Arm in Armlaengen gestreckt (0,26 m = 1), frei in Metern; z = nach vorn
			var frei := name == "ketten_hand_frei"
			var l := 0.26 if frei else 1.0
			var v := 0.0 if frei else 1.02
			n.rolle(Vector3(0, 0, v), 0.058, 0.082, 0.3 * l, HELL, Netz.GLATT, Netz.METALL, 8, quer)
			n.kugel(Vector3(0, 0, v + 0.32 * l), Vector3(0.082, 0.082, 0.14 * l), DUNKEL, Netz.BLECH, Netz.METALL, 8, 5)
			for i in 4:
				var d := Basis(Vector3.BACK, [-0.62, 0.0, 0.62, PI][i])
				n.kiste(d * Vector3(0, 0.1, v + 0.52 * l), Vector3(0.036, 0.04, 0.46 * l), DUNKEL, Netz.BLECH, Netz.METALL, 0.0, 0.0, false, d * Basis(Vector3.RIGHT, -0.12 if frei else -0.04))
				n.kiste(d * Vector3(0, 0.085, v + 0.84 * l), Vector3(0.028, 0.045, 0.28 * l), HELL, Netz.GLATT, Netz.METALL, 0.0, 0.0, false, d * Basis(Vector3.RIGHT, 0.45 if frei else 0.14))
		"glied":
			# ein Kettenglied, lang in z
			var g := Color(0.5, 0.52, 0.56)
			for s in [-1.0, 1.0]:
				n.rolle(Vector3(s * 0.028, 0, -0.06), 0.0125, 0.0125, 0.12, g, Netz.GLATT, Netz.METALL, 4, quer, false)
				n.rolle(Vector3(-0.034, 0, s * 0.07), 0.0125, 0.0125, 0.068, g, Netz.GLATT, Netz.METALL, 4, Basis(Vector3.BACK, -PI / 2.0))
		"halb_ober":
			n.kugel(Vector3(0, 0, 0.03), Vector3(0.128, 0.128, 0.3), HELL, Netz.GLATT, Netz.METALL, 10, 6)
			n.rolle(Vector3(0, 0, 0.14), 0.098, 0.08, 0.8, DUNKEL, Netz.BLECH, Netz.METALL, 8, quer)
		"halb_unter":
			n.kugel(Vector3.ZERO, Vector3(0.096, 0.096, 0.34), HELL, Netz.GLATT, Netz.METALL, 10, 6)
			n.rolle(Vector3(0, 0, 0.08), 0.084, 0.076, 0.88, DUNKEL, Netz.BLECH, Netz.METALL, 8, quer)
			n.rolle(Vector3(0, 0, 0.84), 0.092, 0.092, 0.13, HELL, Netz.GLATT, Netz.METALL, 8, quer)
			# geschlossene Faust
			n.kiste(Vector3(0, 0, 1.24), Vector3(0.115, 0.105, 0.42), HELL, Netz.GLATT, Netz.METALL, 0.0)
			for k in 4:
				n.kiste(Vector3(-0.045 + k * 0.03, 0.0, 1.47), Vector3(0.025, 0.1, 0.1), DUNKEL, Netz.GLATT, Netz.METALL, 0.0)
		"halb_schenkel":
			n.kugel(Vector3(0, 0, 0.1), Vector3(0.152, 0.152, 0.2), HELL, Netz.GLATT, Netz.METALL, 10, 6)
			n.rolle(Vector3(0, 0, 0.08), 0.148, 0.108, 0.86, DUNKEL, Netz.BLECH, Netz.METALL, 10, quer)
			n.kugel(Vector3(0, 0, 0.98), Vector3(0.108, 0.098, 0.17), HELL, Netz.GLATT, Netz.METALL, 8, 5)
		"halb_wade":
			n.rolle(Vector3(0, 0, 0.06), 0.096, 0.078, 0.9, DUNKEL, Netz.BLECH, Netz.METALL, 8, quer)
			n.rolle(Vector3(0, 0, 0.84), 0.092, 0.1, 0.18, HELL, Netz.GLATT, Netz.METALL, 8, quer)
			# der Fuss: nach beiden Seiten gleich, passt egal wohin y zeigt
			n.kiste(Vector3(0, 0, 1.11), Vector3(0.115, 0.3, 0.16), HELL, Netz.GLATT, Netz.METALL, 0.0)
		"halb_brust":
			# Skelett-Richtung: x links, y oben, z vorn. Die Haelfte rechts (x < 0), vorn eine gerade Kante bis zur Mitte
			n.kugel(Vector3(-0.1, 0.03, -0.005), Vector3(0.15, 0.25, 0.2), DUNKEL, Netz.BLECH, Netz.METALL, 12, 7)
			n.kiste(Vector3(-0.085, 0.06, 0.178), Vector3(0.15, 0.2, 0.05), HELL, Netz.GLATT, Netz.METALL, 0.0, -0.25)
			n.kiste(Vector3(-0.085, 0.06, -0.185), Vector3(0.15, 0.24, 0.05), HELL, Netz.GLATT, Netz.METALL, 0.0, 0.2)
			n.rolle(Vector3(-0.055, 0.09, 0.195), 0.024, 0.024, 0.02, GRUEN, Netz.GLATT, Netz.NEON, 8, quer)
		"halb_bauch":
			n.kugel(Vector3(-0.085, 0.05, 0.005), Vector3(0.13, 0.22, 0.17), DUNKEL, Netz.BLECH, Netz.METALL, 10, 6)
			for k in 3:
				n.kiste(Vector3(-0.085, -0.03 + k * 0.075, 0.155), Vector3(0.125, 0.055, 0.03), HELL, Netz.GLATT, Netz.METALL, 0.0, -0.3)
		"halb_kopf":
			# Wange, Schlaefe und Auge rechts; Haare und Schaedel bleiben frei
			n.kugel(Vector3(-0.045, 0.06, 0.035), Vector3(0.05, 0.1, 0.082), HELL, Netz.GLATT, Netz.METALL, 10, 6)
			n.kiste(Vector3(-0.045, 0.0, 0.075), Vector3(0.055, 0.045, 0.06), DUNKEL, Netz.GLATT, Netz.METALL, 0.0, -0.3)
			n.kugel(Vector3(-0.035, 0.09, 0.112), Vector3(0.014, 0.012, 0.012), GRUEN, Netz.GLATT, Netz.NEON, 6, 4)
		"huefte":
			n.rolle(Vector3(0, -0.02, 0), 0.2, 0.185, 0.12, DUNKEL, Netz.BLECH, Netz.METALL, 12)
			n.rolle(Vector3(0, 0.02, 0), 0.212, 0.212, 0.035, HELL, Netz.GLATT, Netz.METALL, 12)
			n.rolle(Vector3(0, -0.2, 0), 0.07, 0.2, 0.18, DUNKEL, Netz.BLECH, Netz.METALL, 10)
			n.rolle(Vector3(0, -0.225, 0), 0.045, 0.05, 0.03, LICHT, Netz.GLATT, Netz.NEON, 8)
		"klinge_arm":
			# Manschette, dann die Klinge weit ueber die Hand hinaus (1 = Handgelenk)
			n.rolle(Vector3(0, 0, 0.12), 0.066, 0.06, 0.7, DUNKEL, Netz.BLECH, Netz.METALL, 8, quer)
			n.rolle(Vector3(0, 0, 0.1), 0.074, 0.074, 0.1, HELL, Netz.GLATT, Netz.METALL, 8, quer)
			n.rolle(Vector3(0, 0, 0.78), 0.074, 0.056, 0.26, HELL, Netz.GLATT, Netz.METALL, 8, quer)
			n.rolle(Vector3(0, 0.052, 0.3), 0.016, 0.016, 0.5, WEISS, Netz.GLATT, Netz.NEON, 5, quer)
			var blank := Color(0.84, 0.86, 0.9)
			n.kiste(Vector3(0, -0.01, 1.95), Vector3(0.014, 0.088, 2.0), blank, Netz.GLATT, Netz.METALL, 0.0)
			n.kiste(Vector3(0, 0.03, 1.55), Vector3(0.03, 0.026, 1.2), DUNKEL, Netz.GLATT, Netz.METALL, 0.0)
			n.kiste(Vector3(0, 0.0, 3.02), Vector3(0.011, 0.062, 0.3), blank, Netz.GLATT, Netz.METALL, 0.0)
			n.kiste(Vector3(0, 0.012, 3.24), Vector3(0.008, 0.03, 0.24), blank, Netz.GLATT, Netz.METALL, 0.0)
		"feder_ober":
			n.kugel(Vector3(0, 0, 0.1), Vector3(0.125, 0.125, 0.17), DUNKEL, Netz.BLECH, Netz.METALL, 10, 6)
			n.rolle(Vector3(0, 0, 0.1), 0.122, 0.088, 0.8, DUNKEL, Netz.BLECH, Netz.METALL, 10, quer)
			n.rolle(Vector3(0, 0, 0.34), 0.122, 0.115, 0.08, HELL, Netz.GLATT, Netz.METALL, 10, quer)
			n.kugel(Vector3(0, 0, 0.98), Vector3(0.09, 0.09, 0.16), HELL, Netz.GLATT, Netz.METALL, 8, 5)
		"feder_unter":
			# Huelle um die Wade, zwei Kolben, unten die gebogene Federklinge
			n.rolle(Vector3(0, 0, 0.06), 0.09, 0.062, 0.9, DUNKEL, Netz.BLECH, Netz.METALL, 8, quer)
			for s in [-1.0, 1.0]:
				n.rolle(Vector3(s * 0.085, 0, 0.05), 0.02, 0.02, 0.8, HELL, Netz.GLATT, Netz.METALL, 5, quer)
			n.rolle(Vector3(0, 0, 0.3), 0.088, 0.085, 0.05, WEISS, Netz.GLATT, Netz.NEON, 8, quer)
			n.rolle(Vector3(0, 0, 0.9), 0.07, 0.07, 0.12, HELL, Netz.GLATT, Netz.METALL, 8, quer)
			# y zeigt hier nach vorn oder hinten: die Klinge ist nach beiden Seiten gebogen und passt immer
			for k in [[0.0, 1.1, 0.0, 0.24], [0.03, 1.3, 0.35, 0.22], [0.1, 1.42, 0.95, 0.2], [0.2, 1.465, 1.45, 0.2]]:
				n.kiste(Vector3(0, k[0], k[1]), Vector3(0.075, 0.022, k[3] if k[2] < 0.5 else k[3] * 1.6), HELL, Netz.GLATT, Netz.METALL, 0.0, 0.0, false, Basis(Vector3.RIGHT, -k[2]))
		"ober_bein":
			n.kugel(Vector3.ZERO, Vector3(0.075, 0.075, 0.1), HELL, Netz.GLATT, Netz.METALL, 8, 5)
			n.rolle(Vector3.ZERO, 0.06, 0.046, 1.0, DUNKEL, Netz.BLECH, Netz.METALL, 8, quer, false)
			n.rolle(Vector3(0, 0, 0.25), 0.06, 0.06, 0.1, HELL, Netz.GLATT, Netz.METALL, 8, quer)
			n.rolle(Vector3(0, 0.06, 0.1), 0.018, 0.018, 0.8, HELL, Netz.GLATT, Netz.METALL, 4, quer, false)
		"unter_bein":
			n.kugel(Vector3.ZERO, Vector3(0.078, 0.078, 0.05), HELL, Netz.GLATT, Netz.METALL, 8, 5)
			n.rolle(Vector3.ZERO, 0.055, 0.036, 0.62, DUNKEL, Netz.BLECH, Netz.METALL, 8, quer, false)
			n.rolle(Vector3(0, 0, 0.6), 0.046, 0.04, 0.05, HELL, Netz.GLATT, Netz.METALL, 8, quer)
			n.rolle(Vector3(0, 0, 0.64), 0.036, 0.004, 0.36, HELL, Netz.GLATT, Netz.METALL, 6, quer, false)
	_netze[name] = n.netz(Stoffe.welt)
	return _netze[name]


# ---------------------------------------------------------------- Kettenhand

func hand_ort() -> Vector3:
	return m.ort_von("hand_r")


func _dock() -> void:
	_draussen = false
	_flug.visible = false
	_hand.visible = true
	_glieder.visible_instance_count = 0


## Die Hand folgt dem Ablauf in schlaeger.gd; ist der vorbei, rasselt sie von selbst zurueck.
func _kettenbild(dt: float) -> void:
	if m.ab.has("unterarm_r"):
		if _draussen:
			_dock()
		return
	var fliegt: bool = m._kette_t >= m.ZIELT
	if not fliegt and not _draussen:
		return
	var a := hand_ort()
	if fliegt:
		_ort = m._kette_ort
	else:
		_ort = _ort.move_toward(a, dt * 26.0)
		if _ort.distance_to(a) < 0.3 or m.was in ["weg", "gehalten"]:
			_dock()
			return
	_draussen = true
	_hand.visible = false
	_flug.visible = true
	var w := _ort - a
	var l := w.length()
	if l < 0.05:
		return
	var r := w / l
	var quer := Vector3.UP.cross(r).normalized()
	_flug.global_transform = Transform3D(Basis(quer, r.cross(quer), r), _ort - r * 0.16)
	# straff beim Ziehen, sonst haengt sie durch und schlaegt Wellen
	var sack := 0.0 if m._dran_t >= 0.0 else minf(0.3, l * 0.035)
	var zahl := mini(96, int(l / GLIED))
	_glieder.visible_instance_count = zahl
	for i in zahl:
		var u := (i + 0.5) / zahl
		var q := r * (l * u) + Vector3.UP * sack * (sin(u * 19.0 - _t * 40.0) * 0.35 - 4.0 * u * (1.0 - u))
		_glieder.set_instance_transform(i, Transform3D(Basis(quer, r.cross(quer), r) * Basis(Vector3.BACK, PI * 0.5 * (i % 2)), q))
	_mi[0].global_transform = Transform3D(Basis(), a)


# ---------------------------------------------------------------- Spinnenbeine

func uebrig() -> int:
	return BEINE - fehlt.size()


## Ein Bein reisst ab. Zurueck: wo es war
func verliere(nr := -1) -> Vector3:
	var da := range(BEINE).filter(func(i): return not fehlt.has(i))
	if da.is_empty():
		return Vector3.INF
	var i: int = nr if nr in da else da.pick_random()
	fehlt[i] = true
	_st_t = -1.0
	return (_fuss[i] + m.global_position + Vector3.UP * 1.3) * 0.5


## Ein Vorderbein hebt sich und sticht nach "los" Sekunden zu.
func stich(los: float) -> void:
	_st_t = 0.0
	_st_los = los
	_st_bein = 1 - _st_bein
	if fehlt.has(_st_bein):
		_st_bein = 1 - _st_bein
	if fehlt.has(_st_bein):
		for i in BEINE:
			if not fehlt.has(i):
				_st_bein = i


func _platz(i: int, weit: float) -> Vector3:
	var a: float = m.rotation.y + WINKEL[i]
	var r := Vector3(sin(a), 0, cos(a))
	var p: Vector3 = m.position + r * weit + _tempo * 0.16
	var o: Vector3 = m.position + Vector3.UP * 1.0
	var h: Dictionary = m.leute.strahl(o, Vector3(p.x, o.y, p.z), 1)
	if not h.is_empty():
		return h.position                # stemmt sich gegen die Wand
	h = m.leute.strahl(p + Vector3.UP * 1.5, p - Vector3.UP * 1.3, 1 | 8 | 16)
	return h.position if not h.is_empty() else p


func _process(dt: float) -> void:
	if m == null or not m.visible or m.was == "weg":
		if art == "kette" and _draussen:
			_dock()
		_alt = m.position if m else Vector3.ZERO
		return
	dt = minf(dt, 0.05)
	_t += dt
	_ton -= dt
	_bild += 1
	if art == "kette":
		_kettenbild(dt)
		return
	var ort: Vector3 = m.position
	var v := (ort - _alt) / maxf(dt, 0.001)
	_alt = ort
	v.y = 0.0
	_tempo = _tempo.lerp(v.limit_length(7.0), minf(1.0, dt * 10.0))
	var steht: bool = m.steht() and not m.gehalten and (uebrig() > 2 or art == "sprung")
	if m.was != "tot":
		hub = move_toward(hub, (HUB if art == "beine" else HUB_FEDER) if steht else 0.0, dt * (1.0 if steht else 4.0))
		m._achse.position.y = m.MITTE + hub
	if m.weit > 95.0 or art == "sprung":
		return
	var becken: Vector3 = m.ort_von("pelvis")
	var b: Basis = Basis(Vector3.UP, m.rotation.y) if steht or m.was == "tot" else m._achse.global_basis.orthonormalized()
	if not steht and _bild % 5 == 0:
		var h: Dictionary = m.leute.strahl(becken + Vector3.UP * 0.3, becken - Vector3.UP * 2.0, 1 | 16)
		_boden = h.position.y if not h.is_empty() else becken.y - 3.0
	if _st_t >= 0.0:
		_st_t += dt
		if _st_t > _st_los + 0.3 or not steht:
			_st_t = -1.0
			_zug[_st_bein] = 0.0
			_von[_st_bein] = _fuss[_st_bein]
	var schub := _tempo.length()
	for i in BEINE:
		if fehlt.has(i):
			var weg := Transform3D(Basis.from_scale(Vector3.ONE * 0.001), becken - ort)
			_ober.set_instance_transform(i, weg)
			_unter.set_instance_transform(i, weg)
			continue
		var w: float = WINKEL[i]
		var r := b * Vector3(sin(w), 0, cos(w))
		var a := becken + r * 0.19 + b.y * -0.02
		if not steht:
			# schlaff: am Boden liegen sie um ihn herum, in der Luft baumeln sie
			var z := becken + r * 1.9
			if m.gehalten or becken.y - _boden > 1.1:
				z = becken + r * 0.45 - Vector3.UP * 1.25 + Vector3(sin(_t * 9.0 + i * 2.0), 0, cos(_t * 8.0 + i)) * (0.18 if m.was != "tot" else 0.03)
			else:
				z.y = _boden + 0.05
			if m.was != "tot" and becken.y - _boden < 1.1:
				z += Vector3(sin(_t * 7.0 + i * 1.7), 0, cos(_t * 6.0 + i * 2.1)) * 0.07      # zuckt
			_fuss[i] = _fuss[i].lerp(z, minf(1.0, dt * 9.0)) if _fuss[i].distance_squared_to(z) < 16.0 else z
			_zug[i] = 0.0
			_von[i] = _fuss[i]
			_nach[i] = _fuss[i]
		elif _st_t >= 0.0 and i == _st_bein:
			_fuss[i] = _stich(_fuss[i], dt)
		elif _zug[i] < 1.0:
			if _zug[i] == 0.0:
				_nach[i] = _platz(i, 1.05)
			_zug[i] = minf(1.0, _zug[i] + dt / lerpf(0.24, 0.13, clampf(schub / 5.0, 0.0, 1.0)))
			var u := _zug[i]
			_fuss[i] = _von[i].lerp(_nach[i], u * u * (3.0 - 2.0 * u)) + Vector3.UP * sin(u * PI) * 0.3
			if u >= 1.0 and _ton <= 0.0 and schub > 0.3 and m.weit < 28.0:
				_ton = 0.1
				m.leute.ton("spinne", _fuss[i], -13.0)
		else:
			_fuss[i] = _nach[i]
			var p: Vector3 = ort + Vector3(sin(m.rotation.y + w), 0, cos(m.rotation.y + w)) * 1.05 + _tempo * 0.1
			var f := Vector2(p.x - _fuss[i].x, p.z - _fuss[i].z).length()
			var ruhig := _zug[(i + 2) % BEINE] >= 1.0 and _zug[(i + 4) % BEINE] >= 1.0 and _zug[i ^ 1] >= 1.0
			if f > 0.42 and ruhig or f > 0.95 or absf(_fuss[i].y - ort.y) > 1.9:
				_zug[i] = 0.0
				_von[i] = _fuss[i]
		_zeichne(i, a - ort, _fuss[i] - ort, r)
	_mi[0].global_transform = Transform3D(Basis(), ort)
	_mi[1].global_transform = Transform3D(Basis(), ort)


## Erst hoch ueber den Kopf, dann gerade auf mich zu.
func _stich(f: Vector3, dt: float) -> Vector3:
	var vor := Vector3(sin(m.rotation.y), 0, cos(m.rotation.y))
	var seite := 0.75 * (1.0 if _st_bein % 2 == 0 else -1.0)
	var hoch: Vector3 = m.position + vor * 1.2 + Vector3(vor.z, 0, -vor.x) * seite + Vector3.UP * 2.6
	if _st_t < _st_los - 0.1:
		return f.lerp(hoch, minf(1.0, dt * 13.0))
	var ich: Vector3 = m.bande.ich + Vector3.UP * 1.15
	var w: Vector3 = ich - m.position
	w.y = 0.0
	var z := ich if w.length() < 2.6 else m.position + w.normalized() * 2.4 + Vector3.UP * 0.9
	return f.lerp(z, minf(1.0, dt * 30.0)) if _st_t < _st_los + 0.1 else f.lerp(hoch - Vector3.UP * 1.0, minf(1.0, dt * 10.0))


func _zeichne(i: int, a: Vector3, f: Vector3, r: Vector3) -> void:
	var d := f - a
	var l := clampf(d.length(), 0.15, OBEN + UNTEN - 0.02)
	var n := d.normalized()
	var x := clampf((OBEN * OBEN - UNTEN * UNTEN + l * l) / (2.0 * l), -OBEN, OBEN)
	var hoch := Vector3.UP * 1.0 + r * 0.45
	if i == _st_bein and _st_t >= 0.0:       # das Knie geht aussen vorbei, nicht durch den Koerper
		hoch = Vector3(r.x, 0.5, r.z) + Vector3(r.z, 0, -r.x) * (1.2 if i % 2 == 0 else -1.2)
	hoch = (hoch - n * hoch.dot(n)).normalized()
	var k := a + n * x + hoch * sqrt(maxf(0.0, OBEN * OBEN - x * x))
	_ober.set_instance_transform(i, _stab(a, k, r))
	_unter.set_instance_transform(i, _stab(k, f, r))


static func _stab(a: Vector3, b: Vector3, r: Vector3) -> Transform3D:
	var z := b - a
	var x := Vector3(r.z, 0, -r.x)
	x = (x - z * (x.dot(z) / maxf(z.length_squared(), 0.0001))).normalized()
	return Transform3D(Basis(x, z.normalized().cross(x), z), a)
