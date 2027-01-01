extends "res://figuren/mensch.gd"
## Einer aus einer Schlaegerbande (kern/banden.gd). Steht ruhig mit seinen Leuten herum. Greife ich einen an,
## kommen alle: umkreisen mich, schlagen zu (Faust, Keule, Rohr, Messer) und werfen Flaschen, wenn sie nicht herankommen.
## Zusaetzlicher Zustand "kampf": kaempfen oder (Bande wieder ruhig) zurueck an den Platz.

const DICHT := 0.95
# Waffe -> [Bewegung, Tempo, Treffer nach s, Dauer, Reichweite, Schaden, Ton]
const HIEBE := {
	"": [["schlag1", 0.7, 0.24, 0.6, 1.3, 0.035, "faust_ich"], ["schlag2", 0.7, 0.27, 0.66, 1.35, 0.045, "faust_ich"], ["schlag3", 0.7, 0.34, 0.82, 1.3, 0.055, "faust_ich"]],
	"keule": [["hieb", 1.0, 0.46, 0.95, 1.65, 0.1, "keule"]],
	"rohr": [["hieb", 1.1, 0.42, 0.88, 1.6, 0.09, "rohr"]],
	"messer": [["stich", 1.0, 0.27, 0.6, 1.4, 0.08, "messer"]],
}
const WURF := [0.34, 0.75]      # los, Dauer

var waffe := ""
var heim := Vector3.ZERO
var heim_blick := 0.0
var heim_art := "stehen"
var los_in := 0.0               # so lange braucht er noch, bis er begreift
var _hieb: Array = []
var _hieb_los := 0.0
var _hieb_da := false
var _pause := 0.0
var _platz_w := 0.0              # wo im Kreis um mich
var _v := 0.0                    # laeuft gerade so schnell
var _stockt := 0.0
var _weg_t := 0.0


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


func wehrt_sich() -> bool:
	return was in ["kampf", "taumelt", "duckt", "steht_auf"] and leben > 0.0


func schritt(delta: float, nr: int) -> void:
	if los_in > 0.0:
		los_in -= delta
		if los_in <= 0.0 and bande.wuetend and was in ["platz", "staunt", "kampf"]:
			if randf() < 0.6:
				ruf("au", -5.0)
			_los()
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
	_pause = randf_range(0.1, 0.7)
	_platz_w = randf() * TAU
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
	bande.alarm(self)
	_hieb = []
	super(stoss, stark, wunde)


func umwerfen(wucht := 5.0) -> void:
	bande.alarm(self)
	super(wucht)


func gepackt() -> void:
	bande.alarm(self)
	_hieb = []
	super()


func druckwelle(ort: Vector3, kraft: float) -> void:
	bande.alarm(self)
	super(ort, kraft)


func platzen(stoss: Vector3, kraft: float) -> void:
	bande.alarm(self)
	super(stoss, kraft)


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
	var nah: bool = absf(hoehe) < 1.5
	if nah and bande.darf_ran(self):
		var h: Array = HIEBE[waffe].pick_random()
		if l < float(h[4]) - 0.1:
			var seite := _platz_machen(ich)
			if seite != 0.0 and _stockt < 0.5:
				# nicht ineinander stehen: seitlich um mich herum
				var a := atan2(position.x - ich.x, position.z - ich.z) + seite * 0.7
				_renn(ich + Vector3(sin(a), 0, cos(a)) * 1.15, 2.4, dt)
				return
			_steh(ich, dt)
			if _pause <= 0.0 and leute.strahl(mitte(), ich + Vector3.UP * 1.1, 1).is_empty():
				_hieb = h
				_hieb_los = 0.0
				_hieb_da = false
				_v = 0.0
				figur.einmal(h[0], h[1])
				if randf() < 0.3:
					ruf("au", -8.0)
		else:
			_renn(ich - (w / l) * DICHT * 0.9, 5.4 if l > 2.5 else 3.4, dt)
		return
	# kommt nicht heran (Wand, Dach, zu schnell) oder ist noch nicht dran
	if (not nah or l > 5.0) and l < 24.0 and _pause <= 0.0 and bande.darf_werfen() and leute.strahl(position + Vector3.UP * 1.7, ich + Vector3.UP * 1.1, 1).is_empty():
		_hieb = ["wurf", 1.0, WURF[0], WURF[1]]
		_hieb_los = 0.0
		_hieb_da = false
		_v = 0.0
		nimm("flasche")
		figur.einmal("wurf", 1.0)
		return
	_platz_w += dt * 0.25
	var ring := 3.1 if nah else 6.5
	var ziel := ich + Vector3(sin(_platz_w), 0, cos(_platz_w)) * ring
	if l > ring + 2.5:
		_renn(ich, 5.4, dt)
	elif Vector2(ziel.x - position.x, ziel.z - position.z).length() > 1.1:
		_renn(ziel, 2.6, dt)
		if _stockt > 0.7:
			_stockt = 0.0
			_platz_w = atan2(position.x - ich.x, position.z - ich.z)
	else:
		_steh(ich, dt)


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
	_hieb_los += dt
	if not _hieb_da:
		_schau(ich, dt)
		if _hieb_los >= float(_hieb[2]):
			_hieb_da = true
			if _hieb[0] == "wurf":
				nimm("")
				bande.wirf(self)
			else:
				var vor := Vector3(sin(rotation.y), 0, cos(rotation.y))
				var w := ich - position
				w.y = 0.0
				if l < float(_hieb[4]) and absf(hoehe) < 1.5 and (l < 0.5 or vor.angle_to(w) < 0.9):
					bande.triff(_hieb[5], vor, _hieb[6], mitte())
				else:
					leute.ton("wusch", mitte(), -13.0)
	if _hieb_los >= float(_hieb[3]):
		_hieb = []
		_pause = randf_range(0.5, 1.5)
		nimm(waffe)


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
	for o in bande.leute:
		if o != self and o.visible and o.was != "tot":
			var a: Vector3 = position - o.position
			a.y = 0.0
			var d := a.length()
			if d < 0.85 and d > 0.01:
				r += a / d * (0.85 - d) * 2.0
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
	var h: Dictionary = leute.strahl(neu + Vector3.UP * 0.95, neu - Vector3.UP * 1.7, 1 | 8 | 16)
	var geht: bool = not h.is_empty() and h.position.y - position.y < 0.55 and not Plan.im_nassen(neu.x, 0.0, neu.z)
	if geht and _schiebe(_richt * tempo * dt):
		position.y = move_toward(position.y, h.position.y, dt * 6.0) if h.position.y < position.y else lerpf(position.y, h.position.y, minf(1.0, dt * 14.0))
		_stockt = 0.0
	else:
		_fuehl = 0.0
		_stockt += dt
		_richt = r
	rotation.y = lerp_angle(rotation.y, atan2(_richt.x, _richt.z), minf(1.0, dt * 10.0))
	_v = tempo
	if bein:
		figur.spiele("x/hinken_l" if brueche.has("bein_l") else "x/hinken", tempo / 0.75)
	else:
		figur.geh(tempo)
