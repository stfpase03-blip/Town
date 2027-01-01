extends Node3D
## Setzt alles zusammen: Himmel, Stadt, Figur, Kamera, Bedienung.

const Plan := preload("res://stadt/plan.gd")
const Netz := preload("res://bau/netz.gd")
const Material_ := preload("res://bau/material.gd")

const GANZ := 1.0002         # so wenig mehr als 1, dass die Bildgroesse gleich bleibt

var stadt: Node3D
var himmel: Node3D
var spieler: CharacterBody3D
var klang: Node
var arme: Node3D
var kamera: Camera3D
var steuerung: Control
var wasser: Node3D
var garten: Node
var pools: Node3D              # Schwimmbecken, Brunnen, Musik im Reichenviertel
var feuer: Node3D
var riesenrad: Node3D
var seefahrt: Node3D
var anzeige: Label
var probe: Node3D
var menschen: Node3D
var verkehr: Node3D
var banden: Node3D             # Schlaeger (kern/banden.gd)
var kampf: Node                 # Zeitlupe (kern/kampf.gd)
var leben: Control              # mein Leben (kern/leben.gd)
var wracks: Node3D
var regler: Node
var schaerfe: Node              # Knopf "Bild" (kern/schaerfe.gd)
var blut: Node3D
var schaden: Node3D
var fetzen: Node3D             # zerplatzte Koerper
var explosion: Node3D          # brennende Autos
var durchblick: Node
var haeuser: Node3D              # begehbare Haeuser (kern/haeuser.gd)
var geraet: Node                # was im Geraet am Ruecken steckt (kern/geraet.gd)
var werkbank: Control
var bunker: Node3D
var _letztes := -1
var _rest := 0.0
var _haus_rest := 0.0
var _gerade := false
const FOLGE := 2               # so viele Schlaege kommen nach einem Tipp von allein
var _folge := 0
var _wunsch := 0.0             # Katana: gewuenschter Hieb, so lange gilt der Tipp noch
var _halte := 0.0              # so lange ist "Schlagen" schon gedrueckt
var rand: Node3D               # Wiese, Huegel und Haeuser ausserhalb der Stadt (im Bunker unsichtbar)


func _ready() -> void:
	# Takt gibt der Bildschirm vor (iPhone 16: 60). Eine eigene Grenze daneben
	# laesst einzelne Bilder doppelt stehen.
	Engine.max_fps = 0
	# Jeder Finger wuerde sonst zusaetzlich als Maus durch die Oberflaeche und als Strahl durch die Stadt geschickt
	Input.emulate_mouse_from_touch = false
	get_viewport().physics_object_picking = false
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Material_.laden()
	himmel = preload("res://kern/himmel.gd").new()
	add_child(himmel)
	bunker = preload("res://kern/bunker.gd").new()
	bunker.welt = self
	add_child(bunker)

	stadt = preload("res://stadt/stadt.gd").new()
	add_child(stadt)
	_rand()

	spieler = preload("res://spieler/spieler.gd").new()
	spieler.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	# Start: auf dem Gehweg an der mittleren Kreuzung, Blick die Strasse hinunter
	var h := Plan.BLOCK * 0.5
	spieler.position = Vector3(-h - 2.2, Plan.KANTE, h - 3.0)
	spieler.blick = PI
	add_child(spieler)
	# im Spiel laedt das Ladebild die ganze Stadt; Werkzeuge (tools/) wollen sofort anfangen
	var ladebild := get_tree().current_scene == self or OS.get_environment("LADEBILD") != ""
	if ladebild:
		spieler.position = Plan.BUNKER + preload("res://kern/bunker.gd").VOR_GARAGE      # immer vor meiner Garage (Werkzeuge: an der Kreuzung)
		spieler.blick = 0.0
	else:
		stadt.sofort(spieler.position)
	spieler.figur.rotation.y = spieler.blick

	arme = preload("res://figuren/greifarme.gd").new()
	arme.welt = self
	add_child(arme)
	spieler.arme = arme

	kamera = preload("res://spieler/kamera.gd").new()
	add_child(kamera)
	kamera.gier = spieler.blick

	var ebene := CanvasLayer.new()
	add_child(ebene)
	leben = preload("res://kern/leben.gd").new()
	leben.welt = self
	ebene.add_child(leben)
	kampf = preload("res://kern/kampf.gd").new()
	kampf.welt = self
	ebene.add_child(kampf)
	steuerung = preload("res://ui/steuerung.gd").new()
	ebene.add_child(steuerung)
	anzeige = preload("res://ui/anzeige.gd").new()
	ebene.add_child(anzeige)
	anzeige.zeiten.steuerung = steuerung
	klang = preload("res://kern/klang.gd").new()
	klang.welt = self
	add_child(klang)

	geraet = preload("res://kern/geraet.gd").new()
	geraet.welt = self
	add_child(geraet)
	if ladebild:
		geraet.erinnere()
	werkbank = preload("res://ui/werkbank.gd").new()
	werkbank.welt = self
	ebene.add_child(werkbank)

	haeuser = preload("res://kern/haeuser.gd").new()
	haeuser.welt = self
	add_child(haeuser)
	menschen = preload("res://figuren/menschen.gd").new()
	menschen.welt = self
	banden = preload("res://kern/banden.gd").new()
	banden.welt = self
	add_child(menschen)
	add_child(banden)
	verkehr = preload("res://kern/verkehr.gd").new()
	verkehr.welt = self
	add_child(verkehr)
	wracks = preload("res://kern/wracks.gd").new()
	wracks.welt = self
	add_child(wracks)

	blut = preload("res://kern/blut.gd").new()
	blut.welt = self
	add_child(blut)

	schaden = preload("res://kern/schaden.gd").new()
	schaden.welt = self
	add_child(schaden)

	fetzen = preload("res://kern/fetzen.gd").new()
	fetzen.welt = self
	add_child(fetzen)
	explosion = preload("res://kern/explosion.gd").new()
	explosion.welt = self
	add_child(explosion)

	durchblick = preload("res://kern/durchblick.gd").new()
	durchblick.welt = self
	add_child(durchblick)

	probe = preload("res://kern/probe.gd").new()
	probe.welt = self
	add_child(probe)

	regler = preload("res://kern/regler.gd").new()
	regler.welt = self
	add_child(regler)
	anzeige.regler = regler

	schaerfe = preload("res://kern/schaerfe.gd").new()
	schaerfe.welt = self
	add_child(schaerfe)
	get_viewport().size_changed.connect(_fenster)
	_fenster()
	if ladebild:
		schaerfe.erinnere()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_kamera(0.016)
	if ladebild:
		var l := preload("res://ui/laden.gd").new()
		l.welt = self
		l.fertig.connect(_los)
		add_child(l)


## Das Ladebild ist weg: ab jetzt zaehlen Bilder und Haenger.
func _los() -> void:
	schaerfe.geladen()
	steuerung.leeren()
	anzeige.messung = preload("res://kern/messung.gd").new()
	anzeige.vorher = preload("res://kern/vorwaermen.gd").zahl()
	regler.anfang()


func _rand() -> void:
	var n := Netz.new()
	n.klein = Netz.new()
	preload("res://stadt/rand.gd").baue(n)
	rand = Node3D.new()
	add_child(rand)
	for mm in preload("res://stadt/baum.gd").kronen(n.baeume):
		mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rand.add_child(mm)
	var mi := MeshInstance3D.new()
	mi.mesh = n.netz(Material_.welt)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rand.add_child(mi)
	rand.add_child(preload("res://kern/wandbild.gd").new())
	var fest := StaticBody3D.new()
	fest.collision_layer = 64
	fest.collision_mask = 0
	for k in n.kisten:
		var form := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = k[1]
		form.shape = b
		form.position = k[0]
		fest.add_child(form)
	add_child(fest)
	# der Boden selbst: grosse Platten (oben y = 0), in Fluss und Meer tiefer
	fest = StaticBody3D.new()
	fest.collision_mask = 0
	# (im Land bleibt der Schacht zum Bunker frei)
	var platten := [[Plan.fluss_x() + Plan.MAUER_W, Plan.fluss_x() + Plan.WASSER_O, -4000.0, 4000.0, Plan.GRUND], [Plan.meer_x(), 4500.0, -4000.0, 4000.0, Plan.GRUND],
		[-4500.0, Plan.KUESTE_X, -4000.0, 4000.0, Plan.GRUND], [Plan.KUESTE_X, Plan.meer_x(), -4000.0, -Plan.KUESTE_Z, Plan.GRUND], [Plan.KUESTE_X, Plan.meer_x(), Plan.KUESTE_Z, 4000.0, Plan.GRUND]]
	for t in Plan.land(Plan.KUESTE_X, 4500.0):
		for s in Plan.ohne_schacht(t[0], t[1], -Plan.KUESTE_Z, Plan.KUESTE_Z):
			platten.append(s + [0.0])
	for t in platten:
		var form := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(t[1] - t[0], 10.0, t[3] - t[2])
		form.shape = b
		form.position = Vector3((t[0] + t[1]) * 0.5, t[4] - 5.0, (t[2] + t[3]) * 0.5)
		fest.add_child(form)
	add_child(fest)
	wasser = preload("res://stadt/wasser.gd").new()
	wasser.welt = self
	add_child(wasser)
	garten = preload("res://kern/garten.gd").new()
	garten.welt = self
	add_child(garten)
	pools = preload("res://kern/pools.gd").new()
	pools.welt = self
	add_child(pools)
	riesenrad = preload("res://kern/riesenrad.gd").new()
	riesenrad.welt = self
	add_child(riesenrad)
	seefahrt = preload("res://kern/seefahrt.gd").new()
	seefahrt.welt = self
	add_child(seefahrt)
	feuer = preload("res://kern/feuer.gd").new()
	feuer.welt = self
	add_child(feuer)


func _fenster() -> void:
	var hoch := float(DisplayServer.window_get_size().y)
	get_viewport().mesh_lod_threshold = 1.5       # ab wann Fernes einfacher gezeichnet wird (netz.gd fern_waehlen)
	if himmel:
		himmel.sonne.directional_shadow_max_distance = 150.0 if regler.scharf < 2 else 95.0      # Grafikchip zu langsam: ferne Schatten weg
	# nie genau 1: da zeichnet Godot auf einem anderen Weg und muesste beim Sparen alles neu uebersetzen (Haenger)
	get_viewport().scaling_3d_scale = GANZ * clampf(minf(schaerfe.hoch(), hoch) * regler.SCHARF[regler.scharf] / maxf(hoch, 1.0), 0.4, 1.0)


func _physics_process(delta: float) -> void:
	var r: Vector2 = steuerung.richtung()
	var richtung: Vector3 = kamera.vorwaerts() * r.y + kamera.rechts() * r.x
	var sprung: bool = steuerung.gehalten.has("sprung") or Input.is_physical_key_pressed(KEY_SPACE)
	if leben.liegt():
		richtung = Vector3.ZERO
		_folge = 0
		r = Vector2.ZERO
		sprung = false
		steuerung.gedrueckt.clear()
	arme.zieht = richtung
	for name in steuerung.gedrueckt:
		match name:
			"arme": geraet.umschalten()
			"greifen": arme.greif_knopf()
			"ziehen": arme.zieh_los()
			"bild": schaerfe.weiter()
			"probe":
				probe.umschalten()
				steuerung.probe_an = probe.an
				menschen.ruhe(probe.an)
				banden.ruhe(probe.an)
				verkehr.ruhe(probe.an)
			"schlagen":
				arme.matt = false
				if geraet.traegt():
					_wunsch = 0.45        # ein Tipp = ein Hieb; zu frueh getippt, kommt er gleich danach
				else:
					arme.schlag()
					_folge = FOLGE
				_halte = 0.0
				haeuser.schlag()
			"tuer": haeuser.tuer_knopf()
			"tor": bunker.tor_knopf()
			"werkbank": werkbank.auf()
			"fahr": bunker.fahr_knopf()
	# Gedrueckt halten = weiterschlagen, und ein Tipp macht bei Gegnern und Autos gleich drei Schlaege: jedes Aufsetzen
	# und Loslassen eines Fingers kann das iPhone bis 0,1 s aufhalten (ausserhalb vom Spiel), darum wenig tippen muessen
	# Nur halten ist die faule Art: matte Schlaege, die sie meistens abwehren. Ein Tipp oder ein kurzes Wischen mit
	# liegendem Finger (steuerung.gd) gibt drei volle. Mit dem Katana zaehlt nur der Tipp, Halten tut nichts.
	_halte = _halte + delta if steuerung.gehalten.has("schlagen") and not leben.liegt() else 0.0
	_wunsch -= delta
	if geraet.traegt():
		_folge = 0
		if _wunsch > 0.0 and arme.kann_schlagen():
			_wunsch = 0.0
			arme.schlag()
	elif _halte > 1.0 and _folge == 0 and arme.kann_schlagen():
		arme.matt = true
		arme.schlag()
	elif _folge > 0 and arme.kann_schlagen():
		_folge -= 1
		if arme.noch_dran():
			arme.schlag()
		else:
			_folge = 0
	steuerung.gedrueckt.clear()
	bunker.schritt(delta)
	# Was nicht zu meiner eigenen Bewegung gehoert, laeuft nur einmal je Bild, auch wenn zwei Physikschritte noetig
	# sind: sonst kostet ein zaehes Bild doppelt und wird noch zaeher (so blieb es im Kampf bei 16 Bildern haengen)
	_rest += delta
	var erster := Engine.get_process_frames() != _letztes
	_letztes = Engine.get_process_frames()
	if erster:
		_haus_rest += _rest
		_gerade = not _gerade
		if _gerade or regler.stufe == 0:
			haeuser.schritt(_haus_rest)
			_haus_rest = 0.0
	if arme.steuert():
		arme.bewege(delta, r, sprung)
	else:
		spieler.schritt(delta, richtung, sprung)
		arme.pruefe_wand(richtung)
	if erster:
		menschen.um_mich(_rest)
		verkehr.um_mich()
		_rest = 0.0
	spieler.befreien()
	arme.takt(delta, r.length())
	if erster:
		steuerung.bild_geht(schaerfe.geht())
		steuerung.zeige_extra(bunker.knoepfe() + haeuser.knoepfe())
	steuerung.zeige_schlag(arme.schlag_text())
	steuerung.zeige(arme.draussen(), arme.knopf_text(), arme.kann_ziehen())
	steuerung.zeige_geraet(geraet.knopf(), geraet.draussen())
	klang.schritt(delta, Vector2(spieler.velocity.x, spieler.velocity.z).length(), spieler.am_boden and not arme.traegt_mich())


func _process(delta: float) -> void:
	kamera.drehe(steuerung.wischen)
	steuerung.wischen = Vector2.ZERO
	_kamera(delta)
	if not stadt._alles or Engine.get_process_frames() % 4 == 0:       # wenn alles da ist, schaltet sie nur noch Zellen an und aus
		stadt.schritt(spieler.position)
	# oben in der Mitte: nicht unter der Xogot-Leiste oder der Kamera-Insel
	anzeige.position = Vector2((steuerung.size.x - anzeige.size.x) * 0.5, 6.0)


func _kamera(delta: float) -> void:
	var wand: Variant = null
	var weit := 5.2
	if arme.modus == "klettern":
		wand = atan2(-arme.normale.x, -arme.normale.z)
		weit = 7.0
	elif arme.modus != "frei" or arme.traegt_mich() or not spieler.am_boden and (arme.draussen() or geraet.traegt()):
		weit = 7.0
	if haeuser.drin:
		weit = 3.1
	kamera.folge(delta, spieler.get_global_transform_interpolated().origin + Vector3(0, 1.55 + spieler.hoch * 0.7, 0),
		[spieler.get_rid()], spieler.velocity, weit, wand)
