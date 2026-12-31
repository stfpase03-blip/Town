extends Node
## Gaerten zum Mitmachen: im Schwimmbecken platscht es, auf dem Trampolin federt man.
## Wo sie stehen, steht in stadt/wege.res (tools/wege.gd).

const BECKEN_R := 2.0
const TUCH_R := 1.65

var welt: Node3D
var _nah_b: Array = []
var _nah_t: Array = []
var _such := 0.0
var _im_becken := false
var _t := 0.0


func _physics_process(delta: float) -> void:
	if welt == null or welt.spieler == null or welt.menschen == null:
		return
	var p: Vector3 = welt.spieler.global_position
	_such -= delta
	if _such <= 0.0:
		_such = 0.4
		var w: Resource = welt.menschen.wege
		_nah_b = Array(w.becken).filter(func(o): return o.distance_squared_to(p) < 2500.0)
		_nah_t = Array(w.trampoline).filter(func(o): return o.distance_squared_to(p) < 2500.0)
	_t -= delta
	var drin := false
	for o: Vector3 in _nah_b:
		if Vector2(p.x - o.x, p.z - o.z).length() < BECKEN_R and p.y + welt.spieler.hoch < o.y - 0.05:
			drin = true
			var tempo: float = Vector2(welt.spieler.velocity.x, welt.spieler.velocity.z).length()
			if not _im_becken or tempo > 0.8 and _t <= 0.0:
				_t = 0.5
				welt.wasser.platsch(p, 7.0 if not _im_becken else 0.0, o.y)
	_im_becken = drin


## Gelandet mit Tempo fall (nach unten negativ): so schnell geht es wieder hoch, 0 = hier ist kein Trampolin.
func federt(p: Vector3, fall: float, springt: bool) -> float:
	for o: Vector3 in _nah_t:
		if Vector2(p.x - o.x, p.z - o.z).length() < TUCH_R and absf(p.y - o.y) < 0.3:
			var hoch := clampf(-fall * 1.05 + 1.2, 7.5, 13.0) if springt else -fall * 0.72
			if hoch < 2.0:
				return 0.0
			welt.klang.kurz("federn", clampf(-20.0 + hoch, -18.0, -7.0), 0.85 + hoch * 0.018)
			return hoch
	return 0.0
