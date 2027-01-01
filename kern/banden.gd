extends Node3D
## Schlaegerbanden: feste Treffpunkte auf der ganzen Karte (immer dieselben). Nur die naechste Bande steht wirklich da.
## Sie tun nichts, bis ich einen von ihnen angreife (figuren/schlaeger.gd ruft alarm()). Dann kaempfen alle,
## bis sie mich verlieren. In Gang-Gebieten (GANG) greifen sie an, sobald sie mich sehen, sind viel mehr und holen Nachschub.
## Wer besiegt ist, kommt erst nach NEU Sekunden wieder.

const Plan := preload("res://stadt/plan.gd")
const Schlaeger := preload("res://figuren/schlaeger.gd")
const Figur := preload("res://figuren/figur.gd")
const Metall := preload("res://figuren/metall.gd")
const Zubehoer := preload("res://figuren/zubehoer.gd")

const DA := 90.0                # ab hier stellen sie sich auf
const WEG := 105.0              # ab hier sind sie weg
const ABSTAND := 125.0          # so weit liegen Treffpunkte auseinander
const NEU := 300.0
const ZUGLEICH := 3             # so viele schlagen zugleich
# Viertel -> [Banden je Zelle, Leute]
const WO := {"siedlung": [1.0, 6], "koloss": [1.0, 6], "schrott": [1.0, 6], "hafen": [1.0, 6], "kai": [0.7, 5], "innenstadt": [0.9, 5], "wohnrand": [0.5, 5],
	"altstadt": [0.5, 5], "fluss": [0.8, 5], "schlucht": [0.5, 5], "strand": [0.5, 4], "kueste": [0.35, 4], "villen": [0.25, 4], "kaskade": [0.0, 4]}
# Jede Bande hat ihre Farbe
const FARBEN := ["#0e4a48", "#14265a", "#16401f", "#7a5a14", "#3a1c55", "#8f8b80"]
# Gangs: Viertel -> Name. Orange hat zwei Anfuehrer: "arm" = Metallarm, "beine" = Spinnenbeine. Sie stehen einfach
# bei ihren Leuten, mal der eine, mal der andere, mal keiner.
const GANG := {"hafen": "orange", "kai": "orange", "schrott": "orange",
	"villen": "weiss", "kaskade": "weiss", "strand": "weiss",
	"altstadt": "gruen", "innenstadt": "gruen"}
# Jede Gang kaempft anders. Orange: wilder Haufen, Keulen, Flaschen, immer einer nach dem anderen.
# Weiss: Anzuege, Saebel und Schlagstock, Wurfmesser, weichen aus und setzen sofort nach, kommen als Trupp.
# Gruen: Strassenschlaeger mit Beil, Vorschlaghammer und Schlagring, Pflastersteine. Zaeh und gemein: wer leere Haende
# hat, packt mich und haelt mich fest (packt), damit die anderen zuschlagen koennen. Kommen zu dritt aus allen Ecken.
const ART := {
	"orange": {"hemd": ["#d8590c", "#c24c08", "#e0701a"], "hose": ["#17181b", "#26324a", "#3a3a36"], "kurz": 0.6, "schmuck": false,
		"waffen": ["", "keule", "messer", "", "rohr", "", "keule"], "wurf": "flasche", "trupp": 1, "tempo": 1.0, "weicht": 0.0, "chefs": ["beine", "arm"]},
	"weiss": {"hemd": ["#f4f2ec", "#ffffff", "#e9e6de"], "hose": ["#efece4", "#15161a", "#f4f2ec"], "kurz": 0.0, "schmuck": true,
		"waffen": ["stock", "saebel", "", "stock", "messer", "saebel", ""], "wurf": "wurfmesser", "trupp": 5, "tempo": 1.14, "weicht": 0.6, "chefs": ["klingen", "sprung"]},
	"gruen": {"hemd": ["#1d6b33", "#2a8040", "#134f24"], "hose": ["#2c2d27", "#4a4630", "#17181b"], "kurz": 0.35, "schmuck": false,
		"waffen": ["", "beil", "ring", "hammer", "", "beil", "ring"], "wurf": "stein", "trupp": 3, "pause": 2.2, "tempo": 1.0, "weicht": 0.0, "packt": 0.38, "zaeh": 1.6, "chefs": ["kette", "halb"]},
}
const ANFUEHRER := ["beine", "arm", "klingen", "sprung", "kette", "halb"]
const GANG_LEUTE := 9           # so viele stehen an einem Treffpunkt ...
const NACHSCHUB := 16           # ... und so viele kommen im Kampf noch angerannt
const GANG_ABSTAND := 55.0
const SIEHT := 15.0             # so nah darf ich an eine Gang heran
const VORRAT := 18              # Figuren (Lebende und Tote zusammen)
const DUNKEL := ["#1c1d20", "#2b2a2c", "#33302b"]
const WAFFEN := ["", "keule", "messer", "", "rohr", "", "keule"]

var welt: Node3D
var orte: Array = []            # {ort, blick, zahl, voll, farbe, neu}
var leute: Array = []           # die aktiven Schlaeger
var aktiv := -1
var wuetend := false
var ich := Vector3.ZERO         # meine Fuesse
var fremd := 0.0                # > 0: das war ein Auto, nicht ich
var _pool: Array = []
var _chefs := {}                # "arm", "beine" -> Schlaeger
var _zeit := 0.0
var _takt := 0.0
var _blind := 0.0               # so lange sieht mich keiner
var _wurf_t := 0.0
var _vorn: Array = []           # wer gerade zuschlagen darf
var _flaschen: Array = []
var _waffen: Array = []         # aus der Hand geschlagen: {k, v, t, n}
var womit := ""                 # so schlage ich gerade: faust, haken, arm ("" = etwas anderes)
var geblockt := false           # der letzte Schlag ging ins Leere
var _gefeiert := false
var _nach_t := 0.0
var _trupp := 0                  # so viele kommen noch in diesem Schub
var halter: Node3D = null       # der haelt mich gerade fest
var zieht: Node3D = null        # Kettenhand: zieht mich heran
var _halte_t := 0.0
var _griff_t := 0.0             # erst dann darf wieder einer zupacken
var _friede := 0.0              # bis dahin greift keiner von selbst an (gerade aufgewacht)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_suche_orte()
	for i in 4:
		var m := MeshInstance3D.new()
		m.mesh = Zubehoer._hole("flasche", Color.WHITE)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		_flaschen.append({"k": m, "v": Vector3.ZERO, "t": 0.0, "art": "flasche"})
	for i in 7:
		var m := MeshInstance3D.new()
		m.visible = false
		m.visibility_range_end = 45.0
		add_child(m)
		_waffen.append({"k": m, "v": Vector3.ZERO, "t": 9.0})


func aktive() -> int:
	return leute.size()


## Ist hier gerade eine Gang da?
func gebiet() -> bool:
	return aktiv >= 0 and orte[aktiv].gang != ""


## Was diese Gang ausmacht (ART)
func stil(was: String, sonst: Variant) -> Variant:
	return ART[orte[aktiv].gang].get(was, sonst) if gebiet() else sonst


## So viele Fussgaenger gibt es in einem Gang-Gebiet weniger: die Rechenzeit gehoert den Kaempfern.
func statt(soll: int) -> int:
	return roundi(soll * 0.55) if gebiet() else 0


## So viele kaempfen zugleich in einer Gang
func _hoechstens() -> int:
	var s: int = welt.menschen.soll
	return 12 if s >= 40 else 10 if s >= 30 else 8 if s >= 22 else 6


func lebende() -> int:
	var n := 0
	for m in leute:
		n += int(not m.was in ["tot", "weg", "kriecht"])
	return n


## Schlaegt sich gerade jemand mit mir?
func kampf() -> bool:
	for m in leute:
		if m.was == "kampf":
			return true
	return false


func ruhe(ja: bool) -> void:
	if ja:
		_raeume()
	visible = not ja
	set_process(not ja)


# ---------------------------------------------------------------- Treffpunkte

func _suche_orte() -> void:
	var w: Resource = welt.menschen.wege
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711
	var zellen := []
	for x in range(-5, 7):
		for z in range(-5, 6):
			zellen.append(Vector2i(x, z))
	# immer gleich gemischt, aber nicht reihum: sonst stehen sie in einer Reihe
	for i in range(zellen.size() - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var t: Vector2i = zellen[i]
		zellen[i] = zellen[k]
		zellen[k] = t
	for z: Vector2i in zellen:
		var art: Array = WO.get(Plan.viertel(z), [0.0, 0])
		if rng.randf() >= art[0]:
			continue
		var waende: Array = Array(w.plaetze_in(z)).filter(func(i): return w.platz_art[i] == 3)
		for versuch in mini(14, waende.size()):
			var i: int = waende[rng.randi() % waende.size()]
			var o: Vector3 = w.platz_ort[i]
			if w.raum[w.platz_punkt[i]] < 0.8 or o.distance_to(Plan.BUNKER) < 45.0 or o.distance_to(welt.spieler.position) < 35.0:
				continue
			if orte.any(func(a): return Vector2(a.ort.x - o.x, a.ort.z - o.z).length() < ABSTAND):
				continue
			orte.append({"ort": o, "blick": w.platz_blick[i], "platz": i, "zahl": art[1], "voll": art[1], "farbe": FARBEN[orte.size() % FARBEN.size()], "neu": 0.0,
				"gang": GANG.get(Plan.viertel(z), ""), "chef": "", "chef_bis": -1.0, "rest": 0})
			break
	# Gang-Gebiete: dicht an dicht
	var reihe := []
	for gang in ART:
		reihe.append_array(zellen.filter(func(z): return GANG.get(Plan.viertel(z), "") == gang))
	for z: Vector2i in reihe:
		var gang: String = GANG[Plan.viertel(z)]
		var waende: Array = Array(w.plaetze_in(z)).filter(func(i): return w.platz_art[i] == 3)
		for versuch in mini(60, waende.size()):
			var i: int = waende[rng.randi() % waende.size()]
			var o: Vector3 = w.platz_ort[i]
			if w.raum[w.platz_punkt[i]] < 0.8 or o.distance_to(Plan.BUNKER) < 45.0 or o.distance_to(welt.spieler.position) < 35.0:
				continue
			if orte.any(func(a): return Vector2(a.ort.x - o.x, a.ort.z - o.z).length() < GANG_ABSTAND):
				continue
			orte.append({"ort": o, "blick": w.platz_blick[i], "platz": i, "zahl": 0, "voll": 0, "farbe": "", "neu": 0.0, "gang": gang, "chef": "", "chef_bis": -1.0, "rest": 0})
	for o in orte:
		if o.gang != "":
			o.zahl = GANG_LEUTE
			o.voll = GANG_LEUTE
			o.rest = NACHSCHUB


# ---------------------------------------------------------------- Je Bild

func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_zeit += delta
	fremd -= delta
	_wurf_t -= delta
	_griff_t -= delta
	ich = welt.spieler.global_position + Vector3.UP * welt.spieler.hoch
	# die Figuren einzeln bauen (mit Ladebild sind sie schon fertig: kern/vorwaermen.gd)
	if _chefs.size() < ANFUEHRER.size() and _zeit > 1.0 + (_pool.size() + _chefs.size()) * 0.25:
		baue_naechsten()
	_halten(delta)
	_fliege(delta)
	_waffen_fallen(delta)
	_takt -= delta
	if _takt > 0.0:
		return
	_takt = 0.2
	if aktiv >= 0:
		_pruefe(0.2)
	elif _chefs.size() == ANFUEHRER.size():
		_waehle()


## Zurueck: kommt noch eine?
func baue_naechsten() -> bool:
	if _pool.size() < VORRAT:
		_baue_einen()
	elif _chefs.size() < ANFUEHRER.size():
		_baue_chef(ANFUEHRER[_chefs.size()])
	return _chefs.size() < ANFUEHRER.size()


func _baue_einen() -> void:
	var s := Figur.zufall(randi())
	s.frau = _pool.size() % 6 == 5
	s.haar = "Haar_Knoten" if s.frau else ["Haar_Kurz", "", "Haar_Kurz", "", "Haar_Scheitel"][_pool.size() % 6]
	s.bart = not s.frau and _pool.size() % 2 == 1
	s.breite = 1.05 if s.frau else randf_range(1.12, 1.22)
	s.groesse = randf_range(1.0, 1.06)
	s.schuhe = "#1a1a1c"
	_pool.append(_neuer(s, 0.55))


func _baue_chef(art: String) -> void:
	var s := Figur.zufall({"arm": 7, "kette": 19, "halb": 23}.get(art, 11))
	s.frau = art == "klingen"
	s.haar = {"arm": "Haar_Kurz", "beine": "", "klingen": "Haar_Lang", "sprung": "Haar_Scheitel", "kette": "Haar_Kurz", "halb": ""}[art]
	s.haarfarbe = "#1c1614" if art != "klingen" else "#e6e0d2"
	s.bart = art in ["arm", "beine", "kette"]
	s.breite = {"arm": 1.3, "beine": 1.2, "klingen": 1.08, "sprung": 1.12, "kette": 1.18, "halb": 1.32}[art]
	s.groesse = {"arm": 1.1, "beine": 1.06, "klingen": 1.07, "sprung": 1.05, "kette": 1.04, "halb": 1.12}[art]
	s.schuhe = "#1a1a1c"
	var m := _neuer(s, 0.2)
	m.haerte = 0.35
	m.metall = Metall.new()
	m.add_child(m.metall)
	m.metall.baue(m, art)
	_chefs[art] = m


func _neuer(s: Dictionary, zaeh: float) -> Node3D:
	var m := Schlaeger.new()
	m.welt = welt
	m.leute = welt.menschen
	m.wege = welt.menschen.wege
	m.bande = self
	m.zaeh = zaeh
	m.baue(s)
	m.visible = false
	welt.menschen.add_child(m)
	return m


## Wer fuehrt diese Gruppe heute an? Bleibt eine Weile gleich, auch wenn ich kurz weggehe.
func _wer_fuehrt(o: Dictionary) -> String:
	if o.gang == "" or o.zahl < 3:
		return ""
	if _zeit > o.chef_bis:
		o.chef = (ART[o.gang].chefs + ART[o.gang].chefs + [""]).pick_random()
		o.chef_bis = _zeit + NEU
	return o.chef


func _waehle() -> void:
	if welt.bunker.innen:
		return
	var best := -1
	var weit := DA
	for i in orte.size():
		var d: float = orte[i].ort.distance_to(ich)
		# besiegt: dann ist der naechste dran
		if d < weit and i != aktiv and (orte[i].zahl > 0 or _zeit > orte[i].neu):
			weit = d
			best = i
	if best < 0:
		return
	var o: Dictionary = orte[best]
	if o.zahl < o.voll and _zeit > o.neu:
		o.zahl = o.voll
		o.rest = NACHSCHUB if o.gang != "" else 0
	# nicht vor meinen Augen auftauchen
	if o.zahl <= 0 or (weit < 50.0 or aktiv >= 0) and welt.menschen._sichtbar(o.ort) and welt.menschen._einsehbar(o.ort):
		return
	if aktiv >= 0:
		_schliesse_ab()
	_stelle_auf(best)


func _stelle_auf(nr: int) -> void:
	aktiv = nr
	wuetend = false
	_blind = 0.0
	var o: Dictionary = orte[nr]
	var vor := Vector3(sin(o.blick), 0, cos(o.blick))
	var mitte: Vector3 = o.ort + vor * 1.05
	var zahl: int = mini(o.zahl, _hoechstens()) if o.gang != "" else mini(o.zahl, 4) if welt.menschen.soll <= 22 else o.zahl
	o.rest += o.zahl - zahl if o.gang != "" else 0
	# wer dort lehnt, geht woanders hin
	for m in welt.menschen.liste:
		if not m.gehalten and m.position.distance_to(mitte) < 2.6:
			welt.menschen._stelle(m, false)
	welt.menschen.besetzt[o.platz] = true
	var boden: bool = not welt.menschen.strahl(mitte + Vector3.UP * 0.9, mitte - Vector3.UP * 1.2, 1 | 16).is_empty()
	var rng := RandomNumberGenerator.new()
	rng.seed = nr * 77 + 5
	var chef := _wer_fuehrt(o)
	for i in zahl:
		var p: Vector3 = o.ort
		var blick: float = o.blick
		var art := "wand"
		if i > 0:
			var gut := false
			for versuch in 5:
				var a: float = o.blick + [0.0, 0.1, -0.95, 1.1, -2.0, 2.1, 0.55, -0.5, 1.45][i] + rng.randf_range(-0.15, 0.15) + versuch * 0.4
				var weit := rng.randf_range(1.05, 1.3) - versuch * 0.05 + (0.45 if i == 1 and chef == "beine" else 1.5 if i >= 6 else 0.0)
				p = mitte + Vector3(sin(a), 0, cos(a)) * weit
				if welt.menschen.strahl(mitte + Vector3.UP * 0.6, p + (p - mitte) * 0.3 + Vector3.UP * 0.6, Schlaeger.FEST).is_empty() \
						and not leute.any(func(m): return m.position.distance_squared_to(p) < 0.6):
					gut = true
					break
			if not gut:
				continue
			blick = atan2(mitte.x - p.x, mitte.z - p.z)
			art = ["", "stehen", "rauchen", "reden", "trinken", "stehen", "rauchen", "stehen", "reden"][i]
		var h: Dictionary = welt.menschen.strahl(p + Vector3.UP * 0.9, p - Vector3.UP * 1.2, 1 | 16)
		if not h.is_empty():
			p.y = h.position.y
		elif boden:
			continue
		var m: Node3D = _chefs[chef] if i == 1 and chef != "" and not _chefs[chef] in leute else _hole()
		if m == null:
			break
		_ruest_aus(m, o, nr, i)
		m.stelle_hin(p, blick, art)


## Waffe und Kleidung, und ab jetzt gehoert er dazu.
func _ruest_aus(m: Node3D, o: Dictionary, nr: int, i: int) -> void:
	m.waffe = WAFFEN[(nr + i) % WAFFEN.size()]
	var hemd: String = DUNKEL[(i + nr) % 3] if i % 2 or o.farbe == "" else o.farbe
	if o.gang != "":
		var g: Dictionary = ART[o.gang]
		m.waffe = g.waffen[(nr + i) % g.waffen.size()]
		m.schmuecke(g.schmuck)
		m.figur.kleide(g.hemd[0 if m.metall else (i + nr) % 3], "#15161a" if m.metall and o.gang == "weiss" else g.hose[(i + nr) % 3], 1.0 if m.metall == null and (i * 7 + nr) % 10 < g.kurz * 10.0 else 0.0)
	else:
		m.schmuecke(false)
		m.figur.kleide(hemd, ["#17181b", "#26324a", "#3a3a36"][(i + nr) % 3], 1.0 if i % 3 else 0.0)
	if m.metall == null:
		m.zaeh = ART[o.gang].get("zaeh", 1.5) if o.gang != "" else 0.55      # viele, dafuer fallen sie schneller
	leute.append(m)
	welt.menschen.liste.append(m)


## Eine freie Figur: eine unbenutzte, sonst ein Toter, den ich gerade nicht sehe.
func _hole() -> Node3D:
	var tot: Node3D = null
	for m in _pool:
		if not m in leute:
			return m
		if m.gehalten or not m.was in ["tot", "weg"]:
			continue
		if m.was == "weg" and m._t > 1.0:
			_nimm_weg(m)
			return m
		if m.was == "tot" and m._t > 3.0 and (tot == null or m._t > tot._t) and not (welt.menschen._sichtbar(m.position) and welt.menschen._einsehbar(m.position)):
			tot = m
	if tot:
		_nimm_weg(tot)
	return tot


func _nimm_weg(m: Node3D) -> void:
	if m.gehalten:
		welt.arme.lass_los()
	m.verlasse_platz()
	m.gehalten = false
	m.was = "weg"
	m.visible = false
	m.nachschub = false
	if halter == m:
		lass_mich_los()
	leute.erase(m)
	_vorn.erase(m)
	welt.menschen.liste.erase(m)


# ---------------------------------------------------------------- Nachschub einer Gang

func _schicke_nach(dt: float) -> void:
	var o: Dictionary = orte[aktiv]
	_nach_t -= dt
	# wer weit weg haengen geblieben ist, kommt neu
	for m in leute.duplicate():
		if m.was in ["kampf", "platz"] and not m.gehalten and (wuetend or m.nachschub):
			var d: float = m.position.distance_to(ich)
			if (d > 45.0 or m._stockt > 2.5 and d > 9.0 or not wuetend) and not (welt.menschen._sichtbar(m.position) and welt.menschen._einsehbar(m.position)):
				if m.metall:
					o.zweiter = false       # der Anfuehrer kommt auch wieder
				_nimm_weg(m)
				o.rest += 1
	if not wuetend or o.rest <= 0 or _nach_t > 0.0 or lebende() >= _hoechstens():
		return
	var g: Dictionary = ART[o.gang]
	if g.trupp > 1:
		# ein ganzer Trupp auf einmal, dann Ruhe, bis wieder Platz ist
		if _trupp <= 0:
			if lebende() > _hoechstens() - g.trupp:
				return
			_trupp = g.trupp
		_nach_t = 0.1
	else:
		_nach_t = randf_range(0.5, 1.1)
	var weg := _hinterhalt()
	if weg.is_empty():
		return
	var m: Node3D = null
	if o.rest < NACHSCHUB * 0.6 and not o.get("zweiter", false):
		# gegen Ende kommt auch der andere Anfuehrer
		o.zweiter = true
		for art in g.chefs:
			if not _chefs[art] in leute:
				m = _chefs[art]
	if m == null:
		m = _hole()
	if m == null:
		return
	o.rest -= 1
	_trupp -= 1
	if _trupp <= 0 and g.trupp > 1:
		_nach_t = g.get("pause", 4.0)
	_ruest_aus(m, o, aktiv, randi() % 21)
	m.stelle_hin(weg[0], atan2(ich.x - weg[0].x, ich.z - weg[0].z), "stehen")
	m.nachschub = true
	m.ueber = weg[1]
	m._los()
	if randf() < 0.4:
		m.ruf("schrei", -6.0)


## Wo kommt einer her? Ein Wegpunkt, den ich nicht sehe, von dem aus er aber zu mir laufen kann.
## Zurueck: [Ort, erst dorthin laufen (INF = gleich zu mir)]
func _hinterhalt() -> Array:
	var w: Resource = welt.menschen.wege
	var da: Array = w.punkte_in(w.zelle(ich))
	if da.is_empty():
		return []
	var strahlen := 0
	for versuch in 90:
		var i: int = da[randi() % da.size()]
		var p: Vector3 = w.orte[i]
		var d := p.distance_to(ich)
		if d < 13.0 or d > 42.0 or absf(p.y - ich.y) > 3.0 or w.raum[i] < 0.5:
			continue
		if d < 34.0 and welt.menschen._sichtbar(p) and welt.menschen._einsehbar(p):
			continue
		strahlen += 1
		if strahlen > 5:
			return []
		var frei: Dictionary = welt.menschen.strahl(p + Vector3.UP * 1.2, ich + Vector3.UP * 1.2, 1)
		if frei.is_empty():
			return [p, Vector3.INF]
		for k in range(w.ab[i], w.ab[i + 1]):
			var q: Vector3 = w.orte[w.nach[k]]
			if q.distance_to(ich) < d and welt.menschen.strahl(q + Vector3.UP * 1.2, ich + Vector3.UP * 1.2, 1).is_empty():
				return [p, q]
	return []


## Alle besiegt: die Toten bleiben liegen, der Treffpunkt ist fuer eine Weile leer.
func _schliesse_ab() -> void:
	var o: Dictionary = orte[aktiv]
	welt.menschen.besetzt.erase(o.platz)
	o.zahl = 0
	o.rest = 0
	o.neu = _zeit + NEU
	o.chef_bis = -1.0
	o.zweiter = false
	wuetend = false
	aktiv = -1


## Sie haben mich gesehen.
func _entdeckt() -> void:
	wuetend = true
	_gefeiert = false
	_blind = 0.0
	_wurf_t = 2.5
	_nach_t = 2.0
	for m in leute:
		if m.leben > 0.0:
			m.los_in = randf_range(0.1, 1.1)
			if randf() < 0.3:
				m._ruf_in = randf_range(0.05, 0.9)


## Alle weg. Wer tot ist, fehlt der Bande eine Weile.
func _raeume() -> void:
	if aktiv < 0:
		return
	var o: Dictionary = orte[aktiv]
	var tot := 0
	var lebende_zahl := lebende()
	for m in leute:
		if m.was in ["tot", "weg", "kriecht"]:
			tot += 1
			if m.metall:
				o.chef = ""              # der kommt erst spaeter wieder
				o.chef_bis = _zeit + NEU
		if m.gehalten:
			welt.arme.lass_los()
		m.verlasse_platz()
		m.gehalten = false
		m.was = "weg"
		m.visible = false
		m.nachschub = false
		welt.menschen.liste.erase(m)
	welt.menschen.besetzt.erase(o.platz)
	if o.gang != "":
		var da := lebende_zahl + int(o.rest)
		o.zahl = mini(da, o.voll)
		o.rest = da - o.zahl
		o.zweiter = false
		if da < GANG_LEUTE + NACHSCHUB:
			o.neu = _zeit + NEU
	elif tot > 0:
		o.zahl = maxi(0, o.zahl - tot)
		o.neu = _zeit + NEU
	halter = null
	zieht = null
	leute.clear()
	_vorn.clear()
	for w in _waffen:
		w.k.visible = false
		w.t = 9.0
	aktiv = -1
	wuetend = false


func _pruefe(dt: float) -> void:
	var o: Dictionary = orte[aktiv]
	var nah := 1e9
	var sieht := false
	var kann: Array = []
	for m in leute:
		if m.was == "weg":
			continue
		var d: float = m.position.distance_to(ich)
		nah = minf(nah, d)
		if m.gehalten:
			nah = 0.0
		if m.wehrt_sich() or not wuetend and m.was == "platz":
			kann.append([d, m])
			if not sieht and wuetend and d < 48.0:
				sieht = welt.menschen.strahl(m.position + Vector3.UP * 1.6, ich + Vector3.UP * 1.2, 1).is_empty()
	if o.ort.distance_to(ich) > WEG and nah > 75.0 or welt.bunker.innen:
		_raeume()
		return
	if o.gang != "":
		if not wuetend and nah < SIEHT and _zeit > _friede and welt.leben.ko <= 0.0 and not welt.probe.an:
			for e in kann:
				if e[0] < SIEHT and absf(e[1].position.y - ich.y) < 4.0 and welt.menschen.strahl(e[1].position + Vector3.UP * 1.6, ich + Vector3.UP * 1.2, 1).is_empty():
					_entdeckt()
					break
		_schicke_nach(dt)
		if o.rest <= 0 and lebende() == 0:
			_waehle()                 # hier ist Schluss: steht in der Naehe die naechste Gruppe?
			return
		if not wuetend and lebende() < 3 and o.rest > 0:
			# wieder ruhig, aber kaum noch einer da: die uebrigen sammeln sich am Treffpunkt
			var da: int = o.rest
			_schliesse_ab()
			o.zahl = mini(da, o.voll)
			o.rest = da - o.zahl
			return
	if not wuetend:
		return
	kann.sort_custom(func(a, b): return a[0] < b[0])
	# wer schon vorn ist, bleibt es: sonst wechseln sie dauernd
	_vorn = _vorn.filter(func(m): return m.wehrt_sich() and m.position.distance_to(ich) < 6.0)
	for e in kann:
		if _vorn.size() >= (ZUGLEICH + 1 if o.gang != "" else ZUGLEICH):
			break
		if not e[1] in _vorn:
			_vorn.append(e[1])
	_blind = 0.0 if sieht else _blind + dt
	if _blind > 9.0 or o.ort.distance_to(ich) > 95.0 or welt.leben.ko > 0.0:
		beruhige()


func beruhige() -> void:
	wuetend = false
	_blind = 0.0
	_vorn.clear()


# ---------------------------------------------------------------- Festhalten (Gruen)

## Haelt mich jemand fest oder haenge ich an der Kette? Dann komme ich kaum vom Fleck (spieler.gd).
func gefesselt() -> bool:
	return halter != null or zieht != null


func darf_packen() -> bool:
	return halter == null and zieht == null and _griff_t <= 0.0 and welt.spieler.hoch < 0.4 and not welt.arme.steuert() and lebende() > 1


func halte(wer: Node3D) -> void:
	if not darf_packen() or welt.leben.schutz > 0.0 or welt.leben.ko > 0.0:
		return
	halter = wer
	# ein Schlag auf ihn macht mich sofort frei; im Anzug und mit den Armen schuettle ich ihn schneller ab
	_halte_t = 0.65 if welt.geraet.traegt() or welt.arme.draussen() else 1.5
	welt.klang.kurz("packen", -3.0, randf_range(0.95, 1.05))


func lass_mich_los() -> void:
	if halter:
		halter._pause = 0.9
	halter = null
	_griff_t = randf_range(5.0, 8.5)


func _halten(dt: float) -> void:
	if zieht and not (wuetend and zieht.was == "kampf" and zieht.haengt_dran()):
		zieht = null
	if halter == null:
		return
	_halte_t -= dt
	if _halte_t <= 0.0 or not wuetend or halter.was != "kampf" or halter.leben <= 0.0 or welt.leben.ko > 0.0 or welt.arme.steuert() or halter.position.distance_to(ich) > 1.9:
		lass_mich_los()
		return
	if fmod(_halte_t, 0.24) < dt:
		welt.spieler._zuck = Vector2(randf_range(-0.05, 0.05), randf_range(-0.07, 0.07))      # er zerrt an mir


# ---------------------------------------------------------------- Kampf (ruft figuren/schlaeger.gd)

## Ich habe einen von ihnen angegriffen: alle wissen es.
func alarm(wer: Node3D) -> void:
	if fremd > 0.0 or wuetend or not wer in leute:
		return
	wuetend = true
	_gefeiert = false
	_blind = 0.0
	_wurf_t = 2.0
	for m in leute:
		if m != wer:
			m.los_in = randf_range(0.15, 0.8)


func darf_ran(m: Node3D) -> bool:
	return m in _vorn


func darf_werfen() -> bool:
	if _wurf_t > 0.0:
		return false
	_wurf_t = randf_range(0.8, 1.8)
	return true


## Wer holt in meiner Naehe gerade aus? Der, der zuerst trifft.
func konter_ziel(weit: float) -> Node3D:
	if not wuetend:
		return null
	var best: Node3D = null
	var wert := 0.0
	for m in leute:
		var u: float = m.holt_aus()
		if u >= Schlaeger.REIF and u > wert and m.position.distance_squared_to(ich) < weit * weit:
			wert = u
			best = m
	return best


## Wie viele noch kaempfen koennen
func uebrig() -> int:
	return leute.filter(func(m): return m.leben > 0.22 and not m.was in ["tot", "weg", "kriecht"] and not m.gibt_auf).size() + (orte[aktiv].rest if aktiv >= 0 else 0)


## Einer ist tot: das gibt mir etwas Kraft zurueck. War es der letzte: Zeitlupe.
func gefallen(wer: Node3D) -> void:
	if wuetend and not wer.gezaehlt and welt.leben.ko <= 0.0:
		welt.leben.wert = minf(1.0, welt.leben.wert + (0.15 if wer.metall else 0.05) + (welt.geraet.HEILT if welt.geraet.traegt() else 0.0))
	wer.gezaehlt = true
	if aktiv >= 0 and orte[aktiv].rest > 0:
		return
	if wuetend and not _gefeiert and leute.size() > 2 and leute.all(func(m): return m.was in ["tot", "weg"]):
		_gefeiert = true
		welt.kampf.zeitlupe()


## Seine Waffe fliegt weg und bleibt liegen.
func fallen(art: String, ort: Vector3, vor: Vector3, wucht := 1.5) -> void:
	var w: Dictionary = _waffen.pop_front()
	_waffen.append(w)
	w.k.mesh = Zubehoer._hole(art, Color.WHITE)
	w.k.position = ort
	w.k.rotation = Vector3(0, randf() * TAU, 0)
	w.k.visible = true
	w.v = vor * wucht + Vector3(randf_range(-1, 1), 3.0, randf_range(-1, 1))
	w.t = 0.0


func _waffen_fallen(dt: float) -> void:
	for w in _waffen:
		if w.t > 3.0:
			continue
		w.t += dt
		w.v.y -= 14.0 * dt
		var a: Vector3 = w.k.position
		var b: Vector3 = a + w.v * dt
		var h: Dictionary = welt.menschen.strahl(a, b, 1 | 16)
		if h.is_empty():
			w.k.position = b
			w.k.rotation += Vector3(9.0, 0, 4.0) * dt
		elif h.normal.y > 0.6:
			# flach hinlegen, fertig
			w.k.position = h.position + h.normal * 0.045
			w.k.rotation = Vector3(0, w.k.rotation.y, PI * 0.5)
			w.t = 9.0
			welt.menschen.ton("greif", h.position, -14.0 if w.k.mesh.get_aabb().size.y < 0.8 else -6.0)
		else:
			w.v = Vector3(0, w.v.y, 0) + h.normal
		if w.t > 3.0 and w.t < 9.0:
			w.k.visible = false


## Je mehr es sind, desto weniger tut der einzelne Schlag weh: sonst ist nach fuenf Sekunden Schluss.
func _halb() -> float:
	return 1.0 / (1.0 + 0.17 * maxi(0, lebende() - 4)) if gebiet() else 1.0


func triff(s: float, vor: Vector3, ton: String, _ort: Vector3) -> void:
	if welt.leben.schutz > 0.0:
		return
	welt.klang.kurz(ton, -4.0, randf_range(0.94, 1.06))
	welt.leben.treffer(s * _halb(), vor)
	if ton == "metallarm" and not welt.leben.liegt():
		welt.spieler.weggehauen(vor)
	elif ton == "metalltritt" and not welt.leben.liegt():
		welt.spieler.weggehauen(vor * 0.8)
	elif ton == "hammer" and not welt.leben.liegt():
		welt.spieler.weggehauen(vor * 0.7)
	if ton in ["messer", "stachel", "klinge", "saebel", "beil"]:
		welt.blut.treffer(ich + Vector3.UP * 1.1, vor, 0.25)


## Flasche im Bogen dorthin, wo ich gleich bin
func wirf(wer: Node3D) -> void:
	for f in _flaschen:
		if f.t <= 0.0:
			var von: Vector3 = wer.position + Vector3.UP * 1.85 + Vector3(sin(wer.rotation.y), 0, cos(wer.rotation.y)) * 0.45
			var nach := ich + Vector3.UP * 1.1
			var dauer := clampf(von.distance_to(nach) / 15.0, 0.3, 1.5)
			nach += Vector3(welt.spieler.velocity.x, 0, welt.spieler.velocity.z).limit_length(7.0) * dauer * 0.7
			f.v = (nach - von) / dauer + Vector3.UP * 6.0 * dauer
			f.t = 4.0
			f.art = ART[orte[aktiv].gang].wurf if gebiet() else "flasche"
			f.k.mesh = Zubehoer._hole(f.art, Color.WHITE)
			if f.art == "wurfmesser":
				# flach und schnell, Spitze voran
				dauer = clampf(von.distance_to(nach) / 24.0, 0.15, 1.0)
				f.v = (nach - von) / dauer + Vector3.UP * 6.0 * dauer
			f.k.position = von
			f.k.visible = true
			welt.menschen.ton("wusch", von, -10.0)
			return


func _fliege(dt: float) -> void:
	for f in _flaschen:
		if f.t <= 0.0:
			continue
		f.t -= dt
		var a: Vector3 = f.k.position
		f.v.y -= 12.0 * dt
		var b: Vector3 = a + f.v * dt
		f.k.position = b
		if f.art == "wurfmesser":
			f.k.basis = Basis(Quaternion(Vector3.UP, f.v.normalized()))
		else:
			f.k.rotation += Vector3(11.0, 3.0, 0.0) * dt
		var trifft := false
		var c := Geometry3D.get_closest_point_to_segment(ich + Vector3.UP * 1.0, a, b)
		var d := c - ich
		if Vector2(d.x, d.z).length() < 0.42 and d.y > 0.0 and d.y < 2.0:
			trifft = true
			welt.leben.treffer((0.08 if f.art == "stein" else 0.07) * _halb(), Vector3(f.v.x, 0, f.v.z).normalized())
		else:
			var h: Dictionary = welt.menschen.strahl(a, b, Schlaeger.FEST)
			if not h.is_empty():
				trifft = true
				c = h.position + h.normal * 0.05
		if trifft or f.t <= 0.0:
			f.t = 0.0
			f.k.visible = false
			if trifft and f.art == "wurfmesser":
				welt.menschen.ton("wurfmesser", c, -4.0)
				if d.length() < 2.2 and c.distance_to(ich) < 2.2:
					welt.blut.treffer(c, Vector3(f.v.x, 0, f.v.z).normalized(), 0.3)
			elif trifft and f.art == "stein":
				welt.menschen.ton("stein", c, -3.0)
			elif trifft:
				welt.menschen.ton("flasche", c, -5.0)
				welt.wracks.truemmer.glas(c)
