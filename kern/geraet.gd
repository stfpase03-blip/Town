extends Node
## Was in meinem Geraet am Ruecken steckt: die Greifarme (figuren/greifarme.gd) oder der Metallanzug (figuren/anzug.gd)
## mit dem Katana (figuren/katana.gd).
## Der Knopf rechts faltet es aus und ein, gewechselt wird nur an der Werkbank im Bunker (ui/werkbank.gd).
## Neues Teil: Eintrag in TEILE, in umschalten(), Bild in ui/bilder/, Ausstellung in kern/bunker.gd (_werkstatt).

const Anzug := preload("res://figuren/anzug.gd")
const Katana := preload("res://figuren/katana.gd")
const DATEI := "user://geraet.txt"
const TEILE := {
	"arme": {"name": "Greifarme", "knopf": "Arme", "text": ["Klettern und ziehen", "Packen und werfen", "Schlagen von weit weg"]},
	"anzug": {"name": "Metallanzug", "knopf": "Anzug", "text": ["Viel mehr Leben", "Rennt schnell, springt weit", "Kämpft mit dem Katana"]},
}
const PANZER := 0.65             # so viel von jedem Treffer kommt durch den Anzug
# Die drei Hiebe: Weg = so weit geht oder schiesst er dabei hoechstens vor, Abstand = so nah will er heran,
# Wucht, Wunde, um = so oft wirft es um. Bewegung, Zeitpunkt des Treffers und Spur: tools/figur/katana.gd
const HIEBE := {
	"breit": {"weg": 1.6, "abstand": 1.5, "wucht": 7.0, "wunde": 0.80, "um": 0.35},      # alle vor mir
	"oben": {"weg": 1.9, "abstand": 1.25, "wucht": 5.0, "wunde": 1.30, "um": 1.0},        # einer, mit ganzer Kraft
	"sturm": {"weg": 4.2, "abstand": -1.2, "wucht": 8.0, "wunde": 0.78, "um": 0.5},       # mitten hindurch
}
const HEILT := 0.02              # so viel Leben extra fuer jeden Besiegten
const DAUER := 0.85              # so lange waechst er ueber mich
const RENNT := 18.0              # volles Tempo im Anzug (zu Fuss 6,6; auf den Armen 17)
const SPRUNG := 13.2             # Absprung mit Anzug (ohne: 6,2)

var welt: Node3D
var teil := "arme"
var an := false                 # soll der Anzug an sein?
var offen := 0.0                # 0 = im Geraet, 1 = ganz angezogen
var merken := false             # nur im echten Spiel, nicht bei den Werkzeugen
var _mi: MeshInstance3D
var _mat: ShaderMaterial
var _sk: Skeleton3D
var _gleich := 0.0              # nach dem Wechsel faltet sich das Neue von selbst aus
var katana: Katana
var nur := ""                   # immer derselbe Hieb (nur fuer die Pruefung)
var _letzte := ["", ""]
var _klinge := 0.0              # Blut an der Klinge
var _klinge_da := 0.0
var _bogen: Array = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
var _nr_bogen := 0
var _blut := 0.0
var _blut_kopf := 0.0
var _kopf: ShaderMaterial
var _gezeigt := -1.0
var _probe := false


func _ready() -> void:
	var figur: Node3D = welt.spieler.figur
	figur._zusatz()
	_sk = figur.find_children("*", "Skeleton3D", true, false)[0]
	_mi = Anzug.haenge_an(_sk.get_node("SuperHero_Male"), _sk, _sk)
	_mat = Anzug.material()
	_kopf = _sk.get_node("Kopf").get_active_material(0)
	_kopf.set_shader_parameter("rauschen", load("res://figuren/figur.gd")._rauschen)
	katana = Katana.new()
	katana.beginne(figur, welt.spieler, _sk)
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
	if offen > 0.0:
		# die Klinge tropft langsam ab, aber nie sauberer als ich
		_klinge = maxf(_klinge - delta * 0.012, b * 0.5) if b > 0.0 else 0.0
		if absf(_klinge - _klinge_da) > 0.01 or _klinge == 0.0 and _klinge_da > 0.0:
			_klinge_da = _klinge
			katana.blutig(_klinge)
		if b == 0.0 and _bogen[0] + _bogen[1] + _bogen[2] + _bogen[3] != Vector4.ZERO:
			_bogen.fill(Vector4.ZERO)
			_mat.set_shader_parameter("bogen", _bogen)
		katana.kampf = welt.banden.wuetend and welt.banden.nah(7.0)
	if _blut_kopf != b * offen:
		_blut_kopf = b * offen
		_kopf.set_shader_parameter("blut", _blut_kopf)


func _zeige(k: float) -> void:
	_gezeigt = k
	_mi.visible = k > 0.0
	_mat.set_shader_parameter("offen", k)
	katana.zeige(k)
	# darunter stecke ich in meinen Sachen, ganz zu braucht man sie nicht mehr zu zeichnen
	_sk.get_node("SuperHero_Male").visible = k < 1.0
	_sk.get_node("Schuhe").visible = k < 0.97


## Hinter dem Ladebild einmal halb angezogen zeigen (kern/vorwaermen.gd)
func probe(zeigen: bool) -> void:
	_probe = zeigen
	_zeige(0.5 if zeigen else offen)
	katana.probe(zeigen)


## Welcher Hieb kommt? Zufall (sein Wunsch), nur nie dreimal hintereinander derselbe.
func naechster() -> String:
	if nur != "":
		return nur
	var n: String = HIEBE.keys().pick_random()
	while _letzte == [n, n]:
		n = HIEBE.keys().pick_random()
	_letzte = [_letzte[1], n]
	return n


## Ein Hieb hat getroffen: Blut an der Klinge, und quer ueber den Anzug dort, wohin es bei diesem Hieb spritzt.
func beflecke(hieb: String, s: float) -> void:
	_klinge = minf(1.0, _klinge + s)
	_nr_bogen = (_nr_bogen + 1) % _bogen.size()
	var r := randf_range(-1.0, 1.0)
	# Hoehe ueber dem Boden in der Mitte, Steigung nach links, wie breit, wie stark
	_bogen[_nr_bogen] = {"breit": Vector4(1.22 + r * 0.14, 0.16 + r * 0.1, 0.045, 1.0), "oben": Vector4(1.30 + r * 0.1, 2.6 + r * 0.8, 0.06, 1.0),
		"sturm": Vector4(1.02 + r * 0.2, 0.95 + r * 0.2, 0.05, 1.0)}[hieb]
	_mat.set_shader_parameter("bogen", _bogen)
