extends Node3D
## Ein Mensch in der Stadt: geht seine Wege, sitzt, redet, weicht aus, laesst sich packen, werfen, umhauen,
## steht wieder auf und laeuft weg. Gesteuert von figuren/menschen.gd. Ursprung = zwischen den Fuessen.

const Plan := preload("res://stadt/plan.gd")
const Figur := preload("res://figuren/figur.gd")
const Zubehoer := preload("res://figuren/zubehoer.gd")
const MITTE := 0.92              # Koerpermitte ueber den Fuessen
const SCHWERE := 20.0
const FEST := 1 | 8 | 16 | 64

var welt: Node3D
var leute: Node3D                # figuren/menschen.gd
var wege: Resource
var figur: Node3D
var was := "geht"                # geht, platz, staunt, duckt, taumelt, fliegt, liegt, steht_auf, flieht, gehalten, schwimmt, gestrandet
var v := Vector3.ZERO            # im Flug
var platz := -1                  # besetzter Platz im Wegenetz
var gehalten := false
var angst := 0.0                 # so lange rennt er noch weg
var weit := 0.0                  # Abstand zur Kamera
var versteckt := 0               # so lange schon hinter Haeusern
var _achse: Node3D               # dreht sich beim Fliegen um die Koerpermitte
var _t := 0.0
var _warte := 0.0
var _dt := 0.0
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
	return global_position + Vector3.UP * (0.3 if unten() else 0.6 if tief() else MITTE)


## Liegt er am Boden (hingefallen oder dort eingeschlafen)?
func unten() -> bool:
	return was == "liegt" or was == "platz" and _ort_art() in ["liegen", "sonnen"]


## Hockt, kauert, liegt oder haengt vornueber: bekommt wenig mit
func tief() -> bool:
	return was == "platz" and _ort_art() in ["hocken", "kauern", "liegen", "gebeugt", "sonnen"]


func _ort_art() -> String:
	return wege.ARTEN[wege.platz_art[platz]] if platz >= 0 else ""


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
	return was in ["geht", "platz", "staunt", "duckt", "taumelt", "flieht", "steht_auf", "gestrandet"]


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
	match wege.ARTEN[wege.platz_art[i]]:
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
	_auf = Vector3.INF
	_um = Vector3.ZERO
	versteckt = 0
	gehalten = false
	angst = 0.0
	v = Vector3.ZERO
	_treffer = 0
	_blute(-1.0)
	_seit = 0.0
	_warte = 0.0
	_zebra = Vector3.INF
	_achse.rotation = Vector3.ZERO
	figur.rotation = Vector3.ZERO
	_laut_in = randf_range(3.0, 25.0)


func verlasse_platz() -> void:
	if platz >= 0:
		leute.besetzt.erase(platz)
		_ziel = wege.platz_punkt[platz]
		_auf = position + Vector3(sin(rotation.y), 0, cos(rotation.y)) * 0.9 if wege.platz_art[platz] == 0 else Vector3.INF
		platz = -1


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
	figur.geh(_tempo)
	if _ziel < 0:
		_heim()
	else:
		_ziel_ort = _neben(_ziel)
	_steh_auf()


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
	# weit weg: seltener rechnen
	_dt += delta
	var takt := 1 if weit < 25.0 or was == "fliegt" else (2 if weit < 45.0 else 4)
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
		"liegt":
			if _t > _warte:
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
	figur.anim.advance(dt)
	var nah := weit < 30.0
	if nah != _schatten:
		_schatten = nah
		for mi in _schattig:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if nah else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Nach einer Stoerung: wegrennen, weitergehen, oder (kein Weg in der Naehe) stehen bleiben.
func _weiter() -> void:
	if platz >= 0 and angst <= 0.0:
		setze_platz(platz)
		return
	verlasse_platz()
	if not _heim():
		was = "gestrandet"
		figur.spiele(["arme_verschraenkt", "telefonieren", "x/filmen"].pick_random())
		return
	if angst > 0.0:
		was = "flieht"
		_tempo = randf_range(4.6, 5.8)
	else:
		was = "geht"
		_tempo = _gang
	figur.geh(_tempo)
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
			figur.geh(_tempo)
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
	if absf(position.z) > Plan.HUEGEL_Z and absf(position.y - Plan.hoehe(position.x, position.z)) < 0.7:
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
	if was in ["geht", "platz"] and _neugier <= 0.0:
		if _ort_art() == "sitzen" or tief():
			return               # wer sitzt, bleibt sitzen
		was = "staunt"
		_t = 0.0
		_warte = lang
		_neugier = 25.0
		figur.spiele(["x/filmen", "stehen", "stehen", "arme_verschraenkt"].pick_random())


func erschrick(lang: float, verzug := 0.0) -> void:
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
	if was == "gehalten":
		return
	if wunde > 0.0:
		_blute(wunde)
		var kopf := Vector3.UP * (0.25 if unten() else 0.8 if tief() else 1.5 if wunde < 0.4 else 1.15)
		welt.blut.treffer(global_position + kopf, stoss, wunde)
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
	figur.einmal("getroffen", 0.8)


## Verletzt: Flecken auf Haut und Kleidung. Unter 0 = wieder sauber.
func _blute(w: float) -> void:
	var neu := clampf(blut + w * 0.6, 0.0, 1.0) if w >= 0.0 else 0.0
	if neu != blut:
		blut = neu
		figur.koerper.set_shader_parameter("blut", blut)


## Einfach zu Boden (jemand springt auf ihn).
func umwerfen() -> void:
	if was in ["gehalten", "fliegt", "schwimmt"]:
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
	was = "gehalten"
	gehalten = true
	ruf("schrei", -7.0)
	_ruf_in = randf_range(2.0, 3.5)
	angst = 14.0
	_achse.rotation = Vector3.ZERO
	figur.spiele("x/zappelt", 1.15)


## Fliegt los (geworfen oder weggeschlagen).
func werfen(mit: Vector3) -> void:
	verlasse_platz()
	gehalten = false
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
		_knall(tempo)
		if tempo > 9.0:
			var s := clampf((tempo - 6.0) / 22.0, 0.15, 1.0)
			_blute(s)
			if not h.collider.is_in_group("auto"):
				welt.blut.aufprall(h.position, h.normal, s)
				welt.schaden.wurf(h.position, h.normal, s)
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
		leute.treffe(self, q, 0.95, v)
	q.y = maxf(q.y, Plan.boden(q.x, q.z, q.y) + 0.3)
	position = q - Vector3.UP * MITTE
	_achse.rotation.x += _dreh * dt
	if _t > 12.0:
		_lege(q - Vector3.UP * 0.3)


## Hinfallen: die letzte Drehung geht in die liegende Haltung ueber.
func _lege(ort: Vector3) -> void:
	var h: Dictionary = leute.strahl(ort + Vector3.UP * 0.5, ort - Vector3.UP * 1.5, 1 | 8 | 16)
	if not h.is_empty():
		ort = h.position
	was = "liegt"
	_t = 0.0
	_bauch = wrapf(_achse.rotation.x, -PI, PI) > 0.0
	_warte = randf_range(1.4, 3.0)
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
