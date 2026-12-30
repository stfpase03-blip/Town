extends Node
## Stadtgeraeusch im Hintergrund und Schritte (Aufnahmen aus Trailerpark, CC0).

const SCHRITT := 1.45            # Meter je Schritt

var _schritte: Array = []
var _fuss: AudioStreamPlayer
var _weg := 0.0


func _ready() -> void:
	var stadt: AudioStreamOggVorbis = load("res://ton/um_stadt.ogg")
	stadt.loop = true
	var um := AudioStreamPlayer.new()
	um.stream = stadt
	um.volume_db = -10.0
	um.autoplay = true
	add_child(um)
	for i in 6:
		_schritte.append(load("res://ton/schritt_stein_%d.ogg" % (i + 1)))
	_fuss = AudioStreamPlayer.new()
	_fuss.volume_db = -8.0
	add_child(_fuss)


func schritt(delta: float, tempo: float, am_boden: bool) -> void:
	if not am_boden or tempo < 0.5:
		_weg = SCHRITT * 0.6    # der erste Schritt kommt bald
		return
	_weg += tempo * delta
	if _weg >= SCHRITT:
		_weg -= SCHRITT
		_fuss.stream = _schritte[randi() % _schritte.size()]
		_fuss.pitch_scale = randf_range(0.92, 1.08)
		_fuss.play()
