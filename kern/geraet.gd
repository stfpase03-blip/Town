extends Node
## Was in meinem Geraet am Ruecken steckt: die Greifarme (figuren/greifarme.gd) oder der Metallanzug (figuren/anzug.gd).
## Der Knopf rechts faltet es aus und ein, gewechselt wird nur an der Werkbank im Bunker (ui/werkbank.gd).
## Neues Teil: Eintrag in TEILE, in umschalten(), Bild in ui/bilder/, Ausstellung in kern/bunker.gd (_werkstatt).

const Anzug := preload("res://figuren/anzug.gd")
const DATEI := "user://geraet.txt"
const TEILE := {
	"arme": {"name": "Greifarme", "knopf": "Arme", "text": ["Klettern und ziehen", "Packen und werfen", "Schlagen von weit weg"]},
	"anzug": {"name": "Metallanzug", "knopf": "Anzug", "text": ["Viel mehr Leben", "Rennt schnell, springt weit", "Eigene Schläge und Tritte"]},
}
const PANZER := 0.65             # so viel von jedem Treffer kommt durch den Anzug
const WUNDE := 1.3               # so viel schlimmer als in FOLGEN
const HEILT := 0.02              # so viel Leben extra fuer jeden Besiegten
const DAUER := 0.85              # so lange waechst er ueber mich
const RENNT := 18.0              # volles Tempo im Anzug (zu Fuss 6,6; auf den Armen 17)
const SPRUNG := 13.2             # Absprung mit Anzug (ohne: 6,2)
# Schlagfolgen: [Aufnahme, trifft nach (s), wie schnell, Abstand, Wucht, Wunde, wirft um?, Art]  (Art: faust kann man blocken)
const FOLGEN := [
	[["jab", 0.17, 1.15, 1.0, 5.0, 0.34, false, "faust"], ["cross", 0.2, 1.15, 1.0, 6.5, 0.41, false, "faust"], ["hook", 0.22, 1.15, 0.9, 7.0, 0.48, false, "faust"], ["push", 0.32, 1.2, 1.2, 13.0, 0.52, true, "tritt"]],
	[["low", 0.24, 1.2, 0.95, 5.0, 0.37, false, "faust"], ["upper", 0.34, 1.35, 0.85, 7.0, 0.51, false, "faust"], ["high", 0.35, 1.2, 1.2, 11.0, 0.59, true, "tritt"]],
	[["jab", 0.17, 1.15, 1.0, 5.0, 0.34, false, "faust"], ["lowk", 0.26, 1.2, 1.1, 5.0, 0.41, false, "faust"], ["over", 0.28, 1.2, 1.0, 9.0, 0.56, true, "haken"]],
	[["cross", 0.2, 1.15, 1.0, 6.0, 0.37, false, "faust"], ["bolo", 0.3, 1.25, 0.95, 7.0, 0.48, false, "faust"], ["side", 0.36, 1.2, 1.25, 14.0, 0.56, true, "tritt"]],
	[["hook", 0.22, 1.15, 0.9, 6.5, 0.41, false, "faust"], ["kick", 0.28, 1.15, 1.15, 12.0, 0.52, true, "tritt"]],
]

var welt: Node3D
var teil := "arme"
var an := false                 # soll der Anzug an sein?
var offen := 0.0                # 0 = im Geraet, 1 = ganz angezogen
var merken := false             # nur im echten Spiel, nicht bei den Werkzeugen
var _mi: MeshInstance3D
var _mat: ShaderMaterial
var _sk: Skeleton3D
var _gleich := 0.0              # nach dem Wechsel faltet sich das Neue von selbst aus
var _folge := 0
var _nr := 0
var _zuletzt := 0.0
var _blut := 0.0
var _blut_kopf := 0.0
var _kopf: ShaderMaterial
var _gezeigt := -1.0
var _probe := false


func _ready() -> void:
	var figur: Node3D = welt.spieler.figur
	figur._zusatz()
	var x: AnimationLibrary = figur.anim.get_animation_library("x")
	var neu: AnimationLibrary = load("res://modelle/figuren/anzug_kampf.res")
	for n in neu.get_animation_list():
		if not x.has_animation(n):
			x.add_animation(n, neu.get_animation(n))
	_sk = figur.find_children("*", "Skeleton3D", true, false)[0]
	_mi = Anzug.haenge_an(_sk.get_node("SuperHero_Male"), _sk, _sk)
	_mat = Anzug.material()
	_kopf = _sk.get_node("Kopf").get_active_material(0)
	_kopf.set_shader_parameter("rauschen", load("res://figuren/figur.gd")._rauschen)
	_zeige(0.0)


## Trage ich gerade den Anzug?
func traegt() -> bool:
	return offen > 0.6


func knopf() -> String:
	return TEILE[teil].knopf


func draussen() -> bool:
	return welt.arme.draussen() if teil == "arme" else an


func umschalten() -> void:
	if teil == "arme":
		welt.arme.umschalten()
	elif an or welt.arme.modus == "frei":
		an = not an
		welt.klang.kurz("anzug_an" if an else "anzug_aus", -4.0)


## Alles zurueck ins Geraet (umgehauen, Wechsel an der Werkbank)
func einfahren() -> void:
	if welt.arme.an:
		welt.arme.umschalten()
	if an:
		umschalten()


func waehle(neu: String) -> void:
	if neu == teil or not TEILE.has(neu):
		return
	einfahren()
	teil = neu
	_gleich = 1.0
	welt.klang.kurz("einrasten", -3.0)
	if merken:
		var f := FileAccess.open(DATEI, FileAccess.WRITE)
		if f:
			f.store_string(teil)


func erinnere() -> void:
	merken = true
	if FileAccess.file_exists(DATEI):
		var t := FileAccess.get_file_as_string(DATEI).strip_edges()
		if TEILE.has(t):
			teil = t


func _process(delta: float) -> void:
	if _gleich > 0.0:
		_gleich -= delta
		if _gleich <= 0.0 and not draussen():
			umschalten()
	var soll := 1.0 if an else 0.0
	if offen != soll:
		offen = move_toward(offen, soll, delta / DAUER)
	if offen != _gezeigt and not _probe:
		_zeige(offen)
	var b: float = welt.spieler.blut
	if _blut != b and offen > 0.0:
		_blut = b
		_mat.set_shader_parameter("blut", b)
	if _blut_kopf != b * offen:
		_blut_kopf = b * offen
		_kopf.set_shader_parameter("blut", _blut_kopf)


func _zeige(k: float) -> void:
	_gezeigt = k
	_mi.visible = k > 0.0
	_mat.set_shader_parameter("offen", k)
	# darunter stecke ich in meinen Sachen, ganz zu braucht man sie nicht mehr zu zeichnen
	_sk.get_node("SuperHero_Male").visible = k < 1.0
	_sk.get_node("Schuhe").visible = k < 0.97


## Hinter dem Ladebild einmal halb angezogen zeigen (kern/vorwaermen.gd)
func probe(zeigen: bool) -> void:
	_probe = zeigen
	_zeige(0.5 if zeigen else offen)


## Der naechste Schlag: eine Folge bis zum Ende, dann eine andere. Wer wartet, faengt von vorn an.
func naechster() -> Array:
	var jetzt: float = Engine.get_physics_frames() / 60.0
	if _nr >= FOLGEN[_folge].size() or jetzt - _zuletzt > 1.3:
		_folge = (_folge + 1 + randi() % (FOLGEN.size() - 1)) % FOLGEN.size()
		_nr = 0
	_zuletzt = jetzt
	_nr += 1
	return FOLGEN[_folge][_nr - 1]
