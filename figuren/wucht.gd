extends SkeletonModifier3D
## So kaempft der Metallanzug (kern/geraet.gd): nur mit Masse, nie im Stehen, nichts haelt mich dabei an.
## Packen: Knopf "Greifen" holt den naechsten Gegner an meine rechte Hand, "Werfen" schleudert ihn in die anderen.
## Rammen: wer schnell in sie hineinrennt, schleudert alle weg (figuren/menschen.gd ruft ramme()).
## Einschlag: aus dem Sprung in die Menge (spieler.gd lenkt mit stuerze(), greifarme.gd ruft einschlag()).
## Haltungen von Armen und Ruecken setzt er hier ueber die laufende Bewegung, die Beine rennen weiter.

const Mensch := preload("res://figuren/mensch.gd")

const REICHT := 3.4              # so weit weg darf er stehen, damit ich ihn packe
const WURF := 25.0
const RAMMT_AB := 6.2            # ab diesem Tempo fliegen sie weg
const WELLE := 17.0              # so schnell laeuft der Stoss nach aussen (m/s)
const SPERRE := 0.07             # s zwischen zwei Griffen, damit ein Wackler nicht beides ausloest

# Arme in Richtungen der Figur: +z nach vorn, -x ist rechts. [Oberarm, Unterarm]
const HALT := [Vector3(-0.10, 0.32, 0.94), Vector3(0.10, 0.50, 0.86)]          # am langen Arm vor mir, die Fuesse in der Luft
const HALT_ENG := [Vector3(-0.88, 0.08, 0.36), Vector3(-0.22, 0.60, 0.74)]      # dicht vor einer Wand
# Hand am Hals: wohin die Finger zeigen, wohin die Handflaeche (ich packe von rechts, der Daumen greift links herum)
const GRIFF_HAND := Vector3(0.12, 0.10, 1.0)
const GRIFF_FLAECHE := Vector3(0.88, -0.45, 0.0)
const HALS := Vector2(0.108, 0.058)          # so weit ist die Mitte des Halses vom Handgelenk: laengs, quer
const LANGT := [Vector3(-0.20, -0.02, 1.0), Vector3(0.05, 0.05, 1.0)]
const HOLT := [Vector3(-0.62, 0.70, -0.35), Vector3(-0.25, 0.85, -0.45)]
const SCHLEUDERT := [Vector3(0.02, 0.05, 1.0), Vector3(0.22, -0.12, 0.97)]
const AUSGLEICH := [Vector3(0.75, -0.45, -0.35), Vector3(0.45, -0.15, 0.80)]
const RAMMT_R := [Vector3(-0.22, -0.20, 0.95), Vector3(0.86, 0.42, 0.28)]       # Unterarm quer vor der Brust
const RAMMT_L := [Vector3(0.45, -0.80, -0.35), Vector3(0.25, -0.35, 0.90)]
const OBEN_R := [Vector3(-0.45, 0.88, -0.15), Vector3(0.18, 0.80, -0.55)]
const OBEN_L := [Vector3(0.45, 0.88, -0.15), Vector3(-0.18, 0.80, -0.55)]
const UNTEN_R := [Vector3(-0.22, -0.55, 0.80), Vector3(0.05, -0.95, 0.35)]
const UNTEN_L := [Vector3(0.22, -0.55, 0.80), Vector3(-0.05, -0.95, 0.35)]

var welt: Node3D
var spieler: CharacterBody3D
var figur: Node3D
var _t := 9.0                    # seit dem letzten Griff oder Wurf
var _wurf_t := 9.0
var _griff_t := 9.0
var _schlag_t := 9.0             # seit dem Einschlag
var _stuerzt := false
var _opfer: Node3D               # auf den springe ich gerade
var _welle := {}                 # laufender Stoss: ort, t, r, s, da
var _versatz := Vector3.ZERO     # so weit ist der Gepackte noch von meiner Hand weg
var _wer: Node3D
var _zu := Basis()               # Richtung der Figur -> Skelett
var _hals := Vector3(-0.1, 1.9, 0.8)         # dort sitzt der Hals, im Skelett
var _eng := 0.0                  # 1 = eine Wand vor mir, der Arm muss sich beugen
var _fasst := 0.0                # so weit ist die Hand zugegriffen
var _finger := {}                # Knochen -> Drehung beim Zugreifen
var _hand_zu := Basis()          # Hand: laengs, Flaeche, quer -> Knochen
var _knochen := {}
var _r := [Vector3.DOWN, Vector3.DOWN]
var _l := [Vector3.DOWN, Vector3.DOWN]
var _stark := Vector3.ZERO       # wie sehr: rechter Arm, linker Arm, Ruecken
var _ruecken := Vector2.ZERO     # vorbeugen, drehen
var _gerammt := 0                # in diesem Bild schon so viele
var _bild := -1
var _krach_t := 0.0
var _umgerannt := {}             # eben umgerannte Autos -> Zeit, bis sie wieder dran sind


func beginne(w: Node3D, sk: Skeleton3D) -> void:
	welt = w
	spieler = w.spieler
	figur = spieler.figur
	_zu = (figur.global_basis.inverse() * sk.global_basis).orthonormalized().inverse()
	for k in ["upperarm_l", "lowerarm_l", "hand_l", "upperarm_r", "lowerarm_r", "hand_r", "spine_02"]:
		_knochen[k] = sk.find_bone(k)
	_lerne_hand(sk)
	name = "Wucht"
	process_priority = 11        # nach meiner Figur
	sk.add_child(self)
	active = false


func haelt() -> bool:
	return welt.arme.traegt is Mensch and is_instance_valid(welt.arme.traegt)


func text() -> String:
	return "Werfen" if haelt() else "Greifen"


func an_aus(an: bool) -> void:
	active = an
	if not an:
		_stark = Vector3.ZERO
		_welle = {}
		_stuerzt = false


# ---------------------------------------------------------------- Packen und Werfen

## Der Knopf: jeder Druck tut sofort etwas, auch im Rennen und in der Luft.
func knopf() -> void:
	if _t < SPERRE or welt.arme.modus != "frei":
		return
	_t = 0.0
	if haelt():
		_wirf()
	else:
		_packe()


func _packe() -> void:
	var p: Vector3 = spieler.global_position + Vector3.UP * 0.9
	var wen: Node3D = welt.arme._gegner(p, REICHT, 1.3, 1)
	if wen == null:
		wen = welt.arme._gegner(p - Vector3.UP * 0.4, 2.4, 1.3, -1)
	_griff_t = 0.0
	var vor: Vector3 = welt.arme.schlag_vor()
	if wen == null:
		# niemand da: ein Auto oder Fenster bekommt den Hieb
		welt.klang.kurz("schleuder", -12.0, randf_range(1.1, 1.2))
		welt.arme._treffe_auto(vor, 2.2, 0.5, true)
		return
	var w: Vector3 = wen.global_position - spieler.global_position
	w.y = 0.0
	if spieler.tempo_jetzt < 2.0:
		spieler.blick = atan2(w.x, w.z)
		if spieler.am_boden:
			spieler._ran = w.normalized() * clampf(w.length() - 1.0, 0.0, 1.3)
	_wer = wen
	wen.gepackt()
	if wen.was != "tot":
		wen.figur.spiele("x/am_hals", 0.5 + 0.7 * wen.leben)
	welt.arme.traegt = wen
	_versatz = wen.global_position - _platz_in_der_hand(wen)
	welt.klang.kurz("griff", -3.0, randf_range(0.95, 1.06))
	welt.geraet.beflecke("griff")
	spieler.beschmiere(0.02)
	welt.menschen.schreck(wen.global_position, 9.0)


func _wirf() -> void:
	var m: Node3D = welt.arme.traegt
	welt.arme.traegt = null
	_wurf_t = 0.0
	var vor: Vector3 = welt.arme.schlag_vor()
	var weit := 9.0
	var ziel := _wurfziel(m, vor)
	if ziel:
		var z: Vector3 = ziel.global_position - m.global_position
		z.y = 0.0
		weit = clampf(z.length(), 1.5, 16.0)
		vor = z.normalized()
	if spieler.tempo_jetzt < 2.0:
		spieler.blick = atan2(vor.x, vor.z)
	welt.arme._diesseits(m)
	# so hoch, dass er dort ankommt, wo sie stehen
	var t := weit / WURF
	var hoch := clampf(-maxf(0.5, m.global_position.y - spieler.global_position.y) / t + 10.0 * t, -6.0, 6.0)
	m.wurf_weit = 1.3
	m.geworfen(vor * WURF + Vector3.UP * hoch + Vector3(spieler.velocity.x, 0, spieler.velocity.z) * 0.3)
	welt.klang.kurz("schleuder", -3.0, randf_range(0.94, 1.05))
	welt.kamera.stoss(0.05)
	welt.menschen.schreck(spieler.global_position, 11.0)


## Auf wen fliegt er? Mit Stick nur, wer ungefaehr in dieser Richtung steht, sonst vor mir, sonst der naechste ringsum.
func _wurfziel(m: Node3D, vor: Vector3) -> Node3D:
	var best: Node3D = null
	for winkel: float in ([0.55] if welt.arme.zieht.length() > 0.25 else [0.9, 4.0]):
		var wert := 1e9
		for o in welt.banden.leute:
			if o == m or not o.visible or not o.steht() or o.was in ["tot", "weg"]:
				continue
			var w: Vector3 = o.global_position - spieler.global_position
			if absf(w.y) > 3.0:
				continue
			w.y = 0.0
			var l := w.length()
			var a := vor.angle_to(w) if l > 0.3 else 0.0
			if l < 16.0 and a < winkel and absf(l - 4.5) + a * 5.0 < wert:
				wert = absf(l - 4.5) + a * 5.0
				best = o
		if best:
			return best
	return null


## Wo der Gepackte stehen muss, damit sein Hals in meiner Hand liegt. Gemessen an seinem eigenen Hals:
## jeder ist anders gross, und beim Strampeln bleibt der Hals fest, nur der Koerper pendelt darunter.
func _platz_in_der_hand(m: Node3D) -> Vector3:
	var h: Vector3 = get_skeleton().get_global_transform_interpolated() * _hals
	var ziel := h - Vector3.UP * 1.04
	if m.was != "tot":
		var sk: Skeleton3D = m.skelett()
		var hals := sk.get_bone_global_pose(sk.find_bone("neck_01")).origin.lerp(sk.get_bone_global_pose(sk.find_bone("Head")).origin, 0.55)
		ziel = h - (sk.global_transform * hals - m.global_position)
	var brust: Vector3 = spieler.get_global_transform_interpolated().origin + Vector3.UP * 1.2
	var mitte := ziel + Vector3.UP * 1.0
	var s: Dictionary = welt.menschen.strahl(brust, mitte + (mitte - brust).normalized() * 0.35, 1)
	if not s.is_empty():
		ziel += s.position - (mitte - brust).normalized() * 0.35 - mitte
	return ziel


## Wie viel Platz ist vor mir fuer den langen Arm und den Mann daran?
func _wie_eng() -> float:
	var p: Vector3 = spieler.global_position + Vector3.UP * 1.3
	var a: float = spieler.blick
	var s: Dictionary = welt.menschen.strahl(p, p + Vector3(sin(a), 0, cos(a)) * 1.25, 1)
	return 0.0 if s.is_empty() else clampf((1.25 - p.distance_to(s.position)) / 0.45, 0.0, 1.0)


func _process(dt: float) -> void:
	if not active or dt <= 0.0:
		return
	_t += dt
	_griff_t += dt
	_wurf_t += dt
	_schlag_t += dt
	_krach_t -= dt
	if haelt():
		var m: Node3D = welt.arme.traegt
		if m != _wer:
			_wer = m
			_versatz = Vector3.ZERO
		_versatz *= exp(-dt * 20.0)
		_eng = move_toward(_eng, _wie_eng(), dt * 6.0)
		m.rotation.y = lerp_angle(m.rotation.y, spieler.blick + PI, minf(1.0, dt * 14.0))
		m.global_position = _platz_in_der_hand(m) + _versatz
	_waehle(dt)


# ---------------------------------------------------------------- Rammen

func rammt(tempo: float) -> bool:
	return tempo > RAMMT_AB


## w = von mir zu ihm, vor = wohin ich renne
func ramme(m: Node3D, w: Vector3, vor: Vector3, tempo: float) -> void:
	var b := Engine.get_process_frames()
	if b != _bild:
		_bild = b
		_gerammt = 0
	if _gerammt >= 3:
		return                   # die anderen im naechsten Bild
	_gerammt += 1
	var f := clampf((tempo - RAMMT_AB) / 11.5, 0.0, 1.0)
	var quer := w - vor * w.dot(vor)
	quer = quer.normalized() if quer.length() > 0.1 else Vector3(vor.z, 0, -vor.x) * (1.0 if randf() < 0.5 else -1.0)
	_stosse(m, vor * (5.5 + 9.0 * f) + quer * (2.5 + 2.0 * f) + Vector3.UP * (3.2 + 2.3 * f), 0.40 + 0.34 * f)
	if _krach_t <= 0.0:
		_krach_t = 0.09
		welt.klang.kurz("ramme", -6.0 + 4.0 * f, randf_range(0.93, 1.07))
		welt.kamera.stoss(0.05 + 0.06 * f)
		welt.geraet.beflecke("ramme")
		welt.menschen.schreck(m.global_position, 12.0)
	spieler.beschmiere(0.035)


func _stosse(m: Node3D, stoss: Vector3, wunde: float) -> void:
	welt.banden.womit = "wucht"
	m.schlag(stoss, true, wunde)
	welt.banden.womit = ""


# ---------------------------------------------------------------- Einschlag

## In der Luft: auf den Gegner zu, den ich mir beim Absprung ausgesucht habe. Zurueck: gewuenschtes Tempo waagrecht,
## INF = frei fliegen. Beim Hinunter faellt er schneller (spieler.gd).
func stuerze() -> Vector3:
	_stuerzt = false
	if not welt.banden.wuetend:
		return Vector3.INF
	if _opfer == null or not is_instance_valid(_opfer) or not _opfer.visible or not _opfer.steht() or _opfer.gehalten:
		_opfer = _sprungziel()
	if _opfer == null:
		return Vector3.INF
	var w: Vector3 = _opfer.global_position - spieler.global_position
	var tief: float = maxf(0.0, -w.y)
	w.y = 0.0
	if w.length() > 16.0:
		_opfer = null
		return Vector3.INF
	var v: float = spieler.velocity.y
	var t := 0.0
	if v > 0.0:
		t = v / 16.0 + sqrt(2.0 * (tief + v * v / 32.0) / 36.0)
	else:
		_stuerzt = v < -1.0
		t = (sqrt(v * v + 72.0 * tief) + v) / 36.0
	return (w / maxf(t, 0.1)).limit_length(17.0)


## Mit Stick: wer dort steht, wohin ich ziehe. Ohne: der naechste. Am liebsten einer, um den viele herumstehen.
func _sprungziel() -> Node3D:
	var p := spieler.global_position
	var zieht: Vector3 = welt.arme.zieht
	var lenkt := zieht.length() > 0.25
	var da: Array = welt.banden.leute.filter(func(m): return m.visible and m.steht() and not m.gehalten and absf(m.global_position.y - p.y) < 14.0 and m.global_position.y < p.y + 1.0)
	var best: Node3D = null
	var wert := 1e9
	for m in da:
		var w: Vector3 = m.global_position - p
		w.y = 0.0
		var l := w.length()
		var a := zieht.angle_to(w) if lenkt and l > 0.5 else 0.0
		if l > (13.0 if lenkt else 8.0) or a > 0.9:
			continue
		var x := l + a * 5.0
		for o in da:
			if o.global_position.distance_squared_to(m.global_position) < 9.0:
				x -= 0.8
		if x < wert:
			wert = x
			best = m
	return best


## Aufgekommen mit v m/s: ein Stoss laeuft nach aussen und wirft alle um. Zurueck: war da jemand?
func einschlag(v: float) -> bool:
	_stuerzt = false
	_opfer = null
	if v < 8.5:
		return false
	var p := spieler.global_position
	# wer nur noch huepft, trifft schwaecher: volle Wucht gibt es alle 3 Sekunden
	var kraft := clampf(_schlag_t / 3.0, 0.3, 1.0)
	var r := clampf(2.5 + (v - 8.0) * 0.16, 2.6, 4.6) * lerpf(0.6, 1.0, kraft)
	var da: Array = []
	for m in welt.menschen.liste:
		if not m.visible or m.gehalten or m.was in ["weg", "schwimmt", "fliegt", "tot"]:
			continue
		var w: Vector3 = m.global_position - p
		var l := Vector2(w.x, w.z).length()
		if absf(w.y) < 1.6 and l < (r if m.bande else r * 0.5):
			da.append([l, m])
	if da.is_empty():
		return false
	da.sort_custom(func(a, b): return a[0] < b[0])
	_welle = {"ort": p, "t": 0.0, "r": r, "s": clampf(v / 17.0, 0.6, 1.3) * lerpf(0.55, 1.0, kraft), "da": da}
	_schlag_t = 0.0
	welt.klang.kurz("einschlag", -1.0, randf_range(0.95, 1.04))
	welt.schaden.boden(p, clampf(0.1 + (v - 9.0) * 0.022, 0.1, 0.45))
	welt.kamera.stoss(0.16)
	welt.geraet.beflecke("einschlag")
	spieler.beschmiere(0.05)
	return true


## Hat eben ein Einschlag den Boden aufgerissen?
func eben() -> bool:
	return _schlag_t < 0.05


## Je Physikschritt (figuren/greifarme.gd takt): der Stoss laeuft nach aussen, hoechstens vier je Schritt.
## Rennend werfe ich auch Autos, Tonnen, Kisten aus dem Weg, ohne langsamer zu werden (sein Wunsch)
func _renne_um(dt: float) -> void:
	for k in _umgerannt.keys():
		_umgerannt[k] -= dt
		if _umgerannt[k] <= 0.0:
			_umgerannt.erase(k)
	var tempo: float = spieler.tempo_jetzt
	if tempo < 7.0 or spieler.anlauf < 0.3:
		return
	var vor := Vector3(sin(spieler.blick), 0, cos(spieler.blick))
	var p := spieler.global_position + Vector3.UP * 0.9
	for a in welt.wracks.suche(p + vor * (1.0 + tempo * 0.03), 1.3):
		var k: Node3D = a.auto.k if a.has("auto") else a.w
		if _umgerannt.has(k):
			continue
		var zur: Vector3 = a.ort - p
		var quer := Vector3(vor.z, 0, -vor.x)
		quer *= signf(quer.dot(zur) + 0.001)
		_umgerannt[k] = 0.5
		welt.wracks.getroffen(k, a.punkt, vor * (tempo * 0.75 + 4.0) + quer * 7.0 + Vector3.UP * 5.0, 0.6, true)
		for w in welt.wracks.lose:           # aus dem Verkehr wurde eben ein loses Auto
			if w.global_position.distance_to(a.ort) < 1.5:
				_umgerannt[w] = 0.5
		welt.klang.kurz("ramme", -4.0, randf_range(0.80, 0.88))
		welt.kamera.stoss(0.14)
	if welt.stadt and spieler.am_boden:
		for d in welt.stadt.dinge_nah(p + vor * 1.3 - Vector3.UP * 0.4, 1.0).slice(0, 2):
			var quer := Vector3(vor.z, 0, -vor.x) * (1.0 if randf() < 0.5 else -1.0)
			welt.stadt.nimm(d, welt).geworfen(vor * tempo * 0.7 + quer * 4.0 + Vector3.UP * 4.0)
			welt.klang.kurz("beule", -8.0, 0.9)


func takt(dt: float) -> void:
	if active:
		_renne_um(dt)
	if _welle.is_empty():
		return
	_welle.t += dt
	var noch := 4
	while noch > 0 and not _welle.da.is_empty() and _welle.da[0][0] <= _welle.t * WELLE + 0.8:
		var e: Array = _welle.da.pop_front()
		var m: Node3D = e[1]
		if not is_instance_valid(m) or m.gehalten or m.was in ["weg", "fliegt"]:
			continue
		if not welt.menschen.strahl(_welle.ort + Vector3.UP, m.mitte(), 1).is_empty():
			continue
		noch -= 1
		var w: Vector3 = m.global_position - _welle.ort
		w.y = 0.0
		w = w.normalized() if w.length() > 0.1 else Vector3(sin(spieler.blick), 0, cos(spieler.blick))
		var nah: float = 1.0 - clampf(e[0] / _welle.r, 0.0, 1.0)
		if m.unten():
			if e[0] < 1.0:
				m.zertreten(w * 2.0)
			continue
		_stosse(m, w * (6.0 + 5.0 * nah) + Vector3.UP * (4.5 + 2.5 * nah), clampf((0.42 + 0.5 * nah) * _welle.s, 0.2, 1.15))
		spieler.beschmiere(0.03)
	if _welle.da.is_empty() or _welle.t > 0.6:
		_welle = {}


# ---------------------------------------------------------------- Haltung

## Was Arme und Ruecken gerade tun sollen
func _waehle(dt: float) -> void:
	var r: Array = []
	var l: Array = []
	var ruecken := Vector2.ZERO
	var rasch := 16.0
	if _schlag_t < 0.30:
		r = UNTEN_R
		l = UNTEN_L
		ruecken = Vector2(0.95, 0.0)
		rasch = 45.0
	elif _wurf_t < 0.30:
		var u := clampf((_wurf_t - 0.02) / 0.09, 0.0, 1.0)
		r = [HOLT[0].slerp(SCHLEUDERT[0].normalized(), u), HOLT[1].slerp(SCHLEUDERT[1].normalized(), u)]
		l = AUSGLEICH
		ruecken = Vector2(0.30 * u, lerpf(-0.5, 0.65, u))
		rasch = 50.0
	elif haelt():
		r = [HALT[0].lerp(HALT_ENG[0], _eng), HALT[1].lerp(HALT_ENG[1], _eng)]
		ruecken = Vector2(-0.05, 0.22 * (1.0 - _eng))
		rasch = 30.0
	elif _griff_t < 0.22:
		r = LANGT
		ruecken = Vector2(0.15, 0.45)
		rasch = 40.0
	elif _stuerzt and not spieler.am_boden:
		r = OBEN_R
		l = OBEN_L
		ruecken = Vector2(-0.25, 0.0)
	elif spieler.anlauf > 0.25 and welt.banden.wuetend and welt.banden.nah(14.0):
		r = RAMMT_R
		l = RAMMT_L
		ruecken = Vector2(0.28, 0.30)
		rasch = 12.0
	if spieler.liegt:
		r = []
		l = []
		ruecken = Vector2.ZERO
	_setze_haltung(r, l, ruecken, rasch, dt)


func _setze_haltung(r: Array, l: Array, ruecken: Vector2, rasch: float, dt: float) -> void:
	var u := 1.0 - exp(-dt * rasch)
	if not r.is_empty():
		_r = [r[0], r[1]] if _stark.x < 0.02 else [_hin(_r[0], r[0], u), _hin(_r[1], r[1], u)]
	if not l.is_empty():
		_l = [l[0], l[1]] if _stark.y < 0.02 else [_hin(_l[0], l[0], u), _hin(_l[1], l[1], u)]
	_ruecken = _ruecken.lerp(ruecken, u)
	_fasst = move_toward(_fasst, 1.0 if haelt() else 0.0, dt * (14.0 if haelt() else 9.0))
	_stark.x = move_toward(_stark.x, 0.0 if r.is_empty() else 1.0, dt * (4.5 if r.is_empty() else rasch * 0.7))
	_stark.y = move_toward(_stark.y, 0.0 if l.is_empty() else 1.0, dt * (4.5 if l.is_empty() else rasch * 0.7))


static func _hin(a: Vector3, b: Vector3, u: float) -> Vector3:
	return a.normalized().slerp(b.normalized(), u)


func _process_modification_with_delta(_dt: float) -> void:
	var sk := get_skeleton()
	if _ruecken.length_squared() > 0.0001:
		var b: int = _knochen.spine_02
		_setze(sk, b, Basis(_zu * Vector3.UP, _ruecken.y) * Basis(_zu * Vector3.RIGHT, _ruecken.x) * sk.get_bone_global_pose(b).basis.orthonormalized(), 1.0)
	if _stark.x > 0.0:
		_arm(sk, "r", _r, smoothstep(0.0, 1.0, _stark.x))
	if _stark.y > 0.0:
		_arm(sk, "l", _l, smoothstep(0.0, 1.0, _stark.y))
	if _stark.x > 0.0:
		if _fasst > 0.0:
			_greife(sk)
		var h := sk.get_bone_global_pose(_knochen.hand_r)
		var g := h.basis.orthonormalized() * _hand_zu
		_hals = h.origin + g.x * HALS.x + g.y * HALS.y


## Die Hand aus der Ruhestellung lernen: wo ist laengs, wo die Flaeche, und wie drehen sich die Finger zum Zugreifen?
func _lerne_hand(sk: Skeleton3D) -> void:
	var t := func(n: String) -> Transform3D: return sk.get_bone_global_rest(sk.find_bone(n + "_r"))
	var h: Transform3D = t.call("hand")
	var lang: Vector3 = (t.call("middle_01").origin - h.origin).normalized()
	var flaeche: Vector3 = (t.call("middle_01").origin - h.origin).cross(t.call("pinky_01").origin - t.call("index_01").origin).normalized()
	flaeche *= signf(flaeche.dot(t.call("thumb_03").origin - t.call("index_01").origin))
	flaeche = flaeche.slide(lang).normalized()
	_hand_zu = h.basis.orthonormalized().inverse() * Basis(lang, flaeche, lang.cross(flaeche))
	for f: String in ["index", "middle", "ring", "pinky"]:
		for i in 3:
			var b := sk.find_bone("%s_0%d_r" % [f, i + 1])
			var achse: Vector3 = sk.get_bone_global_rest(b).basis.orthonormalized().inverse() * lang.cross(flaeche)
			_finger[b] = sk.get_bone_rest(b).basis.get_rotation_quaternion() * Quaternion(achse.normalized(), [0.22, 0.72, 0.62][i])
	# der Daumen greift auf der anderen Seite herum
	var auf: Vector3 = (t.call("index_01").origin - t.call("pinky_01").origin).slide(lang).slide(flaeche).normalized()
	var eltern: Basis = h.basis.orthonormalized()
	var ziele := [flaeche * 0.85 + lang * 0.45 + auf * 0.35, flaeche * 0.70 + lang * 0.75, lang * 0.95 + flaeche * 0.15]
	for i in 3:
		var b := sk.find_bone("thumb_0%d_r" % (i + 1))
		var global_ := eltern * Basis(sk.get_bone_rest(b).basis.get_rotation_quaternion())
		var ist: Vector3 = global_ * (sk.get_bone_rest(sk.find_bone("thumb_0%d_r" % (i + 2))).origin if i < 2 else sk.get_bone_rest(b).origin)
		global_ = Basis(Quaternion(ist.normalized(), (ziele[i] as Vector3).normalized())) * global_
		_finger[b] = (eltern.inverse() * global_).get_rotation_quaternion()
		eltern = global_


func _greife(sk: Skeleton3D) -> void:
	var lang := (_zu * GRIFF_HAND).normalized()
	var flaeche := (_zu * GRIFF_FLAECHE).slide(lang).normalized()
	_setze(sk, _knochen.hand_r, Basis(lang, flaeche, lang.cross(flaeche)) * _hand_zu.inverse(), _fasst)
	for b: int in _finger:
		sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b).slerp(_finger[b], _fasst))


func _arm(sk: Skeleton3D, s: String, soll: Array, wie: float) -> void:
	_ziele(sk, _knochen["upperarm_" + s], _knochen["lowerarm_" + s], _zu * (soll[0] as Vector3), wie)
	_ziele(sk, _knochen["lowerarm_" + s], _knochen["hand_" + s], _zu * (soll[1] as Vector3), wie)


func _ziele(sk: Skeleton3D, b: int, kind: int, hin: Vector3, wie: float) -> void:
	var t := sk.get_bone_global_pose(b)
	var ist := (sk.get_bone_global_pose(kind).origin - t.origin).normalized()
	_setze(sk, b, Basis(Quaternion(ist, hin.normalized())) * t.basis.orthonormalized(), wie)


func _setze(sk: Skeleton3D, b: int, neu: Basis, wie: float) -> void:
	var eltern := sk.get_bone_global_pose(sk.get_bone_parent(b)).basis.orthonormalized()
	var q := (eltern.inverse() * neu).get_rotation_quaternion()
	sk.set_bone_pose_rotation(b, q if wie >= 1.0 else sk.get_bone_pose_rotation(b).slerp(q, wie))
