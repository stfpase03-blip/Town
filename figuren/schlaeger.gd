extends "res://figuren/mensch.gd"
## Einer aus einer Schlaegerbande (kern/banden.gd). Steht ruhig mit seinen Leuten herum. Greife ich einen an,
## kommen alle: umkreisen mich, schlagen zu (Faust, Keule, Rohr, Messer) und werfen Flaschen, wenn sie nicht herankommen.
## Anfuehrer (metall: figuren/metall.gd) kaempfen genauso mit, haben aber etwas aus Metall am Koerper.
## Zusaetzlicher Zustand "kampf": kaempfen oder (Bande wieder ruhig) zurueck an den Platz.

const DICHT := 0.95
# Waffe -> [Bewegung, Tempo, Treffer nach s, Dauer, Reichweite, Schaden, Ton]
const HIEBE := {
	"": [["schlag1", 0.7, 0.24, 0.5, 1.3, 0.04, "faust_ich"], ["schlag2", 0.7, 0.27, 0.56, 1.35, 0.048, "faust_ich"], ["schlag3", 0.7, 0.34, 0.75, 1.3, 0.065, "faust_ich"]],
	"keule": [["hieb", 0.78, 0.58, 1.2, 1.7, 0.13, "keule"]],
	"rohr": [["hieb", 0.85, 0.52, 1.05, 1.65, 0.11, "rohr"]],
	"messer": [["stich", 1.0, 0.27, 0.6, 1.45, 0.09, "messer"]],
	"metallarm": [["schlag2", 0.62, 0.31, 0.75, 1.6, 0.17, "metallarm"]],
	"links": [["schlag1", 0.7, 0.24, 0.5, 1.3, 0.05, "faust_ich"]],          # der Metallarm ist ab
	"stock": [["hieb", 1.0, 0.45, 0.9, 1.65, 0.09, "stock"]],
	"saebel": [["hieb", 0.84, 0.54, 1.1, 1.85, 0.15, "saebel"], ["stich", 0.8, 0.4, 0.8, 1.8, 0.12, "saebel"]],
	# Klingenarme: schnelle lange Reihen; ist eine ab, sticht sie mit der anderen weiter, ohne beide tritt sie
	"klingen": [["schlag1", 0.8, 0.2, 0.36, 1.95, 0.085, "klinge"], ["schlag2", 0.8, 0.23, 0.4, 1.95, 0.085, "klinge"], ["hieb", 1.25, 0.37, 0.6, 1.95, 0.12, "klinge"]],
	"klinge_l": [["schlag1", 0.75, 0.22, 0.45, 1.95, 0.085, "klinge"]],
	"klinge_r": [["schlag2", 0.75, 0.25, 0.48, 1.95, 0.085, "klinge"], ["stich", 1.0, 0.27, 0.55, 2.0, 0.1, "klinge"]],
	"tritt": [["schlag_tritt", 0.75, 0.26, 0.7, 1.6, 0.06, "faust_ich"]],
	"sprung": [["schlag_tritt", 0.72, 0.28, 0.75, 1.85, 0.13, "metalltritt"]],
	"beil": [["hieb", 0.95, 0.47, 0.95, 1.55, 0.13, "beil"]],
	"hammer": [["hieb", 0.6, 0.76, 1.5, 1.8, 0.21, "hammer"]],
	"ring": [["schlag1", 0.75, 0.22, 0.46, 1.3, 0.06, "ring"], ["schlag2", 0.75, 0.25, 0.5, 1.35, 0.07, "ring"], ["schlag3", 0.72, 0.33, 0.72, 1.3, 0.09, "ring"]],
	"kette": [["schlag2", 0.64, 0.3, 0.74, 1.6, 0.14, "metallarm"]],
	"halb": [["schlag2", 0.6, 0.32, 0.8, 1.65, 0.16, "metallfaust"], ["schlag_tritt", 0.66, 0.31, 0.85, 1.8, 0.15, "metallfaust"]],
	"spinne": [["bein", 1.0, 0.24, 0.62, 2.45, 0.11, "stachel"]],
}
const GRIFF := ["packen", 1.0, 0.16, 0.6, 1.35, 0.0, "packen"]      # Gruen mit leeren Haenden oder Schlagring: haelt mich fest
const AUSHOLEN := 0.36          # Faust und Messer: so lange sieht man es vorher, dann erst kommt der Schlag
const REIF := 0.4                # so weit ausgeholt halten ihn leichte Schlaege nicht mehr auf
const NOCHMAL := {"": 0.55, "messer": 0.4, "metallarm": 0.25, "links": 0.5, "spinne": 0.45, "klingen": 0.85, "klinge_l": 0.6, "klinge_r": 0.6, "tritt": 0.3, "sprung": 0.35, "ring": 0.65, "kette": 0.3, "halb": 0.35}      # so oft setzt er gleich nach (ohne Warnung)
const AM_KOERPER := ["metallarm", "links", "spinne", "klingen", "klinge_l", "klinge_r", "tritt", "sprung", "kette", "halb"]      # nichts in der Hand
const HEIL := {"arm": "metallarm", "beine": "spinne", "klingen": "klingen", "sprung": "sprung", "kette": "kette", "halb": "halb"}
const ARME := {"arm": "metallarm", "kette": "kettenhand", "halb": "metallarm"}      # rechter Arm aus Metall -> was abreisst
const ZIELT := 0.62              # Kettenhand: so lange zielt er, erst dann schiesst sie los (gerade, wer weggeht, wird nicht erwischt)
const KETTE := 11.0              # ... und so weit
const DUCK := 0.5                # Sprungbeine: so lange geht er vorher in die Knie
const WURF := [0.34, 0.75]      # los, Dauer

var waffe := ""
var _draengt := Vector3.ZERO     # weg von den Nebenleuten
var _draengt_nr := randi() % 3
var _eben := false               # der letzte Schritt war frei und flach
var _eben_ort := Vector3.ZERO
var _eben_r := Vector3.ZERO
var _eben_y := 0.0
var heim := Vector3.ZERO
var heim_blick := 0.0
var heim_art := "stehen"
var los_in := 0.0               # so lange braucht er noch, bis er begreift
var _hieb: Array = []
var _hieb_los := 0.0
var _hieb_da := false
var _block_t := 0.0
var _pause := 0.0
var _ansage := 0.0               # holt noch aus
var _folge := 0                  # Schlaege in dieser Reihe
var _gewehrt := 0                # so oft hat er hintereinander geblockt oder ist weggetaucht
var _weich := Vector3.ZERO       # taucht zur Seite weg
var nachschub := false           # kam im Kampf dazu
var ueber := Vector3.INF         # erst dorthin (um die Ecke), dann zu mir
var gezaehlt := false
var _huerde_t := -1.0            # springt ueber einen Zaun: laeuft seit
var _huerde_von := Vector3.ZERO
var _huerde_bis := Vector3.ZERO
var _huerde_in := 0.0            # so lange nicht wieder suchen
var _satz_t := -1.0              # Sprungbeine: laeuft seit (unter DUCK: geht in die Knie)
var _satz_in := 0.0
var _satz_von := Vector3.ZERO
var _satz_bis := Vector3.ZERO
var _satz_dauer := 0.5
var _kette_t := -1.0             # Kettenhand: laeuft seit (unter ZIELT: zielt)
var _kette_r := Vector3.ZERO
var _kette_ort := Vector3.ZERO
var _kette_weit := 0.0
var _dran_t := -1.0              # haelt mich und zieht, seit
var _ring := 3.1
var gibt_auf := false            # schwer verletzt und allein: haut ab
var _platz_w := 0.0              # wo im Kreis um mich
var _v := 0.0                    # laeuft gerade so schnell
var _stockt := 0.0
var naechst := 1e9               # so nah war er mir schon, und seit wann kommt er nicht naeher
var naechst_t := 0.0
var _weg_t := 0.0
var _zu_t := 0.0                 # tritt gerade einen Bewohner


## An seinen Platz, ganz gesund.
func stelle_hin(ort: Vector3, blick: float, art: String) -> void:
	heim = ort
	heim_blick = blick
	heim_art = art
	setze_lage(art, ort, blick)
	drinnen = false
	los_in = 0.0
	_hieb = []
	_v = 0.0
	gibt_auf = false
	nachschub = false
	naechst = 1e9
	naechst_t = 0.0
	ueber = Vector3.INF
	gezaehlt = false
	_satz_t = -1.0
	_kette_aus()
	_satz_in = randf_range(0.5, 2.0)
	_stockt = 0.0
	_gewehrt = 0
	_weich = Vector3.ZERO
	if metall:
		waffe = HEIL[metall.art]
		metall.neu()
	_ruhig()


func _ruhig() -> void:
	was = "platz"
	_lage = heim_art
	_platz_t = INF
	_v = 0.0
	angst = 0.0
	_haltung(heim_art)
	if heim_art == "stehen":
		nimm(waffe)


## Steht ruhig da und tritt nebenbei den Bewohner vor ihm (bande._quaele)
func tritt_zu(blick: float) -> void:
	_zu_t = 0.85
	rotation.y = blick
	figur.einmal("schlag_tritt" if randf() < 0.7 else "schlag2", 0.85)


func nimm(art: String) -> void:
	super("" if art in AM_KOERPER else art)


func wehrt_sich() -> bool:
	return was in ["kampf", "taumelt", "duckt", "steht_auf"] and leben > 0.0 and not gibt_auf


## 0 = nein, sonst 0..1: gleich trifft er
func holt_aus() -> float:
	if _satz_t >= 0.0 and was == "kampf":
		# im Anflug: kurz bevor er da ist
		return clampf((_satz_t - DUCK) / _satz_dauer, 0.01, 1.0)
	if _hieb.is_empty() or _hieb_da or _folge > 1 and _hieb[0] != "packen" or was != "kampf" or _hieb[0] == "wurf":
		return 0.0
	var ganz: float = _hieb[2] + (AUSHOLEN if NOCHMAL.has(waffe) or _hieb[0] == "packen" else 0.0)
	return clampf(1.0 - (_hieb[2] - _hieb_los + _ansage) / ganz, 0.01, 1.0)


# ---------------------------------------------------------------- Metall

func _spinne() -> bool:
	return metall != null and metall.art == "beine"


func _bein_ab(vor: Vector3) -> void:
	var o: Vector3 = metall.verliere()
	if not o.is_finite():
		return
	bande.fallen("spinnenbein", o, vor + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6)), 4.0)
	leute.ton("metall_ab", o, 0.0)
	welt.blut.treffer(o, vor, 0.3)
	_beschaedigt = true
	if metall.uebrig() <= 2:
		leben = minf(leben, 0.21)       # kann nicht mehr stehen


## Aus Metall bricht nichts, es reisst ab.
func brich(was_: String) -> void:
	if was in ["tot", "weg"]:
		return
	if _spinne() and was_.begins_with("bein"):
		_bein_ab(Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)))
	elif metall and (ARME.has(metall.art) and was_ == "arm_r" or metall.art == "halb" and was_ == "bein_r" or metall.art == "klingen" and was_.begins_with("arm") or metall.art == "sprung" and was_.begins_with("bein")):
		leute.ton("metall_block", mitte(), -2.0)
	else:
		super(was_)


func reiss_ab(teil: String, stoss: Vector3, brei := false) -> void:
	if was == "weg" or ab.has(teil):
		return
	if _spinne() and teil.begins_with("unterbein"):
		_bein_ab(stoss.normalized())
		return
	if metall and metall.art == "halb" and teil == "unterbein_r":
		leute.ton("metall_block", mitte(), -2.0)      # das Bein haelt
		return
	if metall and ARME.has(metall.art) and teil == "unterarm_r":
		var vorher := leben
		super(teil, stoss, true)
		waffe = "links"
		_kette_aus()
		bande.fallen(ARME[metall.art], mitte() + Vector3.UP * 0.4, stoss.normalized(), 4.0)
		leute.ton("metall_ab", mitte(), 0.0)
		if was != "tot":
			leben = vorher - 0.15        # das war nur Metall, er macht weiter
		return
	if metall and (metall.art == "klingen" and teil.begins_with("unterarm") or metall.art == "sprung" and teil.begins_with("unterbein")):
		var vorher := leben
		super(teil, stoss, true)
		if metall.art == "klingen":
			waffe = "tritt" if ab.has("unterarm_l") and ab.has("unterarm_r") else "klinge_l" if ab.has("unterarm_r") else "klinge_r"
		bande.fallen("klinge" if metall.art == "klingen" else "sprungbein", mitte() + Vector3.UP * (0.4 if metall.art == "klingen" else -0.3), stoss.normalized(), 4.0)
		leute.ton("metall_ab", mitte(), 0.0)
		if was != "tot":
			leben = maxf(vorher - 0.15, 0.05)
		return
	super(teil, stoss, brei)


func _schwer() -> bool:
	return super() or _spinne() and metall.uebrig() <= 2


func mitte() -> Vector3:
	return super() + Vector3.UP * (metall.hub * 0.6 if _spinne() and steht() else 0.0)


## Die Spinnenbeine steigen ueber alles Niedrige, auch ueber Autos.
func _frei(r: Vector3, lang: float) -> bool:
	if not _spinne():
		return super(r, lang)
	var o := position + Vector3.UP * 1.75
	return leute.strahl(o, o + r * lang, FEST).is_empty()


func _schiebe(w: Vector3) -> bool:
	if not _spinne() or was != "kampf":
		return super(w)
	w.y = 0.0
	if w.length_squared() < 1e-8:
		return true
	var o := position + Vector3.UP * 1.75
	if not leute.strahl(o, o + w + w.normalized() * 0.35, FEST).is_empty():
		return false
	position += w
	return true


func schritt(delta: float, nr: int) -> void:
	if _zu_t > 0.0:
		_zu_t -= delta
		if _zu_t <= 0.0 and was == "platz":
			rotation.y = heim_blick
			_haltung(heim_art)
	if los_in > 0.0:
		los_in -= delta
		if los_in <= 0.0 and bande.wuetend and was in ["platz", "staunt", "kampf"]:
			if randf() < 0.6:
				ruf("au", -5.0)
			_los()
	if _huerde_t >= 0.0 and was != "kampf":
		if not gehalten and was != "weg":           # mitten im Sprung erwischt: nie im Zaun bleiben
			position = _huerde_bis if _huerde_t > 0.22 else _huerde_von
		_huerde_t = -1.0
	if was == "duckt" and _weich != Vector3.ZERO:
		_schiebe(_weich * delta)
		_weich = _weich.lerp(Vector3.ZERO, minf(1.0, delta * 5.0))
	# sie kommen schneller wieder hoch als andere
	if was == "liegt":
		_warte = minf(_warte, 0.8 + (1.0 - leben) * 1.5)
	super(delta, nr)


func _los() -> void:
	verlasse_platz()
	_achse.rotation = Vector3.ZERO
	was = "kampf"
	_t = 0.0
	angst = 0.0
	_hieb = []
	_pause = randf_range(0.1, 0.5)
	_platz_w = randf() * TAU
	_ring = randf_range(2.9, 6.0) if bande.gebiet() else 3.1
	_kette_aus()
	nimm(waffe)


func _weiter() -> void:
	if _schwer():
		_kriech_los()
		return
	_los()


func laufweg() -> Vector3:
	return _richt * _v if was == "kampf" else super()


# ---------------------------------------------------------------- Was mich gegen sie aufbringt

func schlag(stoss: Vector3, stark := false, wunde := 0.0) -> void:
	bande.geblockt = false
	bande.alarm(self)
	if _satz_t >= 0.0:
		stark = stark or _satz_t > DUCK       # aus der Luft geholt
		_satz_t = -1.0
	_kette_aus()
	if was in ["tot", "weg"]:
		super(stoss, stark, wunde)
		return
	if bande.matt:
		stoss *= 0.6
		stark = false
		wunde *= 0.5
	if _prallt():
		bande.geblockt = true
		leute.ton("abprall", mitte(), 1.0)
		return
	if _wehrt_ab(stoss):
		bande.geblockt = true
		return
	_gewehrt = 0
	if wunde >= 0.55 and not bande.matt and bande.womit in ["klinge", "arm", "haken", "wucht"]:
		if metall and waffe != "links" and waffe != "tritt":
			_metall_ab(stoss.normalized(), wunde)
		elif metall == null and waffe != "" and randf() < 0.3:
			_entwaffne(stoss.normalized())
	if bande.womit == "faust" and holt_aus() > REIF:
		# er zieht durch: wer nur drueckt, kassiert
		leben -= wunde * 0.1 * zaeh
		_blute(wunde * 0.5)
		welt.blut.treffer(global_position + Vector3.UP * 1.5, stoss, wunde * 0.6)
		ruf("au", -9.0)
		if leben > 0.0:
			return
	_hieb = []
	if metall and bande.womit in ["arm", "haken"] and randf() < 0.65:
		stark = false            # steht fest auf seinem Metall: taumelt nur
	if bande.womit != "":
		_treffer = 0             # umfallen erst beim Tritt, nicht schon beim dritten Treffer
	super(stoss, stark, wunde)
	_will_weg()


## Die Waffe fliegt ihm aus der Hand.
func _entwaffne(vor: Vector3) -> void:
	bande.fallen(waffe, mitte() + Vector3.UP * 0.4, vor)
	waffe = ""
	nimm("")


## Jeder schwere Treffer lockert sein Metall, irgendwann reisst es ab (mit dem Katana und den Greifarmen schneller).
func _metall_ab(vor: Vector3, wunde: float) -> void:
	metall.heil -= 2 if bande.womit != "haken" or wunde > 1.0 else 1
	if metall.art == "beine":
		_bein_ab(vor)
	elif metall.heil > 0:
		leute.ton("metall_block", mitte(), 0.0)
	else:
		metall.heil = 3
		if metall.art == "klingen":
			reiss_ab("unterarm_l" if ab.has("unterarm_r") else "unterarm_r", vor * 5.0)
		elif ARME.has(metall.art):
			reiss_ab("unterarm_r", vor * 5.0)
		elif not ab.has("unterbein_r"):
			reiss_ab("unterbein_r", vor * 5.0)
		if was != "tot":
			_block_t = 0.0


## Der Halbe: von vorn und rechts prallen Faeuste am Metall ab. Von seiner linken Seite und von hinten trifft man Fleisch.
## Mit Greifarmen, Katana oder Zutreten geht es immer, und ist der Metallarm ab, ist es vorbei.
func _prallt() -> bool:
	if metall == null or metall.art != "halb" or waffe != "halb" or was != "kampf" or not bande.womit in ["faust", "haken"]:
		return false
	var w: Vector3 = bande.ich - position
	var a := angle_difference(rotation.y, atan2(w.x, w.z))      # > 0: ich stehe links von ihm
	if a > 0.55 or absf(a) > 2.3:
		return false
	return true


## Er ist schwer und dreht sich langsam: so kommt man um ihn herum.
func _schau(p: Vector3, dt: float) -> void:
	if metall and metall.art == "halb" and was == "kampf" and waffe == "halb":
		var w := p - position
		rotation.y = rotate_toward(rotation.y, atan2(w.x, w.z), dt * (0.7 if not _hieb.is_empty() else 1.9))
	else:
		super(p, dt)


## Gerade Schlaege blocken, vor den Greifarmen wegtauchen: hoechstens zweimal hintereinander, nie beim Ausholen.
func _wehrt_ab(stoss: Vector3) -> bool:
	if was != "kampf" or gibt_auf or not _hieb.is_empty() or _satz_t >= 0.0 or brueche.has("arm_l") or brueche.has("arm_r") or bande.halter == self:
		return false
	var vor := Vector3(sin(rotation.y), 0, cos(rotation.y))
	if vor.dot(Vector3(stoss.x, 0, stoss.z).normalized()) > -0.4:
		return false             # von hinten sieht er nichts
	if bande.matt and _gewehrt < 5 and randf() < 0.75:
		# nur gedrueckt gehalten: das kommt immer gleich, er wehrt ab und schlaegt zurueck
		_gewehrt += 1
		_pause = 0.0
		_block_t = 0.18
		figur.einmal("block", 1.0)
		return true
	if bande.womit == "faust" and metall == null and _gewehrt < 2 and randf() < bande.stil("weicht", 0.0):
		# Weiss: taucht weg und schlaegt sofort zurueck
		_gewehrt += 1
		was = "duckt"
		_t = 0.42
		_weich = Vector3(-stoss.z, 0, stoss.x).normalized() * (3.4 if randf() < 0.5 else -3.4)
		_pause = 0.0
		figur.spiele("x/ducken", 1.4)
		return true
	if bande.womit == "faust" and _gewehrt < 2 and randf() < (0.6 if metall else 0.42):
		_gewehrt += 1
		_pause = minf(_pause, 0.25)
		_block_t = 0.3
		_schiebe(Vector3(stoss.x, 0, stoss.z).normalized() * 0.12)
		figur.einmal("block", 1.0)
		if metall and metall.art in ["arm", "klingen", "kette", "halb"] and not waffe in ["links", "tritt"]:
			leute.ton("metall_block", mitte(), -2.0)
		return true
	if bande.womit == "klinge" and _gewehrt < 1 and waffe != "" and randf() < (0.4 if metall else 0.3):
		# haelt seine Waffe dagegen: Holz und Eisen fliegen ihm aus der Hand, Metall am Koerper haelt
		_gewehrt += 1
		_pause = minf(_pause, 0.2)
		_block_t = 0.3
		_schiebe(Vector3(stoss.x, 0, stoss.z).normalized() * 0.35)
		figur.einmal("block", 1.0)
		if metall == null:
			_entwaffne(stoss.normalized())
		return true
	if bande.womit == "klinge" and metall == null and _gewehrt < 1 and randf() < bande.stil("weicht", 0.0) * 0.5:
		_gewehrt += 1
		was = "duckt"
		_t = 0.3
		_weich = -Vector3(sin(rotation.y), 0, cos(rotation.y)) * 4.0
		_pause = 0.0
		figur.spiele("x/ducken", 1.4)
		return true
	if bande.womit == "arm" and _gewehrt < 2 and randf() < (0.62 if metall else 0.5):
		_gewehrt += 1
		was = "duckt"
		_t = 0.35
		_weich = Vector3(-stoss.z, 0, stoss.x).normalized() * (4.5 if randf() < 0.5 else -4.5)
		_pause = 0.1
		figur.spiele("x/ducken")
		return true
	return false


## Fast tot und die anderen liegen schon: dann laeuft er.
func _will_weg() -> void:
	if not gibt_auf and leben > 0.0 and leben < 0.4 and bande.wuetend and bande.uebrig() <= 1 and bande.leute.size() > 2:
		gibt_auf = true
		ruf("schrei", -6.0)


func sterben(stoss: Vector3) -> void:
	var lebte := leben > 0.0 or was != "tot"
	super(stoss)
	if lebte:
		bande.gefallen(self)


func zertreten(stoss: Vector3, klinge := false) -> void:
	bande.alarm(self)
	super(stoss, klinge)


func umwerfen(wucht := 5.0) -> void:
	bande.alarm(self)
	super(wucht)


func gepackt() -> void:
	bande.alarm(self)
	_satz_t = -1.0
	_kette_aus()
	_hieb = []
	super()


func druckwelle(ort: Vector3, kraft: float) -> void:
	bande.alarm(self)
	super(ort, kraft)


func platzen(stoss: Vector3, kraft: float) -> void:
	bande.alarm(self)
	super(stoss, kraft)
	if was == "weg":
		bande.gefallen(self)


## Die laufen nicht weg und gaffen nicht.
func erschrick(_lang: float, _verzug := 0.0) -> void:
	pass


func staunen(_lang: float) -> void:
	pass


func ducken() -> void:
	if was == "kampf":
		was = "duckt"
		_t = 0.0
		_hieb = []
		figur.spiele("x/ducken")
	else:
		super()


# ---------------------------------------------------------------- Kaempfen

func _kampf(dt: float) -> void:
	_pause -= dt
	_block_t -= dt
	_satz_in -= dt
	if bande.halter == self:
		_halte_fest(dt)
		return
	if _kette_t >= 0.0:
		_kette_laeuft(dt)
		return
	if _satz_t >= 0.0:
		_satz(dt)
		return
	_huerde_in -= dt
	if _huerde_t >= 0.0:
		_huerde_t += dt
		var u := minf(1.0, _huerde_t / 0.45)
		position = _huerde_von.lerp(_huerde_bis, u) + Vector3.UP * 5.2 * u * (1.0 - u)
		if u >= 1.0:
			_huerde_t = -1.0
			_stockt = 0.0
			leute.ton("tritt", position, -14.0)
		return
	if not bande.wuetend:
		_heimweg(dt)
		return
	var ich: Vector3 = bande.ich
	var w := ich - position
	var hoehe := w.y
	w.y = 0.0
	var l := w.length()
	if not _hieb.is_empty():
		_schlage(dt, ich, hoehe, l)
		return
	if _block_t > 0.0:
		_schau(ich, dt)
		return
	if gibt_auf:
		if l < 30.0:
			_renn(position - w.normalized() * 6.0 if _stockt < 0.6 else position + Vector3(w.z, 0, -w.x).normalized() * 6.0, 4.9, dt)
			if _stockt > 1.6:
				_stockt = 0.0
		else:
			_steh(ich, dt)
		return
	if ueber.is_finite():
		if l < 9.0 or _stockt > 1.5 or Vector2(ueber.x - position.x, ueber.z - position.z).length() < 1.5:
			ueber = Vector3.INF
			_stockt = 0.0
		else:
			_renn(ueber, 6.0, dt)
			return
	if metall and metall.art == "sprung" and _satz_in <= 0.0 and l > 3.6 and l < 13.0 and absf(hoehe) < 4.0 and _spring_los(ich, w / l):
		return
	if metall and metall.art == "kette" and waffe == "kette" and _satz_in <= 0.0 and l > 3.2 and l < KETTE - 1.5 and absf(hoehe) < 4.0 and _kette_los(ich):
		return
	if _stockt > 0.3 and _huerde(w / maxf(l, 0.01)):
		return
	var nah: bool = absf(hoehe) < 1.5
	if nah and bande.darf_ran(self):
		var h: Array = HIEBE[waffe].pick_random()
		if l < float(h[4]) - 0.1:
			var seite := _platz_machen(ich)
			if seite != 0.0 and _stockt < 0.5:
				# nicht ineinander stehen: seitlich um mich herum
				var a := atan2(position.x - ich.x, position.z - ich.z) + seite * 0.7
				_renn(ich + Vector3(sin(a), 0, cos(a)) * (1.9 if _spinne() else 1.15), 2.4, dt)
				return
			_steh(ich, dt)
			if _pause <= 0.0 and not _kommt_durch(ich):
				if not _huerde(w / maxf(l, 0.01)):
					_pause = 0.4            # ein Zaun dazwischen
					_stockt = 0.0
			elif _pause <= 0.0:
				_folge = 0
				_hol_aus(GRIFF if waffe in ["", "ring"] and metall == null and randf() < bande.stil("packt", 0.0) and bande.darf_packen() else h)
				if randf() < 0.3:
					ruf("au", -8.0)
		else:
			_renn(ich - (w / l) * DICHT * 0.9, (6.6 if welt.arme.draussen() else 5.4) if l > 2.3 else 3.4, dt)
		return
	# kommt nicht heran (Wand, Dach, zu schnell) oder ist noch nicht dran
	if (not nah or l > (3.5 if welt.arme.draussen() else 5.0)) and l < 24.0 and _pause <= 0.0 and bande.darf_werfen() and leute.strahl(position + Vector3.UP * 1.7, ich + Vector3.UP * 1.1, 1).is_empty():
		_hieb = ["wurf", 1.0, WURF[0], WURF[1]]
		_ansage = 0.0
		_hieb_los = 0.0
		_hieb_da = false
		_v = 0.0
		nimm(bande.stil("wurf", "flasche"))
		figur.einmal("wurf", 1.0)
		return
	_platz_w += dt * 0.25
	var ring := _ring if nah and not welt.arme.draussen() else 6.5       # vor den Greifarmen halten die hinteren Abstand und werfen
	var ziel := ich + Vector3(sin(_platz_w), 0, cos(_platz_w)) * ring
	if l > ring + 2.5:
		_renn(ich, 6.0 if l > 9.0 else 5.4, dt)
	elif Vector2(ziel.x - position.x, ziel.z - position.z).length() > 1.1:
		_renn(ziel, 2.6, dt)
		if _stockt > 0.7:
			_stockt = 0.0
			_platz_w = atan2(position.x - ich.x, position.z - ich.z)
	else:
		_steh(ich, dt)


## Gruen: haengt an mir und haelt mich fest, bis ich ihn treffe.
func _halte_fest(dt: float) -> void:
	var ich: Vector3 = bande.ich
	var w := position - ich
	w.y = 0.0
	var r := w.normalized() if w.length() > 0.05 else Vector3.RIGHT
	_schiebe((ich + r * 0.62 - position) * minf(1.0, dt * 14.0))
	_schau(ich, dt)
	_v = 0.0
	figur._zusatz()
	figur.spiele("x/haelt")


## Kettenhand: zielt, die Metallhand schiesst geradeaus, packt mich und zieht mich zu ihm. Dann schlaegt er zu.
func _kette_los(ich: Vector3) -> bool:
	_satz_in = 0.4
	if bande.halter or welt.arme.steuert() or not leute.strahl(position + Vector3.UP * 1.45, ich + Vector3.UP * 1.1, 1).is_empty():
		return false
	_kette_t = 0.0
	_dran_t = -1.0
	_v = 0.0
	figur.einmal("kette_zielt", 1.0)
	return true


func _kette_aus() -> void:
	_kette_t = -1.0
	_dran_t = -1.0


func haengt_dran() -> bool:
	return _kette_t >= 0.0 and _dran_t >= 0.0


func _kette_laeuft(dt: float) -> void:
	var ich: Vector3 = bande.ich
	var vorher := _kette_t
	_kette_t += dt
	_v = 0.0
	if _kette_t < ZIELT:
		if _kette_t < ZIELT - 0.16:
			_schau(ich, dt)              # zuletzt steht die Richtung fest
		return
	if vorher < ZIELT:
		_kette_ort = metall.hand_ort()
		_kette_r = Vector3(sin(rotation.y), 0, cos(rotation.y))
		var w0 := ich + Vector3.UP * 1.1 - _kette_ort
		_kette_r.y = clampf(w0.y / maxf(1.0, Vector2(w0.x, w0.z).length()), -0.6, 0.6)
		_kette_r = _kette_r.normalized()
		_kette_weit = 0.0
		leute.ton("kette_los", mitte(), 2.0)
	if _dran_t < 0.0:
		var a := _kette_ort
		var b := a + _kette_r * 25.0 * dt
		_kette_weit += 25.0 * dt
		var c := Geometry3D.get_closest_point_to_segment(ich + Vector3.UP * 1.05, a, b)
		var d := c - ich
		if Vector2(d.x, d.z).length() < 0.5 and d.y > 0.0 and d.y < 2.0 and welt.leben.schutz <= 0.0 and not welt.arme.steuert():
			_dran_t = 0.0
			_kette_ort = c
			bande.zieht = self
			bande.triff(0.05, _kette_r, "kettengriff", c)
			leute.ton("kette_zieh", mitte(), 0.0)
		elif _kette_weit > KETTE or not leute.strahl(a, b + _kette_r * 0.1, FEST).is_empty():
			_kette_fertig(randf_range(2.5, 4.5))
			return
		else:
			_kette_ort = b
		return
	# er zieht mich heran
	_dran_t += dt
	_kette_ort = ich + Vector3.UP * 1.15
	_schau(ich, dt)
	var w := position - ich
	w.y = 0.0
	var l := w.length()
	if l < 1.35 or _dran_t > 1.4 or welt.leben.ko > 0.0 or welt.arme.steuert():
		_kette_fertig(randf_range(4.0, 7.0))
		if l < 2.0 and welt.leben.ko <= 0.0:
			_folge = 0
			_hol_aus(HIEBE[waffe][0])      # jetzt der Schlag
		return
	welt.spieler.gezogen = w / l * 12.0
	welt.spieler.zug_t = 0.06


func _kette_fertig(pause: float) -> void:
	_kette_aus()
	welt.spieler.gezogen = Vector3.ZERO
	_satz_in = pause
	_pause = 0.35
	leute.ton("kette_zieh", mitte(), -5.0)


## Sprungbeine: in die Knie, dann in hohem Bogen mit dem Fuss voran auf mich. Wer weggeht, kommt davon.
func _spring_los(ich: Vector3, r: Vector3) -> bool:
	_satz_in = 0.4
	var o := position + Vector3.UP * 2.6
	if not leute.strahl(position + Vector3.UP * 1.0, o, 1).is_empty() or not leute.strahl(o, ich + Vector3.UP * 1.9, 1).is_empty():
		return false
	_satz_t = 0.0
	_satz_von = position
	_satz_bis = ich - r * 0.95
	_v = 0.0
	figur._zusatz()
	figur.spiele("x/ducken", 1.3)
	leute.ton("federbein", mitte(), -4.0)
	return true


func _satz(dt: float) -> void:
	var ich: Vector3 = bande.ich
	var vorher := _satz_t
	_satz_t += dt
	_schau(ich, dt)
	if _satz_t < DUCK:
		return
	if vorher < DUCK:
		var w := ich - position
		w.y = 0.0
		_satz_von = position
		_satz_bis = ich - w.normalized() * 0.95
		_satz_dauer = clampf(w.length() / 13.0, 0.42, 0.85)
		figur.einmal("schlag_tritt", 0.2 / _satz_dauer)
	var u := (_satz_t - DUCK) / _satz_dauer
	if u < 1.0:
		var neu := _satz_von.lerp(_satz_bis, u) + Vector3.UP * 4.0 * u * (1.0 - u) * (1.2 + _satz_dauer * 1.4)
		if not leute.strahl(position + Vector3.UP * 1.0, neu + Vector3.UP * 1.0, 1).is_empty():
			_satz_t = -1.0
			werfen((neu - position) / maxf(dt, 0.01) * 0.3)
			return
		position = neu
		return
	_satz_t = -1.0
	_satz_in = randf_range(2.2, 4.5)
	_pause = 0.5
	var h: Dictionary = leute.strahl(_satz_bis + Vector3.UP * 1.4, _satz_bis - Vector3.UP * 1.2, 1 | 8 | 16)
	if h.is_empty():
		werfen(Vector3.DOWN)           # kein Boden mehr da
		return
	position = h.position
	leute.ton("metalltritt", position, -7.0)
	var d := ich - position
	if Vector2(d.x, d.z).length() < 1.5 and absf(d.y) < 1.3:
		bande.triff(0.17, Vector3(d.x, 0, d.z).normalized(), "metalltritt", mitte())


## Nie durch Zaeune und Waende schlagen: gleiche Regel wie fuer mich (ich komme da auch nicht durch).
func _kommt_durch(ich: Vector3) -> bool:
	return not welt.arme.versperrt(get_world_3d().direct_space_state, position + Vector3.UP * 1.35, ich + Vector3.UP * 1.1)


## Ein Zaun, eine Hecke oder Mauer bis etwa 2 m im Weg: mit einem Satz hinueber, wenn dahinter Platz ist.
func _huerde(r: Vector3) -> bool:
	if _huerde_in > 0.0 or _spinne() or brueche.has("bein_l") or brueche.has("bein_r") or r == Vector3.ZERO:
		return false
	_huerde_in = 0.5
	var da: Dictionary = leute.strahl(position + Vector3.UP * 0.9, position + Vector3.UP * 0.9 + r * 1.6, 1 | 8 | 16)
	if da.is_empty():
		return false
	for i in 7:
		var p := position + r * (1.3 + i * 0.3)
		if (p - bande.ich).length() < 0.8:
			continue
		if not leute.strahl(position + Vector3.UP * 2.3, p + Vector3.UP * 2.3, FEST).is_empty():
			return false
		var h: Dictionary = leute.strahl(p + Vector3.UP * 2.3, p - Vector3.UP * 1.0, 1 | 8 | 16)
		if h.is_empty() or absf(h.position.y - position.y) > 0.7:
			continue
		var m: Vector3 = h.position + Vector3.UP * 0.9
		var quer := Vector3(r.z, 0, -r.x) * 0.35
		if leute.strahl(m, m - r * 0.35, FEST).is_empty() and leute.strahl(m, m + r * 0.35, FEST).is_empty() and leute.strahl(m - quer, m + quer, FEST).is_empty() \
				and (not Plan.im_nassen(p.x, 0.0, p.z) or h.position.y > Plan.WASSER_Y + 0.15):
			_huerde_von = position
			_huerde_bis = h.position
			_huerde_t = 0.0
			bande.spruenge += 1
			_hieb = []
			_v = 0.0
			rotation.y = atan2(r.x, r.z)
			figur.einmal("schlag_tritt", 1.1)
			leute.ton("wusch", position, -12.0)
			return true
	return false


## Steht ein anderer fast auf meiner Stelle? Dann in die andere Richtung um mich herum (-1 / 1, 0 = gut so).
func _platz_machen(ich: Vector3) -> float:
	var meiner := atan2(position.x - ich.x, position.z - ich.z)
	for o in bande.leute:
		if o != self and o.was == "kampf" and o.position.distance_squared_to(position) < 0.72:
			var d := angle_difference(atan2(o.position.x - ich.x, o.position.z - ich.z), meiner)
			return signf(d) if d != 0.0 else 1.0
	return 0.0


## Der Schlag laeuft: ausholen sieht man vorher, wer weggeht, wird nicht getroffen.
func _schlage(dt: float, ich: Vector3, hoehe: float, l: float) -> void:
	if _ansage > 0.0:
		_ansage -= dt
		_schau(ich, dt)
		if _ansage <= 0.0:
			if not _spinne():
				figur.einmal(_hieb[0], _hieb[1])
			if l > float(_hieb[4]) - 0.25 and l < float(_hieb[4]) + 0.9 and absf(hoehe) < 1.0:
				_schiebe((ich - position).normalized() * minf(0.5, l - 0.95))       # geht mit in den Schlag
		return
	_hieb_los += dt
	if not _hieb_da:
		_schau(ich, dt)
		if _hieb_los >= float(_hieb[2]):
			_hieb_da = true
			if _hieb[0] == "packen":
				if l < 1.45 and absf(hoehe) < 1.0:
					bande.halte(self)
				else:
					leute.ton("wusch", mitte(), -13.0)
			elif _hieb[0] == "wurf":
				nimm("")
				bande.wirf(self)
			else:
				var vor := Vector3(sin(rotation.y), 0, cos(rotation.y))
				var w := ich - position
				w.y = 0.0
				if l < float(_hieb[4]) and absf(hoehe) < 1.5 and (l < 0.5 or vor.angle_to(w) < 0.9) and _kommt_durch(ich):
					bande.triff(_hieb[5], vor, _hieb[6], mitte())
				else:
					leute.ton("wusch", mitte(), -13.0)
	if _hieb_los >= float(_hieb[3]):
		var w_art: String = _hieb[0]
		_hieb = []
		if not w_art in ["wurf", "packen"] and _folge < (5 if waffe == "klingen" else 3) and l < 1.5 and absf(hoehe) < 1.0 and bande.darf_ran(self) and randf() < NOCHMAL.get(waffe, 0.0):
			_hol_aus(HIEBE[waffe].pick_random())
			return
		_pause = randf_range(0.35, 1.1) * (0.45 if metall else 1.0)
		nimm(waffe)


## Der erste Schlag einer Reihe ist angesagt, die naechsten kommen schnell hinterher.
func _hol_aus(h: Array) -> void:
	_folge += 1
	_hieb = h
	_hieb_los = 0.0
	_hieb_da = false
	_v = 0.0
	_ansage = AUSHOLEN if h[0] == "packen" or _folge == 1 and NOCHMAL.has(waffe) else 0.0
	if _spinne():
		metall.stich(_ansage + float(h[2]))
		figur._zusatz()
		figur.spiele("x/deckung")
	elif _ansage > 0.0:
		figur.einmal("greift" if h[0] == "packen" else "ausholen", 1.0)
	else:
		figur.einmal(h[0], h[1])


func _steh(ich: Vector3, dt: float) -> void:
	_v = 0.0
	_schau(ich, dt)
	figur._zusatz()
	figur.spiele("x/deckung")


func _heimweg(dt: float) -> void:
	_hieb = []
	_weg_t += dt
	var w := heim - position
	w.y = 0.0
	if w.length() < 0.35 or _weg_t > 7.0 and not (leute._sichtbar(position) and leute._einsehbar(position)) and not (leute._sichtbar(heim) and leute._einsehbar(heim)):
		_weg_t = 0.0
		position = heim
		rotation.y = heim_blick
		_ruhig()
		return
	_renn(heim, 1.6, dt)


## Ein Stueck zum Ziel laufen: um Hindernisse herum, Stufen hinauf und hinunter, nie durch Waende oder ins Wasser.
func _renn(ziel: Vector3, tempo: float, dt: float) -> void:
	tempo *= bande.stil("tempo", 1.0) * (1.15 if metall and metall.art in ["klingen", "sprung"] else 1.0) if bande.wuetend else 1.0
	_ziel_ort = ziel
	var w := ziel - position
	w.y = 0.0
	var l := w.length()
	if l < 0.05:
		return
	var r := w / l
	_fuehl -= tempo * dt
	if _fuehl <= 0.0:
		_fuehl = 0.3
		_um = _taste(r, r, clampf(l, 0.4, 1.1))
	if _um != Vector3.ZERO:
		r = _um
	# nicht ineinander stehen: fragt alle anderen, darum nur jedes dritte Mal
	_draengt_nr += 1
	if _draengt_nr % 3 == 0:
		_draengt = Vector3.ZERO
		for o in bande.leute:
			var a: Vector3 = position - o.position
			if absf(a.x) > 0.85 or absf(a.z) > 0.85 or o == self or not o.visible or o.was == "tot":
				continue
			a.y = 0.0
			var d := a.length()
			if d < 0.85 and d > 0.01:
				_draengt += a / d * (0.85 - d) * 2.0
	r += _draengt
	if r.length_squared() < 0.01:
		return
	r = r.normalized()
	_richt = _richt.lerp(r, minf(1.0, dt * 12.0))
	_richt.y = 0.0
	_richt = _richt.normalized() if _richt.length_squared() > 0.01 else r
	var bein := brueche.has("bein_l") or brueche.has("bein_r")
	if bein:
		tempo = minf(tempo, 1.3)
	var neu := position + _richt * tempo * dt
	var stufe := 1.6 if _spinne() else 0.55
	if _eben and position == _eben_ort and _richt.dot(_eben_r) > 0.97:
		# eben war der Weg frei und flach: dieser eine kleine Schritt braucht keine neuen Strahlen
		_eben = false
		position = Vector3(neu.x, move_toward(position.y, _eben_y, dt * 6.0), neu.z)
		_stockt = 0.0
		_lauf_bild(tempo, bein, dt)
		return
	_eben = false
	var h: Dictionary = leute.strahl(neu + Vector3.UP * (stufe + 0.4), neu - Vector3.UP * 1.7, 1 | 8 | 16)
	var geht: bool = not h.is_empty() and h.position.y - position.y < stufe and (h.position.y > Plan.WASSER_Y + 0.15 or not Plan.im_nassen(neu.x, 0.0, neu.z))
	if geht and _schiebe(_richt * tempo * dt):
		position.y = move_toward(position.y, h.position.y, dt * 6.0) if h.position.y < position.y else lerpf(position.y, h.position.y, minf(1.0, dt * 14.0))
		_stockt = 0.0
		if h.normal.y > 0.98 and absf(h.position.y - position.y) < 0.05:
			_eben = true
			_eben_ort = position
			_eben_r = _richt
			_eben_y = h.position.y
	else:
		_fuehl = 0.0
		_stockt += dt
		_richt = r
	_lauf_bild(tempo, bein, dt)


func _lauf_bild(tempo: float, bein: bool, dt: float) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(_richt.x, _richt.z), minf(1.0, dt * 10.0))
	_v = tempo
	if _spinne():
		figur._zusatz()
		figur.spiele("x/deckung" if bande.wuetend else "stehen")
	elif bein:
		figur.spiele("x/hinken_l" if brueche.has("bein_l") else "x/hinken", tempo / 0.75)
	else:
		figur.geh(tempo)
