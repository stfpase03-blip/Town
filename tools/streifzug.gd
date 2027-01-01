extends SceneTree
## Kann man dauernd kaempfen? Ein Spieler laeuft zwei Minuten durch die Stadt (ORT=x,z) und schlaegt jeden, der kommt.
## MIT=anzug/arme/ohne, SAAT. Zeigt, wie viele er besiegt und wie lange nie ein Gegner da war.

var spiel: Node3D
var b := 0
var besiegt := 0
var gezaehlt := {}
var leer := 0
var laengste := 0
var kampf := 0
var ko := 0
var weg := 0.0
var alt := Vector3.ZERO
var ziel := Vector3.ZERO
var meiste := 0
var liegt := false


func _initialize() -> void:
	seed(int(OS.get_environment("SAAT")))
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)


func _process(_d: float) -> bool:
	b += 1
	var bn: Node3D = spiel.banden
	var ich: Vector3 = spiel.spieler.position
	if b == 2:
		while bn.baue_naechsten():
			pass
		var o := OS.get_environment("ORT").split_floats(",") if OS.get_environment("ORT") != "" else PackedFloat64Array([-64, 59])
		spiel.stadt.sofort(Vector3(o[0], 0, o[1]))
		spiel.spieler.position = Vector3(o[0], preload("res://stadt/plan.gd").boden(o[0], o[1]) + 0.5, o[1])
		alt = spiel.spieler.position
		var mit := OS.get_environment("MIT")
		spiel.geraet.waehle("arme" if mit == "arme" else "anzug")
		if mit == "ohne":
			spiel.geraet._gleich = 0.0
	if b < 90:
		return false
	weg += minf(ich.distance_to(alt), 1.0)
	alt = ich
	var nah: Node3D = null
	var da := 0
	for m in bn.leute:
		if m.was in ["tot", "weg"]:
			if not gezaehlt.has([m, bn.aktiv]) and m._t < 0.1:
				besiegt += 1
				gezaehlt[[m, bn.aktiv]] = true
			continue
		gezaehlt.erase([m, bn.aktiv])
		if m.gehalten or m.was == "kriecht":
			continue
		da += 1
		if nah == null or m.position.distance_to(ich) < nah.position.distance_to(ich):
			nah = m
	meiste = maxi(meiste, da)
	if spiel.leben.ko > 0.0 and not liegt:
		ko += 1
	liegt = spiel.leben.ko > 0.0
	var d := nah.position.distance_to(ich) if nah else 1e9
	if d < 8.0:
		kampf += 1
		leer = 0
	else:
		leer += 1
		laengste = maxi(laengste, leer)
	# hinlaufen: zum naechsten Gegner, sonst immer weiter die Strasse entlang
	if nah and d < 40.0:
		ziel = nah.position
	elif b % 240 == 0 or ziel == Vector3.ZERO:
		var w: Resource = spiel.menschen.wege
		ziel = w.orte[w.punkte_in(w.zelle(ich)).pick_random()]
	var z := ziel - ich
	spiel.kamera.gier = lerp_angle(spiel.kamera.gier, atan2(z.x, z.z), 0.15)
	spiel.steuerung.stick = Vector2(0, -1.0) if Vector2(z.x, z.z).length() > 1.7 else Vector2.ZERO
	if d < 3.0 and b % 15 == 0:
		spiel.steuerung.gedrueckt["schlagen"] = true
	if b > 120 * 60 + 90:
		print("Streifzug: %d besiegt, %.0f %% der Zeit Gegner nah, laengste Pause %.0f s, hoechstens %d da, %d mal umgefallen, %.0f m gelaufen" % [besiegt, kampf / 72.0, laengste / 60.0, meiste, ko, weg])
		return true
	return false
