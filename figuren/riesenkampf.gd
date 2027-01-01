extends "res://figuren/wucht.gd"
## So kaempft und faehrt der Riesenanzug (figuren/riese.gd, kern/geraet.gd). Ein Knopf, wie immer ohne Warten:
## Schlagen: rechts, links, beide Faeuste in den Boden; jeder Hieb fegt alle vor ihm weg.
## Auto in der Naehe: er hebt es ueber den Kopf, schwingt es als Keule, und ist keiner mehr nah, wirft er es.
## Voller Stick: er rollt auf Raedern aus den Stiefeln, raeumt Menschen und Autos ab.

const Wagen := preload("res://stadt/wagen.gd")
const REICHT_WEIT := 4.0         # so weit fegt eine Faust
const KEULE := 6.2               # so weit reicht das Auto
const HIEB := [0.15, 0.15, 0.24]           # dann trifft er
const DAUERT := [0.34, 0.34, 0.46]         # dann kommt der naechste
const SCHWUNG := [0.10, 0.34, 0.46]        # ausholen bis, geschwungen bis, fertig
const BOGEN := 1.8               # so weit nach links und rechts
const KAPUTT := 0.9              # so zerbeult: das Auto taugt nur noch zum Werfen

const HOLT_R := [Vector3(-0.90, -0.10, -0.42), Vector3(-0.75, -0.20, 0.60)]
const FEGT_R := [Vector3(0.15, -0.62, 0.78), Vector3(0.80, -0.42, 0.45)]
const AUTO_R := [Vector3(-0.34, 0.93, 0.10), Vector3(-0.05, 1.0, 0.08)]
const ROLLT_R := [Vector3(-0.60, -0.72, -0.32), Vector3(-0.25, -0.70, 0.66)]

var _hieb := -1                  # 0 rechts, 1 links, 2 beide, -1 keiner
var _hieb_t := 9.0
var _naechster := 0
var _vor := Vector3.FORWARD
var _schwung_t := 9.0            # seit Beginn des Schwungs mit dem Auto
var _schwung_r := 1.0            # 1 = von rechts nach links
var _schon := {}                 # wen dieser Schwung schon getroffen hat
var _lage := Transform3D()       # so wird das Auto gezeichnet
var _heb_t := 0.0
var _will := 0.0                 # so lange gilt ein zu frueher Druck noch
var _text := "Schlagen"
var _text_t := 0.0
var _tritt_t := 0.0
var _rollt := 0.0
var _roll_zeit := 0.0
var _gerade := {}                # eben angefahrene Autos -> Zeit
var _raeder: Array = []
var _ton: AudioStreamPlayer


func beginne(w: Node3D, sk: Skeleton3D) -> void:
	super(w, sk)
	name = "Riesenkampf"
	for k in ["pelvis", "thigh_l", "calf_l", "foot_l", "ball_l", "thigh_r", "calf_r", "foot_r", "ball_r"]:
		_knochen[k] = sk.find_bone(k)
	var netz := CylinderMesh.new()
	netz.top_radius = 0.052
	netz.bottom_radius = 0.052
	netz.height = 0.085
	netz.radial_segments = 20
	netz.rings = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.07, 0.07, 0.075)
	mat.roughness = 0.6
	netz.material = mat
	for s in ["l", "r"]:
		var h := BoneAttachment3D.new()
		h.bone_name = "foot_" + s
		sk.add_child(h)
		var ruhe := sk.get_bone_global_rest(_knochen["foot_" + s]).affine_inverse()
		for z: float in [-0.150, 0.075]:
			var mi := MeshInstance3D.new()
			mi.mesh = netz
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.transform = ruhe * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.116 if s == "l" else -0.116, -0.012, z))
			mi.visible = false
			h.add_child(mi)
			_raeder.append(mi)
	_ton = AudioStreamPlayer.new()
	var t: AudioStreamOggVorbis = load("res://ton/rollen_1.ogg")
	t.loop = true
	_ton.stream = t
	_ton.volume_db = -60.0
	add_child(_ton)


func an_aus(ja: bool) -> void:
	super(ja)
	if not ja:
		_hieb = -1
		_schwung_t = 9.0
		_rollt = 0.0
		_will = 0.0
		_ton.stop()
		for r in _raeder:
			r.visible = false


func wagen() -> Wagen:
	return welt.arme.traegt as Wagen if welt.arme.traegt is Wagen else null


func haelt() -> bool:
	return false                 # Menschen packt er nicht


func text() -> String:
	return _text


func _was() -> String:
	if wagen():
		return "Schwingen" if wagen().bild.wert < KAPUTT and _einer_nah(KEULE + 0.5) else "Werfen"
	return "Auto packen" if not _auto_nah().is_empty() else "Schlagen"


func knopf() -> void:
	if welt.arme.modus != "frei" or spieler.liegt:
		return
	_will = 0.3
	_versuche()


func _versuche() -> void:
	if _hieb >= 0 and _hieb_t < DAUERT[_hieb] or _schwung_t < SCHWUNG[2]:
		return
	_will = 0.0
	match _was():
		"Schwingen": _schwinge()
		"Werfen": _wirf_auto()
		"Auto packen": _hebe(_auto_nah())
		_: _schlage()
	_text_t = 0.0


func _einer_nah(weit: float) -> bool:
	for m in welt.banden.leute:
		if m.visible and m.steht() and not m.was in ["tot", "weg"] and m.global_position.distance_squared_to(spieler.global_position) < weit * weit:
			return true
	return false


func _dreh_hin(r: Vector3) -> void:
	if spieler.tempo_jetzt < 2.5:
		spieler.blick = atan2(r.x, r.z)


# ---------------------------------------------------------------- Faeuste

func _schlage() -> void:
	_hieb = _naechster
	_naechster = (_naechster + 1) % 3
	_hieb_t = 0.0
	_vor = welt.arme.schlag_vor()
	var wen: Node3D = welt.arme._gegner(spieler.global_position + Vector3.UP * 1.1, REICHT_WEIT + 1.0, 1.3, 1)
	if wen:
		var w: Vector3 = wen.global_position - spieler.global_position
		w.y = 0.0
		if w.length() > 0.2:
			_vor = w.normalized()
			if spieler.am_boden and spieler.tempo_jetzt < 2.5:
				spieler._ran = _vor * clampf(w.length() - 2.0, 0.0, 1.4)
	_dreh_hin(_vor)
	welt.klang.kurz("riesenhieb", -5.0, randf_range(0.94, 1.06))


func _triff() -> void:
	var p := spieler.global_position
	if _hieb == 2:
		_schlag_t = 3.0          # volle Wucht
		if not einschlag(13.5):
			welt.schaden.boden(p + _vor * 1.7, 0.28)
			welt.klang.kurz("einschlag", -3.0, 0.92)
			welt.kamera.stoss(0.14)
			welt.arme._treffe_auto(_vor, REICHT_WEIT, 0.9, true)
		return
	var da: Array = []
	for m in welt.menschen.liste:
		if not m.visible or m.gehalten or m.was in ["weg", "schwimmt", "fliegt", "tot"] or m.unten():
			continue
		var w: Vector3 = m.global_position - p
		if absf(w.y) > 2.0:
			continue
		w.y = 0.0
		var l := w.length()
		if l < (REICHT_WEIT if m.bande else 2.6) and (l < 0.8 or _vor.angle_to(w) < (1.25 if m.bande else 0.7)) and welt.arme.erreichbar(m.mitte(), 0.8):
			da.append([l, m, w])
	if da.is_empty():
		welt.arme._treffe_auto(_vor, REICHT_WEIT, 0.8, true)
		return
	da.sort_custom(func(a, b): return a[0] < b[0])
	var quer := Vector3(_vor.z, 0, -_vor.x) * (1.0 if _hieb == 0 else -1.0)
	for e in da.slice(0, 7):
		_stosse(e[1], quer * 8.0 + _vor * 6.5 + Vector3.UP * randf_range(3.5, 6.0), randf_range(0.6, 0.95))
	spieler.beschmiere(0.05 * mini(3, da.size()))
	welt.geraet.beflecke("ramme")
	welt.klang.kurz("riesenfaust", -1.0, randf_range(0.94, 1.06))
	welt.kamera.stoss(0.12)
	welt.menschen.schreck(p, 14.0)


## Im Gehen tritt er auf die, die am Boden liegen.
func tritt(m: Node3D) -> void:
	if _tritt_t > 0.0 or m.was in ["tot", "weg"]:
		return
	_tritt_t = 0.3
	m.zertreten(Vector3(sin(spieler.blick), 0, cos(spieler.blick)) * 2.0)
	welt.klang.kurz("stampf", -4.0, 0.85)
	spieler.beschmiere(0.03)


# ---------------------------------------------------------------- Autos

## Ein Auto vor mir, das ich hochheben kann. Steht ein Gegner naeher, kommt der zuerst dran, ausser der Stick zeigt aufs Auto.
func _auto_nah() -> Dictionary:
	if _tief_drin():
		return {}
	var p := spieler.global_position + Vector3.UP * 0.9
	var vor: Vector3 = welt.arme.schlag_vor()
	var a: Dictionary = welt.arme._auto_vor(p, vor, 3.6)
	if a.is_empty():
		return {}
	var hin: Vector3 = a.punkt - p
	var weit := Vector2(hin.x, hin.z).length()
	var zeigt: bool = welt.arme.zieht.length() > 0.25 and vor.angle_to(Vector3(hin.x, 0, hin.z)) < 0.5
	return a if zeigt or not _einer_nah(weit + 0.8) else {}


func _tief_drin() -> bool:
	return welt.bunker.innen or welt.haeuser.drin


func _hebe(a: Dictionary) -> void:
	var w: Wagen = a.w if a.has("w") else welt.wracks.loese(a.auto)
	_dreh_hin((Vector3(a.ort.x, 0, a.ort.z) - Vector3(spieler.global_position.x, 0, spieler.global_position.z)).normalized())
	w.gepackt()
	welt.arme.traegt = w
	_lage = w.global_transform
	_heb_t = 0.0
	welt.klang.kurz("auto_hoch", -2.0, randf_range(0.95, 1.05))
	welt.kamera.stoss(0.06)
	welt.menschen.schreck(spieler.global_position, 14.0)


func _schwinge() -> void:
	_schwung_t = 0.0
	_schwung_r = -_schwung_r
	_schon = {}
	_vor = welt.arme.schlag_vor()
	_dreh_hin(_vor)
	welt.klang.kurz("riesenhieb", -2.0, randf_range(0.80, 0.88))


func _wirf_auto() -> void:
	var w := wagen()
	var vor: Vector3 = welt.arme.schlag_vor()
	var hoch := 2.5
	var ziel := _wurfziel(w, vor)
	if ziel:
		var z: Vector3 = ziel.global_position - spieler.global_position
		z.y = 0.0
		vor = z.normalized()
		hoch = clampf(z.length() * 0.35 - 3.5, -4.0, 3.0)
	_dreh_hin(vor)
	_vor = vor
	_wurf_t = 0.0
	welt.arme._freimachen(w, vor)
	welt.arme.traegt = null
	w.geworfen(vor * 23.0 + Vector3.UP * hoch)
	welt.klang.kurz("riesenhieb", -1.0, 0.8)
	welt.kamera.stoss(0.1)
	welt.menschen.schreck(spieler.global_position, 16.0)


## Wo zeigt das Auto beim Schwingen hin? (Winkel ab Blick, rechts ist minus)
func _winkel(t: float) -> float:
	var u := clampf((t - SCHWUNG[0]) / (SCHWUNG[1] - SCHWUNG[0]), 0.0, 1.0)
	return lerpf(-BOGEN, BOGEN, u) * _schwung_r


## Je Physikschritt: wen hat das Auto inzwischen ueberstrichen?
func _fege() -> void:
	var w := wagen()
	if w == null or _schwung_t < SCHWUNG[0] or _schwung_t > SCHWUNG[1] + 0.05:
		return
	var p := spieler.global_position
	var a := _winkel(_schwung_t)
	var hin := Vector3(sin(spieler.blick + a), 0, cos(spieler.blick + a))
	var quer := Vector3(hin.z, 0, -hin.x) * _schwung_r
	var noch := 4
	for m in welt.menschen.liste:
		if noch == 0:
			break
		if _schon.has(m) or not m.visible or m.gehalten or m.was in ["weg", "schwimmt", "fliegt", "tot"] or m.unten():
			continue
		var d: Vector3 = m.global_position - p
		if absf(d.y) > 2.2:
			continue
		d.y = 0.0
		var wo := angle_difference(spieler.blick, atan2(d.x, d.z)) * _schwung_r
		if d.length() > (KEULE if m.bande else KEULE - 1.5) or absf(wo) > BOGEN or wo > a * _schwung_r + 0.15:
			continue
		if not welt.arme.erreichbar(m.mitte(), 0.8):
			continue
		_schon[m] = true
		noch -= 1
		if randf() < 0.3:
			m.platzen(quer * 9.0 + hin * 3.0, 0.8)
		else:
			_stosse(m, quer * 12.0 + hin * 4.0 + Vector3.UP * randf_range(3.5, 6.5), randf_range(0.75, 1.1))
		spieler.beschmiere(0.03)
		w.verbeule(w.global_position + hin * 1.2, quer * -1.0, 0.07, quer * 5.0)
		welt.klang.kurz("ramme", -1.0, randf_range(0.85, 0.95))
		welt.kamera.stoss(0.09)
	if not _schon.has("auto"):
		for x in welt.wracks.suche(p + hin * 3.4 + Vector3.UP * 0.9, 1.0):
			_schon["auto"] = true
			welt.wracks.getroffen(x.auto.k if x.has("auto") else x.w, x.punkt, quer * 11.0 + hin * 4.0 + Vector3.UP * 4.0, 0.7, true)
			w.verbeule(x.punkt, -quer, 0.3, quer * 6.0)
			welt.kamera.stoss(0.12)
			break
	# eine Wand im Weg: dort kracht es einmal, das Auto rutscht an ihr entlang (_trage() haelt es davor)
	if _schon.has("wand"):
		return
	var brust := p + Vector3.UP * 1.3
	var h: Dictionary = welt.menschen.strahl(brust, brust + hin * 4.4, 1)
	if not h.is_empty() and absf(h.normal.y) < 0.4:
		_schon["wand"] = true
		welt.schaden.wurf(h.position, h.normal, 0.7, true)
		w.verbeule(h.position, h.normal, 0.3, -hin * 4.0)
		welt.kamera.stoss(0.12)


## Wo das Auto gerade ist: ueber dem Kopf, oder es schwingt
func _trage(dt: float) -> void:
	var w := wagen()
	if w == null:
		return
	var o: Vector3 = spieler.get_global_transform_interpolated().origin
	var k := Transform3D(Basis(Vector3.UP, figur.rotation.y), o)
	var ziel := k * Vector3(0, 3.98, 0.15)
	var lage := k.basis
	var rasch := lerpf(5.0, 20.0, clampf(_heb_t / 0.35, 0.0, 1.0))
	if _schwung_t < SCHWUNG[1]:
		lage = k.basis * Basis(Vector3.UP, _winkel(_schwung_t))
		ziel = o + lage * Vector3(0, 1.25, 1.35 + w.lang)
		rasch = 34.0 if _schwung_t < SCHWUNG[0] else 60.0
		var brust := o + Vector3.UP * 1.3
		var h: Dictionary = welt.menschen.strahl(brust, ziel + lage.z * w.lang, 1)
		if not h.is_empty():
			ziel = brust + lage.z * maxf(0.5, brust.distance_to(h.position) - w.lang)
	else:
		ziel = welt.arme._mit_platz(k, ziel, w.gr())
	var u := 1.0 - exp(-dt * rasch)
	_lage.origin = _lage.origin.lerp(ziel, u)
	_lage.basis = Basis(_lage.basis.get_rotation_quaternion().slerp(lage.get_rotation_quaternion(), u))
	w.global_transform = _lage


# ---------------------------------------------------------------- Rollen

func _raeume_weg(dt: float) -> void:
	for k in _gerade.keys():
		_gerade[k] -= dt
		if _gerade[k] <= 0.0:
			_gerade.erase(k)
	var tempo: float = spieler.tempo_jetzt
	if tempo < 8.0 or spieler.anlauf < 0.3:
		return
	var vor := Vector3(sin(spieler.blick), 0, cos(spieler.blick))
	var p := spieler.global_position + Vector3.UP * 0.9
	for a in welt.wracks.suche(p + vor * (1.0 + tempo * 0.03), 1.3):
		var k: Node3D = a.auto.k if a.has("auto") else a.w
		if _gerade.has(k):
			continue
		var zur: Vector3 = a.ort - p
		var quer := Vector3(vor.z, 0, -vor.x)
		quer *= signf(quer.dot(zur) + 0.001)
		_gerade[k] = 0.5
		welt.wracks.getroffen(k, a.punkt, vor * (tempo * 0.75 + 4.0) + quer * 7.0 + Vector3.UP * 5.0, 0.6, true)
		for w in welt.wracks.lose:           # aus dem Verkehr wurde eben ein loses Auto
			if w.global_position.distance_to(a.ort) < 1.5:
				_gerade[w] = 0.5
		welt.kamera.stoss(0.16)
		welt.geraet.getroffen(0.01)
	if welt.stadt and spieler.am_boden:
		for d in welt.stadt.dinge_nah(p + vor * 1.3 - Vector3.UP * 0.4, 1.0).slice(0, 2):
			var quer := Vector3(vor.z, 0, -vor.x) * (1.0 if randf() < 0.5 else -1.0)
			welt.stadt.nimm(d, welt).geworfen(vor * tempo * 0.7 + quer * 4.0 + Vector3.UP * 4.0)
			welt.klang.kurz("beule", -8.0, 0.9)


func takt(dt: float) -> void:
	super(dt)
	if not active:
		return
	_tritt_t -= dt
	_will -= dt
	var vorher := _hieb_t
	_hieb_t += dt
	_schwung_t += dt
	if _hieb >= 0:
		if vorher < HIEB[_hieb] and _hieb_t >= HIEB[_hieb]:
			_triff()
		elif _hieb_t > DAUERT[_hieb] + 0.15:
			_hieb = -1
	_fege()
	if _will > 0.0:
		_versuche()
	_raeume_weg(dt)
	_text_t -= dt
	if _text_t <= 0.0:
		_text_t = 0.12
		_text = _was()


func _process(dt: float) -> void:
	super(dt)
	if not active or dt <= 0.0:
		return
	_heb_t += dt
	_trage(dt)
	var soll := 1.0 if spieler.anlauf > 0.45 and spieler.am_boden and spieler.tempo_jetzt > 8.0 else 0.0
	_rollt = move_toward(_rollt, soll, dt * (4.0 if soll > 0.0 else 3.0))
	_roll_zeit += dt
	for r in _raeder:
		r.visible = _rollt > 0.05
		r.rotate_object_local(Vector3.UP, -spieler.tempo_jetzt / 0.095 * dt)
	if _rollt > 0.02:
		if not _ton.playing:
			_ton.play()
		_ton.volume_db = lerpf(-34.0, -11.0, _rollt)
		_ton.pitch_scale = clampf(0.7 + spieler.tempo_jetzt * 0.014, 0.7, 1.1)
	elif _ton.playing:
		_ton.stop()


func rollt() -> bool:
	return _rollt > 0.4


# ---------------------------------------------------------------- Haltung

static func _spiegel(a: Array) -> Array:
	return [Vector3(-a[0].x, a[0].y, a[0].z), Vector3(-a[1].x, a[1].y, a[1].z)]


func _waehle(dt: float) -> void:
	var r: Array = []
	var l: Array = []
	var ruecken := Vector2.ZERO
	var rasch := 16.0
	if spieler.liegt:
		pass
	elif wagen() and _schwung_t < SCHWUNG[1]:
		var a := _winkel(_schwung_t)
		ruecken = Vector2(0.15, a * 0.62)
		var hin := Vector3(sin(a), -0.10, cos(a))
		var seite := Vector3(cos(a), 0, -sin(a)) * 0.22
		r = [hin - seite, hin + seite * 0.6]
		l = [hin + seite, hin - seite * 0.6]
		rasch = 40.0
	elif wagen():
		r = AUTO_R
		l = _spiegel(AUTO_R)
		ruecken = Vector2(-0.06, 0.0)
		rasch = 14.0
	elif _wurf_t < 0.30:
		r = UNTEN_R
		l = UNTEN_L
		ruecken = Vector2(0.45, 0.0)
		rasch = 30.0
	elif _hieb == 2:
		var unten := _hieb_t > HIEB[2] - 0.05
		r = UNTEN_R if unten else OBEN_R
		l = UNTEN_L if unten else OBEN_L
		ruecken = Vector2(0.85 if unten else -0.30, 0.0)
		rasch = 42.0 if unten else 26.0
	elif _hieb >= 0:
		var u := smoothstep(0.05, HIEB[_hieb] + 0.07, _hieb_t)
		var arm := [(HOLT_R[0] as Vector3).normalized().slerp((FEGT_R[0] as Vector3).normalized(), u), (HOLT_R[1] as Vector3).normalized().slerp((FEGT_R[1] as Vector3).normalized(), u)]
		ruecken = Vector2(lerpf(0.25, 0.70, u), lerpf(-0.75, 0.95, u))
		if _hieb == 0:
			r = arm
		else:
			l = _spiegel(arm)
			ruecken.y = -ruecken.y
		rasch = 45.0
	elif _stuerzt and not spieler.am_boden:
		r = OBEN_R
		l = OBEN_L
		ruecken = Vector2(-0.25, 0.0)
	elif _rollt > 0.3:
		if welt.banden.wuetend and welt.banden.nah(14.0):
			r = RAMMT_R
			l = RAMMT_L
			ruecken = Vector2(0.28, 0.30)
		else:
			r = ROLLT_R
			l = _spiegel(ROLLT_R)
			ruecken = Vector2(0.12, 0.0)
		rasch = 9.0
	_setze_haltung(r, l, ruecken, rasch, dt)


func _process_modification_with_delta(dt: float) -> void:
	super(dt)
	if _rollt > 0.0:
		_beine(get_skeleton(), smoothstep(0.0, 1.0, _rollt))


## Auf den Raedern: Knie gebeugt, mal das eine, mal das andere Bein etwas vorn
func _beine(sk: Skeleton3D, wie: float) -> void:
	var w := sin(_roll_zeit * 2.3) * 0.16
	for s in ["l", "r"]:
		var x := 1.0 if s == "l" else -1.0
		_ziele(sk, _knochen["thigh_" + s], _knochen["calf_" + s], _zu * Vector3(x * 0.22, -0.84, 0.48 + w * x), wie)
		_ziele(sk, _knochen["calf_" + s], _knochen["foot_" + s], _zu * Vector3(x * 0.05, -0.86, -0.50 + w * x * 0.6), wie)
		_setze(sk, _knochen["foot_" + s], sk.get_bone_global_rest(_knochen["foot_" + s]).basis.orthonormalized(), wie)
		_setze(sk, _knochen["ball_" + s], sk.get_bone_global_rest(_knochen["ball_" + s]).basis.orthonormalized(), wie)
	# so tief, dass der untere Fuss auf seinen Raedern steht
	var tief := minf(sk.get_bone_global_pose(_knochen.foot_l).origin.y, sk.get_bone_global_pose(_knochen.foot_r).origin.y)
	var b: int = _knochen.pelvis
	var t := sk.get_bone_global_pose(b)
	t.origin.y += (0.0865 + 0.062 - tief) * wie
	sk.set_bone_pose_position(b, sk.get_bone_global_pose(sk.get_bone_parent(b)).affine_inverse() * t.origin)
