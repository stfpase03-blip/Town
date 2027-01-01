extends Node
## Gegen die 30-Bilder-Falle: Dauert ein einziges Bild zu lange, rechnet Godot im naechsten zwei Physikschritte nach.
## Das dauert dann auch zu lange, und so bleibt es bei 30 Bildern haengen, obwohl die Zeit fuer 60 reichen wuerde
## (Video vom 1.1.2027: 30 Bilder, "Physik (2.0x)", daneben 11 ms Leerlauf). Darum: wuerde es mit EINEM Schritt
## passen, faellt der zweite weg. Das Spiel verliert dabei ein Sechzigstel, das sieht keiner.
## Der Vorrat begrenzt das: hilft es nicht, laeuft das Spiel normal weiter und nie in Zeitlupe (hoechstens 8 %).

const PASST := 15.5        # ms: so lang darf ein Bild mit einem Schritt dauern
const VORRAT := 6.0        # so viele Schritte duerfen am Stueck wegfallen
const MEHR := 2            # Schritte je Bild sonst hoechstens (wie in project.godot)

var zeiten: Node           # kern/zeiten.gd
var an := true             # nur fuer die Pruefung
var weg := 0               # weggefallene Schritte (Pruefung)
var _vorrat := VORRAT
var _leer := false         # erst wieder ganz auffuellen
var _a := 12.0             # ms: so lange dauert ein Bild mit einem Schritt (geglaettet)
var _start := 0
var _nach_physik := 0
var _schritte := 0
var _war := 0              # Beginn des Bilds davor


func _ready() -> void:
	get_tree().physics_frame.connect(_physik)
	get_tree().process_frame.connect(_spiel)
	RenderingServer.frame_post_draw.connect(_fertig)


func _physik() -> void:
	if _schritte == 0:
		_start = Time.get_ticks_usec()
	_schritte += 1


func _spiel() -> void:
	_nach_physik = Time.get_ticks_usec()
	if _schritte == 0:
		_start = _nach_physik


func _fertig() -> void:
	var ende := Time.get_ticks_usec()
	var bild := (_start - _war) / 1000.0
	_war = _start
	var a := (_nach_physik - _start) / 1000.0 / maxi(1, _schritte) + (ende - _nach_physik) / 1000.0
	if zeiten:
		# das Warten auf den Bildschirm ist keine Arbeit. Viel Warten heisst aber: Grafikchip zu langsam, dann hilft das hier nicht
		a -= minf(zeiten.warten, 4.0)
	_a = lerpf(_a, minf(a, 40.0), 0.15)
	if Engine.max_physics_steps_per_frame == 1 and bild > 25.0:
		_vorrat -= 1.0
		weg += 1
		_leer = _leer or _vorrat < 1.0
	else:
		_vorrat = minf(VORRAT, _vorrat + 0.08)
		if _vorrat >= VORRAT:
			_leer = false
	Engine.max_physics_steps_per_frame = 1 if an and _a < PASST and not _leer else MEHR
	_schritte = 0
