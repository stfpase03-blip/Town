extends Camera3D
## Kamera hinter der Figur. Wischen dreht; Waende schieben sie heran. (Aus Trailerpark.)

const Plan := preload("res://stadt/plan.gd")

var gier := PI          # Blickrichtung (0 = nach +Z)
var neigung := 0.2
var abstand := 5.2
var _ist := 5.2
var _ruhe := 0.0
var _ziel := Vector3.ZERO
var _neu := true
var _arm: SpringArm3D
var _wackel := 0.0       # kurzer Stoss beim Aufprall
var _ran := 0.0          # kurz naeher heran bei einem schweren Treffer
var _sicht := 66.0
var _zeit := 0.0
var _tief := -0.12        # so weit darf die Kamera unter mich


func _ready() -> void:
	fov = 66.0
	near = 0.3           # nicht kleiner: sonst flimmert die Ferne
	far = 1500.0
	current = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_arm = SpringArm3D.new()
	var kugel := SphereShape3D.new()
	kugel.radius = 0.22
	_arm.shape = kugel
	_arm.collision_mask = 1
	_arm.margin = 0.05
	_arm.top_level = true
	add_child(_arm)


func drehe(d: Vector2) -> void:
	if d != Vector2.ZERO:
		gier -= d.x * 0.0052
		# weit nach unten ziehbar = an den Hochhaeusern hochschauen
		neigung = clampf(neigung + d.y * 0.0042, -0.75, 1.2)
		_ruhe = 2.5


func vorwaerts() -> Vector3:
	return Vector3(sin(gier), 0, cos(gier))


## Worauf die Kamera schaut (Kopf der Figur)
func kopf() -> Vector3:
	return _ziel


func rechts() -> Vector3:
	return Vector3(-cos(gier), 0, sin(gier))


## Kurzer Ruck bei Landung und Aufprall (Meter).
func stoss(staerke: float) -> void:
	_wackel = maxf(_wackel, minf(staerke, 0.25))


## Der Blick zieht kurz zu (Grad)
func ran(grad: float) -> void:
	_ran = maxf(_ran, grad)


## bewegt: Geschwindigkeit der Figur. weit: Abstand. wand: Blickrichtung zur Wand beim Klettern oder null.
func folge(delta: float, ziel: Vector3, ausser: Array, bewegt := Vector3.ZERO, weit := 5.2, wand: Variant = null) -> void:
	_ruhe -= delta
	_zeit += delta
	_wackel = move_toward(_wackel, 0.0, delta * 0.9)
	abstand = lerpf(abstand, weit, minf(1.0, delta * 3.5))
	# schnell = weiterer Blick, das fuehlt sich nach Tempo an
	_sicht = lerpf(_sicht, 66.0 + 12.0 * smoothstep(8.0, 26.0, bewegt.length()), minf(1.0, delta * 4.0))
	_ran = lerpf(_ran, 0.0, minf(1.0, delta * 7.0))
	fov = _sicht - _ran
	var hoch_v := bewegt.y
	bewegt.y = 0.0
	if _ruhe <= 0.0 and wand != null:
		# an der Wand: auf die Wand schauen und dorthin, wo es hingeht
		gier = lerp_angle(gier, wand, minf(1.0, delta * 3.0))
		neigung = lerpf(neigung, -0.25 if hoch_v > 1.0 else (0.75 if hoch_v < -1.0 else 0.15), minf(1.0, delta * 1.6))
	elif _ruhe <= 0.0 and bewegt.length() > 0.8:
		# sanft hinter mich; nicht, wenn ich auf die Kamera zulaufe
		var w := atan2(bewegt.x, bewegt.z)
		var ab := absf(angle_difference(gier, w))
		if ab < 2.0:
			gier = lerp_angle(gier, w, minf(1.0, delta * 1.2 * clampf((2.0 - ab) * 2.0, 0.0, 1.0)))
		neigung = lerpf(neigung, 0.2, minf(1.0, delta * 1.5))
	if _neu:
		_ziel = ziel
		_ist = abstand
		_neu = false
	_ziel = _ziel.lerp(ziel, minf(1.0, delta * 16.0))
	_ziel.y = lerpf(_ziel.y, ziel.y, minf(1.0, delta * 10.0))
	# Beim Hochschauen bleibt die Kamera tief, nur der Blick geht nach oben
	# (an der Wand darf sie tiefer, sonst rutsche ich unten aus dem Bild)
	_tief = lerpf(_tief, -0.55 if wand != null else -0.12, minf(1.0, delta * 4.0))
	var n := maxf(neigung, _tief)
	var hoch := minf(neigung - n, 0.0)
	var hinten := -vorwaerts() * cos(n) + Vector3(0, sin(n), 0)
	# Federarm mit Kugel: haelt die Kamera vor Waenden
	_arm.clear_excluded_objects()
	for a in ausser:
		_arm.add_excluded_object(a)
	var quer := Vector3.UP.cross(hinten).normalized()
	_arm.global_transform = Transform3D(Basis(quer, hinten.cross(quer), hinten), _ziel)
	_arm.spring_length = abstand
	var frei := abstand
	var laenge := _arm.get_hit_length()
	if laenge > 0.0 and laenge < abstand - 0.01:
		frei = maxf(0.6, laenge)
	_ist = frei if frei < _ist else lerpf(_ist, frei, minf(1.0, delta * 3.0))
	var p := _ziel + hinten * _ist
	# nicht unter die Strasse (im Aufzug und im Bunker geht es tiefer)
	p.y = maxf(p.y, Plan.WASSER_Y + 0.4 if Plan.im_nassen(p.x, 6.0, p.z) else minf(0.45, _ziel.y - 1.1))
	global_position = p
	look_at(_ziel + vorwaerts() * 0.6, Vector3.UP)
	if _wackel > 0.0:
		global_position += Vector3.UP * sin(_zeit * 55.0) * _wackel
	rotate_object_local(Vector3.RIGHT, -hoch * 1.3)
