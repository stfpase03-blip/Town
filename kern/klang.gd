extends Node
## Alle Toene. Jede Sache klingt anders, Neues braucht immer einen eigenen Ton (Quellen: ton/QUELLEN.md):
## sprung/landung = meine Schuhe, wusch = Ausholen, hieb = Faust, pranke = Greifarm trifft, koerper = jemand faellt,
## blech_mittel = Muelleimer, plastik = Tonne, blech_schwer = Container, holz_krach = Kiste, beule/crash = Auto,
## scherben = Gartenzwerg, ball = Fussball, federn = Trampolin, platsch = Fluss, Meer, Schwimmbecken.
## boden_krach = Boden bricht auf (tief, Brocken), wand_krach = Hauswand (kurz, Mauer broeckelt).
## glas_sprung = Scheibe bekommt Risse, glas_bruch = Loch im Fenster, glas_mittel = Autoscheibe.
## Armenviertel: feuer = Tonne (kern/feuer.gd, laeuft im Kreis), bellen = Hund weit weg, schluck/ruelps = Trinker, feuerzeug = Raucher.
## Bunker: schloss = Schluessel, tor_auf/tor_zu = Garagentor, aufzug = Fahrt (kern/bunker.gd, laeuft im Kreis), aufzug_halt = kommt an,
## bunker = Lueftung unten (laeuft im Kreis).
## Reichenviertel (kern/pools.gd): brunnen = Springbrunnen, musik = Poolparty (beide im Kreis), vogel = in den Gaerten; motor_sport = Sportwagen.
## Am Meer (auch kern/pools.gd): brandung = Wellen am Strand, riesenrad = Drehorgel (beide im Kreis), moewe = ab und zu.
## Insel: brandung_sanft = Sand im Norden, brandung_rau = Beton im Sueden, steg = Plaetschern an den Stegen (pools.gd, im Kreis);
## schiffshorn = Schiff weit draussen, boje = Glockenboje (kern/seefahrt.gd, ab und zu).
## Kaskade (pools.gd, im Kreis): wassertreppe, casino = Chips und Karten am Eingang, klavier = Bar auf der Dachterrasse.
## Koloss (auch kern/pools.gd, alle im Kreis): beat = Musik aus Fenstern, heizwerk = Brummen, bruzzeln = Dönerbude, tropfen = Durchgaenge.
## Verletzungen: knochen = Bruch, abriss = Koerperteil ab, platzen = Koerper zerplatzt, fetzen = Stuecke klatschen auf.
## Autos: zuendet = faengt Feuer, autobrand = brennt (im Kreis), explosion = fliegt in die Luft (kern/explosion.gd).
## Haeuser (kern/haeuser.gd): haustuer_auf/_zu = schwere Blechtuer, tuer_auf/_zu = Wohnung, tuer_tritt = eingetreten;
## im Kreis: hausflur = Summen im Treppenhaus, luefter = Pflanzenzimmer, fernseher = laeuft in der Wohnung.
## Laeden: ladenglocke = Tuer geht auf; kuehlschrank, automaten = Spielhalle (im Kreis).
## Villen: villentuer_auf/_zu = schwere Holztuer, schiebetuer_auf/_zu = Glastuer rollt, kamin = Feuer im Kamin (im Kreis).
## Laeden der Hochhaeuser: ladentuer_auf/_zu (Glastuer mit weicher Glocke), im Kreis: kaffee, foehn, uhr, ofen.
## Schlaeger (kern/banden.gd): faust_ich, keule, rohr, messer = trifft mich, flasche = zerspringt; umgehauen = ich falle um, herz = fast kein Leben (im Kreis, kern/leben.gd).
## Gang Weiss: stock, saebel, klinge (Klingenarm), metalltritt (Sprungbeine) = trifft mich, federbein = spannt zum Sprung, wurfmesser = steckt.
## Gang Gruen: beil, hammer, ring = trifft mich, stein = Pflasterstein schlaegt auf, packen = einer haelt mich fest, kette_los, kette_zieh, kettengriff = Kettenhand, metallfaust = Schlag des Halben, abprall = meine Faust an seiner Metallseite.
## Anfuehrer: spinne = Metallbein setzt auf, stachel = sticht mich, metallarm = trifft mich, metall_block = Faust auf Metall, metall_ab = Metall reisst ab.
## Kampf: block = Gegner faengt den Schlag ab, tritt = mein Fuss im Bauch, stampf = auf einen Liegenden, schmettern = Koerper in den Boden.
## Metallanzug (kern/geraet.gd): anzug_an/_aus = faltet sich aus dem Geraet, einrasten = Werkbank, panzer = Treffer auf dem Anzug,
## eisensprung, eisenlandung, eisenschritt. So kaempft er: griff = packt zu, schleuder = wirft ihn, ramme = rennt ihn um,
## einschlag = landet zwischen ihnen.
## Riesenanzug (figuren/riesenkampf.gd): riese_an/_aus, riesenschritt, riesenhieb = die Faust (oder das Auto) zieht durch die Luft,
## riesenfaust = trifft, auto_hoch = hebt ein Auto, platte_ab = eine Platte faellt ab, riese_kaputt = er faellt auseinander, rollen = Raeder (im Kreis).
## Stimmen: stimme_<Sprecher>_<schrei/au>, jeder Mensch behaelt Sprecher und Tonhoehe.

const FERTIG := "res://gebacken/toene.bin"      # alle kurzen Toene ausgepackt (tools/toene.gd)
const SCHRITT := 1.45            # Meter je Schritt
const KURZ := {"arm": 2, "greif": 2, "aufsetzen": 2, "blech_mittel": 3, "blech_schwer": 3, "holz_krach": 3, "plastik": 3, "platsch": 2, "hieb": 4,
	"sprung": 3, "landung": 3, "wusch": 3, "pranke": 3, "koerper": 3, "beule": 3, "crash": 3, "glas_mittel": 3, "glas_sprung": 3, "glas_bruch": 3, "hupe": 1,
	"scherben": 3, "boden_krach": 3, "wand_krach": 3, "ball": 3, "federn": 2,
	"bellen": 3, "ruelps": 3, "schluck": 2, "feuerzeug": 2,
	"schloss": 2, "tor_auf": 1, "tor_zu": 1, "aufzug_halt": 1, "vogel": 3, "moewe": 3, "schiffshorn": 2, "boje": 2,
	"knochen": 3, "platzen": 3, "fetzen": 3, "abriss": 2, "zuendet": 1, "explosion": 3,
	"haustuer_auf": 1, "haustuer_zu": 1, "tuer_auf": 2, "tuer_zu": 2, "tuer_tritt": 2, "ladenglocke": 1,
	"schiebetuer_auf": 1, "schiebetuer_zu": 1, "villentuer_auf": 1, "villentuer_zu": 1, "ladentuer_auf": 1, "ladentuer_zu": 1,
	"block": 2, "tritt": 2, "stampf": 2, "schmettern": 2, "spinne": 3, "stachel": 2, "metallarm": 2, "metall_block": 2, "metall_ab": 2, "stock": 2, "saebel": 2, "klinge": 2, "metalltritt": 2, "federbein": 2, "wurfmesser": 2, "beil": 2, "hammer": 2, "ring": 2, "stein": 2, "packen": 2, "kette_los": 2, "kette_zieh": 2, "kettengriff": 2, "metallfaust": 2, "abprall": 2, "anzug_an": 1, "anzug_aus": 1, "einrasten": 1, "panzer": 2, "griff": 2, "schleuder": 2, "ramme": 3, "einschlag": 2, "eisensprung": 2, "eisenlandung": 2, "eisenschritt": 3, "riesenschritt": 3, "riesenhieb": 2, "riesenfaust": 3, "auto_hoch": 2, "platte_ab": 3, "riese_an": 1, "riese_aus": 1, "riese_kaputt": 1, "faust_ich": 3, "keule": 2, "rohr": 2, "messer": 2, "flasche": 2, "umgehauen": 1}

# Sprecher -> [Schreie, kurze Laute]
const SPRECHER := {
	"m1": [3, 3], "m2": [3, 3], "m3": [3, 3], "m4": [3, 2], "m5": [2, 3], "m6": [3, 2], "m7": [1, 3], "m8": [2, 3],
	"f1": [2, 3], "f2": [3, 2], "f3": [2, 2], "f4": [2, 2], "f5": [2, 2], "f6": [3, 3], "f7": [1, 2], "f8": [1, 2], "f9": [1, 2],
}

var welt: Node3D
var um: AudioStreamPlayer        # Rauschen der Stadt
var _schritte: Array = []
var _fuss: AudioStreamPlayer
var _weg := 0.0
var _fertige := {}
var _kurz := {}                  # Name -> Aufnahmen
var _spieler: Array = []
var _naechster := 0
var _zuletzt := {}               # Name -> wann zuletzt gespielt (Physikschritt)
static var _reihe := {}           # "m"/"f" -> noch nicht vergebene Sprecher
var _stimmen := {}               # "m1_schrei" -> Aufnahmen
var _rufer: Array = []            # eigene Abspieler: Stimmen verdraengen keine Schlaege


func _ready() -> void:
	# viele Toene zugleich duerfen nicht uebersteuern (sonst klingen gerade die Stimmen verzerrt)
	if AudioServer.get_bus_effect_count(0) == 0:
		var grenze := AudioEffectHardLimiter.new()
		grenze.ceiling_db = -1.0
		grenze.release = 0.15
		AudioServer.add_bus_effect(0, grenze)
	var stadt: AudioStreamOggVorbis = load("res://ton/um_stadt.ogg")
	stadt.loop = true
	um = AudioStreamPlayer.new()
	um.stream = stadt
	um.volume_db = -10.0
	um.autoplay = true
	add_child(um)
	_lies_fertige()
	for i in 6:
		_schritte.append(_hole("schritt_stein_%d" % (i + 1)))
	_fuss = AudioStreamPlayer.new()
	_fuss.volume_db = -8.0
	add_child(_fuss)
	for name in KURZ:
		_kurz[name] = []
		for i in int(KURZ[name]):
			_kurz[name].append(_hole("%s_%d" % [name, i + 1]))
	for s: String in SPRECHER:
		for k in 2:
			var art: String = ["schrei", "au"][k]
			_stimmen[s + "_" + art] = []
			for i in int(SPRECHER[s][k]):
				_stimmen[s + "_" + art].append(_hole("stimme_%s_%s_%d" % [s, art, i + 1]))
	for i in 10:
		var a := AudioStreamPlayer.new()
		add_child(a)
		_spieler.append(a)
	for i in 5:
		var a := AudioStreamPlayer.new()
		add_child(a)
		_rufer.append(a)


## Namen aller Dateien, die oft und kurz gespielt werden (fuer tools/toene.gd)
static func namen() -> Array:
	var aus := []
	for i in 6:
		aus.append("schritt_stein_%d" % (i + 1))
	for name in KURZ:
		for i in int(KURZ[name]):
			aus.append("%s_%d" % [name, i + 1])
	for s: String in SPRECHER:
		for k in 2:
			for i in int(SPRECHER[s][k]):
				aus.append("stimme_%s_%s_%d" % [s, ["schrei", "au"][k], i + 1])
	return aus


func _lies_fertige() -> void:
	var f := FileAccess.open(FERTIG, FileAccess.READ)
	if f:
		_fertige = f.get_var()


## Ausgepackt, sonst (neuer Ton, tools/toene.gd noch nicht gelaufen) das .ogg
func _hole(name: String) -> AudioStream:
	if not _fertige.has(name):
		push_warning("Ton nicht ausgepackt, tools/toene.gd laufen lassen: " + name)
		return load("res://ton/%s.ogg" % name)
	var e: Array = _fertige[name]
	var w := AudioStreamWAV.new()
	w.format = e[0]
	w.mix_rate = e[1]
	w.data = e[2]
	w.resource_name = name          # fuer die Pruefung (tools/ton.gd)
	_fertige.erase(name)
	return w


## Stimme fuer einen Menschen: Sprecher und Tonhoehe bleiben sein ganzes Leben gleich.
## Reihum, damit in der Naehe selten zwei dieselbe Stimme haben. Hoehe nur wenig aendern: sonst klingt es verzogen.
static func neue_stimme(frau: bool) -> Dictionary:
	var k := "f" if frau else "m"
	if _reihe.get(k, []).is_empty():
		_reihe[k] = SPRECHER.keys().filter(func(s): return s[0] == k)
		_reihe[k].shuffle()
	return {"wer": _reihe[k].pop_back(), "hoehe": randf_range(0.95, 1.05)}


## art "schrei" oder "au". Hoechstens fuenf Stimmen zugleich; zurueck: Dauer in s (0 = keine frei).
func rufe(stimme: Dictionary, art: String, ort: Vector3, laut: float) -> float:
	if welt.bunker.innen and ort.y > -2.0:
		return 0.0
	laut -= ort.distance_to(welt.spieler.global_position) * 0.35
	if laut < -34.0:
		return 0.0
	for a: AudioStreamPlayer in _rufer:
		if not a.playing:
			a.stream = _stimmen[stimme.wer + "_" + art].pick_random()
			a.volume_db = laut + 5.0
			a.pitch_scale = stimme.hoehe * randf_range(0.985, 1.015)
			a.play()
			return a.stream.get_length() / a.pitch_scale
	return 0.0


## Kurzes Geraeusch (eine der Aufnahmen), hoehe 1.0 = wie aufgenommen.
func kurz(name: String, laut := -10.0, hoehe := 1.0) -> void:
	if laut < -40.0:
		return
	# dasselbe Geraeusch zehnmal im selben Augenblick hoert man nicht, es kostet aber viel
	var jetzt := Engine.get_physics_frames()
	if jetzt - int(_zuletzt.get(name, -1000)) < 3:
		return
	_zuletzt[name] = jetzt
	var a: AudioStreamPlayer = _spieler[_naechster]
	_naechster = (_naechster + 1) % _spieler.size()
	a.stream = _kurz[name].pick_random()
	a.volume_db = laut
	a.pitch_scale = maxf(0.05, hoehe)
	a.play()


func schritt(delta: float, tempo: float, am_boden: bool) -> void:
	if not am_boden or tempo < 0.5:
		_weg = SCHRITT * 0.6    # der erste Schritt kommt bald
		return
	_weg += tempo * delta
	var riese: bool = welt.geraet.riesig()
	if riese and welt.geraet.rollt():
		return
	var weit := SCHRITT * maxf(1.0, tempo / 8.0) * (1.6 if riese else 1.0)      # im Anzug rennend werden die Schritte weiter
	if _weg >= weit:
		_weg -= weit
		if riese:
			kurz("riesenschritt", -9.0 if tempo < 3.0 else -5.0, randf_range(0.94, 1.06))
			welt.kamera.stoss(0.012)
			return
		_fuss.stream = _schritte[randi() % _schritte.size()]
		_fuss.pitch_scale = randf_range(0.92, 1.08)
		_fuss.play()
		if welt.geraet.traegt():
			kurz("eisenschritt", -15.0 if tempo < 3.0 else -12.0, randf_range(0.94, 1.06))
