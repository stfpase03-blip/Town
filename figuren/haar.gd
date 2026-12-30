extends Node
## Laesst die Haare beim Laufen, Springen und Landen mitwippen: eine Feder haengt am Kopf
## und kommt der Bewegung immer etwas hinterher.

const STEIF := 170.0         # Feder: je groesser, desto schneller zurueck
const DAEMPF := 11.0
const TRAEGE := 0.75         # wie stark die Bewegung des Kopfes ankommt
const FAHRTWIND := 0.0035    # Meter je m/s
const MAX := 0.045

var material: ShaderMaterial
var kopf: Skeleton3D

var _knochen := -1
var _ort := Vector3.ZERO
var _v := Vector3.ZERO
var _aus := Vector3.ZERO     # Auslenkung in der Welt
var _tempo := Vector3.ZERO
var _erst := true


func _process(delta: float) -> void:
	if delta <= 0.0 or kopf == null or not kopf.is_visible_in_tree():
		return
	if _knochen < 0:
		_knochen = kopf.find_bone("Head")
	var p := kopf.global_transform * kopf.get_bone_global_pose(_knochen).origin
	var v := (p - _ort) / delta
	_ort = p
	if _erst or v.length() > 60.0:       # versetzt: neu anfangen
		_erst = false
		_v = Vector3.ZERO
		return
	var glatt := _v.lerp(v, minf(1.0, delta * 25.0))
	var ruck := (glatt - _v) / delta     # Beschleunigung des Kopfes
	_v = glatt
	var kraft := (-ruck * TRAEGE).limit_length(26.0) - glatt.limit_length(12.0) * FAHRTWIND * STEIF
	# in kleinen Schritten, damit die Feder auch bei Haengern ruhig bleibt
	var rest := minf(delta, 0.1)
	while rest > 0.0001:
		var d := minf(rest, 0.016)
		_tempo += (kraft - _aus * STEIF - _tempo * DAEMPF) * d
		_aus += _tempo * d
		rest -= d
	_aus = _aus.limit_length(MAX)
	material.set_shader_parameter("schwung", kopf.global_basis.inverse() * _aus)
