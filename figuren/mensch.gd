extends Node3D
## Ein Mensch in der Stadt: geht seine Wege, sitzt, redet, weicht aus, laesst sich packen, werfen, umhauen,
## steht wieder auf und laeuft weg. Gesteuert von figuren/menschen.gd. Ursprung = zwischen den Fuessen.

const Plan := preload("res://stadt/plan.gd")
const Figur := preload("res://figuren/figur.gd")
const Zubehoer := preload("res://figuren/zubehoer.gd")
const Schlaff := preload("res://figuren/schlaff.gd")
const Bruch := preload("res://figuren/bruch.gd")
const Fetzen := preload("res://kern/fetzen.gd")
const MITTE := 0.92              # Koerpermitte ueber den Fuessen
const SCHWERE := 20.0
const FEST := 1 | 8 | 16 | 64

var welt: Node3D
var leute: Node3D                # figuren/menschen.gd
var bande: Node3D                # nur Schlaeger: kern/banden.gd
var metall: Node3D               # nur Anfuehrer: figuren/metall.gd
var wege: Resource
var figur: Node3D
var was := "geht"                # geht, platz, staunt, duckt, taumelt, fliegt, liegt, steht_auf, flieht, gehalten, schwimmt, gestrandet, kriecht, tot, weg (zerplatzt)
var v := Vector3.ZERO            # im Flug
var drinnen := false             # in einem Haus, ohne Wegenetz
var _lage := ""                  # seine Haltung dort
var platz := -1                  # besetzter Platz im Wegenetz
var gehalten := false
var angst := 0.0                 # so lange rennt er noch weg
var weit := 0.0                  # Abstand zur Kamera
var opfer := false               # wird gerade von der Gang gequaelt (kern/banden.gd)
var versteckt := 0               # so lange schon hinter Haeusern
var _achse: Node3D               # dreht sich beim Fliegen um die Koerpermitte
var _t := 0.0
var _warte := 0.0
var _dt := 0.0
var _boden_nr := randi() % 4
var _von := -1
var _ziel := -1
var _ziel_ort := Vector3.ZERO
var _tempo := 1.4
var _gang := 1.4
var _richt := Vector3.FORWARD
var _quert := false              # geht gerade ueber die Strasse
var _auto_t := 0.0               # so lange steht schon ein Auto im Weg
var _zebra := Vector3.INF        # wartet, bis er dorthin ueber die Strasse darf
var _fuehl := 0.0                # Weg bis zum naechsten Vorfuehlen
var _um := Vector3.ZERO          # weicht gerade etwas Festem aus: in diese Richtung
var _um_seite := 1.0
var _auf := Vector3.INF          # von der Bank aufgestanden: erst hierhin, nach vorn weg
var _seit := 0.0                 # weicht gerade zur Seite aus
var _dreh := 0.0                 # Ueberschlag im Flug
var _bauch := false
var _treffer := 0
var _treffer_t := 0.0
var _fest_t := 0.0
var _knall_t := 0.0
var _neugier := 0.0
var _platz_t := 0.0
var stimme := {}                 # Sprecher und Tonhoehe (kern/klang.gd)
var _ruf_t := 0.0                # so lange ruft er noch
var _ruf_laut := ""
var _ruf_in := 0.0               # Ruf mit Verzug (Schreck)
var blut := 0.0                  # so schwer verletzt (0..1)
var _tropf := 0.0                # Weg bis zum naechsten Tropfen
var _schattig: Array = []          # MeshInstance3D fuer Schatten nah/fern
var _schatten := true
var torkelt := false             # betrunken: schwankt und geht Schlangenlinien
var _hand := ""                  # was er gerade in der Hand hat
var reich := false               # aus dem Reichenviertel: Schmuck, Sonnenbrille, Handtasche
# --- Verletzungen
var leben := 1.0                 # 0 = tot
var haerte := 1.0                # kleiner = Aufprall und Sturz tun weniger weh (Anfuehrer)
var wurf_weit := 0.95            # so nah an seiner Flugbahn reisst er andere um (figuren/wucht.gd)
var zaeh := 1.0                  # kleiner = haelt mehr Schlaege aus
var brueche := {}                # gebrochen: arm_l, arm_r, bein_l, bein_r
var ab := {}                     # abgerissen: kopf, unterarm_l/_r, unterbein_l/_r
static var _riss_bild := -1
var schlaff: RefCounted          # figuren/schlaff.gd, nur bei Toten
var _bruch: SkeletonModifier3D
var _sk: Skeleton3D
var _beschaedigt := false        # Figur muss vor dem naechsten Einsatz geflickt werden
var _verblutet := INF            # so lange lebt er noch
var _leiche := 0.0               # was der Tote schon abbekommen hat
var _lachen := 0
var _hieb_t := 0.0
var starr := 0.0                  # bleibt beim Treffer kurz stehen: das gibt Wucht
var _laut_in := 0.0              # bis zum naechsten Ruelpser, Schluck, Feuerzeug


func baue(s: Dictionary) -> void:
	figur = Figur.baue(s)
	stimme = welt.klang.neue_stimme(s.get("frau", false))
	figur.fuesse.free()          # Feinheiten nur fuer die eigene Figur
	_achse = Node3D.new()
	_achse.position.y = MITTE
	figur.position.y = -MITTE
	_achse.add_child(figur)
	add_child(_achse)
	for mi: MeshInstance3D in figur.find_children("*", "MeshInstance3D", true, false):
		mi.lod_bias = 0.35
		mi.visibility_range_end = 95.0
		if mi.name == "Eyes" or mi.name == "Brauen":
			mi.visibility_range_end = 12.0
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif mi.visible:
			_schattig.append(mi)
	figur._zusatz()
	figur.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_gang = randf_range(1.15, 1.65)


func mitte() -> Vector3:
	return global_position + Vector3.UP * (0.3 if unten() and not gehalten else 0.6 if tief() else MITTE)


## Liegt er am Boden (hingefallen oder dort eingeschlafen)?
func unten() -> bool:
	return was in ["liegt", "kriecht", "tot"] or was == "platz" and _ort_art() in ["liegen", "sonnen"]


## Hockt, kauert, liegt oder haengt vornueber: bekommt wenig mit
func tief() -> bool:
	return was == "platz" and _ort_art() in ["hocken", "kauern", "liegen", "gebeugt", "sonnen"]


func _ort_art() -> String:
	return wege.ARTEN[wege.platz_art[platz]] if platz >= 0 else _lage


## Flasche, Dose oder Zigarette in die Hand ("" = nichts)
func nimm(art: String) -> void:
	if art == _hand:
		return
	_weg_damit("Zub_Hand")
	_hand = art
	if art != "":
		Zubehoer.gib(figur, art, Color.html(["#b03028", "#d8d8d8", "#2a5a9a", "#c8a030"].pick_random()))


## Sonnenbrille und Kette (nur im Reichenviertel)
func schmuecke(ja: bool) -> void:
	if reich or ja:
		_weg_damit("Zub_Schmuck")
	reich = ja
	if ja:
		if randf() < 0.6:
			Zubehoer.schmuck(figur, "brille")
		if randf() < 0.5:
			Zubehoer.schmuck(figur, "kette")


func _weg_damit(name: String) -> void:
	for k in figur.find_children(name + "*", "BoneAttachment3D", true, false):
		k.get_parent().remove_child(k)
		k.queue_free()


func steht() -> bool:
	return was in ["geht", "platz", "staunt", "duckt", "taumelt", "flieht", "steht_auf", "gestrandet", "kampf"]


# ---------------------------------------------------------------- Hinstellen

## Neu in die Stadt gesetzt: auf einen Wegpunkt oder einen Platz (Bank, Stand, Hauswand).
func setze_punkt(i: int) -> void:
	_frisch()
	position = wege.orte[i]
	_von = -1
	_ziel = i
	_ziel_ort = position
	rotation.y = randf() * TAU
	_richt = Vector3(sin(rotation.y), 0, cos(rotation.y))
	_geh_los()


func setze_platz(i: int) -> void:
	_frisch()
	platz = i
	was = "platz"
	position = wege.platz_ort[i]
	rotation.y = wege.platz_blick[i]
	_platz_t = randf_range(25.0, 90.0)
	_haltung(wege.ARTEN[wege.platz_art[i]])


## In einem Haus (kern/haeuser.gd): irgendwo, ohne Wegenetz
func setze_lage(art: String, ort: Vector3, blick: float) -> void:
	_frisch()
	_lage = art
	drinnen = true
	was = "platz"
	_ziel = -1
	position = ort
	rotation.y = blick
	_haltung(art)
	_platz_t = INF


func _haltung(art: String) -> void:
	match art:
		"sitzen":
			# in der Haltung liegt die Huefte weit hinten: vorruecken, sonst steckt der Ruecken in der Lehne
			position += Vector3(sin(rotation.y), 0, cos(rotation.y)) * 0.23 + Vector3.UP * 0.015
			figur.spiele(["sitzen", "sitzen", "sitzen_reden"].pick_random())
			if reich:
				nimm("")
		"verkauf":
			figur.spiele(["reden", "arme_verschraenkt", "stehen"].pick_random())
			_platz_t = INF
		"kunde":
			figur.spiele(["reden", "stehen", "arme_verschraenkt"].pick_random())
		"hocken":
			var raucht := randf() < 0.45
			nimm("kippe" if raucht else ["", "flasche", "dose"].pick_random())
			figur.spiele("x/hocken_rauchen" if raucht else "x/hocken")
			_platz_t *= 3.0
		"kauern":
			nimm("flasche" if randf() < 0.4 else "")
			figur.spiele(["x/kauern", "x/kauern_weg"].pick_random(), randf_range(0.8, 1.1))
			_platz_t = INF
		"feuer":
			nimm("")
			figur.spiele("x/feuer", randf_range(0.85, 1.1))
			_platz_t *= 3.0
		"gebeugt":
			nimm("")
			figur.spiele("x/gebeugt", randf_range(0.7, 1.0))
			_platz_t = INF
		"trinken":
			nimm(["flasche", "flasche", "dose"].pick_random())
			figur.spiele("x/trinken", randf_range(0.85, 1.05))
			_platz_t *= 2.0
		"rauchen":
			nimm("kippe")
			figur.spiele("x/rauchen", randf_range(0.85, 1.05))
			_platz_t *= 2.0
		"liegen":
			nimm("")
			figur.spiele("x/liegen", randf_range(0.7, 1.0))
			_platz_t = INF
		"sekt":
			nimm("sekt")
			figur.spiele("x/sekt", randf_range(0.85, 1.1))
			_platz_t *= 2.0
		"handy":
			nimm("handy")
			figur.spiele("telefonieren", randf_range(0.9, 1.05))
		"sonnen":
			nimm("")
			figur.spiele("x/sonnen", randf_range(0.8, 1.0))
			_platz_t = INF
		"reden":
			nimm("")
			figur.spiele("reden", randf_range(0.9, 1.1))
		"stehen":
			nimm("")
			figur.spiele("stehen")
		"tanzen":
			nimm("")
			figur.spiele("x/tanzen", 1.0)
			_platz_t = INF
		_:
			figur.spiele(["telefonieren", "arme_verschraenkt", "stehen", "telefonieren"].pick_random())


## Zwei stehen beieinander und reden.
func setze_gespraech(ort: Vector3, blick: float, punkt: int) -> void:
	_frisch()
	was = "platz"
	position = ort
	rotation.y = blick
	_ziel = punkt
	_platz_t = randf_range(20.0, 60.0)
	figur.spiele("reden", randf_range(0.9, 1.1))


func _frisch() -> void:
	verlasse_platz()
	drinnen = false
	_auf = Vector3.INF
	_um = Vector3.ZERO
	versteckt = 0
	gehalten = false
	angst = 0.0
	v = Vector3.ZERO
	_treffer = 0
	starr = 0.0
	_blute(-1.0)
	_seit = 0.0
	_warte = 0.0
	_zebra = Vector3.INF
	_achse.rotation = Vector3.ZERO
	figur.rotation = Vector3.ZERO
	_laut_in = randf_range(3.0, 25.0)
	visible = true
	leben = 1.0
	_verblutet = INF
	_leiche = 0.0
	_lachen = 0
	if _beschaedigt:
		_flicke()


func verlasse_platz() -> void:
	_lage = ""
	if platz >= 0:
		leute.besetzt.erase(platz)
		_ziel = wege.platz_punkt[platz]
		_auf = position + Vector3(sin(rotation.y), 0, cos(rotation.y)) * 0.9 if wege.platz_art[platz] == 0 else Vector3.INF
		platz = -1


## Wieder ein heiler Mensch (jemand Neues mit derselben Figur).
func _flicke() -> void:
	_beschaedigt = false
	brueche.clear()
	ab.clear()
	schlaff = null
	if _bruch:
		_bruch.active = false
		_bruch.haelt = true
	skelett().reset_bone_poses()
	_weg_damit("Zub_Stumpf")
	figur.koerper.set_shader_parameter("russ", 0.0)
	figur.jetzt = ""


func skelett() -> Skeleton3D:
	if _sk == null:
		_sk = figur.find_children("*", "Skeleton3D", true, false)[0]
	return _sk


## Wer sass, geht zuerst nach vorn von der Bank weg, nicht durch die Lehne.
func _steh_auf() -> void:
	if _auf.is_finite():
		if position.distance_to(_auf) < 1.1 and leute.strahl(position + Vector3.UP * 0.45, _auf + Vector3.UP * 0.45, FEST).is_empty():
			_ziel_ort = _auf
		else:
			_auf = Vector3.INF


func _geh_los() -> void:
	was = "geht"
	_tempo = _gang
	_gangart()
	if _ziel < 0:
		_heim()
	else:
		_ziel_ort = _neben(_ziel)
	_steh_auf()


## Gehen oder rennen; mit gebrochenem Bein nur humpeln.
func _gangart() -> void:
	_tempo *= 0.55 + 0.45 * leben
	var links := brueche.has("bein_l")
	if links or brueche.has("bein_r"):
		_tempo = minf(_tempo, 1.35 if angst > 0.0 else 0.7)
		figur._zusatz()
		figur.spiele("x/hinken_l" if links else "x/hinken", _tempo / 0.75)
	else:
		figur.geh(_tempo)
	if _bruch:
		_bruch.aufrecht = true


## Schreien ("schrei") oder kurz aufstoehnen ("au"), mit der eigenen Stimme. Ein Schrei geht vor.
func ruf(art: String, laut: float) -> void:
	if _ruf_t > 0.0 and (art == "au" or _ruf_laut == "schrei"):
		return
	var lang: float = welt.klang.rufe(stimme, art, mitte(), laut)
	if lang > 0.0:
		_ruf_t = lang + 0.15
		_ruf_laut = art


# ---------------------------------------------------------------- Je Bild

func schritt(delta: float, nr: int) -> void:
	_t += delta
	_treffer_t -= delta
	_knall_t -= delta
	_neugier -= delta
	_ruf_t -= delta
	if _ruf_in > 0.0:
		_ruf_in -= delta
		if _ruf_in <= 0.0:
			if gehalten:             # haengt am Arm und schimpft
				ruf("au" if randf() < 0.65 else "schrei", -10.0)
				_ruf_in = randf_range(1.8, 4.0)
			elif steht():
				ruf("schrei" if randf() < 0.5 else "au", -13.0)
	_hieb_t -= delta
	if was == "weg":
		return
	if starr > 0.0 and was != "tot":
		starr -= delta
		return
	# weit weg: seltener rechnen
	_dt += delta
	var takt := 1
	if was == "tot":
		# mehrere frische Tote teilen sich die Bilder (jeder kostet so viel wie zwanzig Gehende)
		if not gehalten and (leute.wache > 1 or weit > 25.0):
			takt = 3 if leute.wache > 5 else 2
	elif was != "fliegt" and not gehalten:
		var nah := 9.0 if leute.sparen else 20.0
		takt = 1 if weit < nah else 2 if weit < 38.0 else 4 if weit < 60.0 else 6
		if takt < (2 if was == "kampf" else 4) and weit > 4.0 and not welt.kamera.is_position_in_frustum(position + Vector3.UP):
			takt = 2 if was == "kampf" else 4                # sieht gerade keiner
		elif takt == 1 and was == "kampf" and weit > 5.5 and not bande.darf_ran(self) and bande.aktive() > 7:
			takt = 2                # im Gedraenge: wer hinten wartet
	if nr % takt != 0:
		return
	var dt := _dt
	_dt = 0.0
	if torkelt:
		_achse.rotation.z = lerpf(_achse.rotation.z, sin(_t * 1.9) * 0.1 if was == "geht" and _warte <= 0.0 else 0.0, minf(1.0, dt * 5.0))
	if _hand != "" and was == "platz" and weit < 26.0:
		_laut_in -= dt
		if _laut_in < 0.0:
			_laut_in = randf_range(14.0, 45.0)
			leute.ton("feuerzeug" if _hand == "kippe" else ["schluck", "ruelps"].pick_random(), mitte(), -13.0)
	match was:
		"geht", "flieht":
			_gehe(dt)
		"platz":
			_platz_t -= dt
			if _platz_t < 0.0:
				verlasse_platz()
				_geh_los()
		"staunt":
			_schau(welt.spieler.global_position, dt)
			if _t > _warte:
				_warte = 0.0
				_weiter()
		"duckt":
			if _t > 0.75:
				_weiter()
		"taumelt":
			_schiebe(v * dt)
			v = v.lerp(Vector3.ZERO, minf(1.0, dt * 7.0))
			if _t > 0.6:
				_weiter()
		"fliegt":
			_fliege(dt)
		"kriecht":
			_kriech(dt)
		"tot":
			_tot(dt)
			return
		"liegt":
			if _t > _warte and _schwer():
				_kriech_los()
			elif _t > _warte:
				was = "steht_auf"
				_t = 0.0
				figur.einmal("aufstehen_bauch" if _bauch else "aufstehen_ruecken", 1.25)
		"steht_auf":
			if _t > 1.75:
				_warte = 0.0
				_weiter()
		"schwimmt":
			_schwimme(dt)
		"gestrandet":
			_schau(welt.spieler.global_position, dt)
		"kampf":
			_kampf(dt)
	if was in ["tot", "weg"]:
		return
	if leben <= 0.0 and not was in ["fliegt", "gehalten", "schwimmt"]:
		sterben(Vector3.ZERO)
		return
	if _verblutet < INF and was != "gehalten":
		_verblutet -= dt
		if _verblutet <= 0.0:
			sterben(Vector3.ZERO)
			return
	figur.weiter(dt)
	var nah := weit < 30.0
	if nah != _schatten:
		_schatten = nah
		for mi in _schattig:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if nah else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Nur figuren/schlaeger.gd
func _kampf(_dt: float) -> void:
	pass


## Nach einer Stoerung: wegrennen, weitergehen, oder (kein Weg in der Naehe) stehen bleiben.
func _weiter() -> void:
	if _schwer():
		_kriech_los()
		return
	if platz >= 0 and angst <= 0.0:
		setze_platz(platz)
		return
	if _lage != "" and angst <= 0.0:
		was = "platz"
		_haltung(_lage)
		return
	verlasse_platz()
	if not _heim():
		was = "gestrandet"
		if drinnen and angst > 0.0:
			figur.spiele("x/kauern", 1.2)       # kein Weg hinaus: macht sich klein
			return
		figur.spiele(["arme_verschraenkt", "telefonieren", "x/filmen"].pick_random())
		return
	if angst > 0.0:
		was = "flieht"
		_tempo = randf_range(4.6, 5.8)
	else:
		was = "geht"
		_tempo = _gang
	_gangart()
	_steh_auf()


## Den naechsten erreichbaren Wegpunkt suchen.
func _heim() -> bool:
	for k: int in wege.nah(position, 16.0, 6):
		var o: Vector3 = wege.orte[k]
		if leute.strahl(position + Vector3.UP * 0.7, o + Vector3.UP * 0.7, 1 | 8).is_empty():
			_von = -1
			_ziel = k
			_ziel_ort = _neben(k)
			return true
	_ziel = -1
	return false


## Nicht alle laufen genau ueber denselben Punkt.
func _neben(k: int) -> Vector3:
	var r: float = wege.raum[k] * 0.55
	var hoch := Vector3.UP * 0.45
	for versuch in 2:
		var o: Vector3 = wege.orte[k] + Vector3(randf_range(-r, r), 0, randf_range(-r, r))
		# steht eine Bank oder ein Baum dazwischen? Beide Schultern muessen vorbei
		var quer := (o - position).cross(Vector3.UP).normalized() * 0.28
		if leute.strahl(position + hoch + quer, o + hoch + quer, FEST).is_empty() and leute.strahl(position + hoch - quer, o + hoch - quer, FEST).is_empty():
			return o
	return wege.orte[k]


func _gehe(dt: float) -> void:
	if _warte > 0.0:
		_warte -= dt
		if _warte <= 0.0 and _zebra.is_finite() and was == "geht":
			_schau(_zebra, 1.0)
			if not welt.verkehr.darf_queren(wege.orte[_von], _zebra):
				_warte = 0.4
				return
		if _warte <= 0.0:
			_zebra = Vector3.INF
			_gangart()
		return
	if was == "flieht":
		angst -= dt
		if angst <= 0.0:
			_geh_los()
	var w := _ziel_ort - position
	var hoehe := w.y
	w.y = 0.0
	var l := w.length()
	var weg := _tempo * dt
	if _auf.is_finite() and l < 0.2 + weg:
		_auf = Vector3.INF
		_ziel_ort = _neben(_ziel) if _ziel >= 0 else position
		return
	if not _auf.is_finite() and l < (0.45 if _um == Vector3.ZERO else 1.2) + weg:
		_um = Vector3.ZERO
		_naechster()
		return
	var r := w / l
	if _seit != 0.0:
		r = (r + Vector3(-r.z, 0, r.x) * 0.75 * signf(_seit)).normalized()
		_seit = move_toward(_seit, 0.0, dt)
	if torkelt and was == "geht" and not _quert and l > 1.5:
		r = r.rotated(Vector3.UP, sin(_t * 1.1) * 0.38)
	# ein Auto steht im Weg: kurz warten, dann umkehren
	if _quert and was == "geht" and welt.verkehr.versperrt(position, r):
		_auto_t += dt
		if _auto_t > 1.5 and _von >= 0:
			_auto_t = -4.0
			var z := _von
			_von = _ziel
			_ziel = z
			_ziel_ort = wege.orte[z]
		if _auto_t >= 0.0:
			return
	else:
		_auto_t = move_toward(_auto_t, 0.0, dt)
	# vorfuehlen: Baenke, Baeume, Tonnen, Zaeune, Waende
	if (not _quert or l < 1.8 or _von >= 0 and position.distance_to(wege.orte[_von]) < 1.8) and not _auf.is_finite() and weit < 70.0:
		_fuehl -= weg
		if _fuehl <= 0.0:
			_fuehl = 0.16 if weit < 30.0 else 0.3
			_um = _taste(r, w / l, minf(l, 0.75 if was == "geht" else 1.2))
		if _um != Vector3.ZERO:
			r = _um
			_seit = 0.0
			_richt = _richt.lerp(r, minf(1.0, dt * 6.0))
	# Bogen statt Ecke
	_richt = _richt.lerp(r, minf(1.0, dt * (7.0 if was == "geht" else 11.0)))
	_richt.y = 0.0
	if _richt.length_squared() < 0.01:
		_richt = r
	_richt = _richt.normalized()
	if _richt.dot(r) < 0.3:          # umdrehen: auf der Stelle, nicht im grossen Kreis
		weg *= 0.25
	position += _richt * weg
	if blut > 0.3 and was == "flieht" and weit < 40.0:
		_tropf -= weg
		if _tropf < 0.0:             # hinterlaesst eine Spur
			_tropf = randf_range(0.7, 2.2) / blut
			welt.blut.fleck(position, Vector3.UP, randf_range(0.07, 0.16), "tropfen")
	position.y += clampf(hoehe * weg / maxf(l, 0.3), -0.3, 0.3)
	_boden_nr += 1
	if _boden_nr % 4 == 0 and absf(position.z) > Plan.HUEGEL_Z and absf(position.y - Plan.hoehe(position.x, position.z)) < 0.7:
		position.y = maxf(position.y, Plan.hoehe(position.x, position.z))      # nicht durch die Kante der Boeschung
	rotation.y = lerp_angle(rotation.y, atan2(_richt.x, _richt.z), minf(1.0, dt * 10.0))
	# an einer Ecke haengen geblieben? Nach langer Zeit neu suchen
	_fest_t += dt
	if _fest_t > (14.0 if _um == Vector3.ZERO else 5.0):
		_fest_t = 0.0
		if not _heim():
			_weiter()


## Ist der Weg in Richtung r frei? Null = ja, sonst die beste Richtung um das Hindernis herum.
func _taste(r: Vector3, zum_ziel: Vector3, lang: float) -> Vector3:
	if _frei(r, lang) and (_richt.dot(r) < 0.3 or _frei(_richt, lang * 0.6)):
		return Vector3.ZERO
	if _um == Vector3.ZERO:
		_um_seite = 1.0 if randf() < 0.5 else -1.0
	for grad: float in [0.0, 28.0, 55.0, 85.0, 115.0]:
		for seite: float in [_um_seite, -_um_seite]:
			var q := zum_ziel.rotated(Vector3.UP, deg_to_rad(grad) * seite)
			if _frei(q, lang):
				_um_seite = seite
				return q
	return -zum_ziel


## Beide Schultern kommen vorbei?
func _frei(r: Vector3, lang: float) -> bool:
	var quer := Vector3(-r.z, 0, r.x) * 0.2
	var o := position + Vector3.UP * 0.36
	var w := _ziel_ort - position
	# auf Treppen und Rampen mit der Steigung
	var hin := r * lang + Vector3.UP * lang * clampf(w.y / maxf(Vector2(w.x, w.z).length(), 0.5), -0.8, 0.8)
	return leute.strahl(o + quer, o + quer + hin, FEST).is_empty() and leute.strahl(o - quer, o - quer + hin, FEST).is_empty()


## Wohin er gerade laeuft (m/s), fuer die Autos.
func laufweg() -> Vector3:
	return _richt * _tempo if _warte <= 0.0 and was in ["geht", "flieht"] else Vector3.ZERO


func _naechster() -> void:
	_fest_t = 0.0
	var i := _ziel
	var a: int = wege.ab[i]
	var b: int = wege.ab[i + 1]
	var ich: Vector3 = welt.spieler.position
	var fort := position - ich
	fort.y = 0.0
	fort = fort.normalized()
	var summe := 0.0
	var werte := []
	for k in range(a, b):
		var n: int = wege.nach[k]
		var r: Vector3 = wege.orte[n] - wege.orte[i]
		r.y = 0.0
		r = r.normalized()
		# gern geradeaus weiter; wer flieht, von mir weg
		var g := exp(r.dot(_richt) * 2.6)
		if was == "flieht":
			g = exp(r.dot(fort) * 4.0)
		if n == _von:
			g *= 0.03
		summe += g
		werte.append(g)
	if werte.is_empty():
		return
	var x := randf() * summe
	var k := a
	while k < b - 1 and x > werte[k - a]:
		x -= werte[k - a]
		k += 1
	var zebra: bool = wege.zebra[k] == 1
	_quert = zebra
	_von = i
	_ziel = wege.nach[k]
	_ziel_ort = _neben(_ziel) if not zebra else wege.orte[_ziel] + (position - wege.orte[i]).limit_length(0.8)
	# vor dem Zebrastreifen kurz stehen bleiben und schauen
	if zebra and was == "geht" and not welt.verkehr.darf_queren(wege.orte[i], wege.orte[_ziel]):
		_zebra = wege.orte[_ziel]
		_warte = 0.5
		figur.spiele("stehen")
	elif was == "geht" and randf() < 0.012:
		_warte = randf_range(3.0, 7.0)
		figur.spiele(["telefonieren", "stehen"].pick_random())


func _schau(p: Vector3, dt: float) -> void:
	var w := p - position
	rotation.y = lerp_angle(rotation.y, atan2(w.x, w.z), minf(1.0, dt * 7.0))


## Ein Stueck verschieben, aber nicht in Waende. Zurueck: ging es?
func _schiebe(w: Vector3) -> bool:
	w.y = 0.0
	if w.length_squared() < 1e-8:
		return true
	var o := position + Vector3.UP * 0.45
	if not leute.strahl(o, o + w + w.normalized() * 0.3, FEST).is_empty():
		return false
	position += w
	return true


# ---------------------------------------------------------------- Was man mit ihm machen kann

## Weiche mir aus (ich gehe zu Fuss an ihm vorbei). Zurueck: konnte er weg?
func draengen(w: Vector3) -> bool:
	return _schiebe(w)


func ausweichen(seite: float) -> void:
	if was == "geht" and _seit == 0.0 and _warte <= 0.0:
		_seit = seite * 0.55


func staunen(lang: float) -> void:
	if opfer:
		return
	if was in ["geht", "platz"] and _neugier <= 0.0:
		if _ort_art() == "sitzen" or tief():
			return               # wer sitzt, bleibt sitzen
		was = "staunt"
		_t = 0.0
		_warte = lang
		_neugier = 25.0
		figur.spiele(["x/filmen", "stehen", "stehen", "arme_verschraenkt"].pick_random())


func erschrick(lang: float, verzug := 0.0) -> void:
	if opfer:
		return                   # kann nicht weg
	if tief() and not _ort_art() in ["hocken", "sonnen"] and randf() < 0.45:
		return                   # weggetreten: merkt es nicht
	if unten() and was == "platz":
		verlasse_platz()         # erst aufstehen, dann rennen
		was = "liegt"
		_bauch = false
		_t = 0.0
		_warte = verzug
		angst = lang
		return
	if was in ["geht", "platz", "staunt", "gestrandet"]:
		if angst <= 0.0 and randf() < 0.35:      # nicht alle schreien, und nicht gleichzeitig
			_ruf_in = verzug + randf_range(0.05, 0.6)
		angst = lang
		if verzug > 0.0:
			was = "staunt"
			_t = 0.0
			_warte = verzug
			figur.spiele("stehen")
		else:
			_weiter()
	elif steht():
		angst = maxf(angst, lang)


func ducken() -> void:
	if was in ["geht", "platz", "staunt", "flieht", "gestrandet"] and not (_ort_art() == "sitzen" or tief()):
		was = "duckt"
		_t = 0.0
		angst = maxf(angst, 4.0)
		figur.spiele("x/ducken")


## Ein Schlag oder Stoss: stolpern, beim dritten Mal (oder wenn es stark ist) umfallen.
## wunde 0..1: so stark blutet es.
func schlag(stoss: Vector3, stark := false, wunde := 0.0) -> void:
	if was in ["gehalten", "weg"]:
		return
	if was == "tot":
		_leiche_trifft(stoss, wunde)
		return
	if wunde > 0.0:
		_blute(wunde)
		leben -= (wunde * wunde * 0.33 + wunde * 0.09) * zaeh
		if wunde >= 0.5 and randf() < wunde * 0.5:
			brich(["arm_l", "arm_r", "arm_l", "arm_r", "bein_l", "bein_r"].pick_random())
		var kopf := Vector3.UP * (0.25 if unten() else 0.8 if tief() else 1.5 if wunde < 0.65 else 1.15)
		welt.blut.treffer(global_position + kopf, stoss, wunde)
	if leben <= 0.0:
		if wunde >= 0.75 and randf() < 0.4:
			reiss_ab(["kopf", "unterarm_l", "unterarm_r", "unterbein_l", "unterbein_r"].pick_random(), stoss)
		sterben(stoss)
		return
	angst = maxf(angst, randf_range(9.0, 15.0))
	verlasse_platz()
	_treffer = _treffer + 1 if _treffer_t > 0.0 else 1
	_treffer_t = 3.0
	if stark or _treffer >= 3 or not steht() or was == "steht_auf":
		_treffer = 0
		werfen(stoss)
		return
	was = "taumelt"
	_t = 0.0
	ruf("au", -8.0)
	v = stoss * 0.55
	rotation.y = atan2(-stoss.x, -stoss.z)
	figur.einmal("getroffen" if wunde < 0.35 or not bande and wunde < 0.45 else ["getroffen", "getroffen_2", "getroffen_3"].pick_random(), 0.8)


## Verletzt: Flecken auf Haut und Kleidung. Unter 0 = wieder sauber.
func _blute(w: float) -> void:
	var neu := clampf(blut + w * 0.6, 0.0, 1.0) if w >= 0.0 else 0.0
	if neu != blut:
		blut = neu
		figur.koerper.set_shader_parameter("blut", blut)


## Zu Boden (jemand springt auf ihn, wucht = Tempo in m/s).
func umwerfen(wucht := 5.0) -> void:
	if was in ["gehalten", "fliegt", "schwimmt", "tot", "weg"]:
		return
	if wucht > 21.0:
		platzen(Vector3.DOWN * 3.0, 0.7)
		return
	leben -= clampf((wucht - 4.0) / 16.0, 0.05, 1.0) * 0.9 * haerte
	if wucht > 9.0:
		brich(["arm_l", "arm_r", "bein_l", "bein_r"].pick_random())
	if leben <= 0.0:
		sterben(Vector3.DOWN * 4.0)
		return
	verlasse_platz()
	angst = randf_range(9.0, 15.0)
	ruf("au", -6.0)
	_blute(0.4)
	welt.blut.treffer(global_position + Vector3.UP * 0.5, Vector3.ZERO, 0.4)
	_achse.rotation.x = 0.1 if randf() < 0.5 else -0.1
	_lege(position)


func gepackt() -> void:
	verlasse_platz()
	if was == "tot":
		gehalten = true
		position = schlaff.p[1] - Vector3.UP * MITTE
		schlaff.wach = true
		welt.klang.kurz("fetzen", -14.0, 0.8)
		return
	was = "gehalten"
	gehalten = true
	if _bruch:
		_bruch.aufrecht = false
	ruf("schrei", -7.0)
	_ruf_in = randf_range(2.0, 3.5)
	angst = 14.0
	_achse.rotation = Vector3.ZERO
	figur.spiele("x/zappelt", 0.35 + 0.8 * leben)


## Fliegt los (geworfen oder weggeschlagen).
func werfen(mit: Vector3) -> void:
	verlasse_platz()
	gehalten = false
	if was == "tot":
		schlaff.halter = Vector3.INF
		for i in schlaff.v.size():
			schlaff.v[i] = Vector3.ZERO
		schlaff.stoss(mit)
		_lachen = mini(_lachen, 1)
		return
	if was == "weg":
		return
	if _bruch:
		_bruch.aufrecht = false
	_ruf_in = 0.0
	was = "fliegt"
	_t = 0.0
	v = mit
	var tempo := mit.length()
	if tempo > 6.0:
		ruf("schrei", -5.0)
	if tempo > 2.0:
		rotation.y = atan2(mit.x, mit.z) + (0.0 if randf() < 0.5 else PI)
	_dreh = randf_range(3.0, 7.0) * clampf((tempo - 7.0) / 10.0, 0.0, 1.0) * (1.0 if randf() < 0.5 else -1.0)
	figur.spiele("x/zappelt", 1.6)


func geworfen(mit: Vector3) -> void:
	werfen(mit)


# ---------------------------------------------------------------- Fliegen, Landen, Wasser

func _fliege(dt: float) -> void:
	v.y = maxf(v.y - SCHWERE * dt, -42.0)
	var tempo := v.length()
	var c := position + Vector3.UP * MITTE
	var q := c + v * dt
	# aufrecht sind die Beine unten, beim Ueberschlag zaehlt nur die Mitte
	var pitch := wrapf(_achse.rotation.x, -PI, PI)
	var halb := lerpf(0.28, MITTE, absf(cos(pitch))) if absf(pitch) < 0.7 and absf(_dreh) < 0.5 else 0.3
	var h: Dictionary = leute.strahl(c, q + v.normalized() * 0.3, FEST)
	if h.is_empty() and v.y <= 0.0:
		h = leute.strahl(q + Vector3.UP * 0.2, q - Vector3.UP * halb, FEST)
	if not h.is_empty():
		if h.normal.y > 0.2 and h.normal.y <= 0.6:
			tempo = absf(v.dot(h.normal))       # am Hang entlang rutschen ist kein Aufprall
		_knall(tempo)
		if tempo > 9.0:
			var s := clampf((tempo - 6.0) / 22.0, 0.15, 1.0)
			_blute(s)
			leben -= pow(s, 1.5) * 0.75 * haerte
			if tempo > 35.0 or leben < -0.3 and tempo > 22.0:
				position = h.position + h.normal * 0.3 - Vector3.UP * MITTE
				welt.schaden.wurf(h.position, h.normal, s)
				platzen(v.bounce(h.normal) * 0.25, clampf(tempo / 45.0, 0.4, 1.0))
				return
			if randf() < s * 1.25:
				# mit den Beinen voran auf den Boden, sonst eher die Arme
				var beine: bool = h.normal.y > 0.6 and absf(pitch) < 1.2
				brich((["bein_l", "bein_r"] if beine or randf() < 0.3 else ["arm_l", "arm_r"]).pick_random())
				if s > 0.7:
					brich(["bein_l", "bein_r", "arm_l", "arm_r"].pick_random())
			if not h.collider.is_in_group("auto"):
				welt.blut.aufprall(h.position, h.normal, s)
				welt.schaden.wurf(h.position, h.normal, s)
		if leben <= 0.0:
			sterben(v.bounce(h.normal) * 0.3)
			return
		if h.collider.is_in_group("auto"):
			# auf Autos bleibt niemand liegen: seitlich herunter
			if tempo > 9.0:
				welt.wracks.getroffen(h.collider, h.position, -h.normal, clampf(tempo / 60.0, 0.0, 0.4))
			var weg: Vector3 = position - h.collider.position
			weg.y = 0.0
			q = h.position + h.normal * 0.34
			v = weg.normalized() * 4.0 + Vector3.UP * 3.0
		elif h.normal.y > 0.6:
			var ort: Vector3 = h.position
			if tempo < 7.5 and absf(pitch) < 0.5 and absf(_dreh) < 0.5:
				position = ort            # sanft: landet auf den Fuessen
				_achse.rotation.x = 0.0
				v = Vector3.ZERO
				_t = 0.0
				if tempo > 4.0:
					was = "taumelt"
					figur.einmal("stolpern", 2.2)
				else:
					_weiter()
				return
			if tempo < 5.0 or _t > 6.0:
				_lege(ort)
				return
			q = ort + h.normal * 0.32
			v = Vector3(v.x * 0.55, absf(v.y) * 0.28, v.z * 0.55)
			_dreh = clampf(v.length() * 0.9, 1.0, 7.0) * (signf(_dreh) if _dreh != 0.0 else 1.0)
		elif h.normal.y > 0.2:
			# steiler Hang: herunterrollen. Nicht abprallen wie an der Wand, sonst haengt er zappelnd in der Luft.
			q = h.position + h.normal * 0.26
			v = v.slide(h.normal) * (1.0 - minf(0.5, 0.8 * dt))
			_dreh = clampf(v.length() * 1.1, 1.5, 7.0) * (signf(_dreh) if _dreh != 0.0 else 1.0)
			if _t > 8.0:
				_lege(h.position)          # kommt nirgends unten an
				return
		else:
			q = h.position + h.normal * 0.34
			v = v.bounce(h.normal) * 0.3
			_dreh += randf_range(-2.0, 2.0)
	if c.y >= Plan.WASSER_Y and q.y < Plan.WASSER_Y + 0.4 and welt.wasser.im_wasser(Vector3(q.x, Plan.WASSER_Y - 0.1, q.z)):
		welt.wasser.platsch(q, tempo)
		was = "schwimmt"
		_t = 0.0
		v = Vector3.ZERO
		position = Vector3(q.x, Plan.WASSER_Y - 1.35, q.z)
		_achse.rotation.x = 0.0
		figur.spiele("x/zappelt", 0.9)
		return
	if tempo > 7.0:
		leute.treffe(self, q, wurf_weit, v)
	var tief: float = Plan.boden(q.x, q.z, q.y) + 0.3
	if q.y < tief and leute.strahl(q + Vector3.UP * 0.1, q - Vector3.UP * 12.0, 1).is_empty():       # wie in schlaff.gd
		q.y = tief
	position = q - Vector3.UP * MITTE
	_achse.rotation.x += _dreh * dt
	if _t > 12.0:
		_lege(q - Vector3.UP * 0.3)


## Nicht mit Kopf, Armen oder Beinen in einer Wand liegen
func _platz_zum_liegen(ort: Vector3) -> Vector3:
	var lang := Vector3(sin(rotation.y), 0, cos(rotation.y))
	var quer := Vector3(lang.z, 0, -lang.x)
	for s: Vector3 in [lang * 1.15, lang * -1.1, quer * 0.75, quer * -0.75]:
		var w: Dictionary = leute.strahl(ort + Vector3.UP * 0.35, ort + Vector3.UP * 0.35 + s, 1)
		if not w.is_empty():
			ort -= s.normalized() * (s.length() - Vector2(w.position.x - ort.x, w.position.z - ort.z).length())
	return ort


## Hinfallen: die letzte Drehung geht in die liegende Haltung ueber.
func _lege(ort: Vector3) -> void:
	var h: Dictionary = leute.strahl(ort + Vector3.UP * 0.5, ort - Vector3.UP * 1.5, 1 | 8 | 16)
	if not h.is_empty():
		ort = h.position
	ort = _platz_zum_liegen(ort)
	was = "liegt"
	wurf_weit = 0.95
	_t = 0.0
	_bauch = wrapf(_achse.rotation.x, -PI, PI) > 0.0 or _schwer()
	_warte = randf_range(1.4, 3.0) + (1.0 - leben) * 5.0      # wer viel abbekommt, bleibt laenger liegen
	if _bruch:
		_bruch.aufrecht = false
	if blut > 0.25 and not h.is_empty() and (h.collider as CollisionObject3D).collision_layer & 1 and weit < 60.0:
		welt.blut.fleck(ort + Vector3(sin(rotation.y), 0, cos(rotation.y)) * (0.6 if _bauch else -0.6), h.normal, 0.5 + blut * 0.9, "lache", 2.0 + blut * 3.0)
	v = Vector3.ZERO
	var pitch := wrapf(_achse.rotation.x, -PI, PI)
	_achse.rotation.x = pitch
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "position", ort, 0.2)
	tw.tween_property(_achse, "rotation:x", 0.0, 0.2)
	figur.jetzt = "x/umfallen_vor" if _bauch else "x/umfallen"
	figur.anim.play(figur.jetzt, 0.2)
	figur.anim.speed_scale = 1.0
	figur.anim.seek(0.4)


func _schwimme(dt: float) -> void:
	position.y = Plan.WASSER_Y - 1.35 + sin(_t * 3.0) * 0.08
	if _ziel < 0 or _t < 0.05:
		# zum naechsten Ufer
		var best := 1e9
		for i in range(-1, 2):
			for j in range(-1, 2):
				for k: int in wege.punkte_in(wege.zelle(position) + Vector2i(i, j)):
					var d := Vector2(wege.orte[k].x - position.x, wege.orte[k].z - position.z).length()
					if d < best:
						best = d
						_ziel = k
		if _ziel < 0:
			return
	var w: Vector3 = wege.orte[_ziel] - position
	w.y = 0.0
	if w.length() > 1.2:
		position += w.normalized() * dt * 2.2
		_schau(wege.orte[_ziel], dt)
	else:
		# heraus aus dem Wasser
		_t = 0.0
		position = wege.orte[_ziel]
		_ziel_ort = position
		angst = 8.0
		_weiter()


func _knall(tempo: float) -> void:
	if tempo < 4.0 or _knall_t > 0.0:
		return
	_knall_t = 0.15
	leute.ton("koerper", mitte(), clampf(-20.0 + tempo * 0.9, -18.0, -3.0))
	if tempo > 8.0 and _t > 0.6:
		ruf("au", -8.0)


# ---------------------------------------------------------------- Verletzt, tot, zerplatzt

## Kann nicht mehr aufstehen?
func _schwer() -> bool:
	return leben < 0.22 or brueche.has("bein_l") and brueche.has("bein_r") or ab.has("unterbein_l") or ab.has("unterbein_r")


## Ein Knochen bricht.
func brich(was_: String) -> void:
	if brueche.has(was_) or was in ["tot", "weg"]:
		return
	brueche[was_] = true
	_beschaedigt = true
	if _bruch == null:
		_bruch = Bruch.new()
		_bruch.brueche = brueche
		skelett().add_child(_bruch)
	_bruch.active = true
	_bruch.aufrecht = steht()
	leute.ton("knochen", mitte(), -3.0)
	if _ruf_t <= 0.0:
		ruf("schrei", -6.0)


## Ein Koerperteil reisst ab: kopf, unterarm_l/_r, unterbein_l/_r
## brei: es fliegt nicht weg, sondern wird zermalmt
func reiss_ab(teil: String, stoss: Vector3, brei := false) -> void:
	if ab.has(teil) or was == "weg":
		return
	if brei:
		welt.fetzen.zermalmt(ort_von("Head") if teil == "kopf" else mitte())
	else:
		welt.fetzen.abgerissen(self, teil, stoss)
	ab[teil] = true
	_beschaedigt = true
	var sk := skelett()
	var b := sk.find_bone({"kopf": "neck_01", "unterarm_l": "lowerarm_l", "unterarm_r": "lowerarm_r", "unterbein_l": "calf_l", "unterbein_r": "calf_r"}[teil])
	sk.set_bone_pose_scale(b, Vector3.ONE * 0.001)
	var halt_ := BoneAttachment3D.new()
	halt_.name = "Zub_Stumpf"
	halt_.bone_name = sk.get_bone_name(sk.get_bone_parent(b))
	sk.add_child(halt_)
	var mi := MeshInstance3D.new()
	mi.mesh = Fetzen.stumpf()
	mi.visibility_range_end = 45.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ort := sk.get_bone_rest(b).origin
	var dick := 1.25 if teil.begins_with("unterbein") else 1.15 if teil == "kopf" else 0.85
	mi.transform = Transform3D(Basis(Quaternion(Vector3.UP, ort.normalized())).scaled(Vector3.ONE * dick), ort)
	halt_.add_child(mi)
	leute.ton("abriss", mitte(), -3.0)
	welt.blut.treffer(mitte(), stoss, 1.0)
	_blute(1.0)
	if was != "tot":
		leben = minf(leben - 0.35, 0.2)
		if teil == "kopf":
			leben = 0.0


## Wo ein Knochen gerade ist (Welt)
func ort_von(knochen: String) -> Vector3:
	var sk := skelett()
	var b := sk.find_bone(knochen)
	var t := Transform3D()
	while b >= 0:
		t = sk.get_bone_pose(b) * t
		b = sk.get_bone_parent(b)
	return sk.global_transform * t.origin


## Ich trete auf ihn, wenn er liegt. Wer fast tot ist, dem zerplatzt der Kopf (klinge: ich schlage ihn mit dem Katana ab).
func zertreten(stoss: Vector3, klinge := false) -> void:
	if not unten():
		return
	var kopf: bool = not ab.has("kopf") and (leben < 0.36 or was == "tot" and _leiche > 0.5)
	if was == "tot":
		_hieb_t = 0.0
		if kopf:
			reiss_ab("kopf", stoss, not klinge)
		_leiche_trifft(stoss + Vector3.DOWN * 2.0, 0.7)
		return
	_blute(0.6)
	welt.blut.treffer(ort_von("spine_03"), stoss, 0.8)
	leben -= (0.5 if klinge else 0.3) * zaeh + 0.06 * haerte
	if kopf:
		leben = 0.0
		reiss_ab("kopf", stoss, not klinge)
	elif randf() < 0.6:
		brich(["arm_l", "arm_r", "bein_l", "bein_r"].pick_random())
	angst = maxf(angst, 14.0)
	if leben <= 0.0:
		sterben(stoss * 0.3 + Vector3.DOWN)
		return
	ruf("au", -5.0)
	if was == "liegt":
		_t = minf(_t, _warte - 0.5)


## Mein Greifarm schmettert ihn auf den Boden (er haengt noch am Arm).
func geschmettert(ort: Vector3, n: Vector3) -> void:
	welt.blut.aufprall(ort, n, 0.85)
	welt.blut.treffer(ort + n * 0.3, Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), 0.9)
	_blute(0.6)
	leute.ton("knochen", ort, -6.0)
	if was == "tot":
		_leiche += 1.0
		if _leiche > 2.4:
			platzen(Vector3.UP * 2.0, 0.6)
		elif randf() < 0.6:
			reiss_ab(["unterarm_l", "unterarm_r", "unterbein_l", "unterbein_r"].pick_random(), Vector3(randf_range(-4, 4), 4, randf_range(-4, 4)))
		return
	leben -= 0.5 * zaeh + 0.12 * haerte
	brich(["arm_l", "arm_r", "bein_l", "bein_r"].pick_random())
	if leben <= 0.0:
		sterben(Vector3.ZERO)
	else:
		figur.spiele("x/zappelt", 0.35 + 0.8 * leben)


## Stirbt: der Koerper wird schlaff und faellt, wie er gerade steht.
func sterben(stoss: Vector3) -> void:
	if was in ["tot", "weg"]:
		return
	verlasse_platz()
	nimm("")
	leben = 0.0
	was = "tot"
	_t = 0.0
	_ruf_in = 0.0
	_verblutet = INF
	_warte = 0.0
	_beschaedigt = true
	if _bruch:
		_bruch.active = false
	if not ab.has("kopf") and randf() < 0.6:
		ruf("au", -8.0)
	figur.anim.pause()
	schlaff = Schlaff.new()
	# in der Welt gemessen, dann stehen die Knoten wieder gerade
	schlaff.beginne(welt, skelett(), stoss, _achse.global_basis.x * _dreh)
	_dreh = 0.0
	_achse.rotation = Vector3.ZERO
	schlaff.zeige()
	leute.schreck(position, 15.0)


func _tot(dt: float) -> void:
	if gehalten:
		schlaff.halter = position + Vector3.UP * (MITTE + 0.12)
	elif not schlaff.wach:
		return
	elif weit > 95.0:
		schlaff.wach = false
		return
	var h: Dictionary = schlaff.schritt(dt)
	if not gehalten:
		position = schlaff.p[0] - Vector3.UP * 0.3
	if schlaff.nass and _lachen < 9:
		_lachen = 9
		welt.wasser.platsch(schlaff.p[0], 9.0)
		leute.ton("platsch", schlaff.p[0], -8.0)
	if not h.is_empty() and _hieb_t <= 0.0:
		_hieb_t = 0.18
		var tempo: float = h.tempo
		leute.ton("koerper", h.ort, clampf(-20.0 + tempo * 0.9, -18.0, -3.0))
		if tempo > 34.0:
			platzen(-h.n * 2.0, 0.9)
			return
		if tempo > 8.0:
			var s := clampf((tempo - 6.0) / 22.0, 0.15, 1.0)
			welt.blut.aufprall(h.ort, h.n, s)
			if h.k == null or not h.k.is_in_group("auto"):
				welt.schaden.wurf(h.ort, h.n, s)
			elif tempo > 9.0:
				welt.wracks.getroffen(h.k, h.ort, -h.n, clampf(tempo / 60.0, 0.0, 0.4))
			_blute(s)
			if tempo > 14.0:
				leute.ton("knochen", h.ort, -8.0)
			if tempo > 20.0 and randf() < 0.35:
				reiss_ab(["unterarm_l", "unterarm_r", "unterbein_l", "unterbein_r"].pick_random(), h.n * 5.0)
	if tempo_im_flug() > 7.0:
		leute.treffe(self, schlaff.p[1], 0.8, schlaff.v[1])
	if not gehalten and not schlaff.wach and _lachen < 3:
		_lachen += 1
		_lache(1.0)


func tempo_im_flug() -> float:
	return schlaff.v[1].length() if schlaff and not gehalten and _t > 0.4 else 0.0


## Blut laeuft unter dem Liegenden heraus.
func _lache(s: float) -> void:
	var o: Vector3 = schlaff.p[1] if schlaff else position
	var h: Dictionary = leute.strahl(o + Vector3.UP * 0.2, o - Vector3.UP * 0.8, 1)
	if not h.is_empty() and weit < 60.0:
		welt.blut.fleck(h.position, h.normal, (0.7 + 0.7 * maxf(blut, 0.4)) * s, "lache", 7.0)


## Schlaege und Autos treffen einen Toten.
func _leiche_trifft(stoss: Vector3, wunde: float) -> void:
	if _hieb_t > 0.0 or gehalten:
		return
	_hieb_t = 0.3
	schlaff.stoss(stoss * 0.8, randi() % 16)
	if wunde <= 0.0:
		return
	_blute(wunde)
	_leiche += wunde
	welt.blut.treffer(mitte(), stoss, wunde)
	if _leiche > 2.7:
		platzen(stoss * 0.6, 0.6)
	elif wunde >= 0.75 and randf() < 0.4 and _riss_bild != Engine.get_process_frames():
		_riss_bild = Engine.get_process_frames()      # je Bild nur einer, sonst hakt es
		reiss_ab(["kopf", "unterarm_l", "unterarm_r", "unterbein_l", "unterbein_r"].pick_random(), stoss)


## Der Koerper platzt: nichts bleibt ganz.
func platzen(stoss: Vector3, kraft: float) -> void:
	if was == "weg":
		return
	if not welt.fetzen.gleich(self, stoss, kraft):
		sterben(stoss)           # faellt erst, platzt gleich
		return
	verlasse_platz()
	if welt.arme.traegt == self:
		welt.arme.traegt = null
	gehalten = false
	welt.fetzen.koerper(self, stoss, kraft)
	leute.ton("platzen", mitte(), 0.0)
	var d: float = mitte().distance_to(welt.kamera.global_position)
	if d < 14.0:
		welt.kamera.stoss(0.12 * (1.0 - d / 14.0))
	was = "weg"
	_t = 0.0
	_ruf_in = 0.0
	leben = 0.0
	visible = false
	leute.schreck(position, 18.0)


## Eine Explosion in der Naehe. kraft: 1 = mittendrin, 0 = gerade noch zu spueren
func druckwelle(ort: Vector3, kraft: float) -> void:
	if was == "weg":
		return
	var weg := mitte() - ort
	weg = (Vector3(weg.x, 0, weg.z).normalized() + Vector3.UP * 0.55).normalized() * (5.0 + kraft * 17.0)
	if kraft > 0.82 or kraft > 0.6 and randf() < 0.35:
		platzen(weg, kraft)
		return
	if gehalten:
		return
	if kraft > 0.25:
		_beschaedigt = true
		figur.koerper.set_shader_parameter("russ", clampf(kraft * 1.5, 0.0, 1.0))
	if was == "tot":
		schlaff.stoss(weg)
		return
	leben -= kraft * 1.25
	_blute(kraft)
	if kraft > 0.45:
		if randf() < 0.6:
			reiss_ab(["unterarm_l", "unterarm_r", "unterbein_l", "unterbein_r"].pick_random(), weg)
	if kraft > 0.3:
		brich(["arm_l", "arm_r", "bein_l", "bein_r"].pick_random())
	angst = maxf(angst, 14.0)
	if leben <= 0.0:
		sterben(weg)
	elif kraft > 0.12:
		werfen(weg * 0.8)
	else:
		schlag(weg * 0.5)


func _kriech_los() -> void:
	verlasse_platz()
	was = "kriecht"
	_t = 0.0
	_achse.rotation = Vector3.ZERO
	position = _platz_zum_liegen(position)
	figur._zusatz()
	figur.jetzt = "x/kriechen"
	figur.anim.play("x/kriechen", 0.5)
	figur.anim.speed_scale = randf_range(0.7, 0.95)
	_laut_in = randf_range(0.8, 2.0)
	if _bruch:
		_bruch.aufrecht = false
	if (leben < 0.22 or not ab.is_empty()) and _verblutet == INF:
		_verblutet = randf_range(14.0, 40.0)


## Zieht sich mit den Armen weiter, weg von mir, und stoehnt.
func _kriech(dt: float) -> void:
	_laut_in -= dt
	if _laut_in < 0.0:
		_laut_in = randf_range(2.2, 5.0)
		ruf("au", -11.0)
	var fort: Vector3 = position - welt.spieler.global_position
	var r := Vector3(sin(rotation.y), 0, cos(rotation.y))
	var kopf := position + Vector3.UP * 0.35
	var wand: Dictionary = leute.strahl(kopf, kopf + r * 1.25, FEST)
	if wand.is_empty():
		rotation.y = lerp_angle(rotation.y, atan2(fort.x, fort.z), minf(1.0, dt * 0.5))
	else:
		# von der Wand weg und an ihr entlang, sonst steckt er mit den Armen darin
		var n: Vector3 = wand.normal
		rotation.y += dt * 0.6 * (1.0 if n.x * r.z - n.z * r.x > 0.0 else -1.0)
		var zu_nah: float = 1.15 - Vector2(wand.position.x - position.x, wand.position.z - position.z).length()
		if zu_nah > 0.0:
			position -= r * zu_nah * minf(1.0, dt * 6.0)
		return
	# zieht ruckweise, im Takt der Arme
	var weg: float = 0.38 * dt * maxf(0.0, sin(figur.anim.current_animation_position / 1.8 * TAU * 2.0)) * figur.anim.speed_scale
	if weg <= 0.0:
		return
	var h: Dictionary = leute.strahl(position + r * (weg + 0.5) + Vector3.UP * 0.4, position + r * (weg + 0.5) - Vector3.UP * 0.35, 1)
	if not h.is_empty():
		position += r * weg
		position.y = lerpf(position.y, h.position.y, minf(1.0, dt * 4.0))
	_tropf -= weg
	if _tropf < 0.0 and weit < 45.0:
		_tropf = 0.35
		var o: Dictionary = leute.strahl(position + Vector3.UP * 0.3, position - Vector3.UP * 0.4, 1)
		if not o.is_empty():
			welt.blut.fleck(o.position, o.normal, randf_range(0.25, 0.45), "lache" if randf() < 0.5 else "tropfen")
