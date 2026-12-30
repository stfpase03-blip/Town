extends Node
## Alle Toene. Jede Sache klingt anders, Neues braucht immer einen eigenen Ton (Quellen: ton/QUELLEN.md):
## sprung/landung = meine Schuhe, wusch = Ausholen, hieb = Faust, pranke = Greifarm trifft, koerper = jemand faellt,
## blech_mittel = Muelleimer, plastik = Tonne, blech_schwer = Container, holz_krach = Kiste, beule/crash = Auto.
## Stimmen: stimme_<Sprecher>_<schrei/au>, jeder Mensch behaelt Sprecher und Tonhoehe.

const SCHRITT := 1.45            # Meter je Schritt
const KURZ := {"arm": 2, "greif": 2, "aufsetzen": 2, "blech_mittel": 3, "blech_schwer": 3, "holz_krach": 3, "plastik": 3, "platsch": 2, "hieb": 4,
	"sprung": 3, "landung": 3, "wusch": 3, "pranke": 3, "koerper": 3, "beule": 3, "crash": 3, "glas_mittel": 3, "hupe": 1}

# Sprecher -> [Schreie, kurze Laute]
const SPRECHER := {
	"m1": [2, 2], "m2": [3, 2],
	"f1": [2, 1], "f2": [1, 2], "f3": [1, 2], "f4": [1, 1],
}

var welt: Node3D
var _schritte: Array = []
var _fuss: AudioStreamPlayer
var _weg := 0.0
var _kurz := {}                  # Name -> Aufnahmen
var _spieler: Array = []
var _naechster := 0
var _stimmen := {}               # "m1_schrei" -> Aufnahmen
var _rufer: Array = []            # eigene Abspieler: Stimmen verdraengen keine Schlaege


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
	for s: String in SPRECHER:
		for k in 2:
			var art: String = ["schrei", "au"][k]
			_stimmen[s + "_" + art] = []
			for i in int(SPRECHER[s][k]):
				_stimmen[s + "_" + art].append(load("res://ton/stimme_%s_%s_%d.ogg" % [s, art, i + 1]))
	for i in 10:
		var a := AudioStreamPlayer.new()
		add_child(a)
		_spieler.append(a)
	for i in 5:
		var a := AudioStreamPlayer.new()
		add_child(a)
		_rufer.append(a)


## Stimme fuer einen Menschen: Sprecher und Tonhoehe bleiben sein ganzes Leben gleich.
static func neue_stimme(frau: bool) -> Dictionary:
	if frau:
		return {"wer": ["f1", "f2", "f3", "f4"].pick_random(), "hoehe": randf_range(0.8, 1.08)}
	return {"wer": ["m1", "m2"].pick_random(), "hoehe": randf_range(0.74, 1.06)}


## art "schrei" oder "au". Hoechstens fuenf Stimmen zugleich; zurueck: Dauer in s (0 = keine frei).
func rufe(stimme: Dictionary, art: String, ort: Vector3, laut: float) -> float:
	laut -= ort.distance_to(welt.spieler.global_position) * 0.35
	if laut < -34.0:
		return 0.0
	for a: AudioStreamPlayer in _rufer:
		if not a.playing:
			a.stream = _stimmen[stimme.wer + "_" + art].pick_random()
			a.volume_db = laut
			a.pitch_scale = stimme.hoehe * randf_range(0.97, 1.03)
			a.play()
			return a.stream.get_length() / a.pitch_scale
	return 0.0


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
