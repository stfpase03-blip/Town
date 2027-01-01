extends Node3D
## Schlaegerbanden: feste Treffpunkte auf der ganzen Karte (immer dieselben). Nur die naechste Bande steht wirklich da.
## Sie tun nichts, bis ich einen von ihnen angreife (figuren/schlaeger.gd ruft alarm()). Dann kaempfen alle,
## bis sie mich verlieren. Wer besiegt ist, kommt erst nach NEU Sekunden wieder.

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
const GANG := {"hafen": "orange", "kai": "orange", "schrott": "orange"}
const HEMDEN := {"orange": ["#d8590c", "#c24c08", "#e0701a"]}
const ANFUEHRER := ["beine", "arm"]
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


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_suche_orte()
	for i in 4:
		var m := MeshInstance3D.new()
		m.mesh = Zubehoer._hole("flasche", Color.WHITE)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		_flaschen.append({"k": m, "v": Vector3.ZERO, "t": 0.0})
	for i in 7:
		var m := MeshInstance3D.new()
		m.visible = false
		m.visibility_range_end = 45.0
		add_child(m)
		_waffen.append({"k": m, "v": Vector3.ZERO, "t": 9.0})


func aktive() -> int:
	return leute.size()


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
				"gang": GANG.get(Plan.viertel(z), ""), "chef": "", "chef_bis": -1.0})
			break


# ---------------------------------------------------------------- Je Bild

func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_zeit += delta
	fremd -= delta
	_wurf_t -= delta
	ich = welt.spieler.global_position + Vector3.UP * welt.spieler.hoch
	# die Figuren einzeln bauen (mit Ladebild sind sie schon fertig: kern/vorwaermen.gd)
	if _chefs.size() < ANFUEHRER.size() and _zeit > 1.0 + (_pool.size() + _chefs.size()) * 0.25:
		baue_naechsten()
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
	if _pool.size() < 6:
		_baue_einen()
	elif _chefs.size() < ANFUEHRER.size():
		_baue_chef(ANFUEHRER[_chefs.size()])
	return _chefs.size() < ANFUEHRER.size()


func _baue_einen() -> void:
	var s := Figur.zufall(randi())
	s.frau = _pool.size() == 5
	s.haar = "Haar_Knoten" if s.frau else ["Haar_Kurz", "", "Haar_Kurz", "", "Haar_Scheitel"][_pool.size()]
	s.bart = not s.frau and _pool.size() % 2 == 1
	s.breite = 1.05 if s.frau else randf_range(1.12, 1.22)
	s.groesse = randf_range(1.0, 1.06)
	s.schuhe = "#1a1a1c"
	_pool.append(_neuer(s, 0.55))


func _baue_chef(art: String) -> void:
	var s := Figur.zufall(7 if art == "arm" else 11)
	s.frau = false
	s.haar = "Haar_Kurz" if art == "arm" else ""
	s.haarfarbe = "#1c1614"
	s.bart = true
	s.breite = 1.3 if art == "arm" else 1.2
	s.groesse = 1.1 if art == "arm" else 1.06
	s.schuhe = "#1a1a1c"
	var m := _neuer(s, 0.3)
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
		o.chef = ["beine", "beine", "arm", "arm", ""].pick_random()
		o.chef_bis = _zeit + NEU
	return o.chef


func _waehle() -> void:
	if welt.bunker.innen:
		return
	var best := -1
	var weit := DA
	for i in orte.size():
		var d: float = orte[i].ort.distance_to(ich)
		if d < weit:
			weit = d
			best = i
	if best < 0:
		return
	var o: Dictionary = orte[best]
	if o.zahl < o.voll and _zeit > o.neu:
		o.zahl = o.voll
	# nicht vor meinen Augen auftauchen
	if o.zahl <= 0 or weit < 50.0 and welt.menschen._sichtbar(o.ort) and welt.menschen._einsehbar(o.ort):
		return
	_stelle_auf(best)


func _stelle_auf(nr: int) -> void:
	aktiv = nr
	wuetend = false
	_blind = 0.0
	var o: Dictionary = orte[nr]
	var vor := Vector3(sin(o.blick), 0, cos(o.blick))
	var mitte: Vector3 = o.ort + vor * 1.05
	var zahl: int = mini(o.zahl, 4) if welt.menschen.soll <= 22 else o.zahl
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
				var a: float = o.blick + [0.0, 0.1, -0.95, 1.1, -2.0, 2.1][i] + rng.randf_range(-0.15, 0.15) + versuch * 0.4
				var weit := rng.randf_range(1.05, 1.3) - versuch * 0.05 + (0.45 if i == 1 and chef == "beine" else 0.0)
				p = mitte + Vector3(sin(a), 0, cos(a)) * weit
				if welt.menschen.strahl(mitte + Vector3.UP * 0.6, p + (p - mitte) * 0.3 + Vector3.UP * 0.6, Schlaeger.FEST).is_empty() \
						and not leute.any(func(m): return m.position.distance_squared_to(p) < 0.6):
					gut = true
					break
			if not gut:
				continue
			blick = atan2(mitte.x - p.x, mitte.z - p.z)
			art = ["", "stehen", "rauchen", "reden", "trinken", "stehen"][i]
		var h: Dictionary = welt.menschen.strahl(p + Vector3.UP * 0.9, p - Vector3.UP * 1.2, 1 | 16)
		if not h.is_empty():
			p.y = h.position.y
		elif boden:
			continue
		var m: Node3D = _chefs[chef] if i == 1 and chef != "" else _pool[i]
		m.waffe = WAFFEN[(nr + i) % WAFFEN.size()]
		var hemd: String = o.farbe if i % 2 == 0 else DUNKEL[(i + nr) % 3]
		if o.gang != "":
			hemd = HEMDEN[o.gang][0 if m.metall else (i + nr) % 3]
		m.figur.kleide(hemd, ["#17181b", "#26324a", "#3a3a36"][(i + nr) % 3], 1.0 if i % 3 else 0.0)
		leute.append(m)
		welt.menschen.liste.append(m)
		m.stelle_hin(p, blick, art)


## Alle weg. Wer tot ist, fehlt der Bande eine Weile.
func _raeume() -> void:
	if aktiv < 0:
		return
	var o: Dictionary = orte[aktiv]
	var tot := 0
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
		welt.menschen.liste.erase(m)
	welt.menschen.besetzt.erase(o.platz)
	if tot > 0:
		o.zahl = maxi(0, o.zahl - tot)
		o.neu = _zeit + NEU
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
		if m.wehrt_sich():
			kann.append([d, m])
			if not sieht and wuetend and d < 48.0:
				sieht = welt.menschen.strahl(m.position + Vector3.UP * 1.6, ich + Vector3.UP * 1.2, 1).is_empty()
	if o.ort.distance_to(ich) > WEG and nah > 75.0 or welt.bunker.innen:
		_raeume()
		return
	if not wuetend:
		return
	kann.sort_custom(func(a, b): return a[0] < b[0])
	# wer schon vorn ist, bleibt es: sonst wechseln sie dauernd
	_vorn = _vorn.filter(func(m): return m.wehrt_sich() and m.position.distance_to(ich) < 6.0)
	for e in kann:
		if _vorn.size() >= ZUGLEICH:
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
	return leute.filter(func(m): return m.leben > 0.22 and not m.was in ["tot", "weg", "kriecht"] and not m.gibt_auf).size()


## Einer ist tot. War es der letzte: Zeitlupe.
func gefallen() -> void:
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


func triff(s: float, vor: Vector3, ton: String, _ort: Vector3) -> void:
	if welt.leben.schutz > 0.0:
		return
	welt.klang.kurz(ton, -4.0, randf_range(0.94, 1.06))
	welt.leben.treffer(s, vor)
	if ton == "metallarm" and not welt.leben.liegt():
		welt.spieler.weggehauen(vor)
	if ton in ["messer", "stachel"]:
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
		f.k.rotation += Vector3(11.0, 3.0, 0.0) * dt
		var trifft := false
		var c := Geometry3D.get_closest_point_to_segment(ich + Vector3.UP * 1.0, a, b)
		var d := c - ich
		if Vector2(d.x, d.z).length() < 0.42 and d.y > 0.0 and d.y < 2.0:
			trifft = true
			welt.leben.treffer(0.07, Vector3(f.v.x, 0, f.v.z).normalized())
		else:
			var h: Dictionary = welt.menschen.strahl(a, b, Schlaeger.FEST)
			if not h.is_empty():
				trifft = true
				c = h.position + h.normal * 0.05
		if trifft or f.t <= 0.0:
			f.t = 0.0
			f.k.visible = false
			if trifft:
				welt.menschen.ton("flasche", c, -5.0)
				welt.wracks.truemmer.glas(c)
