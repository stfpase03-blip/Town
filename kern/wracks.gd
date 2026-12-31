extends Node3D
## Lose und kaputte Autos: aus dem Verkehr holen, werfen, verbeulen, in der Ferne wegraeumen.

const Ruhe := preload("res://kern/ruhe.gd")
const Auto := preload("res://stadt/auto.gd")
const Bild := preload("res://stadt/wagen_bild.gd")
const Wagen := preload("res://stadt/wagen.gd")
const HOECHSTENS := 8
const WEG := 140.0

var welt: Node3D
var lose: Array = []               # Wagen
var truemmer: Node3D
var _ton_t := 0.0
var _raum_t := 0.0
var _aufgabe := -1
var _probe: Array = []             # beim Start kurz gezeichnet, damit spaeter nichts hakt


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	truemmer = preload("res://stadt/truemmer.gd").new()
	add_child(truemmer)
	var fertig := preload("res://stadt/gebacken.gd").autos()
	if fertig.is_empty():
		_aufgabe = WorkerThreadPool.add_task(Auto.rechne_fein)
	else:
		Bild._netze = fertig
		_zeige_kurz.call_deferred()


## Sind die feinen Autos fertig gerechnet?
func bereit() -> bool:
	if _aufgabe >= 0 and WorkerThreadPool.is_task_completed(_aufgabe):
		_fertig()
	return _aufgabe < 0


func _fertig() -> void:
	if _aufgabe < 0:
		return
	WorkerThreadPool.wait_for_task_completion(_aufgabe)
	_aufgabe = -1
	_zeige_kurz()


## Winzig vor der Kamera zeichnen: Netze und Shader sind dann schon geladen.
func _zeige_kurz() -> void:
	var k := Node3D.new()
	welt.kamera.add_child(k)
	k.position = Vector3(0, 0, -2.0)
	k.scale = Vector3.ONE * 0.0005
	for a in Auto.ARTEN:
		var b := Bild.new()
		b.baue(a, Color.WHITE)
		k.add_child(b)
	k.add_child(preload("res://stadt/truemmer.gd").rauch())
	_probe = [k, 12]
	truemmer.glas(welt.spieler.global_position - Vector3.UP * 3.0)


func _exit_tree() -> void:
	if _aufgabe >= 0:
		WorkerThreadPool.wait_for_task_completion(_aufgabe)
		_aufgabe = -1


func _physics_process(delta: float) -> void:
	bereit()
	if not _probe.is_empty():
		_probe[1] -= 1
		if _probe[1] <= 0:
			_probe[0].queue_free()
			_probe = []
	_ton_t -= delta
	_raum_t -= delta
	for k in truemmer._teile:
		Ruhe.pruefe(k, delta)
	if _raum_t <= 0.0:
		_raum_t = 0.5
		var p: Vector3 = welt.spieler.global_position
		for w in lose.duplicate():
			if not w.gehalten and (w.global_position.distance_to(p) > WEG or w.global_position.y < -60.0):
				_entferne(w)
		truemmer.raeume(p)


func leere() -> void:
	for w in lose.duplicate():
		if w.gehalten:
			welt.arme.lass_los()
		_entferne(w)
	truemmer.leere()


func _entferne(w: Node3D) -> void:
	lose.erase(w)
	w.queue_free()


## Schaden-Bild fuer ein Auto aus dem Verkehr (statt des einfachen Netzes).
func bild_fuer(e: Dictionary) -> Node3D:
	if e.bild == null:
		bereit()
		if _aufgabe >= 0:
			_fertig()
		e.bild = Bild.new()
		e.bild.baue(e.art, e.farbe)
		e.k.add_child(e.bild)
		e.mi.visible = false
	return e.bild


## Holt ein Auto aus dem Verkehr und macht ein loses daraus.
func loese(e: Dictionary) -> Node3D:
	var b := bild_fuer(e)
	var t: Transform3D = e.k.transform
	e.k.remove_child(b)
	e.bild = null
	welt.verkehr.raus(e)
	b.raeder_an(e.dreh)
	var w := Wagen.new()
	w.welt = welt
	w.baue(b, e.art)
	w.transform = Transform3D(t.basis, t * Vector3(0, Wagen.SP + 0.02, 0))
	add_child(w)
	lose.append(w)
	if lose.size() > HOECHSTENS:
		# das fernste verschwindet, am liebsten eines, das man gerade nicht sieht
		var p: Vector3 = welt.spieler.global_position
		var best: Node3D = null
		var wert := -1.0
		for x in lose:
			if x == w or x.gehalten:
				continue
			var d: float = x.global_position.distance_to(p) + (0.0 if welt.kamera.is_position_in_frustum(x.global_position) else 200.0)
			if d > wert:
				wert = d
				best = x
		if best:
			_entferne(best)
	return w


func _eintrag(koerper: Object) -> Dictionary:
	for e in welt.verkehr.autos:
		if e.k == koerper:
			return e
	return {}


## Ein loses Auto kracht in ein anderes.
func angestossen(koerper: Node3D, ort: Vector3, v: Vector3) -> void:
	var w: Node3D = koerper if koerper is Wagen else null
	if w == null:
		var e := _eintrag(koerper)
		if e.is_empty():
			return
		w = loese(e)
	elif not w.freeze or w.gehalten:
		return
	var stoss := v * 0.5 + Vector3.UP * minf(2.5, v.length() * 0.15)
	w.wecke(stoss, Vector3.UP * randf_range(-1.5, 1.5) + Vector3.UP.cross(v).normalized() * v.length() * 0.05)
	w.verbeule(ort, v.normalized(), clampf(v.length() / 20.0, 0.1, 1.0), stoss)


## Etwas trifft ein Auto (geworfenes Ding, Faust, Greifarm, meine Fuesse). wucht 0..1; ab "schiebt" fliegt es weg.
func getroffen(koerper: Node3D, ort: Vector3, v: Vector3, wucht: float, schiebt := false) -> void:
	if wucht < 0.04:
		return
	if koerper is Wagen:
		if koerper.gehalten:
			return
		if schiebt:
			koerper.wecke(v, Vector3.UP.cross(v).normalized() * v.length() * 0.12)
		koerper.verbeule(ort, v.normalized(), wucht, v)
		return
	var e := _eintrag(koerper)
	if e.is_empty():
		return
	var b := bild_fuer(e)
	if schiebt or b.wert > 0.7:
		var w := loese(e)
		w.wecke(v if schiebt else e.h * e.v * 0.7, Vector3.UP.cross(v).normalized() * v.length() * 0.12 if schiebt else Vector3.ZERO)
		w.verbeule(ort, v.normalized(), wucht, v)
		return
	var inv := b.global_transform.affine_inverse()
	folgen(b.treffer(inv * ort, inv.basis * v.normalized(), wucht), ort, wucht, v)
	e.v *= 0.4
	if randf() < 0.5:
		welt.menschen.ton("hupe", e.ort, -12.0)


## Toene, Splitter und abgefallene Teile nach einem Treffer.
func folgen(neu: Array, ort: Vector3, s: float, v: Vector3) -> void:
	var glas := false
	for n in neu:
		if n is MeshInstance3D:
			truemmer.teil(n, v)
		else:
			glas = true
	if glas:
		truemmer.glas(ort + Vector3.UP * 0.4)
		welt.menschen.ton("glas_mittel", ort, -13.0 + s * 4.0)
	var fern := ort.distance_to(welt.spieler.global_position)
	if _ton_t <= 0.0:
		_ton_t = 0.09
		welt.menschen.ton("crash" if s > 0.35 else "beule", ort, lerpf(-16.0, -2.0, minf(1.0, s * 1.3)))
	if s > 0.3 and fern < 30.0:
		welt.kamera.stoss(0.2 * s * (1.0 - fern / 30.0))
	if s > 0.3:
		welt.menschen.schreck(ort, 8.0 + s * 9.0)


## Auto vor mir: {"auto": Eintrag} oder {"w": Wagen}, dazu "ort" (Mitte) und "punkt" (naechste Stelle).
func suche(p: Vector3, weit: float) -> Array:
	var aus: Array = []
	for e in welt.verkehr.autos:
		if absf(e.ort.x - p.x) + absf(e.ort.z - p.z) < weit * 1.5 + 3.0:
			aus.append(_eine({"auto": e}, e.k.transform, e.lang, e.ort + Vector3.UP * 0.7, p))
	for w in lose:
		if not w.gehalten and absf(w.position.x - p.x) + absf(w.position.z - p.z) < weit * 1.5 + 3.0:
			aus.append(_eine({"w": w}, w.transform.translated_local(Vector3(0, -Wagen.SP, 0)), w.lang, w.global_position, p))
	return aus.filter(func(a): return a.punkt.distance_to(p) < weit)


func _eine(d: Dictionary, t: Transform3D, lang: float, mitte: Vector3, p: Vector3) -> Dictionary:
	var l := t.affine_inverse() * p
	d.ort = mitte
	d.punkt = t * Vector3(clampf(l.x, -0.9, 0.9), clampf(l.y, 0.3, 1.3), clampf(l.z, -lang, lang))
	d.hoch = 1.6
	return d


## Liegt ein Wrack vor o in Richtung h? Meter bis dahin (60 = nein).
func im_weg(o: Vector3, h: Vector3, breit := 1.05) -> float:
	var frei := 60.0
	var quer := Vector3(-h.z, 0, h.x)
	for w in lose:
		if w.gehalten:
			continue
		var d: Vector3 = w.global_position - o
		if absf(d.x) + absf(d.z) > 60.0 or d.y > 3.0:
			continue
		var vor := d.dot(h)
		if vor > 0.0 and absf(d.dot(quer)) < w.halb_in(quer) + breit:
			frei = minf(frei, vor - w.halb_in(h))
	return frei
