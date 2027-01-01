extends Control
## Mein Leben: Anzeige oben in der Mitte (nur wenn mir etwas fehlt oder gekaempft wird), heilt von selbst.
## Ist es leer, falle ich um, alles wird dunkel, und ich wache vor meiner Garage wieder auf.

const Plan := preload("res://stadt/plan.gd")
const HEILT := 6.0              # so lange nach dem letzten Treffer faengt es an
const ORANGE := Color(1.0, 0.86, 0.6)

var welt: Node3D
var wert := 1.0
var ko := 0.0                   # > 0: liege am Boden, so lange noch
var schutz := 0.0               # > 0: so lange trifft mich keiner (hinter dem Ladebild)
var _ruhe := 0.0
var _rot := 0.0
var _blende := 0.0
var _zeigt := 0.0
var _versetzt := false
var _herz: AudioStreamPlayer
var _gezeichnet := Vector4.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_herz = AudioStreamPlayer.new()
	var t: AudioStreamOggVorbis = load("res://ton/herz_1.ogg")
	t.loop = true
	_herz.stream = t
	_herz.volume_db = -12.0
	add_child(_herz)


## s = Schaden 0..1, vor = Richtung des Schlags
func treffer(s: float, vor: Vector3) -> void:
	if ko > 0.0 or schutz > 0.0 or welt.probe.an:
		return
	if welt.geraet.riesig():
		welt.geraet.getroffen(s)
		welt.klang.kurz("panzer", -4.0, randf_range(0.76, 0.86))
		welt.spieler.beschmiere(s * 0.15)
		return
	if welt.geraet.traegt():
		s *= welt.geraet.PANZER
		welt.klang.kurz("panzer", -6.0, randf_range(0.94, 1.06))
	wert = maxf(0.0, wert - s)
	_ruhe = HEILT
	_rot = minf(1.0, _rot + 0.35 + s * 3.0)
	welt.kamera.stoss(0.03 + s * 0.6)
	welt.spieler.getroffen(vor, s)
	welt.spieler.beschmiere(s * 0.8)
	if wert <= 0.0:
		_umfallen()


func _umfallen() -> void:
	ko = 3.4
	_versetzt = false
	welt.arme.lass_los()
	welt.arme.loslassen()
	welt.geraet.einfahren()
	welt.steuerung.leeren()
	welt.spieler.falle()
	welt.klang.kurz("umgehauen", -3.0)


## Liege ich am Boden? Dann geht keine Taste.
func liegt() -> bool:
	return ko > 0.0


func _process(delta: float) -> void:
	_ruhe -= delta
	schutz -= delta
	_rot = move_toward(_rot, 0.0, delta * 1.6)
	if ko > 0.0:
		ko -= delta
		if ko < 1.5 and not _versetzt:
			_versetzt = true
			_wache_auf()
		_blende = clampf((2.6 - ko) / 0.8, 0.0, 1.0) if ko > 1.0 else ko
		if ko <= 0.0:
			_blende = 0.0
	elif _ruhe <= 0.0 and wert < 1.0:
		wert = minf(1.0, wert + delta * 0.08)
	_zeigt = move_toward(_zeigt, 1.0 if (wert < 0.999 or welt.banden.wuetend) and not welt.probe.an else 0.0, delta * 2.5)
	var schlecht := wert < 0.35 and ko <= 0.0
	if schlecht != _herz.playing:
		_herz.playing = schlecht
	_zeigt = 1.0 if welt.geraet.riesig() and welt.geraet.heil < 0.999 else _zeigt
	var neu := Vector4(wert + (10.0 + welt.geraet.heil if welt.geraet.riesig() else 0.0), _rot, _blende, _zeigt)
	if neu != _gezeichnet:
		_gezeichnet = neu
		queue_redraw()


## Immer zu Hause, vor meiner Garage (sein Wunsch)
func _wache_auf() -> void:
	wert = 1.0
	welt.banden.beruhige()
	welt.banden._friede = welt.banden._zeit + 12.0
	var sp: CharacterBody3D = welt.spieler
	sp.position = Plan.BUNKER + welt.bunker.VOR_GARAGE
	sp.blick = 0.0
	sp.figur.rotation.y = 0.0
	welt.kamera.gier = 0.0
	sp.velocity = Vector3.ZERO
	sp.beschmiere(-1.0)
	sp.spitze = sp.position.y
	sp.hoch = 0.0
	sp.reset_physics_interpolation()
	sp.liegt = false
	welt.kamera._neu = true


func _draw() -> void:
	var g := size
	if _rot > 0.01:
		# roter Rand
		var f := Color(0.75, 0.02, 0.02, _rot * 0.55)
		var n := Color(f, 0.0)
		var b := g.y * 0.24
		for q in [[Vector2.ZERO, Vector2(g.x, 0), Vector2(g.x, b), Vector2(0, b)], [Vector2(0, g.y), g, Vector2(g.x, g.y - b), Vector2(0, g.y - b)],
				[Vector2.ZERO, Vector2(0, g.y), Vector2(b, g.y), Vector2(b, 0)], [Vector2(g.x, 0), g, Vector2(g.x - b, g.y), Vector2(g.x - b, 0)]]:
			draw_polygon(PackedVector2Array(q), PackedColorArray([f, f, n, n]))
	if _zeigt > 0.01:
		var breit := 240.0 if not welt.geraet.traegt() else 380.0       # im Anzug habe ich mehr Leben
		var riese: bool = welt.geraet.riesig()       # dann zaehlt nur, wie heil seine Platten noch sind
		if riese:
			breit = 480.0
		var voll: float = welt.geraet.heil if riese else wert
		var o := Vector2((g.x - breit) * 0.5, 92.0)
		draw_rect(Rect2(o - Vector2(3, 3), Vector2(breit + 6, 18)), Color(0.05, 0.04, 0.08, 0.6 * _zeigt))
		draw_rect(Rect2(o, Vector2(breit * voll, 12)), Color(Color(0.85, 0.12, 0.1) if voll < 0.35 else Color(0.74, 0.78, 0.84) if riese else Color(0.35, 0.78, 0.36).lerp(Color(0.95, 0.7, 0.2), clampf((0.85 - wert) * 2.0, 0.0, 1.0)), 0.95 * _zeigt))
		draw_rect(Rect2(o - Vector2(3, 3), Vector2(breit + 6, 18)), Color(ORANGE, 0.7 * _zeigt), false, 1.5)
	if _blende > 0.0:
		draw_rect(Rect2(Vector2.ZERO, g), Color(0, 0, 0, _blende))
