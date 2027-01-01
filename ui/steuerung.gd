extends Control

const Kreise := preload("res://ui/kreise.gd")
## Touch-Steuerung: links ein Stick (laufen), rechts wischen zum Umsehen.
## Knoepfe: Sprung, Arme (aus- und einfahren), Greifen/Werfen, Ziehen.
## (Am Rechner zum Testen: WASD, Leertaste, Umschalt, Q = Arme, E = Greifen, F = Ziehen, R = Schlagen.)

const TOT := 0.12
const RUCK := 20.0                 # so weit muss der Finger auf "Schlagen" ruecken, dann zaehlt es wie ein Tipp

var stick := Vector2.ZERO
var wischen := Vector2.ZERO
var gehalten := {}                 # Name -> bool
var gedrueckt := {}                # Name -> true, einmal je Druck (kern/spiel.gd leert es)
var groesse := 1.0
var finger_t := -9999              # wann zuletzt ein Finger kam oder ging (ms)
var finger_us := 0                 # ... und der erste Finger seit dem letzten Bild (kern/zeiten.gd)
var _arme := false
var _geraet := "Arme"
var _geraet_an := false
var _greif := ""                    # Text auf dem Greifknopf, leer = kein Knopf
var _zieh := false
var _schlag := "Schlagen"           # Kontern, Zutreten, Rammen: je nachdem, was gerade geht
var extra: Array = []               # Knoepfe, die es nur hier gibt: [Name, Text] (kern/bunker.gd)
var _bild := "Normal"
var _bild_geht := true               # im Kampf und im Bunker nicht da (kern/schaerfe.gd)
var probe_an := false               # Belastungsprobe laeuft (kern/probe.gd)

var _stick_finger := -1
var _stick_mitte := Vector2.ZERO
var _blick_finger := -1
var _knopf_finger := {}
var _ruck := {}                     # Finger auf "Schlagen" -> ab hier wird gemessen
var _rand := Vector2.ZERO
var _schrift: Font


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_schrift = ThemeDB.fallback_font
	resized.connect(_ordne)
	_ordne()


func _ordne() -> void:
	# Abstand zur Notch und zum Strich unten
	var sicher := DisplayServer.get_display_safe_area()
	var fenster := DisplayServer.window_get_size()
	_rand = Vector2(24, 12)
	if fenster.x > 0 and sicher.size.x > 0:
		var f := size.x / fenster.x
		_rand.x = maxf(24.0, maxf(sicher.position.x, fenster.x - sicher.end.x) * f)
		_rand.y = maxf(12.0, (fenster.y - sicher.end.y) * f)


func leeren() -> void:
	stick = Vector2.ZERO
	wischen = Vector2.ZERO
	gehalten = {}
	gedrueckt = {}
	_stick_finger = -1
	_blick_finger = -1
	_knopf_finger = {}
	_ruck = {}
	queue_redraw()


func _loslassen(finger: int) -> void:
	if _knopf_finger.has(finger):
		gehalten.erase(_knopf_finger[finger])
		_knopf_finger.erase(finger)
		_ruck.erase(finger)
	if finger == _stick_finger:
		_stick_finger = -1
		stick = Vector2.ZERO
	if finger == _blick_finger:
		_blick_finger = -1


func _notification(was: int) -> void:
	# App im Hintergrund: kein Finger bleibt haengen
	if was == NOTIFICATION_APPLICATION_PAUSED or was == NOTIFICATION_APPLICATION_FOCUS_OUT:
		leeren()


## Abstand von der unteren rechten Ecke (oder links gespiegelt), mit eingestellter Groesse.
func _ecke(x: float, y: float) -> Vector2:
	var p := Vector2(size.x - _rand.x + x * groesse, size.y - _rand.y + y * groesse)
	return p


func _liste() -> Array:
	var aus: Array = []
	aus.append({"name": "sprung", "text": "Sprung", "ort": _ecke(-90, -90), "r": 54.0 * groesse})
	aus.append({"name": "arme", "text": _geraet, "ort": _ecke(-78, -212), "r": 44.0 * groesse, "an": _geraet_an})
	aus.append({"name": "schlagen", "text": _schlag, "ort": _ecke(-300, -108), "r": (52.0 if _schlag == "Kontern" else 44.0) * groesse, "an": _schlag == "Kontern"})
	aus.append({"name": "probe", "text": "Stopp" if probe_an else "Probe", "ort": Vector2(_rand.x + 48.0, 62.0), "r": 34.0, "an": probe_an})
	if _bild_geht:
		aus.append({"name": "bild", "text": "Bild " + _bild, "ort": Vector2(_rand.x + 128.0, 62.0), "r": 34.0})
	for i in extra.size():
		aus.append({"name": extra[i][0], "text": extra[i][1], "ort": _ecke(-300 - 108 * i, -218 + 40 * i), "r": 44.0 * groesse})
	if _arme:
		aus.append({"name": "ziehen", "text": "Ziehen", "ort": _ecke(-188, -168), "r": 46.0 * groesse, "matt": not _zieh})
		if _greif != "":
			aus.append({"name": "greifen", "text": _greif, "ort": _ecke(-212, -58), "r": 46.0 * groesse})
	return aus


func zeige_extra(neu: Array) -> void:
	if neu != extra:
		extra = neu
		queue_redraw()


## Der Knopf fuer das Geraet am Ruecken: "Arme" oder "Anzug" (kern/geraet.gd)
func zeige_geraet(text: String, an: bool) -> void:
	if text != _geraet or an != _geraet_an:
		_geraet = text
		_geraet_an = an
		queue_redraw()


func zeige_bild(text: String) -> void:
	_bild = text
	queue_redraw()


func bild_geht(ja: bool) -> void:
	if ja != _bild_geht:
		_bild_geht = ja
		queue_redraw()


func zeige_schlag(text: String) -> void:
	if text != _schlag:
		_schlag = text
		queue_redraw()


## Welche Knoepfe gerade etwas tun koennen.
func zeige(arme: bool, greif: String, zieh: bool) -> void:
	if arme != _arme or greif != _greif or zieh != _zieh:
		_arme = arme
		_greif = greif
		_zieh = zieh
		queue_redraw()


func _input(ev: InputEvent) -> void:
	if not visible:
		return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		match ev.physical_keycode:
			KEY_Q: gedrueckt["arme"] = true
			KEY_E: gedrueckt["greifen"] = true
			KEY_F: gedrueckt["ziehen"] = true
			KEY_R: gedrueckt["schlagen"] = true
	if ev is InputEventScreenTouch:
		finger_t = Time.get_ticks_msec()
		if finger_us == 0:
			finger_us = Time.get_ticks_usec()
		var p: Vector2 = ev.position
		if ev.pressed:
			# Das Loslassen kann verloren gehen (z. B. auf der Xogot-Leiste):
			# ein neuer Finger raeumt deshalb immer auf und uebernimmt.
			_loslassen(ev.index)
			for k in _liste():
				if p.distance_to(k.ort) < k.r * 1.15:
					_knopf_finger[ev.index] = k.name
					gehalten[k.name] = true
					gedrueckt[k.name] = true
					if k.name == "schlagen":
						_ruck[ev.index] = p
					queue_redraw()
					return
			if p.x < size.x * 0.42 and p.y > size.y * 0.28:
				_stick_finger = ev.index
				_stick_mitte = p
				stick = Vector2.ZERO
			else:
				_blick_finger = ev.index
		else:
			_loslassen(ev.index)
		queue_redraw()
	elif ev is InputEventScreenDrag:
		if ev.index == _stick_finger:
			var d: Vector2 = (ev.position - _stick_mitte) / 85.0
			if d.length() > 1.0:
				_stick_mitte = ev.position - d.normalized() * 85.0
				d = d.normalized()
			stick = d
			queue_redraw()
		elif ev.index == _blick_finger:
			wischen += ev.relative
		elif _ruck.has(ev.index):
			# Finger liegen lassen und wischen = neuer Schlag. Das iPhone verschluckt Bilder nur beim Aufsetzen und
			# Loslassen eines Fingers, nicht beim Wischen.
			if ev.position.distance_to(_ruck[ev.index]) > RUCK:
				_ruck[ev.index] = ev.position
				gedrueckt["schlagen"] = true


## Stick oder Tasten, als (rechts, vor). Laenge 0..1, stufenlos ab der toten Zone.
func richtung() -> Vector2:
	var t := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W):
		t.y += 1
	if Input.is_physical_key_pressed(KEY_S):
		t.y -= 1
	if Input.is_physical_key_pressed(KEY_D):
		t.x += 1
	if Input.is_physical_key_pressed(KEY_A):
		t.x -= 1
	if t != Vector2.ZERO:
		return t.normalized() * (1.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 0.75)
	var s := Vector2(stick.x, -stick.y)
	var l := s.length()
	if l <= TOT:
		return Vector2.ZERO
	return s / l * clampf((l - TOT) / (0.96 - TOT), 0.0, 1.0)


func _kreis(p: Vector2, r: float, an: bool) -> void:
	Kreise.scheibe(self, p, r, Color(0.06, 0.05, 0.1, 0.55 if an else 0.32))
	Kreise.ring(self, p, r, Color(1.0, 0.86, 0.6, 0.95 if an else 0.55))


func _schreib(p: Vector2, text: String, gr: int, weit := 0.0) -> void:
	# passt der Text nicht in den Knopf: zwei Zeilen und kleiner
	var zeilen: PackedStringArray = [text]
	if weit > 0.0 and _schrift.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x > weit:
		if text.contains(" "):
			zeilen = text.split(" ", false, 1)
		while gr > 11:
			var breit := 0.0
			for z in zeilen:
				breit = maxf(breit, _schrift.get_string_size(z, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x)
			if breit <= weit:
				break
			gr -= 1
	for i in zeilen.size():
		var b := _schrift.get_string_size(zeilen[i], HORIZONTAL_ALIGNMENT_LEFT, -1, gr)
		_texte.append([p + Vector2(-b.x / 2, gr * 0.35 + (i - (zeilen.size() - 1) * 0.5) * gr * 1.15), zeilen[i], gr, 0.45 if _blass else 1.0])


func _schreibe_alles() -> void:
	for t in _texte:
		draw_string_outline(_schrift, t[0], t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, t[2], 5, Color(0.04, 0.03, 0.06, 0.8 * t[3]))
	for t in _texte:
		draw_string(_schrift, t[0], t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, t[2], Color(1, 0.97, 0.92, t[3]))
	_texte.clear()


var _texte: Array = []
var _blass := false


func _draw() -> void:
	if _stick_finger >= 0:
		_kreis(_stick_mitte, 85.0, false)
		Kreise.scheibe(self, _stick_mitte + stick * 85.0, 34.0, Color(1.0, 0.9, 0.7, 0.8))
	else:
		var p := Vector2(_rand.x + 120, size.y - _rand.y - 115)
		_kreis(p, 72.0, false)
		Kreise.scheibe(self, p, 26.0, Color(1, 1, 1, 0.3))
	for k in _liste():
		_kreis(k.ort, k.r, gehalten.has(k.name) or k.get("an", false))
		_blass = k.get("matt", false)
		var gr := 17 if (k.text as String).length() > 8 or k.r < 40.0 else 20
		_schreib(k.ort, k.text, gr, k.r * 1.75)
	_blass = false
	_schreibe_alles()
