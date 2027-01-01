extends Node3D
## Vier Greifarme aus dem runden Geraet am Ruecken (Grundlage: Trailerpark, fuer Town umgebaut).
## Koennen: aus- und einfahren, mich rennend tragen, an Waenden klettern, weit springen,
## mich an Haeuser heranziehen, Dinge packen und werfen.
## Beim Rennen und Klettern greift jede Hand einen festen Punkt und laesst ihn erst los, wenn sie umgreift.

const Plan := preload("res://stadt/plan.gd")
const Netz := preload("res://bau/netz.gd")
const Stoffe := preload("res://bau/material.gd")
const Mensch := preload("res://figuren/mensch.gd")
const Wagen := preload("res://stadt/wagen.gd")

const LANGSAM := 8.0            # Tempo auf den Armen bei halbem Stick (m/s) ...
const SCHNELL := 17.0           # ... und bei vollem (zu Fuss: 6,6)
const GEHEN_BIS := 0.5          # bis hier gehe ich selbst
const KLETTERN := 11.0          # die Wand hoch
const WANDWEIT := 0.78          # so weit halten sie mich von der Wand (Gesimse stehen vor)
const ZIEH_WEIT := 60.0
const GREIF_WEIT := 6.5
const WURF := 27.0
const HALTER := 0              # dieser Arm haelt einen Menschen, die anderen drei laufen und klettern
const SCHLAG_WEIT := 5.6
const GLIEDER := 12
const HAUS := 1                 # Kollisionsebenen, siehe stadt/stadt.gd
const VORSPRUNG := 1 | 32

# Ansatz am Geraet (Ruhelage des Skeletts) und schwebende Haltung der Haende (x seitlich, y hoch, z vorn)
const MITTE := Vector3(0, 1.325, -0.185)
const ANSATZ := [Vector3(-0.036, 0.036, 0), Vector3(0.036, 0.036, 0), Vector3(-0.036, -0.036, 0), Vector3(0.036, -0.036, 0)]
const RUHE := [Vector3(-1.0, 2.05, 0.25), Vector3(1.0, 2.05, 0.25), Vector3(-1.15, 0.8, -0.2), Vector3(1.15, 0.8, -0.2)]
# Standplatz der Haende beim Rennen (seitlich, vorn) und an der Wand (seitlich, hoch)
const STAND := [Vector2(-1.45, 0.75), Vector2(1.45, 0.75), Vector2(-1.25, -0.75), Vector2(1.25, -0.75)]
const WAND := [Vector2(-1.15, 2.2), Vector2(1.15, 2.2), Vector2(-1.35, 0.1), Vector2(1.35, 0.1)]

var welt: Node3D                # das Spiel
var modus := "frei"             # frei, klettern, ziehen, schwung (ueber eine Kante)
var an := false                 # sollen sie draussen sein?
var aus := 0.0                  # 0 = eingefahren, 1 = ganz draussen
var normale := Vector3.ZERO     # Wand beim Klettern
var traegt: Node3D              # gepackter Gegenstand
var _trag_wen: Node3D
var _trag_lage := Transform3D()   # so wird er gezeichnet

var _sk: Skeleton3D
var _knochen := -1
var _wurzel := Transform3D()    # Geraet in der Welt
var _spitzen: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _rasch: Array[float] = [9.0, 9.0, 9.0, 9.0]
var _griff: Array[float] = [0.3, 0.3, 0.3, 0.3]     # Finger: 0 offen, 1 zu
# Umgreifen: fester Punkt, letzter Punkt, Stand der Bewegung (1 = haelt)
var _anker: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _von: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _zug: Array[float] = [1.0, 1.0, 1.0, 1.0]
var _greift_um := false
var _glieder: MultiMesh
var _hand: MultiMesh
var _finger: MultiMesh
var _marke: MeshInstance3D
var _t := 0.0
var _laufzeit := 0.0
var _tritt_t := 0.0
var _sprung_t := 9.0
var _ziel := {}                 # greifbares Ding vor mir ({} = keins) oder {"w": Wurfding}
var _such_t := 0.0
var _pack_t := 0.0
var _wurf_t := 9.0
var _wurf_vor := Vector3.FORWARD
var _schlag_t := 9.0            # Zeit seit dem Schlag
var _schlag_arm := 1
var _schlag_wen: Node3D
var _schlag_ort := Vector3.ZERO
var zieht := Vector3.ZERO        # wohin er den Stick gerade zieht, 0 = gar nicht (kern/spiel.gd)
var matt := false               # "Schlagen" wird nur gehalten (kern/spiel.gd): schwache Schlaege
var _matt := false              # ... und der laufende Schlag ist so einer
var _schmetter_t := 9.0         # Zeit, seit ich den am Arm in den Boden schlage
var _schmetter_ort := Vector3.ZERO
var _schmetter_n := Vector3.UP
var _schlag_text := "Schlagen"
var _faust := 0                 # Faustschlag, der gleich trifft
var _hieb := ""                 # im Metallanzug: dieser Hieb laeuft (geraet.HIEBE)
var _schon: Array = []         # ... und die hat er schon getroffen
var _punkt := {}                # wohin ich mich ziehen wuerde
var _zieh_v := 0.0            # hoechstes Tempo im Zug
var _zieh_t := 0.0
var _zieh_ziel := Vector3.ZERO
var _zieh_wand := Vector3.ZERO
var _zieh_dach: Variant = null
var _schwung_von := Vector3.ZERO
var _schwung_bis := Vector3.ZERO
var _schwung_t := 0.0
var _schwung_v := 0.0
var _klett_v := Vector3.ZERO
var _satz := 0.0                # Schub nach oben beim Springen an der Wand
var _sprung_alt := false
var _seit_dreh := 1.0
var _abstand := 99.0
var _frei_t := 0.0              # kurz nach dem Abspringen nicht gleich wieder festhalten


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_priority = 10       # nach Figur und Kamera
	_sk = welt.spieler.figur.find_children("*", "Skeleton3D", true, false)[0]
	_knochen = _sk.find_bone("spine_03")
	_baue()


func _baue() -> void:
	# matt dunkles Metall wie das Geraet, helle Ringe an den Gelenken
	var dunkel := Color(0.3, 0.32, 0.36)
	var hell := Color(0.55, 0.57, 0.62)
	var quer := Basis(Vector3.RIGHT, PI / 2.0)
	# ein Glied: Huelse mit dickerem Ring am Anfang (laengs +Z, Laenge 1)
	var s := Netz.new()
	s.rolle(Vector3(0, 0, 0.0), 0.047, 0.040, 1.0, dunkel, Netz.BLECH, Netz.METALL, 8, quer, false)
	s.rolle(Vector3(0, 0, -0.05), 0.062, 0.062, 0.22, hell, Netz.GLATT, Netz.METALL, 8, quer)
	_glieder = _multi(s, 4 * GLIEDER)
	# Greifer: Handstueck mit rotem Licht, drei Finger aus zwei Gliedern
	var h := Netz.new()
	h.rolle(Vector3(0, 0, -0.1), 0.045, 0.085, 0.13, dunkel, Netz.BLECH, Netz.METALL, 8, quer)
	h.rolle(Vector3(0, 0, 0.0), 0.092, 0.092, 0.035, hell, Netz.GLATT, Netz.METALL, 8, quer)
	h.rolle(Vector3(0, 0, 0.036), 0.036, 0.03, 0.015, Color(1.0, 0.12, 0.08), Netz.GLATT, Netz.NEON, 8, quer)
	_hand = _multi(h, 4)
	var f := Netz.new()
	f.kiste(Vector3(0, 0.075, 0.10), Vector3(0.05, 0.04, 0.17), dunkel, Netz.BLECH, Netz.METALL, 0.0, 0.0, false, Basis(Vector3.RIGHT, -0.35))
	f.kiste(Vector3(0, 0.085, 0.225), Vector3(0.036, 0.032, 0.14), hell, Netz.GLATT, Netz.METALL, 0.0, 0.0, false, Basis(Vector3.RIGHT, 0.5))
	_finger = _multi(f, 12)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.42
	ring.outer_radius = 0.5
	ring.rings = 24
	ring.ring_segments = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.45, 0.3)
	mat.no_depth_test = true
	ring.material = mat
	_marke = MeshInstance3D.new()
	_marke.mesh = ring
	_marke.visible = false
	_marke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_marke)


func _multi(n: RefCounted, zahl: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = n.netz(Stoffe.welt)
	mm.instance_count = zahl
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.custom_aabb = AABB(Vector3(-1e5, -1e3, -1e5), Vector3(2e5, 1e4, 2e5))
	add_child(mi)
	return mm


# ---------------------------------------------------------------- Zustand

func draussen() -> bool:
	return aus > 0.7


## Uebernehmen die Arme gerade die Bewegung ganz?
func steuert() -> bool:
	return modus != "frei"


## Heben sie mich gerade vom Boden (rennen, klettern, fliegen)?
func traegt_mich() -> bool:
	return modus != "frei" or welt.spieler.hoch > 0.05


func umschalten() -> void:
	an = not an
	welt.klang.kurz("arm", -9.0, 0.95 if an else 0.85)
	if not an:
		lass_los()
		if modus != "frei":
			_lass_wand(Vector3.ZERO)


func _strahl(a: Vector3, b: Vector3, maske := HAUS) -> Dictionary:
	var frage := PhysicsRayQueryParameters3D.create(a, b, maske)
	return get_world_3d().direct_space_state.intersect_ray(frage)


## Strahl nach unten auf ein Dach. Steile Daecher sind innen hohl: trifft er dort drinnen
## den Dachboden, wird stattdessen die Dachflaeche darueber genommen.
func _dachstrahl(a: Vector3, b: Vector3, maske := HAUS) -> Dictionary:
	var k := _strahl(a, b, maske)
	if k.is_empty() or _platz(k.position):
		return k
	if k.position.y < -2.0 and Plan.im_bunker(k.position.x, k.position.z):
		return {}              # im Bunker: ueber der Decke ist kein Dach, sondern die Stadt
	k = _strahl(k.position + Vector3.UP * 14.0, k.position, maske)
	return k if not k.is_empty() and _platz(k.position) else {}


## Kann ich hier stehen, ohne in etwas Festem zu stecken?
func _platz(p: Vector3) -> bool:
	var frage := PhysicsPointQueryParameters3D.new()
	frage.collision_mask = HAUS
	for hoch in [0.6, 1.3]:
		frage.position = p + Vector3.UP * float(hoch)
		if not get_world_3d().direct_space_state.intersect_point(frage, 1).is_empty():
			return false
	return true


func boden_abstand() -> float:
	return _abstand


func abgesprungen() -> void:
	_sprung_t = 0.0
	welt.klang.kurz("arm", -14.0, 1.1)
	welt.klang.kurz("sprung", -5.0, 0.8)


func gelandet(v: float) -> void:
	if v > 5.0:
		welt.klang.kurz("landung", clampf(-14.0 + v * 0.7, -10.0, -2.0), (0.82 if draussen() else 1.05) * randf_range(0.95, 1.05))
		if welt.geraet.traegt():
			welt.klang.kurz("eisenlandung", clampf(-12.0 + v * 0.6, -9.0, -1.0), randf_range(0.95, 1.05))
	if v > 7.0:
		# auf ein Auto gesprungen: das Dach gibt nach
		var p: Vector3 = welt.spieler.global_position
		var h := _strahl(p + Vector3.UP * 0.4, p - Vector3.UP * 0.5, 16)
		if not h.is_empty() and h.collider.is_in_group("auto"):
			welt.wracks.getroffen(h.collider, h.position, Vector3.DOWN, clampf((v - 5.0) / 17.0, 0.1, 0.9))
	if v > 11.0:
		welt.kamera.stoss(0.008 * v)


## Aus grosser Hoehe (Meter) aufgekommen: der Boden bricht auf.
func aufgeschlagen(hoehe: float) -> void:
	var p: Vector3 = welt.spieler.global_position
	if not _strahl(p + Vector3.UP * 0.4, p - Vector3.UP * 0.5, 16).is_empty():
		return               # auf ein Auto oder eine Bank
	welt.schaden.boden(p, clampf((hoehe - 6.0) / 40.0, 0.0, 1.0))


## Gegen eine Wand geflogen (v = Tempo davor): sie bekommt einen Krater.
func geprallt(n: Vector3, v: Vector3) -> void:
	var wucht := -v.dot(n)
	if absf(n.y) > 0.3 or wucht < 5.5:
		return
	n = Vector3(n.x, 0, n.z).normalized()
	var p: Vector3 = welt.spieler.global_position + Vector3.UP * 1.1
	var h := _strahl(p, p - n * 1.6)
	if h.is_empty() or absf(h.normal.y) > 0.3:
		return
	welt.schaden.wand(h.position, h.normal, clampf((wucht - 5.0) / 28.0, 0.0, 1.0))


# ---------------------------------------------------------------- Packen und Werfen

func knopf_text() -> String:
	if traegt != null:
		return "Werfen"
	return "Greifen" if not _ziel.is_empty() and modus == "frei" else ""


func greif_knopf() -> void:
	if not draussen():
		return
	if traegt != null:
		_wirf()
	elif not _ziel.is_empty() and modus == "frei":
		if _ziel.has("w") and not is_instance_valid(_ziel.w):
			return
		if _ziel.has("auto"):
			if not welt.verkehr.autos.any(func(e): return is_same(e, _ziel.auto)):
				return
			traegt = welt.wracks.loese(_ziel.auto)
		else:
			traegt = _ziel.w if _ziel.has("w") else welt.stadt.nimm(_ziel, welt)
		traegt.gepackt()
		_trag_wen = null
		if traegt is Mensch:
			welt.menschen.schreck(traegt.global_position, 9.0)
		elif traegt is Wagen:
			welt.menschen.schreck(traegt.global_position, 14.0)
			welt.klang.kurz("beule", -10.0, 0.8)
		_ziel = {}
		_pack_t = 0.0
		welt.klang.kurz("greif", -8.0, randf_range(0.95, 1.12))


## Steht zwischen a und b etwas, wodurch man nicht greifen kann? Waende, Boeden, Decken und breite Zaeune,
## aber keine Masten und nichts Greifbares.
static func versperrt(raum: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> bool:
	var r := (b - a).normalized() * 0.12
	for i in 8:
		var h := raum.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, HAUS | 8 | 16 | 32))
		if h.is_empty():
			return false
		var k: CollisionObject3D = h.collider
		if k.collision_layer & HAUS:
			return true
		if not k.is_in_group("dinge") and not k.is_in_group("auto"):
			var s: Shape3D = k.shape_owner_get_shape(k.shape_find_owner(h.shape), 0)
			# Niedriges (16) und Balkone (32) sperren nur, wenn sie wie ein Dach darueber liegen
			if s is BoxShape3D and maxf(s.size.x, s.size.z) > 0.9 and (k.collision_layer & 8 or h.normal.y > 0.7 and h.position.y > b.y + 0.9):
				return true
		a = h.position + r
		if (b - a).dot(r) <= 0.0:
			return false
	return false


## Ist der Weg dorthin frei? Durch Waende, Boeden, Decken und hohe Zaeune greife ich nicht, ueber niedrige schon.
## halb = halbe Hoehe des Ziels (auch sein oberes Ende zaehlt)
func erreichbar(ziel: Vector3, halb := 0.4) -> bool:
	var fuss: Vector3 = welt.spieler.global_position + Vector3.UP * welt.spieler.hoch
	for von in [0.9, 1.65]:
		for zu in [0.0, halb * 0.9]:
			if not versperrt(get_world_3d().direct_space_state, fuss + Vector3.UP * float(von), ziel + Vector3.UP * float(zu)):
				return true
	return false


## Bestes Ding vor mir: nah und in Blickrichtung der Kamera.
func _suche() -> Dictionary:
	if not draussen() or modus != "frei" or traegt != null:
		return {}
	var p: Vector3 = welt.spieler.global_position + Vector3.UP * 0.8
	var liste: Array = welt.stadt.dinge_nah(p, GREIF_WEIT)
	for w in get_tree().get_nodes_in_group("wurfding"):
		if not w.gehalten and not w.fliegt and w.global_position.distance_to(p) < GREIF_WEIT:
			liste.append({"w": w, "ort": w.global_position})
	# Menschen gehen vor: sie laufen ja weg
	for m in welt.menschen.liste:
		if m.visible and not m.gehalten and m.mitte().distance_to(p) < GREIF_WEIT:
			liste.append({"w": m, "ort": m.mitte(), "hoch": 1.15 if m.unten() else 1.6 if m.tief() else 2.15, "vorrang": 1.5})
	for a in welt.wracks.suche(p, GREIF_WEIT):
		a.vorrang = -0.8              # Kleines und Menschen daneben gehen vor
		liste.append(a)
	var vor: Vector3 = welt.kamera.vorwaerts()
	var best := {}
	var wert := 1e9
	for d in liste:
		var ort: Vector3 = d.punkt if d.has("punkt") else d.ort
		var w: Vector3 = (d.punkt if d.has("punkt") else d.ort) - p
		var winkel := vor.angle_to(Vector3(w.x, 0.0, w.z)) if absf(w.x) + absf(w.z) > 0.01 else 0.0
		if winkel > 1.4 and w.length() > 2.2:
			continue
		var v: float = w.length() + winkel * 2.5 - d.get("vorrang", 0.0)
		if v < wert and erreichbar(ort, 0.4):
			wert = v
			best = d
	return best


func _wirf() -> void:
	var d := traegt
	traegt = null
	if not is_instance_valid(d):
		return
	# dorthin, wohin die Kamera schaut, mit etwas Bogen
	var vor: Vector3 = -welt.kamera.global_basis.z
	vor.y = clampf(vor.y + 0.22, 0.05, 0.85)
	vor = vor.normalized()
	if modus == "klettern" and vor.dot(normale) < 0.35:
		vor = (vor - normale * vor.dot(normale) + normale * 0.9).normalized()     # von der Wand weg, nicht hinein
	var schwer: float = 1.45 if d is Mensch else (Wagen.SCHWER if d is Wagen else d.Dinge.ARTEN[d.art].schwer)
	var sp: CharacterBody3D = welt.spieler
	if d is Wagen:
		_freimachen(d, vor)
	else:
		_diesseits(d)
	d.geworfen(vor * WURF / schwer + Vector3(sp.velocity.x, 0, sp.velocity.z) * 0.5)
	if d is Mensch or d is Wagen:
		welt.menschen.schreck(sp.global_position, 11.0)
	_wurf_vor = vor
	_wurf_t = 0.0
	if modus == "frei" and sp.tempo_jetzt < 2.0:
		sp.blick = atan2(vor.x, vor.z)
	welt.klang.kurz("arm", -8.0, 0.85)


## Das Auto darf beim Loslassen nicht in einer Wand stecken: sonst schleudert es irgendwohin.
func _freimachen(d: Node3D, vor: Vector3) -> void:
	var frage := PhysicsShapeQueryParameters3D.new()
	frage.shape = BoxShape3D.new()
	frage.shape.size = d.gr()
	frage.collision_mask = HAUS | 8
	var p: Vector3 = d.global_position
	var flach := Vector3(vor.x, 0, vor.z).normalized()
	for w: Vector3 in [Vector3.ZERO, -flach, -flach * 2.0, Vector3.UP * 1.5, flach.cross(Vector3.UP) * 1.5, -flach.cross(Vector3.UP) * 1.5, normale * 2.5, Vector3.UP * 3.0]:
		frage.transform = Transform3D(d.global_basis.orthonormalized(), p + w)
		if get_world_3d().direct_space_state.intersect_shape(frage, 1).is_empty():
			d.global_position = p + w
			return


# ---------------------------------------------------------------- Schlagen

## Was der Schlagknopf gerade tut
## Der letzte Schlag ist durch, der naechste kann kommen (Knopf bleibt gedrueckt)
func kann_schlagen() -> bool:
	if modus != "frei" or traegt is Mensch:
		return false
	if draussen():
		return _schlag_t >= 0.6
	return _faust == 0 and welt.spieler._schlag_t <= 0.0 and welt.spieler.am_boden


## Wohin geschlagen wird: wohin er den Stick zieht, sonst wohin die Figur gerade schaut. Nie nach der Kamera (sein Wunsch).
func schlag_vor() -> Vector3:
	if zieht.length() > 0.25:
		return zieht.normalized()
	return Vector3(sin(welt.spieler.blick), 0, cos(welt.spieler.blick))


## Wen trifft der Schlag? Mit Stick nur, wer in dieser Richtung steht. Ohne Stick, wer vor mir steht, sonst der
## naechste Gegner ringsum. steht wie in menschen.ziel().
func _gegner(p: Vector3, weit: float, winkel: float, steht := 0) -> Node3D:
	var vor := schlag_vor()
	if welt.banden.halter and steht != -1:
		return welt.banden.halter            # wer mich festhaelt, kommt zuerst dran
	if zieht.length() > 0.25:
		var wen: Node3D = welt.menschen.ziel(p, vor, weit, 1.0, steht)
		if wen == null:
			return null
		var w: Vector3 = wen.mitte() - p
		w.y = 0.0
		return wen if w.length() < 0.25 or vor.angle_to(w) <= 1.0 else null
	var da: Node3D = welt.menschen.ziel(p, vor, weit, winkel, steht)
	if da == null and steht >= 0 and welt.banden.wuetend:
		da = welt.menschen.ziel(p, vor, weit, 4.0, steht)
		if da and da.bande == null:
			da = null
	return da


## Steht dort noch ein Gegner oder ein Auto? Dann geht eine Schlagfolge von allein weiter (kern/spiel.gd).
func noch_dran() -> bool:
	var p: Vector3 = welt.spieler.global_position + Vector3.UP * (0.9 + welt.spieler.hoch)
	var wen := _gegner(p, SCHLAG_WEIT if draussen() else 2.4, 1.3, 1)
	if wen:
		return wen.bande != null        # Unbeteiligte trifft nur, wer selbst noch einmal drueckt
	return not _auto_vor(p, schlag_vor(), SCHLAG_WEIT if draussen() else 1.9).is_empty()


func schlag_text() -> String:
	return _schlag_text


func _was_schlagen() -> String:
	if modus != "frei":
		return "Schlagen"
	if traegt is Mensch:
		return "Rammen"
	if not draussen() and not welt.geraet.traegt():
		var p: Vector3 = welt.spieler.global_position + Vector3.UP * 0.5
		if _gegner(p, 1.7, 1.3, -1) and _gegner(p + Vector3.UP * 0.4, 2.4, 1.3, 1) == null:
			return "Zutreten"
	return "Schlagen"


## Der am Greifarm wird in den Boden geschlagen, am liebsten auf einen anderen drauf.
func _schmettere() -> void:
	if _schmetter_t < 0.6 or _pack_t < 0.35:
		return
	var sp: CharacterBody3D = welt.spieler
	var p: Vector3 = sp.global_position + Vector3.UP * (0.9 + sp.hoch)
	var vor := schlag_vor()
	var wen := _gegner(p, 3.4, 1.0)
	var r: Vector3 = (wen.global_position - p) if wen else vor * 2.1
	r.y = 0.0
	r = r.normalized() * clampf(r.length(), 1.5, 3.0) if r.length() > 0.05 else vor * 2.1
	var h := _strahl(p, p + r + r.normalized() * 0.4)
	if not h.is_empty():
		r = r.normalized() * maxf(0.7, p.distance_to(h.position) - 0.5)
	h = _strahl(p + r, p + r - Vector3.UP * 4.5)
	if h.is_empty():
		return
	_schmetter_ort = h.position
	_schmetter_n = h.normal
	_schmetter_t = 0.0
	if sp.tempo_jetzt < 2.0:
		sp.blick = atan2(r.x, r.z)
	welt.klang.kurz("arm", -7.0, 0.8)


func _schmetter_knall() -> void:
	var m: Node3D = traegt
	welt.klang.kurz("schmettern", -1.0, randf_range(0.95, 1.05))
	welt.kamera.stoss(0.2)
	welt.kamera.ran(7.0)
	welt.schaden.boden(_schmetter_ort, 0.22)
	welt.spieler.beschmiere(0.16)
	welt.menschen.schreck(_schmetter_ort, 14.0)
	for o in welt.menschen.liste:
		if o != m and not o.gehalten and o.was not in ["weg", "schwimmt", "tot"]:
			var w: Vector3 = o.global_position - _schmetter_ort
			if absf(w.y) < 1.2 and Vector2(w.x, w.z).length() < 1.35 and erreichbar(o.mitte(), 0.5):
				w.y = 0.0
				o.schlag((w.normalized() if w.length() > 0.05 else Vector3.RIGHT) * 6.0 + Vector3.UP * 3.5, true, 0.75)
	m.geschmettert(_schmetter_ort, _schmetter_n)


## Knopf "Schlagen": mit den Armen weit und kraeftig, sonst mit den Faeusten.
## Im Metallanzug ein Hieb mit dem Katana.
func schlag() -> void:
	if kann_schlagen():
		_matt = matt
	var sp: CharacterBody3D = welt.spieler
	var p: Vector3 = sp.global_position + Vector3.UP * (0.9 + sp.hoch)
	var vor := schlag_vor()
	if draussen() and modus == "frei" and traegt is Mensch:
		_schmettere()
		return
	if draussen():
		if modus == "ziehen" or _schlag_t < 0.55:
			return
		_schlag_t = 0.0
		_schlag_arm = 1 if traegt == null or traegt is Mensch else 3
		_schlag_wen = _gegner(p, SCHLAG_WEIT, 1.1, 1)      # wer steht, geht vor
		if _schlag_wen == null:
			_schlag_wen = _gegner(p, SCHLAG_WEIT, 1.1)
		_schlag_ort = _schlag_wen.mitte() if _schlag_wen else p + vor * 3.6
		if _schlag_wen == null:
			var a := _auto_vor(p, vor, SCHLAG_WEIT)
			if not a.is_empty():
				_schlag_ort = a.punkt
		if modus == "frei" and sp.tempo_jetzt < 2.0:
			var w: Vector3 = _schlag_ort - p
			sp.blick = atan2(w.x, w.z)
		welt.klang.kurz("arm", -9.0, 1.25)
		return
	if modus != "frei" or _faust > 0:
		return
	if welt.geraet.traegt():
		_ziehe_durch(p, vor)
		return
	var wen: Node3D = _gegner(p, 2.4, 1.3, 1)
	var tritt := false
	if wen == null:
		wen = _gegner(p - Vector3.UP * 0.4, 1.7, 1.3, -1)
		tritt = wen != null
	var r := vor
	var fehlt := 0.0
	if wen:
		r = wen.global_position - sp.global_position
		r.y = 0.0
		fehlt = r.length() - (0.55 if tritt else 0.95)
		r = r.normalized() if r.length() > 0.05 else vor
	_faust = sp.faust(r, fehlt, "stampf" if tritt else "")
	if _faust > 0:
		welt.klang.kurz("wusch", -9.0, randf_range(1.05, 1.2))
		_schlag_t = 0.0
		_schlag_wen = wen


func _schlag_takt(vorher: float) -> void:
	var sp: CharacterBody3D = welt.spieler
	if _faust > 0:
		if _faust == 7:
			_hieb_laeuft()
		elif _schlag_t >= [0.15, 0.15, 0.15, 0.17, 0.18, 0.27][_faust]:
			var nr := _faust
			_faust = 0
			var vor := Vector3(sin(sp.blick), 0, cos(sp.blick))
			if nr == 5:
				var liegt: Node3D = welt.menschen.ziel(sp.global_position + Vector3.UP * 0.4, vor, 1.5, 1.5, -1)
				if liegt:
					liegt.zertreten(vor * 2.0)
					welt.klang.kurz("stampf", -2.0, randf_range(0.94, 1.06))
					_wucht(0.1, 0.07, 4.0, 0.12)
				return
			var wen: Node3D = welt.menschen.ziel(sp.global_position + Vector3.UP * 0.9, vor, 1.85 if nr == 4 else 1.75, 1.0, 1)
			if wen:
				# links und rechts ins Gesicht, der Haken bricht etwas, der Tritt wirft um
				welt.banden.womit = "faust" if nr < 3 else "haken"
				welt.banden.matt = _matt
				welt.banden.geblockt = false
				var um: bool = nr == 4 or nr == 3 and wen.bande == null       # Schlaeger stecken den Haken weg, andere nicht
				wen.schlag(vor * ([4.0, 4.0, 5.0, 9.5][nr - 1] if nr != 3 or wen.bande else 7.5) + Vector3.UP * (3.0 if um else 0.0), um, [0.4, 0.42, 0.6, 0.7][nr - 1])
				welt.banden.womit = ""
				welt.banden.matt = false
				if welt.banden.geblockt:
					welt.klang.kurz("block", -3.0, randf_range(0.94, 1.08))
					_wucht(0.03, 0.03, 0.0, 0.0)
				else:
					welt.klang.kurz("tritt" if nr == 4 else "hieb", -2.0 if nr > 2 else -4.0, (0.85 if nr == 3 else 1.0) * randf_range(0.95, 1.08))
					if nr == 3:
						welt.fetzen.splitter(wen.mitte() + Vector3.UP * 0.65, vor * 3.0, 3)
					if wen.was not in ["tot", "weg"]:
						wen.starr = 0.034
					_wucht([0.05, 0.05, 0.08, 0.09][nr - 1], [0.04, 0.04, 0.09, 0.12][nr - 1], [0.0, 0.0, 4.0, 5.0][nr - 1], 0.05)
				welt.menschen.schreck(wen.global_position, 9.0)
			else:
				_treffe_auto(vor, 1.6, 0.2 if nr >= 3 else 0.12, false)
		return
	if not draussen() or vorher >= 0.1 or _schlag_t < 0.1:
		return
	var p: Vector3 = sp.global_position + Vector3.UP * (0.9 + sp.hoch)
	if _schlag_wen and is_instance_valid(_schlag_wen) and not _schlag_wen.gehalten and _schlag_wen.mitte().distance_to(p) < SCHLAG_WEIT + 1.5:
		_schlag_ort = _schlag_wen.mitte()
		var w: Vector3 = _schlag_ort - p
		w.y = 0.0
		w = w.normalized() if w.length() > 0.05 else Vector3(sin(sp.blick), 0, cos(sp.blick))
		welt.banden.womit = "arm"
		welt.banden.matt = _matt
		welt.banden.geblockt = false
		_schlag_wen.schlag(w * 11.0 + Vector3.UP * 4.0, true, 0.8)
		welt.banden.matt = false
		if not _matt:
			_reisse_mit(_schlag_wen, w)
		welt.banden.womit = ""
		if welt.banden.geblockt:          # weggetaucht
			welt.klang.kurz("wusch", -5.0, 0.8)
			return
		welt.klang.kurz("pranke", -2.0, randf_range(0.92, 1.05))
		welt.kamera.stoss(0.14)
		welt.kamera.ran(3.0)
		welt.menschen.schreck(_schlag_ort, 13.0)
	else:
		var vor: Vector3 = _schlag_ort - p
		_treffe_auto(Vector3(vor.x, 0, vor.z).normalized(), SCHLAG_WEIT, 0.6, true)


## Katana: welcher Hieb, sagt der Zufall. Er geht auf den los, der dort steht (oder liegt).
func _ziehe_durch(p: Vector3, vor: Vector3) -> void:
	var sp: CharacterBody3D = welt.spieler
	var wen: Node3D = _gegner(p, 3.6, 1.3, 1)
	var unten := false
	if wen == null:
		wen = _gegner(p - Vector3.UP * 0.4, 2.0, 1.3, -1)
		unten = wen != null
	var name: String = welt.geraet.naechster() if not unten else "oben"      # nur von oben trifft man einen Liegenden
	var h: Dictionary = welt.geraet.HIEBE[name]
	var r := vor
	var weg: float = 2.6 if name == "sturm" else 0.35
	if wen:
		r = wen.global_position - sp.global_position
		r.y = 0.0
		weg = clampf(r.length() - (0.9 if unten else h.abstand), -0.3, h.weg)
		r = r.normalized() if r.length() > 0.05 else vor
	if not sp.katana_hieb(r, weg, name):
		return
	_faust = 7
	_hieb = name
	_schon.clear()
	_schlag_t = 0.0
	_schlag_wen = wen
	welt.klang.kurz({"breit": "katana_zug", "oben": "katana_wucht", "sturm": "katana_sturm"}[name], -5.0, randf_range(0.95, 1.05))


## Was die Klinge gerade erwischt. Je Schritt hoechstens zwei, das verteilt die Arbeit und sieht nach Durchziehen aus.
func _hieb_laeuft() -> void:
	var sp: CharacterBody3D = welt.spieler
	var t: float = sp.hieb_t()
	if t < 0.0:
		_faust = 0
		return
	var p: Vector3 = sp.global_position + Vector3.UP * 0.9
	var vor := Vector3(sin(sp.blick), 0, cos(sp.blick))
	var spur: Dictionary = welt.geraet.katana._spuren[_hieb]
	if t < spur.trifft - (0.06 if _hieb == "breit" else 0.0):
		return
	var da: Array = []
	match _hieb:
		"breit":
			var bis := lerpf(-1.3, 1.35, clampf((t - 0.29) / 0.13, 0.0, 1.0))      # so weit ist die Klinge herum, rechts nach links
			for m in _um_mich(2.55):
				var w: Vector3 = m.mitte() - p
				var a := angle_difference(sp.blick, atan2(w.x, w.z)) if Vector2(w.x, w.z).length() > 0.4 else 0.0
				if a <= bis and a > -1.4:
					da.append(m)
		"oben":
			var wen: Node3D = _schlag_wen if _schlag_wen and is_instance_valid(_schlag_wen) and not _schlag_wen.gehalten and _schlag_wen.mitte().distance_to(p) < 2.5 else null
			if wen == null:
				wen = welt.menschen.ziel(p, vor, 2.3, 0.8)
			if wen and _schon.is_empty():
				da.append(wen)
		"sturm":
			for m in _um_mich(1.75):
				var w: Vector3 = m.mitte() - p
				if w.dot(vor) > -0.5:
					da.append(m)
	var noch := 2
	for m in da:
		if noch > 0 and not m in _schon and erreichbar(m.mitte(), 0.8):
			noch -= 1
			_schneide(m, vor)
	if t > spur.bis + 0.02 or _hieb == "oben":
		_faust = 0
		if _schon.is_empty():
			_treffe_auto(vor, 2.2, 0.5 if _hieb == "oben" else 0.34, false)


## Alle von der Gang, die stehen, und der, auf den ich gezielt habe (Unbeteiligte trifft es nicht nebenbei)
func _um_mich(weit: float) -> Array:
	var p: Vector3 = welt.spieler.global_position
	var aus: Array = []
	for m in welt.banden.leute:
		if m.visible and m.steht() and not m.gehalten and not m.was in ["tot", "weg"] and m.global_position.distance_squared_to(p) < weit * weit:
			aus.append(m)
	if _schlag_wen and is_instance_valid(_schlag_wen) and not _schlag_wen in aus and not _schlag_wen.gehalten and _schlag_wen.was != "weg" and _schlag_wen.global_position.distance_to(p) < weit:
		aus.append(_schlag_wen)
	return aus


func _schneide(wen: Node3D, vor: Vector3) -> void:
	var h: Dictionary = welt.geraet.HIEBE[_hieb]
	var erster := _schon.is_empty()
	_schon.append(wen)
	_schlag_ort = wen.mitte()
	# dorthin fliegt er und spritzt es: wohin die Klinge zieht
	var w: Vector3 = wen.global_position - welt.spieler.global_position
	w.y = 0.0
	w = w.normalized() if w.length() > 0.1 else vor
	var links := Vector3(vor.z, 0, -vor.x)
	var zug: Vector3 = {"breit": w * 0.8 + links * 0.7, "oben": w, "sturm": w * 0.5 + links * 0.5 + vor * 0.4}[_hieb].normalized()
	if wen.unten() and not wen.was == "tot":
		wen.zertreten(vor * 2.0, true)
	else:
		var um: bool = randf() < h.um
		welt.banden.womit = "klinge"
		welt.banden.geblockt = false
		wen.schlag(zug * h.wucht + Vector3.UP * (2.6 if um and _hieb != "oben" else 0.0), um, h.wunde)
		welt.banden.womit = ""
		if welt.banden.geblockt:
			welt.klang.kurz("katana_klirr", -2.0, randf_range(0.94, 1.06))
			_wucht(0.034, 0.05, 1.0, 0.0)
			return
	welt.klang.kurz("katana_schnitt", -1.0 if erster else -5.0, randf_range(0.93, 1.07))
	if erster or _schon.size() == 3:
		welt.blut.treffer(wen.mitte() + Vector3.UP * 0.3, zug, 0.8)
	welt.geraet.beflecke(_hieb, 0.10)
	if wen.was not in ["tot", "weg"]:
		wen.starr = 0.034
	if erster:
		_wucht(0.07 if _hieb == "oben" else 0.05, 0.14 if _hieb == "oben" else 0.09, 7.0 if _hieb == "oben" else 3.0, 0.07)
		welt.menschen.schreck(wen.global_position, 11.0)
	else:
		welt.spieler.beschmiere(0.035)


## Der Arm fegt weiter: wer dicht daneben steht (nur Schlaeger), fliegt mit.
func _reisse_mit(wen: Node3D, w: Vector3, noch := 2) -> void:
	for o in welt.banden.leute.duplicate():
		if noch > 0 and o != wen and o.steht() and not o.gehalten and o.mitte().distance_squared_to(_schlag_ort) < 3.2 and erreichbar(o.mitte(), 0.8):
			noch -= 1
			var war: bool = welt.banden.geblockt
			o.schlag(w * 8.0 + Vector3.UP * 3.0, true, 0.62)
			welt.banden.geblockt = war


## Was man bei einem Treffer spuert: kurz stecken bleiben, Ruck, Blick zieht zu, Blut an mir.
func _wucht(steckt: float, ruck: float, ran: float, blut: float) -> void:
	welt.spieler.stecke(steckt)
	welt.kamera.stoss(ruck)
	welt.kamera.ran(ran)
	welt.spieler.beschmiere(blut)


func _auto_vor(p: Vector3, vor: Vector3, weit: float) -> Dictionary:
	var best := {}
	var wert := 1e9
	for a in welt.wracks.suche(p, weit):
		var w: Vector3 = a.punkt - p
		var winkel := vor.angle_to(Vector3(w.x, 0, w.z)) if absf(w.x) + absf(w.z) > 0.2 else 0.0
		if winkel < 1.0 and w.length() + winkel * 2.0 < wert and erreichbar(a.punkt):
			wert = w.length() + winkel * 2.0
			best = a
	return best


## Schlag auf ein Auto: die Faust macht eine Beule, die Greifarme schieben es weg.
func _treffe_auto(vor: Vector3, weit: float, wucht: float, schiebt: bool) -> void:
	var p: Vector3 = welt.spieler.global_position + Vector3.UP * (0.9 + welt.spieler.hoch)
	var a := _auto_vor(p, vor, weit)
	if a.is_empty():
		# vor mir ein Fenster?
		var h := _strahl(p, p + vor * (weit + 0.4))
		if not h.is_empty() and welt.schaden.wurf(h.position, h.normal, 0.6 if schiebt else wucht * 1.6):
			welt.klang.kurz("pranke" if schiebt else "hieb", -9.0, 0.95)
			welt.kamera.stoss(0.08 if schiebt else 0.03)
		return
	var r := (vor + Vector3(a.ort.x - p.x, 0, a.ort.z - p.z).normalized()).normalized()
	welt.wracks.getroffen(a.auto.k if a.has("auto") else a.w, a.punkt, r * 9.0 + Vector3.UP * 3.5 if schiebt else r, wucht, schiebt)
	welt.klang.kurz("pranke" if schiebt else "hieb", -6.0, 0.9)
	welt.kamera.stoss(0.12 if schiebt else 0.03)


func lass_los() -> void:
	if traegt != null and is_instance_valid(traegt):
		if traegt is Wagen:              # nicht auf den eigenen Kopf
			var vor := Vector3(sin(welt.spieler.blick), 0, cos(welt.spieler.blick)) if modus != "klettern" else normale
			_freimachen(traegt, vor)
			traegt.geworfen(vor * 6.0 + Vector3.UP * 2.0)
		else:
			_diesseits(traegt)
			traegt.geworfen(Vector3.ZERO)
	traegt = null


## Beim Loslassen nie auf der anderen Seite einer Wand oder Decke.
func _diesseits(d: Node3D) -> void:
	var halb := Vector3.UP * (Mensch.MITTE if d is Mensch else 0.0)
	var brust: Vector3 = welt.spieler.global_position + Vector3.UP * (1.2 + welt.spieler.hoch)
	var h := _strahl(brust, d.global_position + halb)
	if not h.is_empty():
		d.global_position = h.position + (brust - h.position).limit_length(0.5) - halb


# ---------------------------------------------------------------- Heranziehen

func kann_ziehen() -> bool:
	return not _punkt.is_empty()


## Wohin wuerde ich mich ziehen? Erst dorthin, wohin die Kamera schaut, sonst schraeg nach oben.
func _suche_punkt() -> Dictionary:
	var brust: Vector3 = welt.spieler.global_position + Vector3.UP * 1.4
	var kam: Camera3D = welt.kamera
	var wege: Array = []
	var h := _strahl(kam.global_position, kam.global_position - kam.global_basis.z * (ZIEH_WEIT + 8.0))
	if not h.is_empty():
		wege.append((h.position - brust).normalized())
	for hoch in [0.45, 0.8, 0.25, 1.3]:
		wege.append((welt.kamera.vorwaerts() + Vector3.UP * float(hoch)).normalized())
	# sonst links und rechts: so findet man auch mitten auf der Strasse ein Haus
	for dreh in [0.5, -0.5, 0.95, -0.95]:
		wege.append((welt.kamera.vorwaerts().rotated(Vector3.UP, float(dreh)) + Vector3.UP * 0.5).normalized())
	for w: Vector3 in wege:
		h = _strahl(brust, brust + w * ZIEH_WEIT)
		if h.is_empty() or h.position.distance_to(brust) < 3.5:
			continue
		var n: Vector3 = h.normal
		var q: Vector3 = h.position
		if n.y > 0.6:
			if q.y > brust.y + 0.5:
				return {"ziel": q + Vector3.UP * 0.1}
			continue
		if n.y < -0.4:
			continue
		n.y = 0.0
		n = n.normalized()
		# gleich darueber eine Dachkante? Dann ganz hinauf.
		var k := _dachstrahl(q - n * 1.3 + Vector3.UP * 12.0, q - n * 1.3 - Vector3.UP * 0.5)
		if not k.is_empty() and k.normal.y > 0.6:
			return {"ziel": Vector3(q.x, k.position.y + 0.3, q.z) + n * WANDWEIT, "dach": k.position + Vector3.UP * 0.05, "marke": Vector3(q.x, k.position.y + 1.0, q.z)}
		q.y = maxf(q.y, Plan.boden(q.x, q.z, q.y) + 3.0) if not Plan.im_nassen(q.x, 0.0, q.z) else maxf(q.y, 3.0)
		return {"ziel": q + n * WANDWEIT - Vector3.UP * 1.0, "wand": n, "marke": q + n * 0.2}
	return {}


func zieh_los() -> void:
	if not draussen() or modus == "ziehen":
		return
	_punkt = _suche_punkt()
	if _punkt.is_empty():
		return
	modus = "ziehen"
	_zieh_v = 0.0
	_zieh_t = 0.0
	_zieh_ziel = _punkt.ziel
	_zieh_wand = _punkt.get("wand", Vector3.ZERO)
	_zieh_dach = _punkt.get("dach")
	var w: Vector3 = _zieh_ziel - welt.spieler.global_position
	welt.spieler.blick = atan2(w.x, w.z)
	welt.klang.kurz("arm", -9.0, 1.15)


# ---------------------------------------------------------------- Bewegung, wenn die Arme mich fuehren

## stick: (rechts, vor) wie auf dem Schirm.
func bewege(delta: float, stick: Vector2, springen: bool) -> void:
	var sp: CharacterBody3D = welt.spieler
	var neu_gedrueckt := springen and not _sprung_alt
	_sprung_alt = springen
	sp.tempo_jetzt = 0.0
	sp.getragen = 0.0
	sp.am_boden = false
	sp.spitze = sp.position.y
	sp.hoch = move_toward(sp.hoch, 0.0, delta * 4.0)
	sp.figur.position.y = sp.hoch
	var vorher := sp.global_position
	match modus:
		"ziehen":
			_ziehe(delta, neu_gedrueckt)
		"klettern":
			_klettere(delta, stick, neu_gedrueckt)
		"schwung":
			_schwung_t += delta / 0.32
			var u := clampf(_schwung_t, 0.0, 1.0)
			var p := _schwung_von.lerp(_schwung_bis, u)
			p.y = lerpf(_schwung_von.y, _schwung_bis.y, smoothstep(0.0, 0.8, u)) + sin(u * PI) * 1.15
			sp.velocity = (p - sp.global_position) / delta
			sp.global_position = p
			sp.figur.zustand("x/fliegt")
			if u >= 1.0:
				modus = "frei"
				var vor := Vector3(sin(sp.blick), 0, cos(sp.blick))
				sp.velocity = vor * _schwung_v
				sp.am_boden = true
				welt.klang.kurz("aufsetzen", -8.0, randf_range(0.9, 1.1))
	sp.figur.rotation = Vector3(sp.figur.rotation.x, sp.blick, lerpf(sp.figur.rotation.z, 0.0, minf(1.0, delta * 8.0)))
	sp.figur.rotation.x = lerpf(sp.figur.rotation.x, 0.45 if modus == "ziehen" else 0.0, minf(1.0, delta * 9.0))
	# nie durch die Grenze der Stadt
	var weg := sp.global_position - vorher
	weg.y = 0.0
	if weg.length() > 0.001:
		var o := vorher + Vector3.UP * 0.9
		if not _strahl(o, o + weg + weg.normalized() * 0.35, 64).is_empty():
			sp.global_position = Vector3(vorher.x, sp.global_position.y, vorher.z)


func _ziehe(delta: float, springen: bool) -> void:
	var sp: CharacterBody3D = welt.spieler
	var vorher_t := _zieh_t
	_zieh_t += delta
	sp.figur.zustand("x/fliegt")
	# erst schiessen die Arme los und packen zu, dann reissen sie mich mit
	if _zieh_t < 0.13:
		sp.velocity *= 0.86
		sp.move_and_slide()
		# dicht an etwas Festem drueckt die Physik sonst kurz in den Boden
		sp.global_position.y = maxf(sp.global_position.y, Plan.boden(sp.global_position.x, sp.global_position.z, sp.global_position.y))
		return
	if vorher_t < 0.13:
		welt.klang.kurz("greif", -7.0, 0.9)
		welt.kamera.stoss(0.05)
	var w := _zieh_ziel - sp.global_position
	var tempo := minf(38.0, 12.0 + (_zieh_t - 0.13) * 95.0)
	tempo = minf(tempo, maxf(12.0, w.length() * 7.0))        # weich ankommen
	if springen:
		# mitten im Zug loslassen: mit Schwung weiterfliegen
		_lass_wand(w.normalized() * tempo * 0.8 + Vector3.UP * 7.0)
		abgesprungen()
		return
	_zieh_v = maxf(_zieh_v, tempo)
	if w.length() < tempo * delta + 0.2 or _zieh_t > 4.0:
		if _zieh_dach != null:
			_schwinge(_zieh_dach, 0.0)
		elif _zieh_wand != Vector3.ZERO:
			geprallt(_zieh_wand, -_zieh_wand * _zieh_v)
			_beginne_klettern(_zieh_wand, Vector3.UP * 3.0)
		else:
			_lass_wand(Vector3.ZERO)
		return
	sp.velocity = w.normalized() * tempo
	var vorher := sp.global_position
	sp.move_and_slide()
	if sp.global_position.distance_to(vorher) < tempo * delta * 0.3 and _zieh_t > 0.25:
		# haengen geblieben: an der Wand weiterklettern oder loslassen
		var n := sp.get_wall_normal() if sp.is_on_wall() else Vector3.ZERO
		n.y = 0.0
		if n.length() > 0.7 and not _strahl(sp.global_position + Vector3.UP, sp.global_position + Vector3.UP - n * 1.5).is_empty():
			geprallt(n.normalized(), -n.normalized() * _zieh_v)
			_beginne_klettern(n.normalized(), Vector3.ZERO)
		else:
			_lass_wand(Vector3.ZERO)


func _schwinge(bis: Vector3, danach: float) -> void:
	modus = "schwung"
	_schwung_von = welt.spieler.global_position
	_schwung_bis = bis
	_schwung_t = 0.0
	_schwung_v = danach
	_greift_um = false


func _lass_wand(v: Vector3) -> void:
	var sp: CharacterBody3D = welt.spieler
	modus = "frei"
	_greift_um = false
	_frei_t = 0.35
	sp.velocity = v
	if Vector2(v.x, v.z).length() > 0.5:
		sp.blick = atan2(v.x, v.z)


## Alles loslassen und fallen (wenn ich irgendwo feststecke)
func loslassen() -> void:
	_lass_wand(Vector3.ZERO)


func _beginne_klettern(n: Vector3, v: Vector3) -> void:
	var sp: CharacterBody3D = welt.spieler
	modus = "klettern"
	normale = n
	_klett_v = v
	_satz = 0.0
	_frei_t = 0.0
	_greift_um = false
	welt.klang.kurz("greif", -10.0, randf_range(1.0, 1.15))
	sp.blick = atan2(-n.x, -n.z)
	sp.velocity = Vector3.ZERO


func _klettere(delta: float, stick: Vector2, springen: bool) -> void:
	var sp: CharacterBody3D = welt.spieler
	var n := normale
	var seit := Vector3.UP.cross(n)     # wer auf die Wand schaut, hat das rechts
	# rechts auf dem Schirm = rechts an der Wand, auch wenn die Kamera schraeg steht
	var r: float = welt.kamera.rechts().dot(seit)
	if absf(r) > 0.25:
		_seit_dreh = signf(r)
	var quer := stick.x * _seit_dreh
	if springen:
		if stick.y > 0.4:
			_satz = 13.0            # Satz nach oben
			abgesprungen()
		else:
			_lass_wand(n * 12.0 + seit * quer * 6.0 + Vector3.UP * 8.0)
			abgesprungen()
			return
	_satz = move_toward(_satz, 0.0, delta * 24.0)
	var soll_v := Vector3.UP * (stick.y * (KLETTERN if stick.y > 0.0 else 14.0) + _satz) + seit * quer * 7.5
	_klett_v = _klett_v.lerp(soll_v, minf(1.0, delta * 9.0))
	var p := sp.global_position
	var v := _klett_v
	# seitlich nicht in eine Ecke hinein: dort auf die andere Wand wechseln
	var lauf := v.dot(seit)
	if absf(lauf) > 0.3:
		var ecke := _strahl(p + Vector3.UP, p + Vector3.UP + seit * signf(lauf) * (WANDWEIT + 0.15))
		if not ecke.is_empty() and absf(ecke.normal.y) < 0.4:
			normale = Vector3(ecke.normal.x, 0, ecke.normal.z).normalized()
			_klett_v = Vector3.UP * v.y
			return
	# Die Arme halten mich aussen an der Flaeche: um Balkone herum, nie haengen bleiben
	var h := {}
	for hoehe in [0.9, 0.1, 1.7, 1.0 + v.y * 0.22] + ([2.2] if v.y > 0.3 else []):
		var von := p + Vector3.UP * float(hoehe) + n * 1.9
		var t := _strahl(von, von - n * 4.0, VORSPRUNG)
		# hinter meinem Ruecken und dazwischen eine Mauer: gehoert zur anderen Seite (Kai gegenueber dem Schiff)
		if not t.is_empty() and (t.position - p).dot(n) > 0.0:
			var brust := p + Vector3.UP * 0.9
			if not _strahl(brust, brust + n * ((t.position - p).dot(n) + 0.1)).is_empty():
				continue
		if not t.is_empty() and absf(t.normal.y) < 0.5 and (h.is_empty() or (t.position - h.position).dot(n) > 0.0):
			h = t
	if h.is_empty():
		# keine Wand mehr: oben ueber die Kante aufs Dach ...
		if v.y > 0.5:
			for tief in [1.4, 2.2, 3.4]:
				var von := p - n * float(tief) + Vector3.UP * 3.0
				var k := _dachstrahl(von, von - Vector3.UP * 5.5)
				if not k.is_empty() and k.normal.y > 0.55:
					_schwinge(k.position + Vector3.UP * 0.05, 5.0)
					return
		# ... oder seitlich um die Hausecke
		if absf(lauf) > 0.3:
			var s := signf(lauf)
			var von := p + Vector3.UP * 0.9 - n * (WANDWEIT + 0.7) + seit * s * 1.2
			var k := _strahl(von, von - seit * s * 3.0)
			if not k.is_empty() and absf(k.normal.y) < 0.4:
				normale = Vector3(k.normal.x, 0, k.normal.z).normalized()
				sp.global_position = Vector3(k.position.x, p.y, k.position.z) + normale * WANDWEIT
				_klett_v = Vector3.UP * v.y
				return
		_lass_wand(-n * 4.0 + Vector3.UP * maxf(v.y * 0.5, 4.0))
		return
	var nn := Vector3(h.normal.x, 0, h.normal.z).normalized()
	if nn.dot(n) > 0.3:
		normale = nn
	var raus: float = (h.position - p).dot(normale) + WANDWEIT
	# enger Spalt (Schiff und Kaimauer): nicht rueckwaerts in die andere Wand
	var eng := _strahl(h.position + normale * 0.05, h.position + normale * (WANDWEIT + 0.4))
	if not eng.is_empty():
		raus = minf(raus, (h.position - p).dot(normale) + h.position.distance_to(eng.position) * 0.5)
	if raus > 0.25:
		v *= 0.45           # an einem Vorsprung: erst hinaus, dann weiter
	p += v * delta + normale * clampf(raus * 14.0, -6.0, 14.0) * delta
	# unten angekommen
	if v.y < -0.3:
		var b := _strahl(p + Vector3.UP * 1.0, p - Vector3.UP * 0.2)
		if not b.is_empty() and b.normal.y > 0.6:
			p.y = b.position.y
			sp.global_position = p
			_lass_wand(Vector3.ZERO)
			_frei_t = 0.5
			sp.blick = atan2(-normale.x, -normale.z)
			sp.am_boden = true
			return
	# oben im Weg (Bahnsteig, Vorsprung): nicht hindurch
	if v.y > 0.5 and not _strahl(p + Vector3.UP * 1.2, p + Vector3.UP * 2.1).is_empty():
		p.y = sp.global_position.y
		_klett_v.y = 0.0
	sp.global_position = p
	sp.velocity = v
	sp.blick = lerp_angle(sp.blick, atan2(-normale.x, -normale.z), minf(1.0, delta * 14.0))
	sp.figur.zustand("x/haengt")        # der Koerper haengt ruhig, nur die Arme klettern


## Nach dem normalen Schritt der Figur: soll das Klettern beginnen?
func pruefe_wand(richtung: Vector3) -> void:
	var sp: CharacterBody3D = welt.spieler
	_sprung_alt = welt.steuerung.gehalten.has("sprung")
	if not draussen() or _frei_t > 0.0 or richtung.length() < 0.35 or welt.haeuser.drin:
		return
	var p := sp.global_position
	var d := richtung.normalized()
	if sp.am_boden and _auf_balkon(p) and _strahl(p + Vector3.UP * 1.45, p + Vector3.UP * 1.45 + d * 1.2).is_empty():
		# Bruestung vor mir: hinaus, aussen daran haengen
		for hoehe: float in [0.05, 0.2, 0.8]:
			if not _strahl(p + Vector3.UP * hoehe, p + Vector3.UP * hoehe + d * 0.6).is_empty():
				_drueber(p, d)
				return
	if sp.is_on_wall():
		var n := sp.get_wall_normal()
		n.y = 0.0
		if n.length() < 0.7:
			return
		n = n.normalized()
		var steil := -d.dot(n)
		if steil < 0.55 or not _strahl(p + Vector3.UP, p + Vector3.UP - n * 1.2, 64).is_empty():
			return
		if sp.am_boden and _auf_balkon(p):
			return             # auf dem Balkon: nicht durch die Decke hoch
		# nur an richtigen Waenden (hoeher als ich); mit dem Schwung vom Rennen hoch
		if not _strahl(p + Vector3.UP * 2.3, p + Vector3.UP * 2.3 - n * 1.2).is_empty():
			_beginne_klettern(n, Vector3.UP * clampf(sp.tempo_vor * 0.8, 3.0, 12.0))
		elif sp.am_boden:
			_drueber(p, d)
	elif sp.am_boden and sp.tempo_jetzt < 7.0 and p.y > Plan.boden(p.x, p.z, p.y) + 3.0:
		# langsam ueber die Dachkante: an der Aussenwand hinunter
		var vorn := p + d * 0.8
		# (steht dort eine Wand, ist es keine Kante: im Aufzugschacht)
		if _strahl(p + Vector3.UP * 0.6, vorn + Vector3.UP * 0.6).is_empty() and _strahl(vorn + Vector3.UP * 0.6, vorn - Vector3.UP * 2.5).is_empty():
			_ueber_kante(p, vorn)


## Stehe ich auf einem Balkon oder Laubengang? (hoch oben, Decke dicht ueber mir)
func _auf_balkon(p: Vector3) -> bool:
	return p.y > Plan.boden(p.x, p.z, p.y) + 2.0 and not _strahl(p + Vector3.UP * 1.9, p + Vector3.UP * 4.2).is_empty()


## Zaun, Mauer, Kiste: die Arme heben mich darueber.
func _drueber(p: Vector3, d: Vector3) -> void:
	var sp: CharacterBody3D = welt.spieler
	for hoch in [1.3, 2.2]:
		var von := p + Vector3.UP * float(hoch)
		for weit in ([3.2, 1.8, 1.0] if sp.tempo_vor > 8.0 else [1.0]):
			if not _strahl(von, von + d * (float(weit) + 0.3), 1 | 8 | 16 | 64).is_empty():
				continue
			var ziel := p + d * float(weit)
			var k := _dachstrahl(ziel + Vector3.UP * float(hoch), ziel - Vector3.UP * 2.5, 1 | 16)
			if k.is_empty():
				_ueber_kante(p, ziel)
			else:
				_schwinge(k.position + Vector3.UP * 0.05, sp.tempo_vor * 0.8)
			return


func _ueber_kante(p: Vector3, vorn: Vector3) -> void:
	# steht da eine Bruestung (Balkon, Galerie), haenge ich aussen daran, nicht darunter an der Hauswand
	var wand := {}
	for hoehe: float in [0.3, -0.3, -0.7]:
		if wand.is_empty():
			wand = _strahl(vorn + Vector3.UP * hoehe, p + Vector3.UP * hoehe, 32)
	if wand.is_empty():
		wand = _strahl(vorn - Vector3.UP * 1.2, p - (vorn - p) - Vector3.UP * 1.2)
	if wand.is_empty() or Vector2(wand.position.x - p.x, wand.position.z - p.z).length() > 1.4:
		return             # nichts da, oder noch zu weit weg: erst heran, sonst springt die Figur
	var n := Vector3(wand.normal.x, 0, wand.normal.z)
	if n.length() < 0.7:
		return
	n = n.normalized()
	welt.spieler.global_position = wand.position + n * WANDWEIT - Vector3.UP * 0.9
	_beginne_klettern(n, -Vector3.UP * 3.0)


# ---------------------------------------------------------------- Takt

func takt(delta: float, stick: float) -> void:
	var sp: CharacterBody3D = welt.spieler
	aus = move_toward(aus, 1.0 if an else 0.0, delta / 0.38)
	_sprung_t += delta
	_wurf_t += delta
	var schlag_alt := _schlag_t
	_schlag_t += delta
	_schlag_takt(schlag_alt)
	var schmetter_alt := _schmetter_t
	_schmetter_t += delta
	if schmetter_alt < 0.3 and _schmetter_t >= 0.3 and traegt is Mensch:
		_schmetter_knall()
	_pack_t += delta
	_tritt_t -= delta
	_frei_t -= delta
	if traegt != null and not is_instance_valid(traegt):
		traegt = null
	# ab halbem Ausschlag heben sie mich an und rennen fuer mich, je weiter desto schneller
	var schiebt := draussen() and modus == "frei" and stick > GEHEN_BIS
	_laufzeit = _laufzeit + delta if schiebt else 0.0
	var tempo := lerpf(LANGSAM, SCHNELL, clampf((stick - GEHEN_BIS) / 0.42, 0.0, 1.0))
	if welt.haeuser.drin:
		tempo = minf(tempo, 5.0)       # im Treppenhaus nicht rasen
	sp.getragen = tempo * (0.72 if traegt is Wagen else (0.85 if traegt != null else 1.0)) if _laufzeit > 0.08 else 0.0
	_abstand = 99.0
	if draussen() and not sp.am_boden and sp.velocity.y < 0.0:
		var h := _strahl(sp.global_position + Vector3.UP * 0.5, sp.global_position - Vector3.UP * 9.0)
		if not h.is_empty():
			_abstand = maxf(0.0, sp.global_position.y - h.position.y)
	_such_t -= delta
	if _such_t <= 0.0:
		_such_t = 0.1
		_ziel = _suche()
		_schlag_text = _was_schlagen()
		_punkt = _suche_punkt() if draussen() and modus != "ziehen" and not welt.haeuser.drin else {}


# ---------------------------------------------------------------- Bild

func _process(delta: float) -> void:
	if welt == null or welt.spieler == null or delta <= 0.0:
		return
	_t += delta
	# Das Geraet sitzt am Brustwirbel und macht jede Bewegung des Koerpers mit
	_wurzel = _sk.get_global_transform_interpolated() * _sk.get_bone_global_pose(_knochen) * _sk.get_bone_global_rest(_knochen).affine_inverse()
	var sichtbar := aus > 0.01
	_glieder.visible_instance_count = 4 * GLIEDER if sichtbar else 0
	_hand.visible_instance_count = 4 if sichtbar else 0
	_finger.visible_instance_count = 12 if sichtbar else 0
	_zeige_marke()
	if not sichtbar:
		for i in 4:
			_spitzen[i] = _wurzel * MITTE
			_zug[i] = 1.0
		_greift_um = false
		return
	var sp: CharacterBody3D = welt.spieler
	var o: Vector3 = sp.get_global_transform_interpolated().origin + Vector3.UP * sp.hoch
	var koerper := Transform3D(Basis(Vector3.UP, sp.figur.rotation.y), o)
	_trage(delta, koerper)
	var ziele := _ziele(delta, koerper)
	for i in 4:
		_arm(i, delta, koerper, ziele[i])


func _zeige_marke() -> void:
	var p := Vector3.ZERO
	var gr := 0.0
	if not _ziel.is_empty() and traegt == null and modus == "frei" and (not _ziel.has("w") or is_instance_valid(_ziel.w)):
		p = _ziel.w.global_position if _ziel.has("w") else (_ziel.auto.ort if _ziel.has("auto") else _ziel.ort)
		p.y += _ziel.get("hoch", 0.75)
		gr = 0.8
	elif modus == "ziehen":
		p = _punkt.get("marke", _zieh_ziel)
		gr = 1.0
	_marke.visible = gr > 0.0
	if gr > 0.0:
		var s := gr * (1.0 + sin(_t * 7.0) * 0.1)
		_marke.global_transform = Transform3D(Basis(Vector3.UP, _t * 2.0).scaled(Vector3(s, s * 0.5, s)), p)


func _trage(delta: float, k: Transform3D) -> void:
	if traegt == null or not is_instance_valid(traegt):
		return
	if traegt is Mensch:
		_trage_mensch(delta, k)
		return
	var gr := _gr(traegt)
	var ziel := k * Vector3(0, 2.35 + gr.y * 0.5 + sin(_t * 2.6) * 0.05, 0.35)
	var lage := k.basis
	if traegt is Wagen and modus == "klettern":
		# beim Klettern hochkant neben mir, die Raeder weg von der Wand
		ziel = k * Vector3(-2.3, 1.5 + sin(_t * 2.6) * 0.05, -1.3)
		lage = k.basis * Basis(Vector3.RIGHT, -PI * 0.5)
	elif modus != "klettern":
		ziel = _mit_platz(k, ziel, gr)
	if _pack_t < 0.12:
		return              # erst zupacken, dann heben
	var u := minf(1.0, delta * lerpf(5.0, 22.0, clampf((_pack_t - 0.12) / 0.35, 0.0, 1.0)))
	# von der gemerkten Lage aus: die Physik schiebt festgehaltene Koerper zwischen den Bildern zurueck, das zappelt
	if _trag_wen != traegt:
		_trag_wen = traegt
		_trag_lage = traegt.global_transform
	_trag_lage.origin = _trag_lage.origin.lerp(ziel, u)
	_trag_lage.basis = Basis(_trag_lage.basis.get_rotation_quaternion().slerp(lage.get_rotation_quaternion(), u * 0.6))
	traegt.global_transform = _trag_lage


## Wo ich etwas trage: ueber mir, unter niedrigen Decken vor mir, und nie durch eine Wand.
func _mit_platz(k: Transform3D, ziel: Vector3, gr: Vector3) -> Vector3:
	var brust := k * Vector3(0, 1.2, 0)
	var dick := maxf(gr.x, gr.z) * 0.5
	if not _strahl(brust, Vector3(brust.x, ziel.y + gr.y * 0.5 + 0.1, brust.z)).is_empty() \
			or not _strahl(brust, ziel + Vector3.UP * (gr.y * 0.5 + 0.1)).is_empty():
		ziel = k * Vector3(0, 1.15, 0.6 + dick)
	var w := ziel - brust
	var h := _strahl(brust, ziel + w.normalized() * dick)
	if not h.is_empty():
		ziel = brust + w.normalized() * maxf(0.25, brust.distance_to(h.position) - dick)
	return ziel


## Ein Arm haelt den Menschen neben mir in der Luft; an der Wand aussen, weg vom Haus.
func _trage_mensch(delta: float, k: Transform3D) -> void:
	if _pack_t < 0.1:
		return
	var brust := k * Vector3(0, 1.2, 0)
	var ziel := k * (Vector3(-1.5, 1.15, -0.95) if modus == "klettern" else Vector3(-1.55, 1.75, 0.35))
	ziel += Vector3(sin(_t * 2.1) * 0.05, sin(_t * 2.6) * 0.06, 0)
	# nicht in die Hauswand halten
	var h := _strahl(brust, ziel + (ziel - brust).normalized() * 0.45)
	if not h.is_empty():
		ziel = h.position - (ziel - brust).normalized() * 0.45
	var u := minf(1.0, delta * lerpf(6.0, 24.0, clampf((_pack_t - 0.1) / 0.35, 0.0, 1.0)))
	var mitte: Vector3 = traegt.global_position + Vector3.UP * Mensch.MITTE
	if _schmetter_t < 0.44:
		# hoch ueber den Kopf, dann in den Boden
		var hoch_ := k * Vector3(-0.7, 2.9, 0.1)
		h = _strahl(brust, hoch_ + Vector3.UP * 0.4)
		if not h.is_empty():
			hoch_ = h.position - (hoch_ - brust).normalized() * 0.45
		var runter := clampf((_schmetter_t - 0.19) / 0.11, 0.0, 1.0)
		ziel = hoch_.lerp(_schmetter_ort + _schmetter_n * 0.28, runter * runter)
		if runter <= 0.0:
			ziel = mitte.lerp(ziel, minf(1.0, delta * 22.0))
		traegt.global_position = ziel - Vector3.UP * Mensch.MITTE
		traegt.rotation.y = k.basis.get_euler().y
		if traegt.was == "gehalten":
			traegt._achse.rotation.x = runter * 1.45
		return
	if traegt.was == "gehalten":
		traegt._achse.rotation.x = lerpf(traegt._achse.rotation.x, 0.0, minf(1.0, delta * 9.0))
	traegt.global_position = mitte.lerp(ziel, u) - Vector3.UP * Mensch.MITTE
	traegt.rotation.y = lerp_angle(traegt.rotation.y, k.basis.get_euler().y + 0.5, u * 0.5)


static func _gr(d: Node3D) -> Vector3:
	return d.gr() if d is Wagen else d.Dinge.ARTEN[d.art].gr


## Haelt dieser Arm gerade etwas?
func _haelt(i: int) -> bool:
	if traegt == null or not is_instance_valid(traegt):
		return false
	return i == HALTER if traegt is Mensch else i < 2


## Wohin soll jede Hand?
func _ziele(delta: float, k: Transform3D) -> Array:
	var sp: CharacterBody3D = welt.spieler
	var rennt: bool = modus == "frei" and sp.am_boden and sp.getragen > 0.0 and sp.tempo_jetzt > 2.0
	var klettert := modus == "klettern"
	var ziele: Array = []
	if rennt or klettert:
		_umgreifen(delta, k, klettert)
	else:
		_greift_um = false
	for i in 4:
		var links := -1.0 if i % 2 == 0 else 1.0
		var oben := i < 2
		# lebendig: leichtes Schwingen, auch im Stand
		var ruhe: Vector3 = RUHE[i] + Vector3(sin(_t * 1.3 + i * 1.9) * 0.09, sin(_t * 1.7 + i * 2.6) * 0.1, cos(_t * 1.1 + i) * 0.1)
		var soll := k * ruhe
		var griff := 0.3 + sin(_t * 1.6 + i * 1.7) * 0.18
		var rasch := 9.0
		if _greift_um and not (_haelt(i) and rennt):
			soll = _anker[i]
			rasch = 60.0
			griff = 0.95 if _zug[i] >= 1.0 and klettert else 0.25
			if _zug[i] < 1.0:
				var u := smoothstep(0.0, 1.0, _zug[i])
				var weg := _von[i].distance_to(_anker[i])
				soll = _von[i].lerp(_anker[i], u) + (normale if klettert else Vector3.UP) * sin(u * PI) * minf(0.85, 0.25 + weg * 0.18)
		elif modus == "ziehen" or modus == "schwung":
			if oben:
				var zz: Vector3 = _punkt.get("marke", _zieh_ziel) if modus == "ziehen" else _schwung_bis
				soll = zz + k.basis.x * links * 0.3
				rasch = 24.0
				griff = 0.0 if modus == "ziehen" and _zieh_t < 0.12 else 1.0
			else:
				soll = k * Vector3(links * 0.75, 0.3, -1.3)
				rasch = 14.0
		elif not sp.am_boden and draussen():
			if _sprung_t < 0.16:
				soll = _anker[i] if _anker[i].distance_to(k.origin) < 3.5 else k * Vector3(links * 0.9, -1.2, 0.2 if oben else -0.7)
				rasch = 40.0            # abstossen
			elif sp.velocity.y < -3.0:
				# Landung: alle vier strecken sich dem Boden entgegen
				var von := k * Vector3(links * 1.15, 0.6, 0.85 if oben else -0.75)
				var h := _strahl(von, von - Vector3.UP * 11.0)
				soll = h.position if not h.is_empty() else k * Vector3(links * 1.3, 1.9 if oben else 0.6, -0.9)
				griff = 0.0
				rasch = 26.0
			else:
				soll = k * Vector3(links * (0.9 if oben else 0.7), 0.7 if oben else -0.2, -1.5)
				rasch = 13.0
		if i == _schlag_arm and _schlag_t < 0.34 and _faust == 0 and draussen():
			# zuschlagen: gerade hin, kurz durchziehen, zurueck
			var weg := _schlag_ort - k * Vector3(0, 1.3, 0)
			soll = _schlag_ort + weg.normalized() * (0.0 if _schlag_t < 0.1 else 0.7) if _schlag_t < 0.2 else soll
			rasch = 55.0 if _schlag_t < 0.2 else 16.0
			griff = 1.0
		elif traegt is Mensch and _haelt(i):
			var m: Vector3 = traegt.global_position + Vector3.UP * (Mensch.MITTE + 0.18)
			soll = m + (k * Vector3(0, 1.3, -0.1) - m).normalized() * 0.2
			rasch = 40.0
			griff = 0.2 if _pack_t < 0.1 else 0.62
		elif _haelt(i) and modus != "ziehen":
			var gr := _gr(traegt)
			var g: Transform3D = traegt.global_transform
			var x := g.basis.x.normalized() * signf(g.basis.x.dot(k.basis.x) + 0.001)
			soll = g.origin + x * links * (gr.x * 0.5 + 0.12)
			rasch = 30.0
			griff = 0.2 if _pack_t < 0.12 else 0.7
		elif oben and _wurf_t < 0.32:
			# Nachschwingen beim Werfen
			soll = k * Vector3(links * 0.35, 1.7, 0.2) + _wurf_vor * 2.6 * sin(clampf(_wurf_t / 0.32, 0.0, 1.0) * PI)
			rasch = 30.0
			griff = 0.0
		_rasch[i] = rasch
		_griff[i] = lerpf(_griff[i], griff, minf(1.0, delta * 16.0))
		ziele.append(soll)
	return ziele


## Beim Rennen und Klettern: jede Hand haelt einen festen Punkt. Ist er zu weit weg,
## greift sie voraus auf den naechsten. Schraeg gegenueber liegende Haende arbeiten zusammen.
func _umgreifen(delta: float, k: Transform3D, klettert: bool) -> void:
	var sp: CharacterBody3D = welt.spieler
	var v: Vector3 = sp.velocity
	if not klettert:
		v.y = 0.0
	var tempo := v.length()
	var erst := not _greift_um
	_greift_um = true
	var dauer := clampf(1.9 / maxf(tempo, 1.0), 0.11, 0.24)
	var weit := 0.8 + minf(tempo * 0.03, 0.4)         # so weit darf eine Hand zurueckbleiben
	var vor := v / tempo * (0.9 + minf(tempo * 0.11, 1.7)) if tempo > 0.5 else Vector3.ZERO   # so weit greift sie voraus
	var mitte := sp.get_global_transform_interpolated().origin
	for i in 4:
		var heim: Vector3
		if klettert:
			# gleiche Seite wie der Ansatz am Geraet, sonst kreuzen sich die Arme hinter dem Kopf
			heim = mitte + normale.cross(Vector3.UP) * WAND[i].x + Vector3.UP * WAND[i].y
		else:
			heim = mitte + k.basis.x * STAND[i].x + k.basis.z * STAND[i].y
		if _zug[i] < 1.0:
			_zug[i] = minf(1.0, _zug[i] + delta / dauer)
			# das Ziel wandert mit, bis die Hand zupackt
			_anker[i] = _halt(heim + v * dauer * (1.0 - _zug[i]) + vor, klettert, _anker[i])
			if _zug[i] >= 1.0 and _tritt_t <= 0.0:
				_tritt_t = 0.26         # hoechstens knapp 4 je Sekunde, leise: sonst strengt es an
				welt.klang.kurz("aufsetzen", randf_range(-23.0, -20.0), randf_range(0.88, 1.1))
			continue
		var weg := _anker[i] - heim
		if not klettert:
			weg.y = 0.0
		else:
			weg -= normale * weg.dot(normale)
		var paar := [1, 2] if i == 0 or i == 3 else [0, 3]
		var andere: bool = _zug[paar[0]] < 0.75 or _zug[paar[1]] < 0.75
		var hinten := -weg.dot(v) / tempo if tempo > 0.5 else weg.length()
		if (hinten > weit and not andere) or hinten > weit + 1.0 or weg.length() > 3.6 or (erst and (i == 0 or i == 3)):
			_von[i] = _spitzen[i]
			_zug[i] = 0.0
			_anker[i] = _halt(heim, klettert, heim)
		elif erst:
			_anker[i] = _halt(heim, klettert, heim)


## Fester Punkt auf Boden oder Wand in der Naehe von p.
func _halt(p: Vector3, klettert: bool, sonst: Vector3) -> Vector3:
	if klettert:
		var h := _strahl(p + normale * 1.2, p - normale * 3.2)
		return h.position + h.normal * 0.1 if not h.is_empty() else (p - normale * WANDWEIT if sonst == p else sonst)
	var h := _strahl(p + Vector3.UP * 1.6, p - Vector3.UP * 3.0, 1 | 16)
	return h.position + Vector3.UP * 0.07 if not h.is_empty() else p


func _arm(i: int, delta: float, k: Transform3D, soll: Vector3) -> void:
	var links := -1.0 if i % 2 == 0 else 1.0
	var oben := i < 2
	var a := _wurzel * (MITTE + (ANSATZ[i] as Vector3))
	# schwebende Haende nicht durch Waende stecken
	if not _greift_um and modus == "frei":
		var h := _strahl(a, soll)
		if not h.is_empty():
			soll = h.position + h.normal * 0.14
	# nie in die Kamera
	var kam: Vector3 = welt.kamera.global_position
	var zur := soll - kam
	if zur.length() < 1.2 and zur.length() > 0.05:
		soll = kam + zur.normalized() * 1.2
	_spitzen[i] = _spitzen[i].lerp(soll, 1.0 - exp(-delta * _rasch[i]))
	if _spitzen[i].distance_to(a) > ZIEH_WEIT + 15.0:
		_spitzen[i] = soll
	# beim Ein- und Ausfahren waechst der Arm aus dem Geraet, einer nach dem anderen
	var u := clampf(aus * 1.45 - i * 0.15, 0.0, 1.0)
	u = u * u * (3.0 - 2.0 * u)
	var b := a.lerp(_spitzen[i], u)
	var lang := a.distance_to(b)
	# Bogen: erst gerade aus dem Geraet nach hinten, dann hoch und zur Seite, dann zum Ziel
	var s := clampf(lang / 1.6, 0.0, 1.0) * u
	var raus := (_wurzel.basis * Vector3(links * 0.35, 0.3 if oben else -0.12, -1.0)).normalized()
	var p1 := a + raus * 0.62 * s + k.basis * Vector3(links * 0.3, 0.35 if oben else 0.05, 0.0) * s
	var p2 := b + k.basis * Vector3(links * 0.35, 0.6 if oben else 0.5, -0.25) * s
	if modus == "klettern" and _greift_um:
		p2 = b + normale * 0.75 * s + Vector3.UP * 0.2 * s
	elif modus == "ziehen" and oben:
		p2 = b.lerp(a, 0.3)
	var vorher := a
	var richt := Vector3.FORWARD
	var hilf := Vector3.UP
	for j in GLIEDER:
		# am Geraet kurze Glieder, weiter aussen laengere
		var t := pow(float(j + 1) / GLIEDER, 1.12)
		var q := a.bezier_interpolate(p1, p2, b, t)
		if modus == "frei":
			q.y = minf(q.y, welt.spieler.decke - 0.12)      # unter Bruecken nicht durch die Decke
		var d := q - vorher
		var l := d.length()
		var basis_ := Basis().scaled(Vector3.ONE * 0.001)
		if l > 0.001:
			richt = d / l
			var x := hilf.cross(richt)
			if x.length_squared() < 0.001:
				x = Vector3.RIGHT.cross(richt)
			x = x.normalized()
			var y := richt.cross(x)
			var r := (0.35 + 0.65 * u) * lerpf(0.72, 1.12, minf(1.0, t * 1.6))
			basis_ = Basis(x * r, y * r, richt * l * 1.05)
		_glieder.set_instance_transform(i * GLIEDER + j, Transform3D(basis_, vorher))
		vorher = q
	# Hand: beim Greifen in die Wand oder den Boden hinein, sonst in Armrichtung
	if _greift_um and _zug[i] >= 1.0 and not _haelt(i):
		richt = richt.lerp(-normale if modus == "klettern" else Vector3.DOWN, 0.75).normalized()
	elif _haelt(i):
		richt = richt.lerp((traegt.global_position + Vector3.UP * (Mensch.MITTE if traegt is Mensch else 0.0) - b).normalized(), 0.8).normalized()
	var x2 := hilf.cross(richt)
	if x2.length_squared() < 0.001:
		x2 = Vector3.RIGHT.cross(richt)
	x2 = x2.normalized()
	var hand := Basis(x2, richt.cross(x2), richt).scaled(Vector3.ONE * (0.4 + 0.75 * u))
	_hand.set_instance_transform(i, Transform3D(hand, b - richt * 0.12 * u))
	for f in 3:
		var dreh := Basis(Vector3.BACK, TAU * f / 3.0 + i)
		var neig := Basis(Vector3.RIGHT, -lerpf(0.6, -0.12, _griff[i]))
		_finger.set_instance_transform(i * 3 + f, Transform3D(hand * dreh * neig, b - richt * 0.12 * u))


## Fuer Pruefungen
func spitze(i: int) -> Vector3:
	return _spitzen[i]


func wurzel() -> Vector3:
	return _wurzel * MITTE
