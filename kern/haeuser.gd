extends Node3D
## Begehbare Haeuser: Haustuer, Treppenhaus bis aufs Dach, auf jedem Stock Wohnungen. Die Bausteine (Netze, Koerper)
## sind fertig gerechnet (stadt/innen.gd, gebacken/innen.bin) und werden nur dort aufgestellt, wo ich gerade bin.
## Die Tueren stehen in stadt.tueren: [Lage (Mitte der Haustuer, y = Hochparterre), Hoehe des Hochparterres, Stockwerke,
## links Wohnung?, rechts?, Zahl], Laeden: [Lage, Art], Villen und Laeden der Hochhaeuser: [Lage, Baustein, 1 oder -1 = gespiegelt]. Haustuer und Dachtuer gehen von selbst auf, Wohnungen mit dem Knopf oder mit einem Schlag.

const Innen := preload("res://stadt/innen.gd")
const VI := preload("res://stadt/villa_innen.gd")
const LI := preload("res://stadt/laden_innen.gd")
const Gebacken := preload("res://stadt/gebacken.gd")
const STOCK := 3.0
const TOENE := {"fernseher": -17.0, "luefter": -16.0, "beat": -9.0, "tropfen": -12.0, "kuehlschrank": -15.0, "automaten": -10.0,
	"kamin": -13.0, "klavier": -13.0, "musik": -8.0, "kaffee": -14.0, "foehn": -15.0, "uhr": -14.0, "ofen": -17.0}

var welt: Node3D
var drin := false               # bin ich in einem Haus? (Kamera naeher, kein Klettern)
var dumpf := 0.0                # so weit ist die Stadt nicht mehr zu hoeren (0..1)
var _teile := {}                # Name -> Baustein
var _haeuser: Array = []
var _zellen := {}               # Zellen, deren Tueren schon hier sind
var _laeden: Array = []
var _villen: Array = []         # wie Laeden: EIN Baustein, mehrere Tueren (stadt/villa_innen.gd)
var _zu := {}                   # "haus"/"dach" -> MultiMesh: alle geschlossenen Tueren der Stadt
var _hier: Dictionary = {}      # das Haus, in dem ich bin
var _hand: Dictionary = {}      # Tuer in Reichweite
var _schlag_t := -1.0
var _lichter: Array = []
var _flur: AudioStreamPlayer
var _quelle: AudioStreamPlayer
var _klang_art := ""
var _t := 0
var _t_delta := 0.0


func _ready() -> void:
	if not Innen.BEGEHBAR:
		return
	preload("res://bau/material.gd").laden()
	_teile = Gebacken.innen()
	for art: String in ["haus", "dach"]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _teile["blatt_" + art].netz
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_zu[art] = mm
	for i in 6:
		var l := OmniLight3D.new()
		l.omni_range = 6.5
		l.light_specular = 0.2
		l.shadow_enabled = false
		l.visible = false
		add_child(l)
		_lichter.append({"l": l, "key": "", "an": false, "kraft": 0.0})
	_flur = _abspieler("hausflur")
	_quelle = _abspieler("beat")


func _abspieler(name: String) -> AudioStreamPlayer:
	var a := AudioStreamPlayer.new()
	a.stream = _ton(name)
	a.volume_db = -60.0
	add_child(a)
	return a


static func _ton(name: String) -> AudioStream:
	var s: AudioStreamOggVorbis = load("res://ton/%s_1.ogg" % name)
	s.loop = true
	return s


# ---------------------------------------------------------------- Welche Haeuser gibt es

func _sammle() -> void:
	var neu := false
	for h in _haeuser.duplicate():
		if not welt.stadt.tueren.has(h.zelle):
			_raeume(h)
			_haeuser.erase(h)
			_zellen.erase(h.zelle)
			neu = true
	for l in _laeden + _villen:
		if not welt.stadt.tueren.has(l.zelle):
			_entlasse(l, func(_m): return true)
			l.wurzel.queue_free()
			if l.k != null:
				l.k.queue_free()
			_laeden.erase(l)
			_villen.erase(l)
			_zellen.erase(l.zelle)
	for z in welt.stadt.tueren:
		if _zellen.has(z):
			continue
		_zellen[z] = true
		for e: Array in welt.stadt.tueren[z]:
			if e.size() == 2:
				_laden_neu(z, e)
				continue
			if e.size() == 3:
				_villa_neu(z, e)
				continue
			neu = true
			var t: Transform3D = e[0]
			_haeuser.append({"nr": 0, "zelle": z, "t": t, "inv": t.affine_inverse(), "tief": e[1], "stock": e[2], "l": e[3], "r": e[4],
				"saat": e[5], "stil": int(e[5]) % Innen.STILE, "k": null, "etagen": {}, "wohnungen": {}, "tueren": {}, "kaputt": {}, "leute": []})
	if not neu:
		return
	for art in _zu:
		_zu[art].instance_count = _haeuser.size()
	for i in _haeuser.size():
		_haeuser[i].nr = i
		_zeige_zu(_haeuser[i], _haeuser[i].k == null)


## Laden: Tuer haengt immer, Einrichtung nur, wenn ich nah bin
func _laden_neu(zelle: Vector2i, e: Array) -> void:
	var t: Transform3D = e[0]
	var l := {"zelle": zelle, "t": t, "inv": t.affine_inverse(), "art": e[1], "teil": "laden_" + e[1], "seite": 0, "k": null, "leute": [], "wohnungen": {}, "tief": 0.0, "stock": 1}
	var k := Node3D.new()
	k.transform = t
	add_child(k)
	_tuer(l, "laden", 0, 0, k)
	l.wurzel = k
	_laeden.append(l)


func _villa_neu(zelle: Vector2i, e: Array) -> void:
	var t: Transform3D = e[0]
	var s: float = e[2]
	var plan: GDScript = LI if LI.HAEUSER.has(e[1]) else VI
	var l := {"plan": plan, "zelle": zelle, "t": t, "inv": t.affine_inverse(), "art": e[1], "teil": e[1], "seite": int(s), "k": null, "leute": [], "wohnungen": {},
		"tief": 0.0, "stock": 1, "raeume": plan.raeume(e[1], s), "blaetter": []}
	l.kasten = l.raeume.reduce(func(a: AABB, b: AABB): return a.merge(b))
	var k := Node3D.new()
	k.transform = t
	add_child(k)
	var i := 0
	for q: Array in plan.tueren(e[1], s):
		_tuer(l, "villa", i, 0, k, q)
		if plan == LI:
			# von weitem sieht man die Tuer nicht: spart Zeichnen
			l.blaetter[-1].k.get_child(0).visibility_range_end = 130.0
		i += 1
	l.wurzel = k
	_villen.append(l)


func _villa(l: Dictionary, p: Vector3) -> void:
	var q: Vector3 = l.inv * p
	if l.k == null and absf(q.x) + absf(q.z) > 60.0:
		return
	var k: AABB = l.kasten
	var weit := q.distance_to(q.clamp(k.position, k.end))
	if l.k == null and weit < 11.0:
		l.k = Node3D.new()
		l.k.transform = l.t
		add_child(l.k)
		_netz(l.teil, l.k, Transform3D(Basis.from_scale(Vector3(l.seite, 1, 1)), Vector3.ZERO))
		_fest(l.teil, l.k, l.seite < 0)
		_besuch(l, 0, l.seite, _teile[l.teil].plaetze, l.plan.HAEUSER[l.teil][1], "villen" if l.plan == VI else "innenstadt")
	elif l.k != null and weit > 17.0:
		_entlasse(l, func(_m): return true)
		l.k.queue_free()
		l.k = null
	if weit > 40.0:
		return
	if l.k != null and l.raeume.any(func(r: AABB): return r.has_point(q + Vector3.UP * 0.4)):
		_hier = l
	for d in l.blaetter:
		_selbst(d, q)


func _laden(l: Dictionary, p: Vector3) -> void:
	var q: Vector3 = l.inv * p
	var weit := Vector2(q.x - Innen.LADEN_B * 0.5, q.z + 4.0).length() + absf(q.y) * 2.0
	if l.k == null and weit < 22.0:
		l.k = Node3D.new()
		l.k.transform = l.t
		add_child(l.k)
		_netz("laden_" + l.art, l.k)
		_fest("laden_" + l.art, l.k)
		_besuch(l, 0, 0, _teile["laden_" + l.art].plaetze, 3)
	elif l.k != null and weit > 28.0:
		_entlasse(l, func(_m): return true)
		l.k.queue_free()
		l.k = null
	if l.k != null and q.z < -0.05 and q.z > Innen.LADEN_T and q.x > 0.0 and q.x < Innen.LADEN_B and q.y > -0.5 and q.y < Innen.LADEN_H:
		_hier = l
	_selbst(l.tuer.blatt, q)


func _zeige_zu(h: Dictionary, ja: bool) -> void:
	for art: String in _zu:
		var t: Transform3D = h.t * _lage(h, art, 0, 0, 0.0)
		_zu[art].set_instance_transform(h.nr, t if ja else Transform3D(Basis().scaled(Vector3.ONE * 0.0001), t.origin))


## Lage eines Tuerblatts, auf = 0 (zu) .. 1 (offen)
func _lage(h: Dictionary, art: String, stock: int, seite: int, auf: float) -> Transform3D:
	match art:
		"haus":
			return Transform3D(Basis(Vector3.UP, 1.62 * auf), Vector3(-Innen.TUER_B + 0.01, -h.tief, -0.14))
		"dach":
			return Transform3D(Basis(Vector3.UP, 1.75 * auf), Vector3(-Innen.DT_B + 0.01, (h.stock - 1) * STOCK + Innen.DACH, Innen.HINTEN - 0.1))
		"villa":
			return Transform3D()
		"laden":
			return Transform3D(Basis(Vector3.UP, 1.62 * auf), Vector3(Innen.LT0 + 0.01, 0.0, -0.14))
	return Transform3D(Basis(Vector3.UP, -PI * 0.5 + 1.5 * auf * seite), Vector3(seite * 2.075, stock * STOCK, Innen.WT0 + 0.05))


# ---------------------------------------------------------------- Aufstellen und wegraeumen

func _netz(name: String, wohin: Node3D, t := Transform3D()) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _teile[name].netz
	mi.transform = t
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wohin.add_child(mi)


## Feste Koerper eines Bausteins; spiegel = linke Wohnung
func _fest(name: String, wohin: Node3D, spiegel := false) -> void:
	var b: Dictionary = _teile[name]
	var key := "formen_l" if spiegel else "formen"
	if not b.has(key):
		# nur einmal je Baustein: [Form, Lage, Ebene]
		var aus := []
		var s := Vector3(-1, 1, 1) if spiegel else Vector3.ONE
		for q: Array in [[b.kisten, 1], [b.duenn, 0]]:
			for k: Array in q[0]:
				var form := BoxShape3D.new()
				form.size = k[1]
				aus.append([form, Transform3D(Basis(Vector3.UP, k[2] * s.x), k[0] * s), q[1] if q[1] else (8 if k[1].y > 1.2 else 16)])
		for q: Array in [[b.daecher, 1], [b.gel, 8]]:
			for e: PackedVector3Array in q[0]:
				var form := ConvexPolygonShape3D.new()
				form.points = Transform3D(Basis.from_scale(s), Vector3.ZERO) * e
				aus.append([form, Transform3D(), q[1]])
		b[key] = aus
	var koerper := {}
	for f: Array in b[key]:
		if not koerper.has(f[2]):
			var k := StaticBody3D.new()
			k.collision_layer = f[2]
			k.collision_mask = 0
			koerper[f[2]] = k
		var c := CollisionShape3D.new()
		c.shape = f[0]
		c.transform = f[1]
		koerper[f[2]].add_child(c)
	for k in koerper.values():
		wohin.add_child(k)


func _stelle_auf(h: Dictionary) -> void:
	h.k = Node3D.new()
	h.k.transform = h.t
	add_child(h.k)
	var i := 0
	for s in Innen.STUFEN.size():
		if absf(Innen.STUFEN[s] - h.tief) < absf(Innen.STUFEN[i] - h.tief):
			i = s
	var name := "eingang_%d_%d" % [h.stil, i]
	_netz(name, h.k)
	_fest(name, h.k)
	_tuer(h, "haus", 0, 0, h.k)
	_tuer(h, "dach", 0, 0, h.k)
	_zeige_zu(h, false)


func _raeume(h: Dictionary) -> void:
	if h.k == null:
		return
	for k in h.etagen.keys():
		_etage_weg(h, k)
	_entlasse(h, func(_m): return true)
	h.tueren.clear()
	h.k.queue_free()
	h.k = null
	_zeige_zu(h, true)
	if _hier == h:
		_hier = {}
		drin = false


## Die Leute aus dem Haus gehen wieder in die Stadt
func _entlasse(h: Dictionary, wen: Callable) -> void:
	for e: Array in h.leute.duplicate():
		if not is_instance_valid(e[0]):
			h.leute.erase(e)
		elif wen.call(e):
			h.leute.erase(e)
			if e[0].drinnen and not e[0].gehalten and e[0] != welt.arme.traegt:
				welt.menschen._stelle(e[0], false)


func _wuerfel(h: Dictionary, stock: int, seite: int, was: int) -> int:
	return absi(hash([h.saat, stock, seite, was]))


func _etage(h: Dictionary, stock: int) -> void:
	var k := Node3D.new()
	k.position.y = stock * STOCK
	h.k.add_child(k)
	h.etagen[stock] = k
	var name := ("dach_%d" if stock == h.stock - 1 else "treppe_%d") % h.stil
	_netz(name, k)
	_fest(name, k)
	_netz("nummer_%d" % mini(stock, 17), k)
	var s := "schmutz_%d" % (_wuerfel(h, stock, 0, 1) % 12)
	_netz(s, k)
	_fest(s, k)
	for seite: int in [-1, 1]:
		_tuer(h, "wohnung", stock, seite, k)
		if h.kaputt.has([stock, seite]):
			_wohnung(h, stock, seite)
	if h.leute.size() < 3 and _wuerfel(h, stock, 0, 2) % 3 > 0:
		_besuch(h, stock, 0, _teile[s].plaetze, 1)


func _etage_weg(h: Dictionary, stock: int) -> void:
	for seite: int in [-1, 1]:
		_wohnung_weg(h, stock, seite)
		h.tueren.erase(["wohnung", stock, seite])
	_entlasse(h, func(e): return e[1] == stock)
	h.etagen[stock].queue_free()
	h.etagen.erase(stock)


func _tuer(h: Dictionary, art: String, stock: int, seite: int, wohin: Node3D, villa := []) -> void:
	var d := {"art": art, "stock": stock, "seite": seite, "ist": 0.0, "soll": 0.0, "k": Node3D.new(), "h": h, "kaputt": false}
	wohin.add_child(d.k)
	if art == "villa":
		d.lage = villa[0]
		d.gr = Vector2(villa[1], villa[2])
		d.schieb = villa[3] == VI.SCHIEBE
	_netz("blatt_%s_%d" % [h.teil, stock] if art == "villa" else "blatt_" + art if art != "wohnung" else ("blatt_wohnung_%d" % (_wuerfel(h, stock, seite, 3) % 4)), d.k)
	var gr: Vector2 = d.gr if art == "villa" else Vector2(Innen.LT_B, Innen.LT_H) if art == "laden" else Vector2(Innen.TUER_B * 2.0, Innen.TUER_H) if art == "haus" else (Vector2(Innen.DT_B * 2.0, Innen.DT_H) if art == "dach" else Vector2(Innen.WT1 - Innen.WT0, Innen.WT_H))
	var fest := StaticBody3D.new()
	fest.collision_mask = 0
	d.form = CollisionShape3D.new()
	d.form.shape = BoxShape3D.new()
	d.form.shape.size = Vector3(gr.x, gr.y, 0.1)
	d.form.position = Vector3(gr.x * 0.5, gr.y * 0.5, -0.15 if art == "villa" else 0.0)
	fest.add_child(d.form)
	d.k.add_child(fest)
	if art == "villa":
		h.blaetter.append(d)
		_schwenke(d)
		return
	if art == "laden":
		h.tuer = {"blatt": d}
		_schwenke(d)
		return
	h.tueren[[art, stock, seite]] = d
	if art == "wohnung" and h.kaputt.has([stock, seite]):
		d.kaputt = true
		d.form.disabled = true
		_liegt(d, 1.0, h.kaputt[[stock, seite]])
	else:
		_schwenke(d)


func _schwenke(d: Dictionary) -> void:
	var auf := smoothstep(0.0, 1.0, d.ist)
	if d.art == "villa":
		d.k.transform = d.lage * (Transform3D(Basis(), Vector3(d.gr.x * 0.93 * auf, 0, 0)) if d.schieb else Transform3D(Basis(Vector3.UP, 1.62 * auf), Vector3(0.01, 0, 0)))
		return
	var t := _lage(d.h, d.art, d.stock, d.seite, auf)
	if d.art == "wohnung":
		t.origin.y = 0.0          # haengt am Stockwerk
	d.k.transform = t


## Eingetretene Tuer: kippt nach innen (hin = 1) oder ins Treppenhaus (-1), q = 0 steht .. 1 liegt
func _liegt(d: Dictionary, q: float, hin: int) -> void:
	var t := _lage(d.h, "wohnung", 0, d.seite, 0.0)
	var b := Basis(Vector3(0, 0, -d.seite * hin), q * 1.53)
	d.k.transform = Transform3D(b * t.basis, t.origin + Vector3(d.seite * hin * 0.12 * q, 0.07 * q, 0))


func _wohnung(h: Dictionary, stock: int, seite: int) -> void:
	var key := [stock, seite]
	if h.wohnungen.has(key) or not h.etagen.has(stock) or not (h.l if seite < 0 else h.r):
		return
	var k := Node3D.new()
	h.etagen[stock].add_child(k)
	var name := "wohnung_%d" % (_wuerfel(h, stock, seite, 4) % Innen.RAEUME.size())
	_netz(name, k, Transform3D(Basis.from_scale(Vector3(seite, 1, 1)), Vector3.ZERO))
	_fest(name, k, seite < 0)
	var worte := name.replace("wohnung", "worte") + "_%d" % seite
	if _teile.has(worte):
		_netz(worte, k)
	h.wohnungen[key] = {"k": k, "name": name}
	_besuch(h, stock, seite, _teile[name].plaetze, 2)


func _wohnung_weg(h: Dictionary, stock: int, seite: int) -> void:
	var key := [stock, seite]
	if h.wohnungen.has(key):
		h.wohnungen[key].k.queue_free()
		h.wohnungen.erase(key)
		_entlasse(h, func(e): return e[1] == stock and e[2] == seite)


## Bewohner: kommen aus der Ferne, wo ich sie nicht sehe
func _besuch(h: Dictionary, stock: int, seite: int, orte: Array, hoechstens: int, kleider := "siedlung") -> void:
	var leute: Node3D = welt.menschen
	if not leute.visible:
		return
	var frei: Array = leute.liste.filter(func(m): return not m.gehalten and not m.drinnen and m.weit > 22.0 and not leute._sichtbar(m.position) and not m.was in ["fliegt", "schwimmt"])
	frei.sort_custom(func(a, b): return a.weit > b.weit)
	for o: Array in orte:
		if hoechstens <= 0 or frei.is_empty():
			return
		if TOENE.has(o[0]):
			continue
		hoechstens -= 1
		var m: Node3D = frei.pop_front()
		var t: Transform3D = o[1]
		var p := t.origin
		var w := atan2(t.basis.z.x, t.basis.z.z)
		if seite < 0:
			p.x = -p.x
			w = -w
		leute._kleide(m, kleider)
		m.setze_lage(o[0], h.t * (p + Vector3.UP * stock * STOCK), w + h.t.basis.get_euler().y)
		h.leute.append([m, stock, seite])


# ---------------------------------------------------------------- Knopf und Schlag

## Mitte einer Tuer im Haus
func _mitte(d: Dictionary) -> Vector3:
	match d.art:
		"haus": return Vector3(0, -d.h.tief + 1.0, -0.14)
		"villa": return d.lage * Vector3(d.gr.x * 0.5, 1.0, -0.15)
		"laden": return Vector3(Innen.LT0 + Innen.LT_B * 0.5, 1.0, -0.14)
		"dach": return Vector3(0, (d.h.stock - 1) * STOCK + Innen.DACH + 1.0, Innen.HINTEN - 0.1)
	return Vector3(d.seite * 2.075, d.stock * STOCK + 1.0, (Innen.WT0 + Innen.WT1) * 0.5)


func knoepfe() -> Array:
	return [["tuer", "Tür zu" if _hand.soll > 0.5 else "Tür auf"]] if not _hand.is_empty() else []


func tuer_knopf() -> void:
	if not _hand.is_empty():
		_bewege(_hand, _hand.soll < 0.5)


func _bewege(d: Dictionary, auf: bool) -> void:
	if d.kaputt or (d.soll > 0.5) == auf:
		return
	if auf and d.art == "wohnung":
		_wohnung(d.h, d.stock, d.seite)
	d.soll = 1.0 if auf else 0.0
	if d.art == "laden" and auf:
		welt.klang.kurz("ladenglocke", -9.0, randf_range(0.97, 1.03))
	if d.art == "villa" and d.h.plan == LI:
		welt.klang.kurz("ladentuer_auf" if auf else "ladentuer_zu", -8.0, randf_range(0.97, 1.03))
		return
	if d.art == "villa":
		welt.klang.kurz(("schiebetuer" if d.schieb else "villentuer") + ("_auf" if auf else "_zu"), -8.0, randf_range(0.96, 1.04))
		return
	welt.klang.kurz(("tuer_auf" if auf else "tuer_zu") if d.art == "wohnung" else ("haustuer_auf" if auf else "haustuer_zu"), -8.0, randf_range(0.94, 1.06))


## Faust oder Greifarm: der Schlag kommt gleich an
func schlag() -> void:
	if not Innen.BEGEHBAR:
		return
	if _schlag_t < 0.0:
		_schlag_t = 0.16


func _tritt() -> void:
	if _hier.is_empty() or _hier.has("art"):
		return
	var q: Vector3 = _hier.inv * welt.spieler.global_position + Vector3.UP
	var vor: Vector3 = (_hier.inv.basis * (Vector3(sin(welt.spieler.blick), 0, cos(welt.spieler.blick)))).normalized()
	var weit := 3.4 if welt.arme.draussen() else 1.7
	for d in _hier.tueren.values():
		if d.art != "wohnung" or d.kaputt or d.ist > 0.3:
			continue
		var w := _mitte(d) - q
		if absf(w.y) > 1.2 or w.length() > weit:
			continue
		w.y = 0.0
		if w.length() > 0.5 and w.normalized().dot(vor) < 0.6:
			continue
		if not (_hier.l if d.seite < 0 else _hier.r):
			# dahinter ist nichts: sie haelt
			welt.klang.kurz("tuer_tritt", -11.0, 1.2)
			welt.kamera.stoss(0.04)
			return
		var hin := 1 if absf(q.x) < 2.07 else -1
		_wohnung(_hier, d.stock, d.seite)
		_hier.kaputt[[d.stock, d.seite]] = hin
		d.kaputt = true
		d.form.set_deferred("disabled", true)
		if d == _hand:
			_hand = {}
		var tw: Tween = d.k.create_tween()
		tw.tween_method(func(x: float): _liegt(d, x, hin), 0.0, 1.0, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_method(func(x: float): _liegt(d, 1.0 - 0.05 * sin(x * PI), hin), 0.0, 1.0, 0.16)
		welt.klang.kurz("tuer_tritt", -3.0, randf_range(0.92, 1.05))
		welt.kamera.stoss(0.1)
		welt.menschen.schreck(_hier.t * _mitte(d), 7.0)
		return


# ---------------------------------------------------------------- Takt (kern/spiel.gd, vor meiner Bewegung)

func schritt(delta: float) -> void:
	if not Innen.BEGEHBAR:
		return
	_t += 1
	if _t % 20 == 1:
		_sammle()
	visible = not welt.bunker.innen
	var p: Vector3 = welt.spieler.global_position
	_hier = {}
	_hand = {}
	var hand := 1.75
	_t_delta = delta
	for h in _haeuser:
		var d2: Vector3 = p - h.t.origin
		if absf(d2.x) + absf(d2.z) > 40.0:
			if h.k != null:
				_raeume(h)
			continue
		var q: Vector3 = h.inv * p
		var oben: float = h.stock * STOCK
		var nah: bool = absf(q.x) < 15.0 and q.z > -16.0 and q.z < 14.0 and q.y > -h.tief - 7.0 and q.y < oben + 9.0 and not welt.bunker.innen
		if h.k == null:
			if not nah:
				continue
			_stelle_auf(h)
		elif not nah and (absf(q.x) > 19.0 or q.z < -20.0 or q.z > 18.0 or q.y < -h.tief - 9.0 or q.y > oben + 13.0):
			_raeume(h)
			continue
		# bin ich drin?
		var innen: bool = q.z < -0.05 and q.y > -h.tief - 0.4 and (absf(q.x) < Innen.X + 0.1 and q.z > Innen.HINTEN - 0.05 and q.y < oben + 3.0 or absf(q.x) < 7.55 and q.z > Innen.TIEF and q.y < oben - 0.1 and q.y > -0.4)
		if innen:
			_hier = h
		_etagen(h, q, innen)
		for d in h.tueren.values():
			if d.kaputt:
				continue
			if d.art != "wohnung":
				_selbst(d, q)
				continue
			var w := _mitte(d) - q - Vector3.UP
			var waag := Vector2(w.x, w.z).length()
			if innen and waag < hand and absf(w.y) < 1.3 and d.ist == d.soll and (h.l if d.seite < 0 else h.r):
				hand = waag
				_hand = d
			if d.ist != d.soll:
				# nicht zuschlagen, solange ich im Rahmen stehe
				if d.soll < 0.5 and waag < 0.85 and absf(w.y) < 1.5 and d.ist < 0.6:
					continue
				d.ist = move_toward(d.ist, d.soll, delta / 0.42)
				d.form.disabled = d.ist > 0.25
				_schwenke(d)
				if d.ist == 0.0 and d.art == "wohnung" and not (innen and absf(q.x) > 2.0 and signf(q.x) == d.seite):
					_wohnung_weg(h, d.stock, d.seite)
	for l in _laeden:
		_laden(l, p)
	for l in _villen:
		_villa(l, p)
	_t_delta = delta
	drin = not _hier.is_empty()
	if _schlag_t > 0.0:
		_schlag_t -= delta
		if _schlag_t <= 0.0:
			_schlag_t = -1.0
			_tritt()
	_licht(delta, p)
	_klang(delta, p)


## Haustuer, Dachtuer, Ladentuer: gehen von selbst auf und zu
func _selbst(d: Dictionary, q: Vector3) -> void:
	var w := _mitte(d) - q - Vector3.UP
	if d.art == "villa":
		w = w * d.lage.basis          # quer zur Tuer messen
	var waag := Vector2(w.x, w.z).length()
	var tempo: float = welt.spieler.tempo_jetzt
	if d.soll < 0.5 and waag < 1.9 + tempo * 0.22 and absf(w.x) < 1.5 and absf(w.y) < 1.6 and not welt.arme.steuert():
		_bewege(d, true)
	elif d.soll > 0.5 and (waag > 3.6 + tempo * 0.25 or absf(w.y) > 3.0):
		_bewege(d, false)
	if d.ist != d.soll:
		d.ist = move_toward(d.ist, d.soll, _t_delta / 0.42)
		d.form.disabled = d.ist > 0.25
		_schwenke(d)


## Welche Stockwerke gebraucht werden: um mich herum, unten an der Tuer, oben am Ausstieg. Je Schritt hoechstens eines.
func _etagen(h: Dictionary, q: Vector3, innen: bool) -> void:
	var hier := clampi(floori(q.y / STOCK + 0.05), 0, h.stock - 1)
	var soll := {}
	if innen:
		for i in range(hier - 2, hier + 3):
			soll[i] = true
	if q.y < 4.0:
		soll[0] = true
		soll[1] = true
	if q.y > h.stock * STOCK - 5.0:
		soll[h.stock - 1] = true
		soll[h.stock - 2] = true
	for k in h.etagen.keys():
		if not soll.has(k) and absi(k - hier) > 2:
			_etage_weg(h, k)
			break
	var beste := -1
	for k: int in soll:
		if k >= 0 and k < h.stock and not h.etagen.has(k) and (beste < 0 or absi(k - hier) < absi(beste - hier)):
			beste = k
	if beste >= 0:
		_etage(h, beste)


func _licht(delta: float, p: Vector3) -> void:
	var alle := []
	for h in _haeuser:
		if h.k == null or h != _hier and h.tueren[["haus", 0, 0]].ist == 0.0 and h.tueren[["dach", 0, 0]].ist == 0.0:
			continue
		var e := []
		e.append(["e", "eingang_%d_0" % h.stil, Vector3(0, 0.0, 0), 1])
		for k: int in h.etagen:
			e.append([k, ("dach_%d" if k == h.stock - 1 else "treppe_%d") % h.stil, Vector3(0, k * STOCK, 0), 1])
		for w: Array in h.wohnungen:
			e.append([w, h.wohnungen[w].name, Vector3(0, w[0] * STOCK, 0), w[1]])
		for x: Array in e:
			var b: Dictionary = _teile[x[1]]
			for i in b.lampen.size():
				var l: Vector3 = b.lampen[i] * Vector3(x[3], 1, 1) + x[2]
				var o: Vector3 = h.t * l
				var d := o.distance_to(p + Vector3.UP * 1.2) + 1.5 * absf(o.y - p.y - 1.5)
				if d < 13.0:
					alle.append([d, str(h.nr, x[0], i), o, b.licht[i] if i < b.licht.size() else Color(1.0, 0.86, 0.66)])
	for l in _laeden + _villen:
		if l.k == null or l != _hier and (l.tuer.blatt.ist == 0.0 if l.seite == 0 else l.blaetter.all(func(d): return d.ist == 0.0)):
			continue
		var b: Dictionary = _teile[l.teil]
		var spiegel := Vector3(-1.0 if l.seite < 0 else 1.0, 1, 1)
		for i in b.lampen.size():
			var o: Vector3 = l.t * (b.lampen[i] * spiegel)
			var d := o.distance_to(p) + (2.5 * absf(o.y - p.y - 2.2) if l.seite else 0.0)
			alle.append([d, l.art + str(l.seite, i), o, b.licht[i] if i < b.licht.size() else Color(1.0, 0.92, 0.78)])
	# wer schon brennt, bleibt eher an: sonst springt das Licht zwischen zwei gleich weiten Lampen hin und her
	for a in alle:
		if _lichter.any(func(s): return s.an and s.key == a[1]):
			a[0] -= 2.0
	alle.sort_custom(func(a, b): return a[0] < b[0])
	alle.resize(mini(alle.size(), 4))
	for s in _lichter:
		s.an = false
		for a in alle:
			if a[1] == s.key:
				s.an = true
	for a in alle:
		if _lichter.any(func(s): return s.key == a[1]):
			continue
		for s in _lichter:
			if s.kraft <= 0.0 and not s.an:
				s.key = a[1]
				s.an = true
				s.l.position = a[2]
				s.l.light_color = a[3]
				break
	for s in _lichter:
		s.kraft = move_toward(s.kraft, 1.0 if s.an else 0.0, delta * 3.0)
		s.l.light_energy = 1.15 * s.kraft
		s.l.visible = s.kraft > 0.0
		if s.kraft <= 0.0 and not s.an:
			s.key = ""


func _klang(delta: float, p: Vector3) -> void:
	dumpf = move_toward(dumpf, 1.0 if drin else 0.0, delta * 1.6)
	if not welt.bunker.innen and (dumpf > 0.0 or welt.klang.um.volume_db < -10.5):
		welt.klang.um.volume_db = lerpf(welt.klang.um.volume_db, -10.0 - 13.0 * dumpf, minf(1.0, delta * 4.0))
	_laut(_flur, -17.0 if drin and not _hier.has("art") else -60.0, delta)
	# Fernseher, Luefter, Musik, Tropfen in den offenen Wohnungen
	var art := ""
	var laut := -60.0
	if drin:
		for w: Array in _hier.wohnungen:
			for o: Array in _teile[_hier.wohnungen[w].name].plaetze:
				if TOENE.has(o[0]):
					var ort: Vector3 = _hier.t * (o[1].origin * Vector3(w[1], 1, 1) + Vector3.UP * w[0] * STOCK)
					var l: float = TOENE[o[0]] - ort.distance_to(p) * 1.3
					if l > laut:
						laut = l
						art = o[0]
	if drin and _hier.has("art"):
		for o: Array in _teile[_hier.teil].plaetze:
			if TOENE.has(o[0]):
				var l: float = TOENE[o[0]] - (_hier.t * (o[1].origin * Vector3(-1.0 if _hier.seite < 0 else 1.0, 1, 1)) as Vector3).distance_to(p) * 0.8
				if l > laut:
					laut = l
					art = o[0]
	if art != "" and art != _klang_art and (_quelle.volume_db < -45.0 or not _quelle.playing):
		_klang_art = art
		_quelle.stream = _ton(art)
		_quelle.volume_db = -45.0
		_quelle.play()
	_laut(_quelle, laut if art == _klang_art and art != "" else -60.0, delta)


func _laut(a: AudioStreamPlayer, soll: float, delta: float) -> void:
	a.volume_db = lerpf(a.volume_db, soll, minf(1.0, delta * 4.0))
	if a.volume_db > -50.0 and not a.playing:
		a.play()
	elif a.playing and a.volume_db < -52.0:
		a.stop()
