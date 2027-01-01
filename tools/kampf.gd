extends "res://tools/banden.gd"
## Pruefung der Kampfregeln (kern/kampf.gd, greifarme.gd, schlaeger.gd).
## TEIL=zuege (jede Aktion einzeln) schwer (WIE=wild/halten/kontern/arme, NR=Ort, SAAT: wer gewinnt wie schnell?) bild (WAS=..., OUT)

var m_: Node3D
var b0 := 0
var zuletzt_ := 0


func _initialize() -> void:
	super()
	seed(int(OS.get_environment("SAAT")) + 3)
	match OS.get_environment("TEIL"):
		"schwer": schritte = [[_da, 200], [_schwer_, 7000]]
		"bild": schritte = [[_da, 200], [_aufnahme, 400]]
		_: schritte = [[_da, 200], [_block, 400], [_konter.bind(false), 150], [_konter.bind(true), 150], [_stampf, 300], [_schmetter, 400], [_zeit, 200], [_reihe, 500]]


## Nur einer steht vor mir, die anderen sind weg.
func _allein(weit := 1.1, waffe := "") -> void:
	b_._raeume()
	b_.orte[nr_].zahl = 6
	b_.orte[nr_].neu = 0.0
	b_.orte[nr_].rest = 0
	b_.set_process(true)
	_hin(_vor_ort(nr_, 3.6), b_.orte[nr_].blick + PI)
	spiel.steuerung.stick = Vector2.ZERO
	spiel.leben.wert = 1.0
	spiel.leben.schutz = 0.0
	spiel.spieler.beschmiere(-1.0)
	b_._stelle_auf(nr_)
	if b_._opfer:                # steht sonst im Weg
		var op: Node3D = b_._opfer
		b_._lass_opfer()
		spiel.menschen._stelle(op, false)
	b_.orte[nr_].rest = 0        # kein Nachschub, sonst kommt derselbe als neuer Mann wieder
	m_ = b_.leute[0]
	for o in b_.leute:
		if o != m_:
			o.position += Vector3(0, 90, 0)
			o.was = "weg"
			o.visible = false
	var vor := Vector3(sin(spiel.spieler.blick), 0, cos(spiel.spieler.blick))
	m_.position = spiel.spieler.position + vor * weit
	m_.rotation.y = spiel.spieler.blick + PI
	m_.waffe = waffe
	b_.ich = spiel.spieler.position
	b_.alarm(m_)
	b_._gefeiert = true          # keine Zeitlupe, ausser in _zeit
	m_._los()


func _block(b: int) -> void:
	if b == 0:
		_arme(false)
		merk = {"block": 0, "treffer": 0, "blut": 0.0}
	if b % 40 == 2:
		_allein()
		m_._pause = 9.0
	if b % 40 == 6:
		_knopf("schlagen")
	if b % 40 == 30:
		if b_.geblockt:
			merk.block += 1
			if m_.leben < 1.0:
				merk.falsch = true
		elif m_.leben < 1.0:
			merk.treffer += 1
	if b == 399:
		_pruef("manche Faustschlaege werden geblockt, die meisten treffen", merk.block >= 1 and merk.treffer >= 3 and not merk.has("falsch"), merk)


func _konter(b: int, arme: bool) -> void:
	if b == 0:
		_arme(arme)
		merk = {"text": "", "wert": 1.0}
	if b == 40:
		_allein(1.2, "keule")
		m_._folge = 0
		m_._hol_aus(m_.HIEBE["keule"][0])
	if b > 40 and b < 68 and merk.text != "Kontern":
		merk.text = spiel.steuerung._schlag
	if b == 66:
		_knopf("schlagen")
	if b == 100:
		_pruef("Knopf heisst Kontern", merk.text == "Kontern", merk.text)
		_pruef("gekontert mit %s" % ("Greifarmen" if arme else "Faeusten"), m_.waffe == "" and (m_.brueche.has("arm_r") or m_.ab.has("unterarm_r")) and m_.leben < 1.0 and spiel.leben.wert == 1.0, [m_.was, m_.brueche, m_.ab, m_.leben, spiel.leben.wert])
	if b == 149:
		_pruef("Keule liegt am Boden", b_._waffen.any(func(w): return w.k.visible and absf(w.k.global_position.y - spiel.spieler.position.y) < 0.6), b_._waffen.map(func(w): return w.k.global_position.y - spiel.spieler.position.y if w.k.visible else 99))


func _stampf(b: int) -> void:
	if b == 0:
		_arme(false)
		merk = {"text": "", "n": 0, "blut": 0.0}
	if b == 30:
		_allein(1.0)
		m_._lege(m_.position)
		m_._warte = 99.0
		m_.was = "liegt"
		m_._t = 0.0
	if b > 32 and m_.was == "liegt":
		m_._warte = 99.0
		m_._t = 0.0
	if b > 60 and b % 45 == 0 and m_.was != "weg" and not m_.ab.has("kopf"):
		merk.text = spiel.steuerung._schlag if merk.text != "Zutreten" else merk.text
		_knopf("schlagen")
		merk.n += 1
		if m_.was == "liegt":
			m_._warte = 99.0
	if b == 299:
		_pruef("Knopf heisst Zutreten", merk.text == "Zutreten", merk.text)
		_pruef("zertreten: tot, Kopf ab", m_.was in ["tot", "weg"] and m_.ab.has("kopf"), [m_.was, m_.ab, m_.leben, merk.n])
		_pruef("ich bin voller Blut", spiel.spieler.blut > 0.15, spiel.spieler.blut)


func _schmetter(b: int) -> void:
	if b == 0:
		_arme(true)
		merk = {"n": 0, "text": "", "tief": 9.0, "tot": -1}
	if b == 40:
		_allein(1.6)
	if b in [46, 54, 62] and spiel.arme.traegt == null:
		if spiel.arme._ziel.get("w") != m_:
			print("    greift sonst: ", spiel.arme._ziel)
		_knopf("greifen")
	if b == 75:
		_pruef("haengt am Arm", spiel.arme.traegt == m_, m_.was)
		merk.text = spiel.steuerung._schlag
	if b > 75 and b % 50 == 30 and m_.was != "weg":
		_knopf("schlagen")
		merk.n += 1
	if b > 75 and m_.was == "gehalten":
		merk.tief = minf(merk.tief, m_.mitte().y - spiel.spieler.position.y)
	if m_ and b > 75 and m_.was == "tot" and merk.tot < 0:
		merk.tot = merk.n
	if m_ and m_.was == "weg":
		merk.weg = true              # danach darf dieselbe Figur als neuer Mann wiederkommen
	if b == 399:
		_pruef("Knopf heisst Rammen", merk.text == "Rammen", merk.text)
		_pruef("in den Boden geschlagen", merk.tief < 0.6, merk.tief)
		_pruef("nach 2 bis 4 Mal tot, dann zerplatzt", merk.tot >= 2 and merk.tot <= 4 and merk.has("weg") and spiel.arme.traegt == null, [merk, m_.was])


func _zeit(b: int) -> void:
	if b == 0:
		_arme(false)
	if b == 20:
		spiel.kampf._uhr = -1.0
		_allein()
		b_._gefeiert = false
		m_.schlag(Vector3(0, 1, 2), true, 1.0)
		m_.sterben(Vector3(0, 1, 2))
	if b == 21:
		_pruef("Zeitlupe beim Letzten", Engine.time_scale < 0.5 and Engine.physics_ticks_per_second > 120, [Engine.time_scale, Engine.physics_ticks_per_second])
	if b == 199:
		_pruef("danach wieder normal", Engine.time_scale == 1.0 and Engine.physics_ticks_per_second == 60, [Engine.time_scale, Engine.physics_ticks_per_second])


func _reihe(b: int) -> void:
	if b == 0:
		merk = {"art": {}, "flog": false}
	if b == 20:
		_allein()
		m_._gewehrt = 9
		b0 = b
	if b > 24:
		m_._pause = 2.0
		m_._gewehrt = 9
		if m_.was == "kampf" or m_.was == "taumelt":
			_knopf("schlagen")
		merk.art[spiel.spieler.figur.jetzt] = true
		merk.flog = merk.flog or m_.was == "fliegt"
	if b == 300:
		_pruef("links, rechts, Haken, Tritt", merk.art.has("x/schlag1") and merk.art.has("x/schlag2") and merk.art.has("x/schlag3") and merk.art.has("x/schlag_tritt"), merk.art.keys())
		_pruef("der Tritt wirft ihn um", merk.flog, [m_.was, m_.leben])
		seit = 499


## Ein Spieler mit etwa 0,25 s Reaktion. wild = nur druecken, kontern = wartet auf das Zeichen, arme = Greifarme
func _schwer_(b: int) -> void:
	var wie := OS.get_environment("WIE")
	if b == 0:
		_arme(wie == "arme")
		merk = {"fl": 0, "min": 1.0, "konter": 0, "warnt": 0, "ende": ""}
	if b == 30:
		_wecke()
	if b < 30 or merk.ende != "":
		return
	merk.min = minf(merk.min, spiel.leben.wert)
	merk.fl += b_._flaschen.filter(func(f): return f.t > 3.98).size()
	var lebt: Array = b_.leute.filter(func(m): return not m.was in ["tot", "weg", "kriecht"] and not m.gibt_auf)
	var rest_: int = b_.orte[b_.aktiv].rest if b_.aktiv >= 0 else 0
	merk.da = maxi(merk.get("da", 0), lebt.size())
	merk.nah = maxi(merk.get("nah", 0), lebt.filter(func(m): return m.position.distance_to(spiel.spieler.position) < 7.0).size())
	if spiel.leben.ko > 0.0 or lebt.is_empty() and rest_ <= 0 or b == 6990:
		merk.ende = "verloren" if spiel.leben.ko > 0.0 else "gewonnen" if lebt.is_empty() and rest_ <= 0 else "offen"
		for m in lebt:
			if not OS.get_environment("LAUT").is_empty():
				print("    uebrig: ", m.was, " bei ", m.position, " von mir ", m.position - spiel.spieler.position, " stockt ", m._stockt, " gibt auf ", m.gibt_auf, " leben ", m.leben, " ueber ", m.ueber, " nachschub ", m.nachschub, " ab ", m.ab)
		print("  SCHWER ", wie, " Saat ", OS.get_environment("SAAT"), ": ", merk.ende, " nach %.0f s, Leben mindestens %.2f, Gegner uebrig %d, Konter %d, Flaschen %d" % [(b - 30) / 60.0, merk.min, lebt.size(), merk.konter, merk.fl], ", Nachschub uebrig ", rest_, ", hoechstens da ", merk.da, ", um mich ", merk.nah)
		seit = 6999
		return
	if lebt.is_empty():
		spiel.steuerung.stick = Vector2.ZERO
		return
	lebt.sort_custom(func(x, y): return x.position.distance_to(spiel.spieler.position) < y.position.distance_to(spiel.spieler.position))
	var d: Vector3 = lebt[0].position - spiel.spieler.position
	spiel.kamera.gier = lerp_angle(spiel.kamera.gier, atan2(d.x, d.z), 0.15)
	d.y = 0
	spiel.steuerung.stick = Vector2(0, -0.6) if d.length() > (3.0 if wie == "arme" else 1.7) else Vector2.ZERO
	merk.warnt = merk.warnt + 1 if spiel.steuerung._schlag == "Kontern" else 0
	if wie == "halten":
		spiel.steuerung.gehalten["schlagen"] = true
	elif wie == "kontern":
		if merk.warnt == 8:
			_knopf("schlagen")
			merk.konter += 1
		elif merk.warnt == 0 and b % 20 == 0 and b - zuletzt_ > 24 and not b_.leute.any(func(m): return m.holt_aus() > 0.0 and m.position.distance_to(spiel.spieler.position) < 2.5):
			_knopf("schlagen")
			zuletzt_ = b
	elif b % (26 if wie == "arme" else 30 if wie == "lahm" else 12) == 0:
		_knopf("schlagen")


func _aufnahme(b: int) -> void:
	var was_ := OS.get_environment("WAS")
	var ab_ := 60
	var fotos_: Array = {"konter": [68, 76, 82, 88, 96, 120], "stampf": [70, 78, 82, 100, 145, 160], "schmetter": [66, 72, 76, 80, 90, 130],
		"reihe": [66, 92, 122, 150, 156, 175], "warnung": [44, 50, 56, 62, 70, 80]}[was_]
	RenderingServer.render_loop_enabled = b < 3 or fotos_.any(func(f): return b >= f - 4 and b <= f)
	if b == 2:
		_arme(was_ == "schmetter")
	if b == 30:
		_allein(1.2 if was_ != "schmetter" else 1.6, "keule" if was_ in ["konter", "warnung"] else "")
		m_._pause = 9.0
		m_._gewehrt = 9
	if was_ in ["konter", "warnung"] and b == 40:
		m_._hol_aus(m_.HIEBE["keule"][0])
	if was_ == "konter" and b == 62:
		_knopf("schlagen")
	if was_ == "stampf":
		if b == 34:
			m_._lege(m_.position)
			m_._warte = 99.0
			m_.leben = 0.5
		if b in [60, 130]:
			_knopf("schlagen")
	if was_ == "schmetter":
		if b == 34: _knopf("greifen")
		if b == 60: _knopf("schlagen")
	if was_ == "reihe" and b >= 60 and b < 160:
		m_._pause = 2.0
		m_._gewehrt = 9
		_knopf("schlagen")
	var q: Vector3 = spiel.spieler.position
	if was_ != "warnung" and OS.get_environment("SICHT") == "":
		_frei_(q + Vector3(2.7, 1.5, 0.9).rotated(Vector3.UP, spiel.spieler.blick), q + Vector3(0, 0.95, 0) + Vector3(sin(spiel.spieler.blick), 0, cos(spiel.spieler.blick)) * 0.7)
	if b in fotos_:
		foto = "%s_%03d" % [was_, b]
