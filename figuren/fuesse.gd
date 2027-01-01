extends SkeletonModifier3D
## Aufgesetzte Fuesse bleiben in der Welt stehen (Bein wird nachgebeugt), damit nichts rutscht.
## Nur nah an der Kamera und nur bei Bewegungen im Stehen/Gehen.

const Posen := preload("res://figuren/posen.gd")
const NAH := 25.0
const AUF := 0.058        # Sohle tiefer als das: aufgesetzt
const AB := 0.09          # hoeher: abgehoben
const REICH := 0.38       # weiter darf der Halt nicht vom Bewegungsbild abweichen
const AUS := ["x/reiten", "sitzen", "fahren", "springen", "x/getragen", "x/haengt", "x/fliegt", "x/umfallen", "x/umfallen_vor", "x/kriechen",
	"x/aufstehen", "x/aufstehen_ruecken", "x/aufstehen_bauch"]

var figur: Node3D
var _fest := {}           # Bein -> Weltpunkt, solange aufgesetzt
var _rest := {}           # Bein -> Versatz beim Loslassen (klingt ab)
var _heben := {}          # Bein -> muss erst abheben
var _hub := {}            # Bein -> so hoch ist der Fuss dabei gerade (steigt und sinkt weich)
var _ort := Vector3.ZERO
var _steht := 0.0
var lage := {}            # Bein -> [Knoechel in der Welt, aufgesetzt]  (fuer die Pruefung)


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or figur == null or figur.jetzt in AUS or not sk.is_visible_in_tree():
		_fest.clear()
		_rest.clear()
		_hub.clear()
		lage.clear()
		return
	var t := sk.global_transform
	var kamera := sk.get_viewport().get_camera_3d()
	if kamera and kamera.global_position.distance_squared_to(t.origin) > NAH * NAH:
		_fest.clear()
		_rest.clear()
		_hub.clear()
		lage.clear()
		return
	var boden: float = figur.global_position.y
	var inv := t.affine_inverse()
	var massstab := t.basis.get_scale().y
	var d := get_process_delta_time()
	var tempo := Vector2(t.origin.x - _ort.x, t.origin.z - _ort.z).length() / maxf(d, 0.001)
	_ort = t.origin
	_steht = _steht + d if tempo < 0.15 else 0.0
	for s in ["l", "r"]:
		var fuss := sk.find_bone("foot_" + s)
		var ballen := sk.find_bone("ball_" + s)
		var p := sk.get_bone_global_pose(fuss).origin
		var w := t * p
		var hoch := (w.y - boden) - (t * sk.get_bone_global_rest(fuss).origin - t.origin).y
		if ballen >= 0:
			hoch = minf(hoch, (t * sk.get_bone_global_pose(ballen).origin).y - boden - (t * sk.get_bone_global_rest(ballen).origin - t.origin).y)
		var ziel := w
		if _fest.has(s):
			var halt: Vector3 = _fest[s]
			var zu_weit := Vector2(halt.x - w.x, halt.z - w.z).length() > REICH or not _reicht(sk, s, p, inv * Vector3(halt.x, w.y, halt.z))
			# im Stehen nicht im Ausfallschritt bleiben: Fuss fuer Fuss beistellen
			var beistellen: bool = _steht > 0.12 and _fest.has("r" if s == "l" else "l") \
					and Vector2(halt.x - w.x, halt.z - w.z).length() > 0.09
			zu_weit = zu_weit or beistellen
			if hoch > AB * massstab or zu_weit:
				_rest[s] = Vector3(halt.x - w.x, 0, halt.z - w.z)
				if (_rest[s] as Vector3).length() > 0.8:
					_rest.erase(s)     # gesprungen (versetzt): nichts nachziehen
				_fest.erase(s)
				_heben[s] = zu_weit
			else:
				ziel = Vector3(halt.x, w.y, halt.z)
		elif hoch < AUF and not _heben.get(s, false) \
				and (_rest.get(s, Vector3.ZERO).length() < 0.02 or _reicht(sk, s, p, inv * (w + _rest[s]))):
			ziel = w + _rest.get(s, Vector3.ZERO)
			_fest[s] = ziel
			_rest.erase(s)
			_heben[s] = false
		var hub := 0.0
		if not _fest.has(s):
			if _rest.has(s):
				_rest[s] = (_rest[s] as Vector3).move_toward(Vector3.ZERO, d * 3.0)
				ziel = w + _rest[s]
			# Losgelassen, weil das Bein nicht mehr reicht: der Fuss hebt ab, statt ueber den Boden zu ziehen
			if _heben.get(s, false):
				if hoch > AB * massstab:
					_heben[s] = false
				else:
					hub = maxf(0.0, AB * massstab - hoch)
					if _rest.get(s, Vector3.ZERO).length() < 0.02 and tempo < 0.6:
						_heben[s] = false
		_hub[s] = move_toward(_hub.get(s, 0.0), hub, d * (1.8 if hub > 0.0 else 0.8))
		ziel.y += _hub[s]
		# im Laufen ist ein Fuss entweder fest oder sichtbar in der Luft
		if not _fest.has(s) and tempo > 2.0:
			var tief := ziel.y - boden - sk.get_bone_global_rest(fuss).origin.y * massstab
			if tief < 0.065:
				ziel.y += 0.065 - tief
		# zu weit zurueck: etwas heranholen, sonst haengt der angehobene Fuss doch am Boden
		if not _fest.has(s) and ziel != w:
			var h := t * sk.get_bone_global_pose(sk.find_bone("thigh_" + s)).origin
			for i in 4:
				if _reicht(sk, s, p, inv * ziel):
					break
				ziel.x = lerpf(ziel.x, h.x, 0.25)
				ziel.z = lerpf(ziel.z, h.z, 0.25)
		if ziel.distance_squared_to(w) > 0.000004:
			var lage_fuss := sk.get_bone_global_pose(fuss).basis
			var knick := inv.basis * (figur.global_basis.z + Vector3.UP * 0.2)
			Posen._greife(sk, "thigh_" + s, "calf_" + s, "foot_" + s, inv * ziel, knick)
			# Fuss behaelt seine Richtung
			var eltern := sk.get_bone_global_pose(sk.get_bone_parent(fuss)).basis.orthonormalized()
			sk.set_bone_pose_rotation(fuss, (eltern.inverse() * lage_fuss.orthonormalized()).get_rotation_quaternion())
		lage[s] = [t * sk.get_bone_global_pose(fuss).origin, _fest.has(s)]


## Kommt das Bein bis dorthin? (Angaben im Skelett)
static func _reicht(sk: Skeleton3D, s: String, fuss: Vector3, ziel: Vector3) -> bool:
	var h := sk.get_bone_global_pose(sk.find_bone("thigh_" + s)).origin
	var k := sk.get_bone_global_pose(sk.find_bone("calf_" + s)).origin
	return h.distance_to(ziel) <= (h.distance_to(k) + k.distance_to(fuss)) * 0.999
