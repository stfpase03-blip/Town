extends Node
## Stadtgeraeusch im Hintergrund und Schritte (Trailerpark, CC0: Kenney, OpenGameArt), Greifarme und Blech (tools/ton/bauen.py).

const SCHRITT := 1.45            # Meter je Schritt
const KURZ := {"arm": 2, "greif": 2, "aufsetzen": 2, "blech_mittel": 3, "blech_schwer": 3, "holz_krach": 3, "platsch": 2, "hieb": 3, "glas_mittel": 3, "hupe": 1}

var _schritte: Array = []
var _fuss: AudioStreamPlayer
var _weg := 0.0
var _kurz := {}                  # Name -> Aufnahmen
var _spieler: Array = []
var _naechster := 0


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
	for name in KURZ:
		_kurz[name] = []
		for i in int(KURZ[name]):
			_kurz[name].append(load("res://ton/%s_%d.ogg" % [name, i + 1]))
	for i in 8:
		var a := AudioStreamPlayer.new()
		add_child(a)
		_spieler.append(a)


## Kurzes Geraeusch (eine der Aufnahmen), hoehe 1.0 = wie aufgenommen.
func kurz(name: String, laut := -10.0, hoehe := 1.0) -> void:
	if laut < -40.0:
		return
	var a: AudioStreamPlayer = _spieler[_naechster]
	_naechster = (_naechster + 1) % _spieler.size()
	a.stream = _kurz[name].pick_random()
	a.volume_db = laut
	a.pitch_scale = maxf(0.05, hoehe)
	a.play()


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
