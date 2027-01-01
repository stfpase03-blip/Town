extends "res://tools/kampf.gd"
## Pruefung der Anfuehrer mit Metall (figuren/metall.gd). CHEF=beine/arm (Orange), klingen/sprung (Weiss), kette/halb (Gruen), NR=Ort (sonst der erste seiner Gang)
## TEIL=gruen (CHEF=kette: festhalten, Hammer, Stein, befreien)
## TEIL=zuege (Treffer, Konter, abreissen, tot, wieder heil) schwer (WIE=wild/kontern/arme, mit der ganzen Gruppe) lauf (kommt er ueberall zu mir?) bild (WAS=steht/stich/ab/tot/gehalten, OUT)

var chef_ := ""


func _initialize() -> void:
	super()
	chef_ = OS.get_environment("CHEF") if OS.get_environment("CHEF") != "" else "beine"
	schritte[0] = [_vorher, 260]
	match OS.get_environment("TEIL"):
		"schwer": pass
		"gruen": schritte = [schritte[0], [_gruen, 620]]
		"lauf": schritte = [schritte[0], [_lauf, 1500]]
		"bild": schritte = [schritte[0], [_bild_, 300]]
		_: schritte = [schritte[0], [_einzeln, 900]]


func _vorher(b: int) -> void:
	b_ = spiel.banden
	if b == 0:
		while b_.baue_naechsten():
			pass
		if OS.get_environment("NR") == "":
			for i in b_.orte.size():
				if b_.orte[i].gang == ("orange" if chef_ in ["beine", "arm"] else "weiss" if chef_ in ["klingen", "sprung"] else "gruen"):
					nr_ = i
					break
		for g in b_.ART:
			print("Gang ", g, " an: ", range(b_.orte.size()).filter(func(i): return b_.orte[i].gang == g))
		spiel.stadt.sofort(b_.orte[nr_].ort)
	if b < 230:
		_still()
		spiel.spieler.position = b_.orte[nr_].ort + Vector3(0, 60, 0)
		b_.orte[nr_].chef = chef_
		b_.orte[nr_].chef_bis = 1e9
	if b == 226:
		b_._raeume()
	if b == 230:
		_hin(_vor_ort(nr_, 3.6), b_.orte[nr_].blick + PI)
	if b == 259:
		_pruef("Gruppe mit Anfuehrer", b_.aktiv == nr_ and b_.leute.any(func(m): return m.metall != null), [b_.aktiv, b_.leute.size()])


func _nur_chef(weit: float) -> void:
	b_._raeume()
	b_.orte[nr_].chef = chef_
	b_.orte[nr_].chef_bis = 1e9
	_allein(weit)
	for m in b_.leute:
		if m.metall:
			m_.visible = false
			m_.was = "weg"
			m_.position += Vector3(0, 90, 0)
			m_ = m
	if weit > 2.5:
		# nicht in eine Wand stellen: eine freie Richtung suchen
		for k in 12:
			var r: float = spiel.spieler.blick + k * 0.52
			var vor_ := Vector3(sin(r), 0, cos(r))
			var p_: Vector3 = spiel.spieler.position + Vector3.UP * 1.1
			if spiel.menschen.strahl(p_, p_ + vor_ * (weit + 0.6), 1 | 8 | 16).is_empty() and not spiel.menschen.strahl(p_ + vor_ * weit, p_ + vor_ * weit - Vector3.UP * 1.6, 1).is_empty():
				spiel.spieler.blick = r
				spiel.kamera.gier = r
				break
	m_.stelle_hin(spiel.spieler.position + Vector3(sin(spiel.spieler.blick), 0, cos(spiel.spieler.blick)) * weit, spiel.spieler.blick + PI, "stehen")
	m_.visible = true
	m_._los()
	b_.wuetend = true


func _einzeln(b: int) -> void:
	spiel.leben.ko = 0.0
	if b == 0:
		_arme(false)
		_nur_chef(1.7)
		merk = {"treffer": 1.0, "weit": 0.0, "o": spiel.spieler.position}
	if b < 240:
		merk.treffer = minf(merk.treffer, spiel.leben.wert)
		merk.weit = maxf(merk.weit, spiel.spieler.position.distance_to(merk.o))
		spiel.leben.wert = maxf(spiel.leben.wert, 0.5)
	if b == 240:
		_pruef("trifft mich", merk.treffer < 0.95, merk)
		if chef_ == "arm":
			_pruef("wirft mich zurueck", merk.weit > 0.8, merk.weit)
	if b in [250, 400] :
		spiel.leben.wert = 1.0
		_nur_chef(1.7)
		_arme(b == 400)
		m_._pause = 9.0
	if b in [290, 440]:
		_hinstellen()
		m_._folge = 0
		m_._hol_aus(m_.HIEBE[m_.waffe][0])
		merk.text = ""
	if b > 290 and b < 325 or b > 440 and b < 475:
		if spiel.steuerung._schlag == "Kontern" and merk.text == "":
			merk.text = "Kontern"
			_knopf("schlagen")
	if b in [345, 495]:
		_pruef("Knopf heisst Kontern", merk.text == "Kontern", merk.text)
		var ab_: int = m_.metall.fehlt.size() if chef_ == "beine" else m_.ab.size() if chef_ == "klingen" else 3 - m_.metall.heil
		_pruef("Konter trifft das Metall", ab_ == (1 if b == 345 or chef_ in ["beine", "klingen"] else 2) and m_.leben > 0.3, [ab_, m_.leben, m_.was, m_.ab])
	if b == 520:
		if chef_ in ["arm", "kette", "halb"]:
			m_.gekontert(Vector3.FORWARD, true)
			_pruef("Arm ab, kaempft mit links", m_.ab.has("unterarm_r") and m_.waffe == "links" and m_.leben > 0.3, [m_.ab, m_.waffe, m_.leben])
		if chef_ == "sprung":
			m_.gekontert(Vector3.FORWARD, true)
			_pruef("Sprungbein ab, kriecht oder faellt", m_.ab.has("unterbein_r") and m_.leben > 0.0, [m_.ab, m_.was, m_.leben])
		_pruef("Metall liegt da", b_._waffen.any(func(w): return w.k.visible), 0)
	if b == 535 and chef_ in ["halb", "kette"]:
		_arme(false)
	if b == 530:
		_nur_chef(3.0)
		if chef_ == "beine":
			for i in 4:
				m_._bein_ab(Vector3.RIGHT)
			m_._lege(m_.position)
	if b == 760 and chef_ == "beine":
		_pruef("ohne Beine kriecht er", m_.was == "kriecht", [m_.was, m_.leben])
	if chef_ == "sprung":
		# der Sprung: trifft, wenn ich stehen bleibe; geht ins Leere, wenn ich weggehe
		if b in [560, 660]:
			_nur_chef(6.0)
			spiel.leben.wert = 1.0
			m_._satz_in = 0.0
			m_._pause = 9.0
			merk.hoch = 0.0
			merk.boden = m_.position.y
		if b > 560 and b < 650 or b > 660 and b < 750:
			merk.hoch = maxf(merk.hoch, m_.position.y - merk.boden)
			if b == 562:
				merk.weg = [m_._satz_t, m_.position - spiel.spieler.position, spiel.menschen.strahl(m_.position + Vector3.UP, m_.position + Vector3.UP * 2.6, 1).is_empty(), spiel.menschen.strahl(m_.position + Vector3.UP * 2.6, spiel.spieler.position + Vector3.UP * 1.9, 1).is_empty()]
			if b > 660 + 30:
				spiel.steuerung.stick = Vector2(1, 0)
		if b == 650:
			_pruef("springt mich an", merk.hoch > 0.8 and spiel.leben.wert < 0.95, [merk.hoch, spiel.leben.wert, m_.was, merk.weg, "(kein Platz nach oben: dann springt er zu Recht nicht)"])
		if b == 728:
			spiel.steuerung.stick = Vector2.ZERO
			_pruef("wer weggeht, kommt davon", merk.hoch > 0.8 and spiel.leben.wert > 0.95, [merk.hoch, spiel.leben.wert, m_.was])
	if chef_ == "halb":
		# von vorn prallt die Faust ab, von seiner linken Seite trifft sie, und er dreht sich nicht sofort mit
		if b in [560, 640]:
			_nur_chef(1.2)
			m_._pause = 9.0
			if b == 640:
				m_.rotation.y -= 1.5       # ich stehe links von ihm
		if b in [564, 644]:
			spiel.arme._druck_t = 9.0
			_knopf("schlagen")
		if b == 590:
			_pruef("von vorn prallt sie ab", m_.leben == 1.0 and b_.geblockt, [m_.leben, b_.geblockt])
		if b == 670:
			_pruef("von links trifft sie (oder er blockt normal)", m_.leben < 1.0 or b_.geblockt, [m_.leben, b_.geblockt])
	if chef_ == "kette":
		if b in [560, 698]:
			_nur_chef(7.0)
			spiel.leben.wert = 1.0
			m_._satz_in = 0.0
			m_._pause = 9.0
			merk.nah = 99.0
			merk.dran = false
		if b > 560 and b < 696 or b > 698 and b < 758:
			merk.nah = minf(merk.nah, m_.position.distance_to(spiel.spieler.position))
			merk.dran = merk.dran or b_.zieht == m_
			if b > 698 + 30 and b < 745:
				spiel.steuerung.stick = Vector2(1, 0)
		if b == 696:
			_pruef("Kette zieht mich heran und er schlaegt", merk.dran and merk.nah < 1.8 and spiel.leben.wert < 0.95, [merk, spiel.leben.wert, m_.was, m_._kette_t])
		if b == 745:
			spiel.steuerung.stick = Vector2.ZERO
		if b == 758:
			_pruef("wer zur Seite geht, kommt davon", not merk.dran, merk)
	if b == 765:
		m_.platzen(Vector3(0, 3, 0), 0.8)
	if b == 790:
		_pruef("zerplatzt", m_.was == "weg", m_.was)
		_nur_chef(3.0)
	if b == 830:
		_pruef("wieder heil", m_.leben == 1.0 and m_.metall.fehlt.is_empty() and m_.ab.is_empty() and m_.waffe in ["spinne", "metallarm", "klingen", "sprung", "kette", "halb"], [m_.leben, m_.metall.fehlt, m_.ab])
		if chef_ == "beine":
			var schief := 0
			for i in 6:
				if (m_.metall._fuss[i] as Vector3).distance_to(m_.position) > 2.6 or not (m_.metall._fuss[i] as Vector3).is_finite():
					schief += 1
			_pruef("Fuesse stehen", schief <= 1, [schief, m_.metall._fuss, m_.position])


## Die normalen Leute der Gang Gruen: packen, festhalten, befreien, Hammer, Stein
func _gruen(b: int) -> void:
	spiel.leben.ko = 0.0
	if b == 0:
		_arme(false)
	if b in [2, 120, 240]:
		_allein(1.2, "")
		var o: Node3D = b_.leute[1]       # ein zweiter in der Naehe, sonst packt keiner
		o.was = "kampf"
		o.visible = true
		o.position = m_.position + Vector3(0, 0, 4.0)
		o._pause = 99.0
		o.waffe = "hammer"
		b_._griff_t = 0.0
		m_._pause = 9.0
		m_._folge = 0
		m_._hol_aus(m_.GRIFF)
		merk = {"text": "", "halt": 0, "ort": spiel.spieler.position, "weg": 0.0}
	if b > 2 and b < 110:
		merk.halt += int(b_.halter == m_)
		if b > 40 and b_.halter:
			spiel.steuerung.stick = Vector2(0, 1)
			merk.weg = spiel.spieler.position.distance_to(merk.ort)
	if b == 110:
		spiel.steuerung.stick = Vector2.ZERO
		_pruef("haelt mich etwa anderthalb Sekunden fest, ich komme kaum weg", merk.halt > 50 and merk.halt < 100 and merk.weg < 1.3, merk)
	if b == 165:
		_pruef("haelt mich wieder", b_.halter == m_, [m_.was, m_._hieb])
		_knopf("schlagen")
	if b == 190:
		_pruef("ein Schlag macht mich frei", b_.halter == null and m_.leben < 1.0, [m_.was, m_.leben])
	if b > 240 and b < 290 and spiel.steuerung._schlag == "Kontern" and merk.text == "":
		merk.text = "ja"
		_knopf("schlagen")
	if b == 300:
		_pruef("den Griff kann man kontern", merk.text == "ja" and b_.halter == null and m_.leben < 0.9, [merk, m_.leben, m_.was])
	for k in 3:
		var w: String = ["hammer", "beil", "ring"][k]
		if b == 320 + k * 90:
			spiel._folge = 0
			spiel.arme._faust = 0
			_allein(1.2, w)
			m_.nimm(w)
			m_._pause = 9.0
			m_._folge = 0
			m_._hol_aus(m_.HIEBE[w][0])
			merk.ort = spiel.spieler.position
		if b == 320 + k * 90 + 85:
			_pruef(w + " trifft", spiel.leben.wert < 0.99, [spiel.leben.wert, spiel.spieler.position.distance_to(merk.ort)])
	if b == 600:
		_pruef("Steine", b_.stil("wurf", "") == "stein" and b_.stil("packt", 0.0) > 0.0, b_.stil("wurf", ""))


func _hinstellen() -> void:
	m_.position = spiel.spieler.position + Vector3(sin(spiel.spieler.blick), 0, cos(spiel.spieler.blick)) * 1.6
	m_.was = "kampf"


## Ich stehe an verschiedenen Stellen, er muss ankommen
func _lauf(b: int) -> void:
	if b == 0:
		_arme(false)
		merk = {"da": 0, "n": 0, "min": 99.0}
	var k := b % 300
	if k == 0:
		b_._raeume()
		_nur_chef(3.0)
		merk.min = 99.0
		merk.n += 1
		var a := b / 300 * 1.1 - 2.2
		var o: Dictionary = b_.orte[nr_]
		var ziel: Vector3 = _vor_ort(nr_, 2.0) + Vector3(sin(o.blick + a), 0, cos(o.blick + a)) * 9.0
		var h: Dictionary = spiel.menschen.strahl(ziel + Vector3.UP * 3.0, ziel - Vector3.UP * 4.0, 1 | 16)
		if not h.is_empty():
			_hin(h.position + Vector3.UP * 0.1, 0.0)
	spiel.leben.wert = 1.0
	merk.min = minf(merk.min, m_.position.distance_to(spiel.spieler.position))
	if k == 299:
		merk.da += int(merk.min < 2.6)
		print("    Weg ", merk.n, ": bis auf %.1f m" % merk.min, "  er ", m_.position, " ich ", spiel.spieler.position, " ", m_.was, " stockt %.1f" % m_._stockt)
	if b == 1499:
		_pruef("kommt zu mir", merk.da >= 4, merk)


func _bild_(b: int) -> void:
	var was_ := OS.get_environment("WAS")
	var SICHT := OS.get_environment("SICHT") != ""
	var fotos_: Array = {"steht": [60, 100], "seite": [60, 100], "gruppe": [20, 90, 150, 210], "kette": [60, 72, 76, 80, 90, 104], "halt": [60, 90], "stich": [62, 74, 86, 92, 100, 116], "ab": [70, 84, 110, 160], "tot": [75, 100, 200], "gehalten": [70, 90], "lauf": [62, 70, 78, 86, 94], "satz": [50, 70, 76, 82, 88, 100]}[was_]
	RenderingServer.render_loop_enabled = b < 3 or fotos_.any(func(f): return b >= f - 4 and b <= f)
	spiel.leben.wert = 1.0
	if was_ == "gruppe" and b == 40:
		_wecke()
	if was_ != "gruppe":
		if b == 2:
			_arme(was_ in ["ab", "gehalten"])
		if b == 30:
			_nur_chef(1.8 if not was_ in ["lauf", "satz", "kette"] else 6.0)
			m_._pause = 9.0 if was_ != "lauf" else 0.0
	if was_ == "stich" and b == 58 or was_ == "ab" and b == 44:
		m_._folge = 0
		m_._hol_aus(m_.HIEBE[m_.waffe][0])
	if was_ == "ab" and b == 62:
		_knopf("schlagen")
	if was_ == "tot" and b == 60:
		m_.sterben(Vector3(0.5, 1, 1))
	if was_ == "halt" and b == 34:
		m_.position += Vector3(0, 90, 0)
		m_.was = "weg"
		m_.visible = false
		m_ = b_.leute.filter(func(m): return m.metall == null)[0]
		m_.stelle_hin(spiel.spieler.position + Vector3(sin(spiel.spieler.blick), 0, cos(spiel.spieler.blick)) * 1.2, spiel.spieler.blick + PI, "stehen")
		m_.visible = true
		m_._los()
		b_.wuetend = true
		b_.halter = m_
		b_._halte_t = 1.4
	if was_ in ["satz", "kette"] and b == 31:
		m_._satz_in = 0.0
	if was_ == "gehalten" and b == 40:
		_knopf("greifen")
	var q: Vector3 = spiel.spieler.position
	var vor := Vector3(sin(spiel.spieler.blick), 0, cos(spiel.spieler.blick))
	if was_ == "gruppe" and SICHT:
		pass
	elif was_ == "gruppe":
		_frei_(q + Vector3.UP * 1.7 - vor * 0.6, q + vor * 3.0 + Vector3.UP * 1.1)
	elif OS.get_environment("SICHT") == "":
		var z: Vector3 = m_.position if b > 31 else q
		if was_ in ["seite", "halt"]:
			# zuerst von seiner rechten Seite schraeg vorn, dann von hinten
			_frei_(z + (Vector3(1.5, 1.5, -1.2) if b < 80 else Vector3(1.4, 1.6, 1.5)).rotated(Vector3.UP, spiel.spieler.blick), z + Vector3.UP * 1.15)
			if b in fotos_:
				foto = "%s_%s_%03d" % [chef_, was_, b]
			return
		_frei_(z + Vector3(2.6, 1.7, 2.4 if was_ == "steht" else 0.6).rotated(Vector3.UP, spiel.spieler.blick + (PI if was_ == "steht" else 0.0)), z + Vector3.UP * 1.0 - vor * (0.0 if was_ in ["steht", "tot", "lauf"] else 0.7))
	if b in fotos_:
		foto = "%s_%s_%03d" % [chef_, was_, b]
