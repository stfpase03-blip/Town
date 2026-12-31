extends SceneTree
## Dauerprobe des Verkehrs: MINUTEN (3) lang an einem Ort (ORT=0..17), SAAT=1.., jedes Vorkommnis einmal.
## Autos als gedrehte Rechtecke: beruehren sie sich? Wird jemand angefahren? Wer steht wie lange?
## godot --headless --fixed-fps 60 -s tools/verkehr_dauer.gd

const Plan := preload("res://stadt/plan.gd")
const ORTE := [Vector3(-52.2, 0.2, 47), Vector3(-175, 0.2, 47), Vector3(547, 0.2, 47), Vector3(72, 0.2, -70), Vector3(196, 0.2, 196), Vector3(300, 0.2, -72), Vector3(-300, 0.2, -196), Vector3(72, 0.2, 196),
	Vector3(196, 0.2, 180), Vector3(-60, 0.2, 20),
	Vector3(-62, 9, 376), Vector3(62, 16, 440), Vector3(-62, 9, -376), Vector3(62, 16, -440), Vector3(434, 16, -440), Vector3(434, 16, 440), Vector3(-434, 16, -440), Vector3(-310, 9, -376)]      # ab hier: ich stehe mitten auf der Fahrbahn
var spiel: Node
var b := 0
var lang := 3
var paare := {}
var streif := 0
var opfer := 0
var im_auto := 0
var was := {}
var drin := {}
var weg := 0.0
var staus := {}
var laut := OS.get_environment("LAUT") != ""


func _initialize() -> void:
	seed(int(OS.get_environment("SAAT")) + 1)
	if OS.get_environment("MINUTEN") != "": lang = int(OS.get_environment("MINUTEN"))
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)


func _wer(q: Dictionary) -> String:
	return "[%s r%d l%d s%.0f nach%d v%.1f ziel%.1f %s u%.2f frei%s steht%.0f geist%.1f seit%.1f %s]" % [q.kn, q.r, q.l, q.s, q.nach, q.v, q.ziel_v, "BOGEN" if q.kurve else "", q.u, q.frei, q.steht, q.geist, q.seit, q.ort.snapped(Vector3.ONE * 0.1)] + str(q.get("warum", ""))


## Wer steht dem Auto im Weg?
func _leute(e: Dictionary) -> String:
	var t := ""
	for m in spiel.menschen.liste:
		if spiel.verkehr._im_weg(e, m.position, Vector3.ZERO) < 3.0 and m.visible:
			t += "  MENSCH %s %s ziel %s warte%.1f zebra %s richt %s" % [m.was, m.position.snapped(Vector3.ONE * 0.1), m._ziel_ort.snapped(Vector3.ONE * 0.1), m._warte, m._zebra, m._richt.snapped(Vector3.ONE * 0.1)]
	if spiel.verkehr._im_weg(e, spiel.spieler.position, Vector3.ZERO) < 3.0: t += "  ICH"
	return t


## Trennende Achse: ueberlappen die Rechtecke?
func _beruehrt(x: Dictionary, y: Dictionary) -> bool:
	var w: Vector3 = y.ort - x.ort
	if w.length_squared() > 40.0: return false
	for h: Vector3 in [x.h, y.h]:
		for a: Vector3 in [h, Vector3(-h.z, 0, h.x)]:
			var r := 0.0
			for q in [x, y]:
				r += absf(q.h.dot(a)) * (q.lang - 0.08) + absf(Vector3(-q.h.z, 0, q.h.x).dot(a)) * 0.88
			if absf(w.dot(a)) > r: return false
	return true


func _process(_d: float) -> bool:
	var V = spiel.verkehr
	b += 1
	spiel.menschen.regeln = false
	if b == 1:
		var o: Vector3 = ORTE[int(OS.get_environment("ORT")) % ORTE.size()]
		spiel.spieler.position = o
		spiel.kamera.gier = PI
		spiel.kamera._neu = true
		spiel.stadt.sofort(o)
	if b < 5: return false
	if b == 5:
		for e in V.autos: V._stelle(e, true)
	for e in V.autos:
		weg += e.v / 60.0
		if e.steht > 25.0:
			if not staus.has(e.k):
				staus[e.k] = 0.0
				if laut: print("STAU b", b, " ", _wer(e), " hinter ", _wer(e.hinter) if e.hinter != null else "-", _leute(e))
			staus[e.k] = maxf(staus[e.k], e.steht)
	if b % 4 == 0:
		for i in V.autos.size():
			for j in i:
				var x = V.autos[i]
				var y = V.autos[j]
				var k := [x.k, y.k]
				if _beruehrt(x, y):
					if b - paare.get(k, -999) > 120:
						streif += 1
						if laut: print("STREIF b", b, " ", _wer(x), "\n          ", _wer(y))
					paare[k] = b
	for m in spiel.menschen.liste:
		if m.was == "fliegt" and was.get(m, "") != "fliegt":
			opfer += 1
			if laut:
				var n: Dictionary = V.autos[0]
				for e in V.autos:
					if e.ort.distance_to(m.position) < n.ort.distance_to(m.position): n = e
				print("OPFER b", b, " war ", was.get(m), " ", m.position.snapped(Vector3.ONE * 0.1), " ampel ", Plan.hat_ampel(Plan.kreuzung_bei(m.position)), " ", _wer(n))
		was[m] = m.was
		if b % 6 == 0 and m.steht() and m.position.y < 1.0:
			for e in V.autos:
				var w: Vector3 = m.position - e.ort
				if absf(w.dot(e.h)) < e.lang and absf(w.dot(V.rechts(e.h))) < 0.85:
					if b - drin.get(m, -999) > 120:
						im_auto += 1
						if laut: print("DRIN b", b, " ", m.was, " v", m.v if "v" in m else "", " ", m.position.snapped(Vector3.ONE * 0.1), " ", _wer(e))
					drin[m] = b
	if b >= lang * 3600:
		print("Dauer Ort %s Saat %s: %d min, %d Autos, %.0f m je Auto und min, gestreift %d, angefahren %d, im Auto %d, Stau>25s %d (laengster %.0f s)" % [OS.get_environment("ORT"), OS.get_environment("SAAT"), lang, V.autos.size(), weg / V.autos.size() / lang, streif, opfer, im_auto, staus.size(), staus.values().max() if staus.size() else 0.0])
		return true
	return false
