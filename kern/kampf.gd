extends Node
## Zeitlupe, wenn der letzte einer Bande faellt.

const LANGSAM := 0.3
const DAUER := 0.5              # Sekunden auf der Uhr, danach wird es weich wieder schnell
const WEICH := 0.35

var welt: Node3D
var _uhr := -1.0                 # Zeitlupe: so lange laeuft sie schon
var _takt := 60


func _ready() -> void:
	_takt = Engine.physics_ticks_per_second


func zeitlupe() -> void:
	if _uhr < 0.0:
		_uhr = 0.0
		_stelle(LANGSAM)


func _exit_tree() -> void:
	if _uhr >= 0.0:
		_stelle(1.0)


## Langsamer, aber gleich viele Physikschritte je Bild: sonst ruckelt alles Fliegende.
func _stelle(wie: float) -> void:
	Engine.time_scale = wie
	Engine.physics_ticks_per_second = roundi(_takt / wie)


func _process(delta: float) -> void:
	if _uhr >= 0.0:
		_uhr += minf(delta / Engine.time_scale, 0.05)       # echte Zeit
		if _uhr >= DAUER + WEICH:
			_uhr = -1.0
			_stelle(1.0)
		else:
			_stelle(lerpf(LANGSAM, 1.0, smoothstep(DAUER, DAUER + WEICH, _uhr)))
