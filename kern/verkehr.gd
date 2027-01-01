extends Node3D
## Der Verkehr: Autos fahren rechts auf zwei Spuren je Richtung, biegen ab, halten an Ampeln und Stoppschildern,
## halten Abstand und bremsen vor Menschen. Strassennetz: stadt/plan.gd (kreuzung, strasse).
## Ein Auto ist entweder auf der Strasse von Kreuzung k in Richtung r (s = Meter ab Kreuzungsmitte)
## oder in einer Kreuzung (kurve: Bogen von p0 ueber p1 nach p2).

const Plan := preload("res://stadt/plan.gd")
const Auto := preload("res://stadt/auto.gd")

const HOECHSTENS := 28
const SPUREN := [1.9, 5.6]       # Abstand der Spurmitte von der Strassenmitte (0 = innen)
const INNEN := 9.0               # so weit vor der Mitte beginnt der Bogen
const LINIE := 16.9              # Haltelinie ab Mitte der Kreuzung
const WEIT := 150.0
const LANGSAM := ["wohnrand", "siedlung", "villen"]
const WEG := 185.0
const RICHTUNG := [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)]
const SCHRITT := [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]
# Ampel: beide Achsen nacheinander gruen
const GRUEN := 12.0
const GELB := 2.5
const RAEUMEN := 1.5
const HALB := GRUEN + GELB + RAEUMEN
const ROT_ := Color(1.0, 0.12, 0.08)
const GELB_ := Color(1.0, 0.68, 0.1)
const GRUEN_ := Color(0.15, 1.0, 0.45)
const LEER := Transform3D(Vector3(0.0001, 0, 0), Vector3(0, 0.0001, 0), Vector3(0, 0, 0.0001), Vector3(0, -30, 0))
const HALBE := Basis(Vector3(0.5, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1))
const ORANGE := Color(1.0, 0.5, 0.05)

var welt: Node3D
var autos: Array = []
var zeit := 0.0
var feste_zahl := -1             # fuer Pruefungen
var _raeder: MultiMesh
var _lichter: MultiMesh          # je Auto: 2 Bremslichter, 2 Blinker
var _ampeln: MultiMesh
var _lampen: Array = []          # [Ort, Blick, Kreuzung, Achse]
var _takt := -1
var _an: Array[bool] = []        # welche Lichter gerade zu sehen sind
var _neu_t := 0.0
var _nr := 0
var _letztes := -1
var _rest := 0.0
var _gezeigt: Array = []         # wessen Raeder und Lichter an dieser Stelle gemalt sind
var _blinkte := false
var _motoren: Array = []
var _brumm: AudioStream          # normaler Motor
var _v8: AudioStreamOggVorbis    # Sportwagen
var _hupe_t := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_raeder = _multi(Auto.rad(), HOECHSTENS * 4, false)
	var licht := BoxMesh.new()
	licht.size = Vector3(0.3, 0.15, 0.04)
	var hell := StandardMaterial3D.new()
	hell.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hell.vertex_color_use_as_albedo = true
	licht.material = hell
	_lichter = _multi(licht, HOECHSTENS * 4, true)
	var lampe := BoxMesh.new()
	lampe.size = Vector3(0.2, 0.2, 0.03)
	lampe.material = hell
	_ampeln = _multi(lampe, 160, true)
	_an.resize(HOECHSTENS * 4)
	_an.fill(true)
	var ton: AudioStreamWAV = load("res://ton/motor.wav")
	_brumm = ton
	for i in 2:
		var a := AudioStreamPlayer.new()
		a.stream = ton
		a.volume_db = -60.0
		add_child(a)
		_motoren.append(a)
	_v8 = load("res://ton/motor_sport_1.ogg")
	_v8.loop = true
	for i in HOECHSTENS:
		_neues(true)


func _multi(netz: Mesh, zahl: int, bunt: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = bunt
	mm.mesh = netz
	mm.instance_count = zahl
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-5000, -20, -5000), Vector3(10000, 60, 10000))
	add_child(mi)
	return mm


## Waehrend der Belastungsprobe und fuer Werkzeuge: alle weg.
func ruhe(ja: bool) -> void:
	visible = not ja
	set_physics_process(not ja)
	for a in autos:
		a.k.collision_layer = 0 if ja else 16
	if ja:
		welt.wracks.leere()
	for m in _motoren:
		m.stop()


# ---------------------------------------------------------------- Ampeln

func _uhr(k: Vector2i) -> float:
	return fposmod(zeit + posmod(k.x * 7 + k.y * 11, 8) * 4.0, HALB * 2.0)


## 0 = rot, 1 = gelb, 2 = gruen. achse 0: Verkehr laengs Z, 1: laengs X
func ampel(k: Vector2i, achse: int) -> int:
	var t := fposmod(_uhr(k) - achse * HALB, HALB * 2.0)
	return 2 if t < GRUEN else (1 if t < GRUEN + GELB else 0)


## Darf man jetzt von a nach b ueber den Zebrastreifen gehen?
func darf_queren(a: Vector3, b: Vector3) -> bool:
	if not visible:
		return true
	var m := (a + b) * 0.5
	var k := Plan.kreuzung_bei(m)
	var achse := 0 if absf(b.x - a.x) > absf(b.z - a.z) else 1      # die Strasse, die ich quere
	if Plan.hat_ampel(k):
		# die Strasse hat eben Rot bekommen: genug Zeit
		var t := fposmod(_uhr(k) - achse * HALB, HALB * 2.0) - GRUEN - GELB
		if t < 0.6 or t > 5.0:
			return false
	for e in autos:
		# steht eins auf dem Streifen?
		var d: Vector3 = m - e.ort
		if absf(d.x) + absf(d.z) < 14.0 and e.v < 1.5:
			var auf: Vector3 = a - e.ort
			var bis_: Vector3 = b - e.ort
			var q := rechts(e.h)
			if (absf(d.dot(e.h)) < e.lang + 0.5 and signf(auf.dot(q)) != signf(bis_.dot(q))) or (absf(d.dot(q)) < 1.4 and signf(auf.dot(e.h)) != signf(bis_.dot(e.h))):
				return false
	if Plan.hat_ampel(k):
		return true
	for e in autos:
		if (e.r % 2) == achse or e.kurve:
			var w: Vector3 = m - e.ort
			var vor: float = w.dot(e.h)
			if vor > -1.0 and vor < 26.0 and absf(w.cross(e.h).y) < 9.0 and (e.v > 1.5 or e.frei or e.kurve):
				return false
	return true


## Laeuft jemand von p in Richtung r gleich in ein Auto hinein?
func versperrt(p: Vector3, r: Vector3) -> bool:
	if not visible or ueber_strasse(p) > 1.0:
		return false
	for e in autos:
		var w: Vector3 = p - e.ort
		if absf(w.x) + absf(w.z) > 7.0:
			continue
		var q := rechts(e.h)
		var n := w + r * 0.6
		# nur wenn er naeher herankaeme (wer schon daran klebt, darf weg)
		if absf(n.dot(e.h)) < e.lang + 0.25 and absf(n.dot(q)) < 1.2 and w.dot(r) < 0.0:
			return true
	return false


func _zeige_ampeln() -> void:
	if welt.stadt.ampeln_neu:
		welt.stadt.ampeln_neu = false
		_lampen.clear()
		for z in welt.stadt.ampeln:
			for l in welt.stadt.ampeln[z]:
				_lampen.append([l[0], l[1], Plan.kreuzung_bei(l[0]), 0 if absf(l[1].z) > 0.5 else 1])
		if _lampen.size() > _ampeln.instance_count:
			_ampeln.instance_count = _lampen.size() + 40
		_ampeln.visible_instance_count = _lampen.size()
		_takt = -1
	var jetzt := int(zeit * 4.0)
	if jetzt == _takt:
		return
	_takt = jetzt
	for i in _lampen.size():
		var l: Array = _lampen[i]
		var f := ampel(l[2], l[3])
		_ampeln.set_instance_transform(i, Transform3D(Basis.looking_at(l[1]), l[0] + Vector3.UP * (0.28 - 0.28 * (2 if f == 2 else f))))
		_ampeln.set_instance_color(i, [ROT_, GELB_, GRUEN_][f])


# ---------------------------------------------------------------- Aufstellen

func soll() -> int:
	if feste_zahl >= 0:
		return feste_zahl
	# wird es zaeh, nehmen sie genauso ab wie die Menschen
	return roundi(HOECHSTENS * float(welt.menschen.soll) / welt.menschen.HOECHSTENS) - (welt.wracks.lose.size() if welt.wracks else 0)


func _neues(am_anfang := false) -> void:
	var k := AnimatableBody3D.new()
	k.collision_layer = 16
	k.collision_mask = 0
	k.sync_to_physics = false
	k.add_to_group("auto")
	var mi := MeshInstance3D.new()
	mi.visibility_range_end = 230.0
	k.add_child(mi)
	add_child(k)
	var e := {"k": k, "mi": mi, "art": "", "lang": 0.0, "hoch": 0.0, "licht": 0.0,
		"kn": Vector2i.ZERO, "r": 0, "l": 0, "s": 50.0, "v": 0.0, "will": 10.0, "nr": randi() % 6,
		"kurve": false, "p0": Vector3.ZERO, "p1": Vector3.ZERO, "p2": Vector3.ZERO, "u": 0.0, "nach": 0, "frei": false,
		"ort": Vector3.ZERO, "h": Vector3.FORWARD, "ziel_v": 0.0, "bremst": false, "dreh": 0.0, "halt_t": 0.0, "steht": 0.0, "geist": 0.0, "ungeduld": 0.0, "sperrt": false, "zu": false, "hinter": null,
		"bild": null, "farbe": Color.WHITE, "seit": 0.0, "wrack": false, "rest": 0.0, "neu": true}
	_form(e, _art(false))
	autos.append(e)
	if not _stelle(e, am_anfang):
		autos.pop_back()
		k.queue_free()


## Zufaellige Autosorte; reich = im Reichenviertel (stadt/villen.gd)
func _art(reich: bool) -> String:
	var w := randf()
	if reich:
		return "sport" if w < 0.42 else ("luxus" if w < 0.74 else "gelaende")
	return "limousine" if w < 0.33 else ("kombi" if w < 0.49 else ("gelaende" if w < 0.65 else ("taxi" if w < 0.8 else ("lieferwagen" if w < 0.9 else ("pritsche" if w < 0.98 else "sport")))))


## Bild und Koerper zur Sorte
func _form(e: Dictionary, art: String) -> void:
	var farbe := randi()
	var masse: Dictionary = Auto.ARTEN[art]
	e.art = art
	e.lang = masse.lang
	e.hoch = masse.hoch
	e.licht = masse.licht
	e.farbe = Color.html(Auto.farbe(art, farbe))
	e.mi.mesh = Auto.modell(art, farbe)
	for c in e.k.get_children():
		if c is CollisionShape3D:
			e.k.remove_child(c)
			c.free()
	# Unterteil und Kabine, damit man auf Haube und Dach stehen kann
	var teile := [[Vector3(0, 1.05, 0), Vector3(1.8, 2.0, masse.lang * 2.0)]] if art == "lieferwagen" else [
		[Vector3(0, 0.55, 0), Vector3(1.8, 0.84 * (1.15 if art == "gelaende" else (0.8 if art == "sport" else 1.0)), masse.lang * 2.0)],
		[Vector3(0, masse.hoch * 0.5 + 0.2, 0.0 if art == "pritsche" else -0.5), Vector3(1.6, masse.hoch - 0.4, 1.3 if art == "pritsche" else 2.0)]]
	for t in teile:
		var form := CollisionShape3D.new()
		form.shape = BoxShape3D.new()
		form.shape.size = t[1]
		form.position = t[0]
		e.k.add_child(form)


## Dieses Auto ist kein Verkehr mehr (kern/wracks.gd uebernimmt es).
func raus(e: Dictionary) -> void:
	_vergiss(e)
	for i in autos.size():
		if is_same(autos[i], e):
			autos.remove_at(i)
			break
	e.k.queue_free()
	_neu_t = 6.0            # Ersatz kommt erst spaeter


## Niemand soll mehr hinter e warten (Kreise aus Verweisen loesen).
func _vergiss(e: Dictionary) -> void:
	e.hinter = null
	for a in autos:
		if a.hinter != null and is_same(a.hinter, e):
			a.hinter = null


func _stelle(e: Dictionary, am_anfang: bool) -> bool:
	var p: Vector3 = welt.spieler.global_position
	var mitte := Plan.kreuzung_bei(p)
	for versuch in 40:
		var kn := mitte + Vector2i(randi_range(-2, 1), randi_range(-2, 1))
		var r := randi() % 4
		if not Plan.strasse(kn, r):
			continue
		var l := randi() % 2
		var s := randf_range(24.0, 98.0)
		var o := _ort(kn, r, l, s)
		var d := Vector2(o.x - p.x, o.z - p.z).length()
		if d > WEIT or d < (14.0 if am_anfang else 45.0):
			continue
		# nicht vor meinen Augen auftauchen: weit weg, hinter mir oder hinter Haeusern
		if not am_anfang and d < 120.0 and welt.kamera.is_position_in_frustum(o + Vector3.UP) and welt.menschen._einsehbar(o):
			continue
		if autos.any(func(a): return not is_same(a, e) and a.ort.distance_squared_to(o) < 130.0):
			continue
		if welt.wracks and (welt.wracks.im_weg(o, RICHTUNG[r]) < 14.0 or welt.wracks.im_weg(o, -RICHTUNG[r]) < 3.0):
			continue
		if e.bild != null:           # woanders faehrt es wieder heil
			e.bild.queue_free()
			e.bild = null
			e.mi.visible = true
		# oben am Huegel faehrt nur Teures, Teures sonst selten
		var reich := Plan.leute(kn) == "villen"
		if reich != (e.art in ["sport", "luxus"]) and not (reich and e.art == "gelaende") or e.art == "luxus" and not reich:
			_form(e, _art(reich))
		e.seit = 0.0
		e.wrack = false
		e.kn = kn
		e.r = r
		e.l = l
		e.s = s
		e.will = randf_range(8.5, 12.0) if not Plan.leute(kn) in LANGSAM else randf_range(7.0, 9.5)
		e.v = e.will * 0.8
		e.kurve = false
		e.frei = false
		e.halt_t = 0.0
		e.steht = 0.0
		e.geist = 0.0
		e.ziel_v = e.will
		e.nach = _waehle(e)
		_setze(e, o, RICHTUNG[r])
		return true
	return false


static func rechts(h: Vector3) -> Vector3:
	return Vector3(-h.z, 0, h.x)


static func _ort(kn: Vector2i, r: int, l: int, s: float) -> Vector3:
	var h: Vector3 = RICHTUNG[r]
	var o := Plan.kreuzung(kn) + h * s + rechts(h) * float(SPUREN[l])
	o.y = Plan.hang(o.x, o.z)
	return o


## Wohin an der naechsten Kreuzung? Rechte Spur: geradeaus oder rechts, linke: geradeaus oder links.
func _waehle(e: Dictionary) -> int:
	var k: Vector2i = e.kn + SCHRITT[e.r]
	var gut := []
	var rechts_ := posmod(e.r - 1, 4)
	var links := posmod(e.r + 1, 4)
	if Plan.strasse(k, e.r):
		gut += [e.r, e.r]
	var ab: int = links if e.l == 0 else rechts_
	if Plan.strasse(k, ab):
		gut.append(ab)
	if gut.is_empty():
		gut = [rechts_ if Plan.strasse(k, rechts_) else links]
	return gut.pick_random()


# ---------------------------------------------------------------- Fahren

func _physics_process(delta: float) -> void:
	# laufen zwei Physikschritte in einem Bild, reicht hier einer
	_rest += delta
	if Engine.get_process_frames() == _letztes:
		return
	_letztes = Engine.get_process_frames()
	delta = _rest
	_rest = 0.0
	zeit += delta
	_nr += 1
	_hupe_t -= delta
	_zeige_ampeln()
	_neu_t -= delta
	if autos.size() < soll() and _neu_t <= 0.0:
		_neu_t = 0.25
		_neues()
	var ich: Vector3 = welt.spieler.global_position
	var kam: Vector3 = welt.kamera.global_position
	for i in range(autos.size() - 1, -1, -1):
		var e: Dictionary = autos[i]
		var d := Vector2(e.ort.x - ich.x, e.ort.z - ich.z).length()
		var takt := 4 if d < 70.0 else 7        # fern denken sie seltener
		if (_nr + i) % takt == 0:
			_denke(e, delta * takt)
		# weit weg reicht jedes zweite Bild
		e.rest += delta
		if d < 65.0 or (_nr + i) % 2 == 0:
			_fahre(e, e.rest)
			e.rest = 0.0
		if (_nr + i) % 20 == 0:
			var weg: bool = d > WEG or e.steht > (10.0 if e.wrack else 45.0) and not welt.kamera.is_position_in_frustum(e.ort) and d > 30.0
			if weg:
				_vergiss(e)
				if autos.size() > soll() or not _stelle(e, false) and d > WEG + 60.0:
					e.k.queue_free()
					autos.remove_at(i)
					continue
			var nah: bool = e.ort.distance_to(kam) < 45.0
			e.mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if nah else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_zeichne()
	_klang(delta, ich)


## Wie schnell darf ich, damit ich nach "weg" Metern stehe?
static func _bremsweg(weg: float) -> float:
	return sqrt(maxf(0.0, weg) * 2.0 * 3.2)


func _denke(e: Dictionary, dt: float) -> void:
	var v: float = e.will
	var h: Vector3 = e.h
	var quer := rechts(h)
	var o: Vector3 = e.ort
	var halb: float = e.lang
	e.geist = maxf(0.0, e.geist - dt)
	# --- Kreuzung
	if e.kurve:
		if e.nach != e.r:
			v = minf(v, 5.2)
	else:
		var bis: float = Plan.RASTER - LINIE - halb - e.s
		if e.nach != e.r:
			v = minf(v, sqrt(5.2 * 5.2 + maxf(0.0, bis + 6.0) * 5.0))
		if e.frei and bis > 0.0 and Plan.hat_ampel(e.kn + SCHRITT[e.r]) and ampel(e.kn + SCHRITT[e.r], e.r % 2) == 0:
			e.frei = false       # aufgehalten worden, inzwischen ist Rot
		if e.frei and e.sperrt and e.steht > 2.0:
			e.frei = false       # jemand steht vor mir: die anderen duerfen solange fahren
		if not e.frei and bis < 40.0:
			if bis < -1.5 and e.steht < 1.0 or _darf(e, bis, dt):
				e.frei = bis < 1.5 or bis < e.v * e.v / 9.0
			else:
				v = minf(v, _bremsweg(bis))
	# --- andere Autos
	var wartet_auf := 60.0
	var hinter: Variant = null
	# beim Abbiegen zaehlt der Weg im Bogen: dahinter kann schon einer stehen
	var ecke: Vector2i = e.kn + SCHRITT[e.r]
	var im_bogen := 99.0
	if e.kurve or e.frei:
		var bogen: float = (_ort(ecke, e.nach, e.l, INNEN) - _ort(e.kn, e.r, e.l, Plan.RASTER - INNEN)).length() * 1.1
		im_bogen = bogen * (1.0 - e.u) if e.kurve else bogen + Plan.RASTER - INNEN - e.s
	if e.geist <= 0.0:
		for a in autos:
			if is_same(a, e):
				continue
			if im_bogen < 40.0 and not a.kurve and a.kn == ecke and a.r == e.nach and a.l == e.l and a.s < 30.0:
				var frei_: float = im_bogen + a.s - INNEN - halb - a.lang - 1.6
				if frei_ < wartet_auf:
					wartet_auf = frei_
					hinter = a
				continue
			var w: Vector3 = a.ort - o
			if absf(w.x) + absf(w.z) > 45.0:
				continue
			var vor := w.dot(h)
			if vor <= 0.0 or absf(w.dot(quer)) > 1.95 or a.h.dot(h) < -0.3:
				continue
			var platz: float = vor - halb - a.lang - 1.6
			if platz < wartet_auf:
				wartet_auf = platz
				hinter = a
		v = minf(v, _bremsweg(wartet_auf))
		# vorn haelt jemand den Verkehr auf (ich stehe auf der Strasse): rechtzeitig auf die andere Spur
		if hinter != null and hinter.sperrt and hinter.steht > 3.0 and wartet_auf > 5.0 and wartet_auf < 25.0 \
				and not e.kurve and not e.frei and absf(e.seit) < 0.01:
			_andere_spur(e)
	# --- Wracks: anhalten oder auf die andere Spur
	var wrack: float = welt.wracks.im_weg(o, RICHTUNG[e.r] if not e.kurve else h) - halb - 5.0 if absf(e.seit) < 0.4 else 60.0
	if wrack < 20.0 and not e.kurve and not e.frei and absf(e.seit) < 0.01 and _andere_spur(e):
		wrack = 60.0
	e.wrack = wrack < 3.0 or hinter != null and hinter.wrack
	v = minf(v, _bremsweg(wrack))
	# --- Menschen und ich
	var mensch := 60.0
	for m in welt.menschen.liste:
		var p: Vector3 = m.position
		if absf(p.x - o.x) + absf(p.z - o.z) > 32.0 or m.gehalten or not m.visible or m.was == "tot" or ueber_strasse(p) > 1.4:
			continue
		var f := _im_weg(e, p, m.v if m.was == "fliegt" else m.laufweg() * (1.4 if e.v < 3.0 else 1.0) / 0.6)
		mensch = minf(mensch, f)
	var sp: CharacterBody3D = welt.spieler
	if absf(ueber_strasse(sp.position)) < 1.0 and sp.hoch < 0.8 and not welt.arme.steuert():
		var f := _im_weg(e, sp.position, sp.velocity)
		if f < 5.0 and e.v < 1.0:
			e.ungeduld += dt
			if e.ungeduld > 2.2 and _hupe_t <= 0.0:
				_hupe_t = randf_range(3.0, 7.0)
				e.ungeduld = 0.0
				welt.menschen.ton("hupe", o, -12.0)
		mensch = minf(mensch, f)
	v = minf(v, _bremsweg(mensch))
	e.ziel_v = v
	e.sperrt = mensch < 10.0
	e.hinter = hinter if wartet_auf < 2.0 else null
	# festgefahren (zwei warten aufeinander): einer faehrt einfach weiter
	e.steht = e.steht + dt if e.v < 0.2 else 0.0
	if e.steht > 14.0 and e.hinter != null and not e.sperrt and (e.kurve or e.frei) and _im_kreis(e):
		e.geist = 2.5
		e.steht = 0.0


## Ist die andere Spur neben mir und voraus frei? Dann dorthin wechseln.
func _andere_spur(e: Dictionary) -> bool:
	if e.s < INNEN + 1.0 or e.s > Plan.RASTER - LINIE - e.lang - 9.0:
		return false
	var h: Vector3 = RICHTUNG[e.r]
	var l: int = 1 - e.l
	var o := _ort(e.kn, e.r, l, e.s)
	if welt.wracks.im_weg(o - h * 3.0, h) < 24.0:
		return false
	for a in autos:
		if is_same(a, e) or a.h.dot(h) < 0.3:
			continue
		var w: Vector3 = a.ort - o
		var vor := w.dot(h)
		if absf(w.dot(rechts(h))) < 2.0 and vor > -9.0 - a.v * 0.8 and vor < 10.0:
			return false
	e.seit = float(SPUREN[e.l]) - float(SPUREN[l])
	e.l = l
	e.nach = _waehle(e)
	return true


## Warten hier Autos im Kreis aufeinander? (Nicht: vorn steht jemand oder ist Rot.)
func _im_kreis(e: Dictionary) -> bool:
	var a: Variant = e.hinter
	for i in 12:
		if a == null:
			return false
		if is_same(a, e):
			return true
		a = a.hinter
	return true


## So viele Meter bis zu jemandem, der vor dem Auto ist (60 = keiner). Auch, wer gleich hineinlaeuft.
func _im_weg(e: Dictionary, p: Vector3, tempo: Vector3) -> float:
	var w: Vector3 = p - e.ort
	if absf(w.x) + absf(w.z) > 32.0:
		return 60.0
	var h: Vector3 = e.h
	var vor := w.dot(h)
	if vor < e.lang * 0.6 or vor > 28.0:
		return 60.0
	var quer := w.dot(rechts(h))
	var bald := quer + tempo.dot(rechts(h)) * 0.6
	if minf(absf(quer), absf(bald)) > 1.55 and signf(quer) == signf(bald):
		return 60.0
	return vor - e.lang - 1.8


## Darf das Auto in die Kreuzung? bis = Meter bis zur Haltelinie
func _darf(e: Dictionary, bis: float, dt: float) -> bool:
	var k: Vector2i = e.kn + SCHRITT[e.r]
	var schild := not Plan.hat_ampel(k)
	e.zu = false
	if not schild:
		var f := ampel(k, e.r % 2)
		# bei Gelb nur noch, wer nicht mehr gut halten kann und es bis Rot schafft
		var rest := GRUEN + GELB - fposmod(_uhr(k) - (e.r % 2) * HALB, HALB * 2.0)
		if f == 0 or f == 1 and (bis > e.v * e.v / 10.0 or rest * e.v < bis + 2.0):
			return false
	else:
		# Stoppschild: erst ganz anhalten, dann einer nach dem anderen
		if bis > 1.2 or e.v > 0.4:
			return false
		e.halt_t += dt
		if e.halt_t < 0.9:
			return false
	if bis > 14.0:
		return true
	var links: bool = posmod(e.r + 1, 4) == e.nach
	var raus := _ort(k, e.nach, e.l, INNEN + 8.0)
	var gegen := posmod(e.r + 2, 4)
	for a in autos:
		if is_same(a, e):
			continue
		var in_kreuzung: bool = (a.kurve or a.frei) and a.kn + SCHRITT[a.r] == k
		if in_kreuzung:
			# von der Seite kommend, oder am Stoppschild ueberhaupt
			if a.r % 2 != e.r % 2 or not Plan.hat_ampel(k) and a.r != e.r:
				return false
			# Linksabbieger und Gegenverkehr nie zugleich, egal wer zuerst da war
			if a.r == gegen and links != (a.nach == posmod(a.r + 1, 4)) and not (a.kurve and a.u > 0.85):
				if links or a.nach == posmod(a.r + 1, 4) and a.nach != a.r:
					return false
		# Linksabbieger lassen den Gegenverkehr durch
		if links and not a.kurve and a.r == gegen and a.kn + SCHRITT[a.r] == k and a.nach != posmod(a.r + 1, 4) \
				and Plan.hat_ampel(k) and a.v > 1.0 and Plan.RASTER - INNEN - a.s < maxf(a.v, a.ziel_v) * 5.5:
			return false
		# Kreuzung nicht zustellen: dahinter muss Platz sein
		if a.v < 2.0 and a.h.dot(RICHTUNG[e.nach]) > 0.7 and (a.ort.distance_to(raus) < a.lang + e.lang + 1.0 \
				or not a.kurve and a.kn == k and a.r == e.nach and a.l == e.l and a.s < INNEN + 8.0):
			e.zu = true
			return false
		# Stoppschild: wer deutlich laenger wartet, kommt zuerst (ausser er kann gerade nicht)
		if schild and not a.frei and not a.kurve and not a.zu and not a.sperrt and a.kn + SCHRITT[a.r] == k and a.halt_t > e.halt_t + 3.0 and a.r != e.r:
			return false
	return true


func _fahre(e: Dictionary, dt: float) -> void:
	var alt: float = e.v
	if e.ziel_v < e.v:
		e.v = maxf(e.ziel_v, e.v - (9.0 if e.v - e.ziel_v > 2.0 else 4.5) * dt)
	else:
		e.v = minf(e.ziel_v, e.v + 2.6 * dt)
	var hell: bool = e.v < alt - 0.02 or e.v < 0.3
	e.neu = e.neu or e.v >= 0.001 or hell != e.bremst
	e.bremst = hell
	var weg: float = e.v * dt
	e.dreh = fposmod(e.dreh + weg / Auto.RAD, TAU)
	if e.v < 0.001:
		return
	if not e.kurve:
		e.s += weg
		if e.s < Plan.RASTER - INNEN:
			var h0: Vector3 = RICHTUNG[e.r]
			var seitlich: float = signf(e.seit) * minf(absf(e.seit), 1.0)
			e.seit = move_toward(e.seit, 0.0, weg * 0.7 * minf(1.0, absf(e.seit) + 0.15))
			_setze(e, _ort(e.kn, e.r, e.l, e.s) + rechts(h0) * float(e.seit), (h0 - rechts(h0) * seitlich * 0.6).normalized())
			return
		e.seit = 0.0
		# hinein in den Bogen
		var k: Vector2i = e.kn + SCHRITT[e.r]
		e.kurve = true
		e.u = 0.0
		e.p0 = _ort(e.kn, e.r, e.l, Plan.RASTER - INNEN)
		e.p2 = _ort(k, e.nach, e.l, INNEN)
		var h: Vector3 = RICHTUNG[e.r]
		e.p1 = (e.p0 + e.p2) * 0.5 if e.nach == e.r else e.p0 + h * (e.p2 - e.p0).dot(h)
	var u: float = e.u
	var ab: Vector3 = (e.p1 - e.p0) * 2.0 * (1.0 - u) + (e.p2 - e.p1) * 2.0 * u
	e.u += weg / maxf(ab.length(), 0.5)
	if e.u >= 1.0:
		e.kn += SCHRITT[e.r]
		e.r = e.nach
		e.s = INNEN
		e.kurve = false
		e.frei = false
		e.halt_t = 0.0
		e.will = randf_range(8.5, 12.0) if not Plan.leute(e.kn) in LANGSAM else randf_range(7.0, 9.5)
		e.nach = _waehle(e)
		_setze(e, _ort(e.kn, e.r, e.l, e.s), RICHTUNG[e.r])
		return
	u = e.u
	var p: Vector3 = e.p0 * (1.0 - u) * (1.0 - u) + e.p1 * 2.0 * u * (1.0 - u) + e.p2 * u * u
	_setze(e, p, ((e.p1 - e.p0) * (1.0 - u) + (e.p2 - e.p1) * u).normalized())


func _setze(e: Dictionary, p: Vector3, h: Vector3) -> void:
	e.h = h
	if absf(p.z) < Plan.HUEGEL_Z - 4.0:
		e.ort = p
		e.neu = true
		e.k.transform = Transform3D(Basis(Vector3.UP, atan2(h.x, h.z)), p)
		return
	# am Huegel: nach der Steigung kippen
	var vorn := Plan.hang(p.x + h.x * 1.32, p.z + h.z * 1.32)
	var hinten := Plan.hang(p.x - h.x * 1.32, p.z - h.z * 1.32)
	p.y = (vorn + hinten) * 0.5
	e.neu = true
	e.ort = p
	var f := Vector3(h.x, (vorn - hinten) / 2.64, h.z).normalized()
	var x := Vector3.UP.cross(h).normalized()
	e.k.transform = Transform3D(Basis(x, f.cross(x), f), p)


## So hoch ist p ueber der Strasse.
static func ueber_strasse(p: Vector3) -> float:
	return p.y - Plan.hang(p.x, p.z)


# ---------------------------------------------------------------- Zusammenstoesse mit mir und den Menschen

## Nach dem Schritt der Figur: die Arme heben mich ueber Autos, und wer angefahren wird, fliegt.
func um_mich() -> void:
	if not visible:
		return
	var sp: CharacterBody3D = welt.spieler
	var p := sp.position
	var hoch := ueber_strasse(p)
	var tempo := Vector2(sp.velocity.x, sp.velocity.z).length()
	var vor := Vector3(sp.velocity.x, 0, sp.velocity.z).normalized() if tempo > 0.5 else Vector3.ZERO
	_ueber_wracks(sp, p, vor, tempo)
	var nr := 0
	for e in autos:
		nr += 1
		var w: Vector3 = e.ort - p
		if absf(w.x) + absf(w.z) < 16.0:
			# Rennen auf den Armen: rechtzeitig hoeher
			if (sp.getragen > 0.0 or sp.hoch > 0.5) and tempo > 3.0 and hoch < 1.0:
				var laengs := w.dot(vor)
				if laengs > -3.0 and laengs < 3.0 + tempo * 0.4 and absf(w.dot(rechts(vor))) < 3.0:
					sp.ueber = true
			elif e.v > 3.5 and hoch < 0.9 and hoch > -0.5 and sp.hoch < 0.6 and not welt.arme.steuert() and _beruehrt(e, p, 0.5):
				sp.angefahren(e.h * e.v)
				e.v *= 0.35
				welt.klang.kurz("beule", -5.0, randf_range(0.85, 1.0))
				welt.klang.kurz("koerper", -6.0)
				welt.kamera.stoss(0.15)
		if e.v > 3.0 and (_nr + nr) % 3 == 0:
			var wo: Vector3 = e.ort
			for m in welt.menschen.liste:
				if absf(m.position.x - wo.x) > 4.5:
					continue
				if absf(m.position.y - e.ort.y) < 1.0 and (m.steht() or m.unten() and m._hieb_t <= 0.0) and absf(m.position.x - e.ort.x) + absf(m.position.z - e.ort.z) < 4.5 and _beruehrt(e, m.position, 0.3):
					if m.bande:
						m.bande.fremd = 0.3   # das war nicht ich
					if m.unten():             # ueberrollt
						m.schlag(e.h * e.v * 0.35 + Vector3.UP * 1.5, true, clampf(e.v / 14.0, 0.3, 0.9))
						m._hieb_t = 1.2
						welt.menschen.ton("koerper", e.ort, -8.0)
						continue
					m.schlag(e.h * e.v * 0.8 + Vector3.UP * 3.0, true, clampf(e.v / 12.0, 0.2, 1.0))
					e.v *= 0.4
					welt.menschen.ton("beule", e.ort, -7.0)
					welt.menschen.ton("koerper", e.ort, -8.0)


## Wracks: auf den Armen auch darueber.
func _ueber_wracks(sp: CharacterBody3D, p: Vector3, vor: Vector3, tempo: float) -> void:
	if (sp.getragen > 0.0 or sp.hoch > 0.5) and tempo > 3.0:
		for w in welt.wracks.lose:
			var d: Vector3 = w.global_position - p
			if not w.gehalten and absf(d.x) + absf(d.z) < 16.0 and absf(d.y) < 2.0:
				var laengs := d.dot(vor)
				if laengs > -3.0 and laengs < 3.0 + tempo * 0.4 and absf(d.dot(rechts(vor))) < 3.0:
					sp.ueber = true


func _beruehrt(e: Dictionary, p: Vector3, rand: float) -> bool:
	var w: Vector3 = p - e.ort
	var vor := w.dot(e.h)
	return vor > 0.0 and vor < e.lang + rand and absf(w.dot(rechts(e.h))) < 0.9 + rand * 0.6


# ---------------------------------------------------------------- Bild und Ton

func _licht(nr: int, t: Transform3D, an: bool, farbe: Color) -> void:
	if an or _an[nr]:
		_lichter.set_instance_transform(nr, t)
		_lichter.set_instance_color(nr, farbe)
		_an[nr] = an


func _zeichne() -> void:
	_raeder.visible_instance_count = autos.size() * 4
	_lichter.visible_instance_count = autos.size() * 4
	var blinkt := fmod(zeit, 0.8) < 0.42
	var alle := blinkt != _blinkte or _gezeigt.size() != autos.size()
	_blinkte = blinkt
	_gezeigt.resize(autos.size())
	for i in autos.size():
		var e: Dictionary = autos[i]
		# was steht, muss nicht neu hingemalt werden
		if not (alle or e.neu or not is_same(_gezeigt[i], e)):
			continue
		e.neu = false
		_gezeigt[i] = e
		var t: Transform3D = e.k.transform
		var roll := t.basis * Basis(Vector3.RIGHT, e.dreh)
		for j in 4:
			_raeder.set_instance_transform(i * 4 + j, Transform3D(roll, t * Vector3(Auto.SPUR if j % 2 else -Auto.SPUR, Auto.RAD, Auto.RADSTAND if j < 2 else -Auto.RADSTAND)))
		# e.lang ist die halbe Laenge samt Nummernschild
		for j in 2:
			var x := -0.68 if j == 0 else 0.68
			_licht(i * 4 + j, Transform3D(t.basis, t * Vector3(x, e.licht, -e.lang - 0.02)) if e.bremst else LEER, e.bremst, ROT_)
		var ab := 0.0
		if e.nach != e.r and (e.kurve or e.s > Plan.RASTER - 55.0):
			ab = 1.0 if posmod(e.r + 1, 4) == e.nach else -1.0      # +x ist die linke Seite des Autos
		for j in 2:
			var ort := Vector3(ab * 0.8, e.licht - (0.0 if j == 0 else 0.06), -e.lang - 0.03 if j == 0 else e.lang - 0.02)
			var an: bool = ab != 0.0 and blinkt
			_licht(i * 4 + 2 + j, Transform3D(t.basis * HALBE, t * ort) if an else LEER, an, ORANGE)


## Nur die zwei naechsten Autos hoert man, leise.
func _klang(delta: float, ich: Vector3) -> void:
	if _nr % 6 == 0:
		var nah := autos.duplicate()
		nah.sort_custom(func(a, b): return a.ort.distance_squared_to(ich) < b.ort.distance_squared_to(ich))
		for i in _motoren.size():
			_motoren[i].set_meta("auto", nah[i] if i < nah.size() else {})
	for m: AudioStreamPlayer in _motoren:
		var e: Dictionary = m.get_meta("auto", {})
		var laut := -60.0
		if not e.is_empty() and not welt.bunker.innen:
			var d: float = e.ort.distance_to(ich)
			if d < 40.0:
				laut = -21.0 - d * 0.55 + minf(e.v, 10.0) * 0.4
				var ton: AudioStream = _v8 if e.art == "sport" else _brumm
				if m.stream != ton:
					m.stop()
					m.stream = ton
					m.volume_db = -50.0
				m.pitch_scale = lerpf(m.pitch_scale, 0.55 + e.v * 0.045, minf(1.0, delta * 5.0))
		m.volume_db = lerpf(m.volume_db, laut, minf(1.0, delta * 6.0))
		if laut > -50.0 and not m.playing:
			m.play()
		elif m.volume_db < -55.0 and m.playing:
			m.stop()
