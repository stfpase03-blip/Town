extends Node3D
## Alle Menschen in der Naehe: stellt sie auf (Gehwege, Baenke, Marktstaende, Hauswaende), bewegt sie,
## nimmt sie in der Ferne weg und setzt sie woanders neu ein. Dazu alles, was zwischen mir und ihnen passiert.

const Plan := preload("res://stadt/plan.gd")
const Mensch := preload("res://figuren/mensch.gd")
const Figur := preload("res://figuren/figur.gd")

const HOECHSTENS := 40
const WEIT := 72.0              # bis hier werden sie hingestellt
const LEICHEN := 9              # mehr Tote liegen nie herum
const WEG := 95.0               # ab hier woanders neu
# Kleidung je Viertel: [Oberteile, Hosen]
const KLEIDER := {
	"innenstadt": [["#2b3140", "#e9e6df", "#3b4a63", "#8a2f35", "#d8d2c4", "#55606e", "#1f2228", "#7d8fa6"], ["#23262e", "#3b3f49", "#4a4238", "#1c2233"]],
	"altstadt": [["#7a5a3a", "#c9b48a", "#8a3f34", "#4f6a4a", "#e6dcc6", "#5b6f8a", "#b98a3a"], ["#4a3a2a", "#3a4048", "#6a5a42", "#2f3a52"]],
	"siedlung": [["#26282c", "#3a3d42", "#1c1e22", "#4a4c50", "#2c3a30", "#3b2a2a", "#26304a", "#55524a", "#6a2a26", "#7a7c80"], ["#24262b", "#33363c", "#1b1c20", "#3a4048", "#4a473e", "#23304a"]],
	"villen": [["#f4f1ea", "#ffffff", "#e8dcc0", "#101114", "#1c2a4a", "#d8b45a", "#8a1f3a", "#d8a8c0", "#2f6a5a", "#9ec4d8", "#c23a6a"], ["#101114", "#f0ece2", "#1c2438", "#c9b48a", "#5a5a60", "#e6d8c0"]],
	"hafen": [["#e8701a", "#e8701a", "#e8c21a", "#2f5a8a", "#3a5f7a", "#6a6f74"], ["#26354f", "#26354f", "#3a3f46", "#4a4238"]],
}

var welt: Node3D
var wege: Resource
var liste: Array = []
var besetzt := {}               # Platz -> true
var soll := 0
var regeln := true              # darf kern/regler.gd die Zahl aendern?
var sparen := false             # das Spiel ist gerade zaeh (kern/regler.gd): noch weniger rechnen
var wache := 0                  # Tote, die noch fallen oder rutschen
var _nr := 0
var _frage := PhysicsRayQueryParameters3D.new()
var _neu_t := 0.0
var _leichen_t := 0.0
var _pause: Array = []          # warten unsichtbar, solange eine Gang den Platz braucht
var _paar := {}                 # der zweite eines Gespraechs: {ort, blick, punkt}


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	wege = load("res://stadt/wege.res")
	wege.ordne()
	soll = HOECHSTENS
	# die ersten gleich beim Laden, der Rest kommt nach und nach
	for i in 14:
		_neuer(true)


## Waehrend der Belastungsprobe sind sie weg (die stellt ihre eigenen auf).
func ruhe(ja: bool) -> void:
	visible = not ja
	set_process(not ja)
	if ja:
		welt.arme.lass_los()


func _neuer(am_anfang := false) -> void:
	var m := Mensch.new()
	m.welt = welt
	m.leute = self
	m.wege = wege
	var s := Figur.zufall(randi())
	m.baue(s)
	add_child(m)
	liste.append(m)
	_stelle(m, am_anfang)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_nr += 1
	_neu_t -= delta
	var zahl: int = liste.size() - welt.banden.aktive()      # die Schlaeger kommen dazu
	var will: int = soll - welt.banden.statt(soll)
	if zahl < will and _neu_t <= 0.0:
		_neu_t = 0.12
		if _pause.is_empty():
			_neuer()
		else:                    # schon fertig gebaut: kostet nichts
			var m: Node3D = _pause.pop_back()
			liste.append(m)
			_stelle(m, false)
	elif zahl > will:
		var fern: Node3D = null
		for m in liste:
			if not m.gehalten and not m.bande and not m.opfer and (m.weit > 60.0 or not _sichtbar(m.position)) and (fern == null or m.weit > fern.weit):
				fern = m
		if fern != null and fern.weit > 30.0:
			fern.verlasse_platz()
			liste.erase(fern)
			if zahl > soll:
				fern.queue_free()
			else:
				fern.was = "weg"
				fern.visible = false
				_pause.append(fern)
	var kam: Vector3 = welt.kamera.global_position
	var ich: Vector3 = welt.spieler.global_position
	_leichen_t -= delta
	if _leichen_t <= 0.0:
		_leichen_t = 1.0
		_leichen(ich)
	var jetzt_wach := 0
	for m in liste:
		if m.was == "tot" and m.schlaff.wach:
			jetzt_wach += 1
	wache = jetzt_wach
	for i in liste.size():
		var m: Node3D = liste[i]
		m.weit = m.position.distance_to(kam)
		m.schritt(delta, _nr + i)
		if m.bande:
			continue               # um die kuemmert sich kern/banden.gd
		if (_nr + i) % 12 == 0:
			_umsicht(m)
			var d := Vector2(m.position.x - ich.x, m.position.z - ich.z).length()
			# wer lange hinter Haeusern ist, taucht lieber dort wieder auf, wo ich ihn sehen kann
			if d > 38.0 and not _einsehbar(m.position):
				m.versteckt += 1
			else:
				m.versteckt = 0
			if m.was == "weg":
				if m._t > 5.0:
					m._t = 0.0
					_stelle(m, false)
			elif not m.gehalten and not m.opfer and (d > WEG or m.versteckt > (90 if m.was == "tot" else 20)):
				_stelle(m, false)


## Ein Bewohner, den ich gerade nicht sehe (fuer kern/banden.gd)
func einer_frei() -> Node3D:
	if not _pause.is_empty():
		var m: Node3D = _pause.pop_back()
		liste.append(m)
		return m
	for m in liste:
		if not m.bande and not m.gehalten and m.was in ["geht", "platz", "weg"] and (not m.visible or m.weit > 25.0 and not _sichtbar(m.position)):
			return m
	return null


## Tote liegen lange da. Zu viele, oder lange nicht gesehen: dann kommt woanders jemand Neues.
## Wer lebt und einen sieht, erschrickt.
func _leichen(ich: Vector3) -> void:
	var tote: Array = liste.filter(func(m): return m.was == "tot" and not m.gehalten and not m.bande)
	var weg: Node3D = null
	for t in tote:
		if (tote.size() > LEICHEN or t._t > 70.0) and t.position.distance_to(ich) > 14.0 and not _sichtbar(t.position) and (weg == null or t._t > weg._t):
			weg = t
		if t.weit > 50.0:
			continue
		for m in liste:
			if m.was in ["geht", "staunt"] and m._neugier <= 0.0 and m.position.distance_squared_to(t.position) < 49.0 and randf() < 0.5:
				m.staunen(randf_range(1.2, 2.5))
				m.angst = randf_range(5.0, 9.0)      # erst starren, dann rennen
				if randf() < 0.4:
					m._ruf_in = randf_range(0.3, 1.2)
				break
	if weg:
		_stelle(weg, false)


# ---------------------------------------------------------------- Hinstellen

func _stelle(m: Node3D, am_anfang: bool) -> void:
	var p: Vector3 = welt.spieler.global_position
	var z := Vector2i(roundi(p.x / Plan.RASTER), roundi(p.z / Plan.RASTER))
	if not _paar.is_empty():
		var q := _paar
		_paar = {}
		_kleide(m, Plan.leute(Vector2i(roundi(q.ort.x / Plan.RASTER), roundi(q.ort.z / Plan.RASTER))))
		m.setze_gespraech(q.ort, q.blick, q.punkt)
		return
	for versuch in 70:
		var zelle := z + Vector2i(randi_range(-1, 1), randi_range(-1, 1))
		if not Plan.gibt(zelle):
			continue
		var arm := Plan.leute(zelle) == "siedlung"
		var reich := Plan.leute(zelle) == "villen"
		var auf_platz := randf() < (0.72 if arm or reich else 0.42)
		var menge: Array = wege.plaetze_in(zelle) if auf_platz else wege.punkte_in(zelle)
		if menge.is_empty():
			continue
		var i: int = menge.pick_random()
		# Baenke und Staende gibt es weniger als Hauswaende: bevorzugen
		if auf_platz and wege.platz_art[i] == 3 and randf() < (0.93 if arm or reich else 0.75):
			continue
		if auf_platz and besetzt.has(i):
			continue
		var o: Vector3 = wege.platz_ort[i] if auf_platz else wege.orte[i]
		var d := Vector2(o.x - p.x, o.z - p.z).length()
		if d > WEIT or d < (5.0 if am_anfang else 26.0):
			continue
		# nicht vor meinen Augen auftauchen
		if not am_anfang and versuch < 55 and d < 50.0 and _sichtbar(o):
			continue
		# lieber in den Strassen, die ich einsehen kann, und eher nah
		if versuch < 60 and (randf() < d / WEIT - 0.35 or not _einsehbar(o) and randf() < 0.9):
			continue
		# im Wohnviertel lieber auf dem Gehweg als hinten im Garten
		if not auf_platz and (Plan.leute(zelle) == "wohnrand" and randf() < 0.85 or reich and randf() < 0.6):
			var c := o - Plan.mitte(zelle)
			if maxf(absf(c.x), absf(c.z)) < Plan.BLOCK * 0.5:
				continue
		if liste.any(func(a): return a != m and a.position.distance_squared_to(o) < 1.4):
			continue
		_kleide(m, Plan.leute(zelle))
		if auf_platz:
			besetzt[i] = true
			m.setze_platz(i)
		elif wege.raum[i] > 0.9 and randf() < 0.22:
			var w := randf() * TAU
			var r := Vector3(sin(w), 0, cos(w)) * 0.55
			m.setze_gespraech(o - r, w, i)
			_paar = {"ort": o + r, "blick": w + PI, "punkt": i}
		else:
			m.setze_punkt(i)
		return
	# kein Platz gefunden (z. B. hoch oben oder am Rand): irgendwo in der Naehe
	if m._ziel < 0:
		var alle: Array = wege.punkte_in(z)
		if not alle.is_empty():
			_kleide(m, Plan.leute(z))
			m.setze_punkt(alle.pick_random())


## Steht kein Haus zwischen mir und o?
func _einsehbar(o: Vector3) -> bool:
	var p: Vector3 = welt.spieler.global_position + Vector3.UP * 3.0
	return strahl(p, o + Vector3.UP * 1.6, 1).is_empty()


func _sichtbar(o: Vector3) -> bool:
	return welt.kamera != null and welt.kamera.is_position_in_frustum(o + Vector3.UP)


func _kleide(m: Node3D, viertel := "") -> void:
	var arm := viertel == "siedlung"
	m.schmuecke(viertel == "villen")
	if not arm:
		m.nimm(["tasche", "tasche", "tueten", ""].pick_random() if m.reich and m.figur._art == "frau" else (["", "", "handy", "tueten"].pick_random() if m.reich else ""))
		if m.torkelt:
			m.torkelt = false
			m._gang = randf_range(1.15, 1.65)
	if KLEIDER.has("hafen" if viertel == "kai" else viertel):
		var k: Array = KLEIDER["hafen" if viertel == "kai" else viertel]
		m.figur.kleide(k[0].pick_random(), k[1].pick_random(), 0.0 if arm else -1.0)
		if arm:
			# viele sind betrunken
			m.torkelt = randf() < 0.35
			m.nimm(["flasche", "dose", "kippe", ""].pick_random() if m.torkelt or randf() < 0.3 else "")
			m._gang = randf_range(0.75, 1.05) if m.torkelt else randf_range(1.05, 1.5)
	else:
		m.figur.kleide(Figur.HEMDEN.pick_random(), Figur.HOSEN.pick_random())


# ---------------------------------------------------------------- Miteinander

## Kommt jemand entgegen? Beide gehen rechts vorbei.
func _umsicht(m: Node3D) -> void:
	if m.was != "geht":
		return
	var vor := Vector3(sin(m.rotation.y), 0, cos(m.rotation.y))
	for o in liste + [welt.spieler]:
		if o == m:
			continue
		var w: Vector3 = o.position - m.position
		if not o.visible or absf(w.x) + absf(w.z) > 3.5 or absf(w.y) > 1.5:
			continue
		var laengs := w.dot(vor)
		var quer := w.dot(Vector3(-vor.z, 0, vor.x))
		if laengs > 0.1 and laengs < 2.4 and absf(quer) < 0.6:
			m.ausweichen(1.0 if quer <= 0.05 else -1.0)
			return
	# die Greifarme sind draussen: da schaut man hin
	if welt.arme.draussen() and m.position.distance_to(welt.spieler.position) < 9.0 and randf() < 0.12:
		m.staunen(randf_range(2.0, 4.5))


## Etwas Schlimmes passiert hier: wer nah ist, rennt weg, die anderen schauen.
func schreck(ort: Vector3, nah := 13.0) -> void:
	for m in liste:
		var d: float = m.position.distance_to(ort)
		if d < nah:
			m.erschrick(randf_range(7.0, 13.0), randf_range(0.1, 0.7))
		elif d < nah * 2.3 and randf() < 0.6:
			m.staunen(randf_range(3.0, 6.0))


## Etwas fliegt durch p: wer dort steht, wird umgerissen.
## Tote stossen keine Toten an: im Haufen schubsten sie sich sonst endlos gegenseitig herum.
func treffe(wer: Node3D, p: Vector3, weite: float, v: Vector3) -> void:
	var tot: bool = wer.get("was") == "tot"
	var nah := weite + 1.0
	for m in liste:
		# erst das Billige: fast alle stehen weit weg
		var o: Vector3 = m.position
		if absf(o.x - p.x) > nah or absf(o.z - p.z) > nah:
			continue
		if m == wer or m.gehalten or m.was in ["fliegt", "schwimmt", "weg"] or m.was == "tot" and (m._hieb_t > 0.0 or tot):
			continue
		if m.mitte().distance_squared_to(p) < weite * weite and strahl(p, m.mitte(), 1).is_empty():
			if v.length() > 13.0 and wer.is_in_group("auto") and randf() < 0.65:
				m.platzen(v * 0.45, clampf(v.length() / 25.0, 0.4, 1.0))      # ein ganzes Auto
				continue
			m.schlag(Vector3(v.x, 0, v.z).limit_length(14.0) * 0.55 + Vector3.UP * 3.5, true, clampf(v.length() / 20.0, 0.3, 1.0))
			ton("koerper", p, -7.0)


## Jemanden vor mir, den ich treffen kann: der naechste in Richtung vor.
## steht: 1 = nur wer steht, -1 = nur wer liegt (auch Tote)
func ziel(p: Vector3, vor: Vector3, weit: float, winkel: float, steht := 0) -> Node3D:
	var best: Node3D = null
	var wert := 1e9
	for m in liste:
		if m.gehalten or m.was in ["schwimmt", "weg"] or steht != 0 and m.unten() != (steht < 0):
			continue
		var w: Vector3 = m.mitte() - p
		var l := w.length()
		if l > weit:
			continue
		var a := vor.angle_to(Vector3(w.x, 0, w.z)) if l > 0.4 else 0.0
		if a > winkel and l > 1.0:
			continue
		if l + a * 2.0 < wert and welt.arme.erreichbar(m.mitte(), 0.8):
			wert = l + a * 2.0
			best = m
	return best


## Ich und die Menschen um mich: zu Fuss draengen, umrennen, mit den Armen darueber laufen, drauf landen.
func um_mich(delta: float) -> void:
	var sp: CharacterBody3D = welt.spieler
	var p := sp.position
	var tempo := Vector2(sp.velocity.x, sp.velocity.z).length()
	var vor := Vector3(sp.velocity.x, 0, sp.velocity.z).normalized() if tempo > 0.5 else Vector3.ZERO
	sp.ueber = false
	sp.auf_mensch = false
	if not visible or welt.arme.steuert():
		return
	var getragen: bool = sp.getragen > 0.0 or sp.hoch > 0.5
	var voraus := 1.2 + tempo * 0.36
	var wucht: Node = welt.geraet.wucht if welt.geraet.traegt() else null
	var riese: bool = welt.geraet.riesig()
	var eng := 0.6 if not riese else 0.95
	for m in liste:
		var w: Vector3 = m.position - p
		if absf(w.x) > 9.0 or absf(w.z) > 9.0 or absf(w.y) > 3.0 or m.gehalten or not m.visible:
			continue
		var hoehe := w.y
		w.y = 0.0
		var l := w.length()
		if m.unten():
			if riese:
				if l < 0.8 and absf(hoehe) < 0.6 and sp.am_boden and tempo > 1.0:
					wucht.tritt(m)
			elif l < 0.7 and absf(hoehe) < 0.5:
				sp.auf_mensch = true        # ueber ihn drueber steigen
			continue
		if not m.steht():
			continue
		if wucht and wucht.rammt(tempo):
			if l < (1.4 if m.bande else 0.7) + (0.5 if riese else 0.0) and absf(hoehe) < 1.5 and w.dot(vor) > -0.3:
				wucht.ramme(m, w, vor, tempo)
			continue
		if wucht and not sp.am_boden and sp.velocity.y < -3.0:
			continue                     # gleich kommt der Einschlag
		# von oben auf jemanden gesprungen
		if l < 0.62 and sp.velocity.y < -3.0 and not sp.am_boden and hoehe < -0.4 and hoehe > -2.1:
			m.umwerfen(-sp.velocity.y)
			ton("koerper", m.mitte(), -5.0)
			sp.velocity.y = 6.0
			continue
		if absf(hoehe) > 1.5:
			continue
		if getragen and tempo > 3.0:
			# die Arme heben mich ueber ihn, er duckt sich
			var laengs := w.dot(vor)
			var quer := (w - vor * laengs).length()
			if quer < 0.95 and laengs > -0.9 and laengs < voraus:
				sp.ueber = true
				if laengs > 0.0:
					m.ducken()
			if l < 0.6 and sp.hoch < 0.9:
				m.schlag(vor * 5.0 + Vector3.UP * 2.0)
			continue
		if l < eng:
			var weg := w / l if l > 0.02 else Vector3(sin(sp.blick), 0, cos(sp.blick))
			if tempo > 5.2 and vor.dot(weg) > 0.4 and m.was != "taumelt":
				m.schlag(vor * minf(tempo * 0.8, 10.0) + Vector3.UP * (1.0 if tempo < 9.0 else 2.5))
				ton("koerper", m.mitte(), -13.0)
			elif not m.draengen(weg * minf(0.6 - l, 3.0 * delta)):
				sp.move_and_collide(-weg * minf(0.6 - l, 3.0 * delta))


func strahl(a: Vector3, b: Vector3, maske: int) -> Dictionary:
	_frage.from = a
	_frage.to = b
	_frage.collision_mask = maske
	return get_world_3d().direct_space_state.intersect_ray(_frage)


func ton(name: String, ort: Vector3, laut: float) -> void:
	if welt.bunker.innen and ort.y > -2.0:
		return               # unten hoert man die Strasse nicht
	welt.klang.kurz(name, laut - ort.distance_to(welt.spieler.global_position) * 0.3, randf_range(0.9, 1.12))
