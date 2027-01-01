extends Control
## Was den Kampf lesbar und wuchtig macht: Warnzeichen ueber dem, der gleich zuschlaegt (jetzt "Kontern" druecken),
## Zeitlupe, wenn der letzte einer Bande faellt. Gezeichnet wird nur, solange jemand ausholt.

const LANGSAM := 0.3
const DAUER := 0.5              # Sekunden auf der Uhr, danach wird es weich wieder schnell
const WEICH := 0.35

var welt: Node3D
var _uhr := -1.0                 # Zeitlupe: so lange laeuft sie schon
var _takt := 60
var _gemalt := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	var malt: bool = welt.banden.holt_wer_aus()
	if malt or _gemalt:
		queue_redraw()
	_gemalt = malt


## Ein spitzes Dreieck ueber dem Kopf, gelb = holt aus, rot = jetzt kontern; hinter mir am Bildrand.
func _draw() -> void:
	if welt == null or not _gemalt:
		return
	var k: Camera3D = welt.kamera
	for m in welt.banden.leute:
		var u: float = m.holt_aus()
		if u <= 0.0:
			continue
		var ort: Vector3 = m.position + Vector3.UP * 2.25
		var p := size * 0.5
		if k.is_position_behind(ort):
			var w := k.global_basis.inverse() * (ort - k.global_position)
			p = Vector2(size.x * (0.16 if w.x < 0.0 else 0.84), size.y * 0.6)
		else:
			p = k.unproject_position(ort)
			p = Vector2(clampf(p.x, size.x * 0.1, size.x * 0.9), clampf(p.y, size.y * 0.16, size.y * 0.8))
		var f := Color(1.0, 0.72, 0.2) if u < 0.4 else Color(0.95, 0.1, 0.06)      # rot = jetzt kontern (REIF in schlaeger.gd)
		var s := lerpf(19.0, 12.0, u)
		p.y -= lerpf(16.0, 0.0, u)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-s - 4, -s - 3), p + Vector2(s + 4, -s - 3), p + Vector2(0, s + 6)]), Color(0.04, 0.03, 0.06, 0.75))
		draw_colored_polygon(PackedVector2Array([p + Vector2(-s, -s), p + Vector2(s, -s), p + Vector2(0, s)]), f)
