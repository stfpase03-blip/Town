extends Node
## Was in meinem Geraet am Ruecken steckt: die Greifarme (figuren/greifarme.gd) oder der Metallanzug (figuren/anzug.gd)
## (figuren/wucht.gd = wie er kaempft).
## Der Knopf rechts faltet es aus und ein, gewechselt wird nur an der Werkbank im Bunker (ui/werkbank.gd).
## Neues Teil: Eintrag in TEILE, in umschalten(), Bild in ui/bilder/, Ausstellung in kern/bunker.gd (_werkstatt).

const Anzug := preload("res://figuren/anzug.gd")
const Wucht := preload("res://figuren/wucht.gd")
const Riese := preload("res://figuren/riese.gd")
const Riesenkampf := preload("res://figuren/riesenkampf.gd")
const DATEI := "user://geraet.txt"
const TEILE := {
	"arme": {"name": "Greifarme", "knopf": "Arme", "text": ["Klettern und ziehen", "Packen und werfen", "Schlagen von weit weg"]},
	"anzug": {"name": "Metallanzug", "knopf": "Anzug", "text": ["Viel mehr Leben", "Rennt schnell, springt weit", "Rammen, einschlagen, werfen"]},
	"riese": {"name": "Riesenanzug", "knopf": "Riese", "text": ["Drei Meter groß, mit Maske", "Autos als Keule, rollt schnell", "Geht langsam kaputt"]},
}
const PANZER := 0.65             # so viel von jedem Treffer kommt durch den Anzug
const HEILT := 0.02              # so viel Leben extra fuer jeden Besiegten
const DAUER := 0.85              # so lange waechst er ueber mich
const RENNT := 18.0              # volles Tempo im Anzug (zu Fuss 6,6; auf den Armen 17)
const SPRUNG := 13.2             # Absprung mit Anzug (ohne: 6,2)
# Riesenanzug
const ROLLT := 24.0              # volles Tempo auf seinen Raedern
const SATZ := 10.0               # er springt schwer
const HAELT := 0.60              # so viel von jedem Treffer geht in die Platten, an mich kommt nichts
const BAUT := 40.0               # so lange baut das Geraet einen ganz kaputten wieder auf (s)

var welt: Node3D
var teil := "arme"
var an := false                 # soll der Anzug an sein?
var form := "anzug"             # welcher Anzug gerade zu sehen ist
var offen := 0.0                # 0 = im Geraet, 1 = ganz angezogen
var merken := false             # nur im echten Spiel, nicht bei den Werkzeugen
var _mi: MeshInstance3D
var _mat: ShaderMaterial
var _mi_riese: MeshInstance3D
var _mat_riese: ShaderMaterial
var _haltung: SkeletonModifier3D
var _sk: Skeleton3D
var _gleich := 0.0              # nach dem Wechsel faltet sich das Neue von selbst aus
var wucht: Wucht                # der, der gerade gilt
var heil := 1.0                 # Riesenanzug: 1 = ganz, 0 = faellt auseinander
var kaputt := 0.0               # > 0: so lange baut ihn das Geraet noch
var _wuchten := {}
var _ab := 0                    # abgefallene Stuecke, ein Bit je Stueck
var _sagt := ""                 # steht kurz auf dem Knopf ("Zu eng")
var _sagt_t := 0.0
var _gross_jetzt := false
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
	_mi_riese = Riese.haenge_an(_sk.get_node("SuperHero_Male"), _sk, _sk)
	_mat_riese = Riese.material()
	_haltung = preload("res://figuren/riese_haltung.gd").new()
	_haltung.beginne(_sk)
	wucht = Wucht.new()
	wucht.beginne(welt, _sk)
	_wuchten = {"anzug": wucht, "riese": Riesenkampf.new()}
	_wuchten.riese.beginne(welt, _sk)
	_zeige(0.0)


## Trage ich gerade den Anzug?
func traegt() -> bool:
	return offen > 0.6


func riesig() -> bool:
	return traegt() and form == "riese"


## So viel groesser als sonst bin ich gerade (1 = normal)
func gross() -> float:
	return lerpf(1.0, Riese.GROSS, _wuchs(offen)) if form == "riese" else 1.0


static func _wuchs(k: float) -> float:
	return smoothstep(0.25, 1.0, k)


func rennt() -> float:
	return ROLLT if riesig() else RENNT


func sprung() -> float:
	return SATZ if riesig() else SPRUNG


func rollt() -> bool:
	return riesig() and wucht.rollt()


func knopf() -> String:
	if _sagt_t > 0.0:
		return _sagt
	if teil == "riese" and kaputt > 0.0:
		return "Baut %d" % ceili(kaputt)
	return TEILE[teil].knopf


func _sage(t: String) -> void:
	_sagt = t
	_sagt_t = 1.6
	welt.klang.kurz("einrasten", -8.0, 0.8)


## Der Riese wird getroffen (s wie in kern/leben.gd): die Platten halten es aus, bis sie eine nach der anderen abfallen.
func getroffen(s: float) -> void:
	heil = maxf(0.0, heil - s * HAELT)
	for nr in range(1, Riese.STUECKE + 1):
		if heil < 1.0 - float(nr) / (Riese.STUECKE + 1) and not _ab & (1 << nr):
			_wirf_ab(nr)
			welt.klang.kurz("platte_ab", -2.0, randf_range(0.94, 1.06))
			welt.kamera.stoss(0.08)
	if heil <= 0.0:
		_falle_auseinander()


func _wirf_ab(nr: int) -> void:
	_ab |= 1 << nr
	_mat_riese.set_shader_parameter("ab", _ab)
	var w := TAU * randf()
	welt.wracks.truemmer.teil(Riese.stueck(nr, _sk), Vector3(sin(w) * 6.0, 3.0, cos(w) * 6.0))


func _falle_auseinander() -> void:
	for nr in range(1, 11):
		if not _ab & (1 << nr):
			_wirf_ab(nr)
	welt.arme.lass_los()
	an = false
	offen = 0.0
	kaputt = BAUT
	_zeige(0.0)
	welt.spieler.figur.reset_physics_interpolation()      # sonst bin ich noch ein Bild lang riesig
	welt.leben.schutz = maxf(welt.leben.schutz, 1.2)
	welt.spieler.velocity.y = 6.0
	welt.spieler.am_boden = false
	welt.klang.kurz("riese_kaputt", 0.0)
	welt.kamera.stoss(0.25)


## Alle Platten wieder dran (Werkbank, oder das Geraet hat ihn neu gebaut)
func repariere() -> void:
	heil = 1.0
	kaputt = 0.0
	_ab = 0
	_mat_riese.set_shader_parameter("ab", 0)


func draussen() -> bool:
	return welt.arme.draussen() if teil == "arme" else an


func umschalten() -> void:
	if teil == "arme":
		welt.arme.umschalten()
	elif an or welt.arme.modus == "frei":
		if not an:
			if offen > 0.0 and form != teil:
				return            # der andere faltet sich noch ein
			if teil == "riese" and offen == 0.0:
				if kaputt > 0.0:
					welt.klang.kurz("einrasten", -8.0, 0.8)
					return
				if welt.bunker.innen:
					_sage("Nur oben")
					return
				if not welt.spieler.platz_fuer_riesen():
					_sage("Zu eng")
					return
			form = teil
		an = not an
		if not an:
			welt.arme.lass_los()
		welt.klang.kurz(("riese_" if form == "riese" else "anzug_") + ("an" if an else "aus"), -4.0)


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
	repariere()
	_gleich = 1.7 if form == "riese" and offen > 0.0 else 1.0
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
		if _gleich <= 0.0 and not draussen() and not (teil == "riese" and welt.bunker.innen):
			umschalten()
	_sagt_t -= delta
	if kaputt > 0.0:
		kaputt -= delta
		if kaputt <= 0.0:
			repariere()
	elif offen == 0.0 and heil < 1.0:
		heil += delta / BAUT          # eingefaltet baut ihn das Geraet langsam wieder auf
		if heil >= 1.0:
			repariere()
	var soll := 1.0 if an else 0.0
	if offen != soll:
		offen = move_toward(offen, soll, delta / (DAUER if form != "riese" else 1.5))
	if offen != _gezeigt and not _probe:
		_zeige(offen)
	var b: float = welt.spieler.blut
	if _blut != b and offen > 0.0:
		_blut = b
		_mat.set_shader_parameter("blut", b)
		_mat_riese.set_shader_parameter("blut", b)
	if offen > 0.0:
		if b == 0.0 and _bogen[0] + _bogen[1] + _bogen[2] + _bogen[3] != Vector4.ZERO:
			_bogen.fill(Vector4.ZERO)
			_mat.set_shader_parameter("bogen", _bogen)
			_mat_riese.set_shader_parameter("bogen", _bogen)
	if _blut_kopf != b * offen:
		_blut_kopf = b * offen
		_kopf.set_shader_parameter("blut", _blut_kopf)


func _zeige(k: float) -> void:
	_gezeigt = k
	var r := form == "riese"
	if wucht != _wuchten[form]:
		wucht.an_aus(false)
		wucht = _wuchten[form]
	if _gross_jetzt != (r and k > 0.6 and not _probe):
		_gross_jetzt = not _gross_jetzt
		welt.spieler.werde_gross(_gross_jetzt)
	_mi.visible = k > 0.0 and not r
	_mi_riese.visible = k > 0.0 and r
	(_mat_riese if r else _mat).set_shader_parameter("offen", k)
	if r:
		var w := _wuchs(k)
		Riese.wachse(welt.spieler.figur._modell, _sk, w)
		_haltung.active = w > 0.0
		_haltung.wie = w
		_sk.get_node("Kopf").visible = k < 0.98
		_sk.get_node("Geraet").visible = k < 0.6
		_sk.get_node("Einfassung").visible = k < 0.6
	wucht.an_aus(k > 0.6 and not _probe)
	# darunter stecke ich in meinen Sachen, ganz zu braucht man sie nicht mehr zu zeichnen
	_sk.get_node("SuperHero_Male").visible = k < 1.0
	_sk.get_node("Schuhe").visible = k < 0.97


## Hinter dem Ladebild einmal halb angezogen zeigen (kern/vorwaermen.gd)
func probe(zeigen: bool) -> void:
	_probe = zeigen
	_zeige(0.5 if zeigen else offen)
	# den Riesen und ein abgefallenes Stueck daneben, sonst uebersetzt es mitten im Kampf
	_mi_riese.visible = zeigen or _mi_riese.visible
	_mat_riese.set_shader_parameter("offen", 0.5 if zeigen else offen)


## Es spritzt quer ueber den Anzug, passend zu dem, was ich tue (Hoehe ueber dem Boden in der Mitte, Steigung nach links, wie breit, wie stark).
func beflecke(art: String) -> void:
	_nr_bogen = (_nr_bogen + 1) % _bogen.size()
	var r := randf_range(-1.0, 1.0)
	_bogen[_nr_bogen] = {"ramme": Vector4(1.24 + r * 0.14, 0.16 + r * 0.25, 0.05, 1.0), "griff": Vector4(1.34 + r * 0.08, -0.9 + r * 0.4, 0.035, 0.8),
		"einschlag": Vector4(0.72 + r * 0.2, 0.5 * r, 0.065, 1.0)}[art]
	(_mat_riese if form == "riese" else _mat).set_shader_parameter("bogen", _bogen)
