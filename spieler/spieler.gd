extends CharacterBody3D
## Die eigene Figur: laufen, rennen, springen, von den Greifarmen getragen werden (figuren/greifarme.gd).

const STECKT := 0.034      # hoechstens zwei Bilder: laenger sieht es wie ein Haenger aus (seine Kritik)
const Ich := preload("res://figuren/ich.gd")
const Plan := preload("res://stadt/plan.gd")

var figur: Node3D
var blick := 0.0
var spitze := 0.0                 # hoechster Punkt seit dem Absprung (fuer den Schaden am Boden)
var am_boden := true
var tempo_jetzt := 0.0
var anlauf := 0.0           # Metallanzug: 0 = normales Rennen, 1 = volles Tempo (geraet.RENNT)
var _wende := 0.0           # Zeit seit Beginn einer scharfen Kehre, 0 = keine
var _wende_v := 0.0
var _los_v := 0.0           # Tempo beim Loslassen
var _neige := 0.0
var _form: CollisionShape3D
var arme: Node3D            # die Greifarme
var ueber := false          # Menschen im Weg: die Arme heben mich hoeher (figuren/menschen.gd)
var auf_mensch := false     # ich steige ueber einen Liegenden
var _schlag_t := 0.0
var _schlag_nr := 0
var _halt := 0.0            # der Schlag bleibt beim Treffen kurz stecken: das gibt Wucht
var _halt_v := 1.0
var blut := 0.0             # Blut an mir (0..1), trocknet langsam weg, im Wasser schnell
var _blut_da := -1.0
var gezogen := Vector3.ZERO     # an der Kette (figuren/schlaeger.gd): so schnell und dorthin
var zug_t := 0.0               # ... und so lange noch (wird dauernd erneuert)
var _ran := Vector3.ZERO    # Schritt nach vorn beim Zuschlagen
var getragen := 0.0         # > 0: die Arme tragen mich in diesem Tempo
var decke := INF            # Hoehe der Decke ueber mir (Bruecke), sonst INF
var hoch := 0.0             # so hoch heben sie mich
var tempo_vor := 0.0        # Tempo vor einem Aufprall
var _frei_ort := Vector3.INF   # hier war zuletzt sicher Platz
var _drin := 0                 # so viele Schritte stecke ich schon in etwas Festem
var _schmal := CapsuleShape3D.new()     # etwas schlanker als ich: fuer die Frage, ob hier Platz ist
var _raus := Vector3.INF       # dorthin gleite ich aus etwas Niedrigem heraus
var _klemmt := 0.0             # so lange (s) will ich weg und komme nicht vom Fleck
var liegt := false             # umgehauen (kern/leben.gd)
var _zuck := Vector2.ZERO     # ein Treffer laesst mich zucken
var _ist_gross := false     # im Riesenanzug
var _seite := 1.0           # an welcher Seite an Masten vorbei


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 8 | 16 | 64   # Ebenen siehe stadt/stadt.gd
	floor_max_angle = deg_to_rad(62)     # die Daecher der Altstadt haben bis 54 Grad
	floor_snap_length = 0.35
	_form = CollisionShape3D.new()
	_schmal.radius = 0.25
	_schmal.height = 1.4
	var c := CapsuleShape3D.new()
	c.radius = 0.32
	c.height = 1.88
	_form.shape = c
	_form.position.y = 0.95
	add_child(_form)
	figur = Ich.baue()
	add_child(figur)


## Im Riesenanzug (kern/geraet.gd) ist mein Koerper breiter und hoeher: er passt nicht durch jede Luecke.
const RIESE := Vector2(0.58, 2.6)            # Halbmesser, Hoehe

func werde_gross(ja: bool) -> void:
	_ist_gross = ja
	_form.shape.radius = RIESE.x if ja else 0.32
	_form.shape.height = RIESE.y if ja else 1.88
	_form.position.y = RIESE.y * 0.5 + 0.01 if ja else 0.95


## Passt er hierher? Sonst rueckt er auf die naechste freie Stelle (hoechstens 2 m, nie durch eine Wand).
func platz_fuer_riesen() -> bool:
	var raum := get_world_3d().direct_space_state
	var frage := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = RIESE.x
	c.height = RIESE.y
	frage.shape = c
	frage.collision_mask = 1 | 8 | 16
	frage.exclude = [get_rid()]
	for weit: float in [0.0, 0.4, 0.8, 1.2, 1.6, 2.0]:
		for i in (1 if weit == 0.0 else 12):
			var ort := position + Vector3(sin(TAU * i / 12.0), 0, cos(TAU * i / 12.0)) * weit
			var hoch := ort + Vector3.UP * 1.0
			if weit > 0.0:
				if not raum.intersect_ray(PhysicsRayQueryParameters3D.create(position + Vector3.UP, hoch, 1 | 8)).is_empty():
					continue
				var unten := raum.intersect_ray(PhysicsRayQueryParameters3D.create(hoch, hoch + Vector3.DOWN * 1.8, 1))
				if unten.is_empty():
					continue             # dort geht es hinunter
				ort.y = unten.position.y
			frage.transform = Transform3D(Basis(), ort + Vector3.UP * (RIESE.y * 0.5 + 0.14))
			if raum.intersect_shape(frage, 1).is_empty():
				if weit > 0.0:
					_ran = Vector3.ZERO
					position = ort + Vector3.UP * 0.03
				return true
	return false


## Sicherheitsnetz: steckt die Mitte der Figur kurz in einem Haus, geht es zurueck an die letzte freie Stelle.
func befreien() -> void:
	var raum := get_world_3d().direct_space_state
	var frage := PhysicsPointQueryParameters3D.new()
	frage.position = global_position + Vector3.UP * 0.9
	frage.collision_mask = 1
	if raum.intersect_point(frage, 1).is_empty():
		_drin = 0
		# nur merken, wenn der ganze Koerper Platz hat
		if _hat_platz(global_position):
			_frei_ort = global_position
		return
	_drin += 1
	if _drin < 9:
		return
	_drin = 0
	if _frei_ort.is_finite() and _frei_ort.distance_to(global_position) < 12.0 and _hat_platz(_frei_ort):
		global_position = _frei_ort
		arme.loslassen()
		return
	for ring in [0.6, 1.2, 2.0, 3.0, 4.5, 6.0, 8.0]:
		for i in 12:
			var w := TAU * i / 12.0
			var p := global_position + Vector3(sin(w), 0, cos(w)) * float(ring)
			if _hat_platz(p):
				global_position = p
				arme.loslassen()
				return


func _hat_platz(p: Vector3) -> bool:
	var frage := PhysicsShapeQueryParameters3D.new()
	frage.shape = _schmal
	frage.transform = Transform3D(Basis(), p + Vector3.UP * 0.92)
	frage.collision_mask = 1 | 8
	return get_world_3d().direct_space_state.intersect_shape(frage, 1).is_empty()


## richtung: gewuenschte Bewegung in Weltkoordinaten, Laenge 0..1 = wie weit der Stick ausgelenkt ist
func schritt(delta: float, richtung: Vector3, springen: bool) -> void:
	if _halt > 0.0:
		_halt -= delta
		if _halt <= 0.0 and figur.jetzt.begins_with("x/schlag"):
			figur.anim.speed_scale = _halt_v
	if blut > 0.0:
		blut = maxf(0.0, blut - delta * (0.25 if position.y < Plan.WASSER_Y - 0.2 and Plan.im_nassen(position.x, 0.0, position.z) else 0.004))
		if absf(blut - _blut_da) > 0.02 or blut == 0.0:
			_blut_da = blut
			figur.koerper.set_shader_parameter("blut", blut)
	var m := minf(richtung.length(), 1.0)
	# stufenlos: Gehen -> Joggen -> Sprinten bei vollem Ausschlag
	var tempo := 0.0
	if m > 0.0:
		tempo = lerpf(0.7, 1.6, m / 0.4) if m < 0.4 else (lerpf(1.6, 3.6, (m - 0.4) / 0.38) if m < 0.78 else lerpf(3.6, 6.6, clampf((m - 0.78) / 0.2, 0.0, 1.0)))
	if getragen > 0.0 and m > 0.0:
		tempo = getragen
	var anzug: bool = arme != null and arme.welt.geraet.traegt()
	var riese: bool = anzug and arme.welt.geraet.riesig()
	_nimm_anlauf(delta, anzug, m, richtung)
	if anlauf > 0.0 and m > 0.78:
		tempo = lerpf(tempo, arme.welt.geraet.rennt(), anlauf)
	if _schlag_t > 0.0 and getragen <= 0.0:
		tempo *= 0.25
	if position.y + hoch < Plan.WASSER_Y - 0.4 and Plan.im_nassen(position.x, 0.0, position.z):
		tempo *= 0.45       # durchs Wasser waten
	if arme != null and arme.welt.banden.gefesselt():
		tempo *= 0.12        # einer haelt mich fest (kern/banden.gd): zuschlagen hilft
		springen = false
		anlauf = 0.0
	# Das Tempo wirkt immer dorthin, wohin die Figur schaut - so gleitet sie nie seitwaerts.
	var v_alt := Vector2(velocity.x, velocity.z).length()
	var neu := v_alt
	var will := atan2(richtung.x, richtung.z) if m > 0.05 else blick
	var kehr := angle_difference(blick, will)
	var dreh_alt := blick
	var lenkt := m > 0.05
	if lenkt and _wende <= 0.0 and absf(kehr) > deg_to_rad(120.0) and v_alt > 1.0 and am_boden:
		_wende = 0.001
		_wende_v = v_alt
	if _wende > 0.0:
		# kurz abbremsen, Fuss aufsetzen, umdrehen, neu loslaufen (0,35 s)
		_wende += delta
		if _wende < 0.12:
			neu = move_toward(v_alt, 0.0, delta * _wende_v / 0.11)
		elif lenkt:
			blick = rotate_toward(blick, will, delta * PI / 0.1)
			neu = move_toward(v_alt, tempo, delta * 30.0) if absf(kehr) < 1.0 else 0.0
		if _wende >= 0.35 or (not lenkt and _wende >= 0.12):
			_wende = 0.0
		_los_v = 0.0
	else:
		if lenkt:
			blick = lerp_angle(blick, will, minf(1.0, delta * (18.0 if v_alt < 1.0 else 11.0 if not riese or v_alt < 9.0 else 6.5)))
		if m > 0.0 and tempo > 0.0:
			# aus dem Stand erst hindrehen, dann losgehen
			var soll := tempo if absf(kehr) < 1.4 or v_alt > 1.0 else 0.0
			var zu := (30.0 if getragen > 0.0 or anlauf > 0.0 else 11.0) if soll > v_alt else (26.0 if v_alt > 7.0 else 16.0)
			neu = move_toward(v_alt, soll, delta * (zu if am_boden else (9.0 if soll > v_alt else 2.0)))
			_los_v = 0.0
		else:
			# loslassen: in 0,15 bis 0,25 s stehen, je nach Tempo
			_los_v = maxf(_los_v, v_alt)
			var zug := _los_v / clampf(0.13 + _los_v * 0.017, 0.15, 0.36 if not riese else 0.60)
			neu = move_toward(v_alt, 0.0, delta * maxf(8.0, zug) * (1.0 if am_boden else 0.3))
			if neu <= 0.01:
				_los_v = 0.0
	# Hineinlehnen in Kurven, beim Anhalten leicht zurueck
	var rate := angle_difference(dreh_alt, blick) / maxf(delta, 0.001)
	_neige = lerpf(_neige, clampf(-rate * neu * 0.012, -0.14, 0.14) if _wende <= 0.0 else 0.0, minf(1.0, delta * 10.0))
	_zuck = _zuck.lerp(Vector2.ZERO, minf(1.0, delta * 9.0))
	figur.rotation.z = _neige + _zuck.y
	figur.rotation.x = lerpf(figur.rotation.x, 0.2 * minf(1.0, neu / 14.0) if getragen > 0.0 and hoch > 0.3 else (0.10 if riese else 0.26) * anlauf if anlauf > 0.0 and am_boden else -0.1 if _los_v > 1.5 or (_wende > 0.0 and _wende < 0.12) else 0.0, minf(1.0, delta * 14.0))
	figur.rotation.x += _zuck.x * delta * 12.0
	var waag := Vector3(sin(blick), 0, cos(blick)) * neu
	velocity.x = waag.x
	velocity.z = waag.z
	var kraft: bool = arme != null and arme.draussen()
	# mit den Armen: Knopf halten = hoeher und weiter
	velocity.y -= (12.0 if (kraft or anzug) and springen and velocity.y > 0.0 else 20.0) * delta
	if springen and am_boden:
		velocity.y = arme.welt.geraet.sprung() if anzug else 10.5 if kraft else 6.2
		if kraft:
			if m > 0.3:
				# mit Obergrenze: sonst wird man bei gehaltener Taste an Schraegen immer schneller
				waag = Vector3(sin(blick), 0, cos(blick)) * clampf(neu * 1.2, 9.0, 24.0)
				velocity.x = waag.x
				velocity.z = waag.z
			arme.abgesprungen()
		elif anzug:
			if m > 0.3:
				# der Anzug drueckt mich weit nach vorn
				velocity.x = sin(blick) * maxf(13.5, neu)
				velocity.z = cos(blick) * maxf(13.5, neu)
			arme.welt.klang.kurz("eisensprung", -4.0, randf_range(0.95, 1.05))
		elif arme != null:
			arme.welt.klang.kurz("sprung", -7.0, randf_range(0.95, 1.1))
	if anzug and not am_boden:
		# Gegner in der Naehe: auf sie zu und schneller hinunter
		var hin: Vector3 = arme.welt.geraet.wucht.stuerze()
		if hin.is_finite():
			if velocity.y < 0.0:
				velocity.y -= 16.0 * delta
			velocity.x = move_toward(velocity.x, hin.x, delta * 60.0)
			velocity.z = move_toward(velocity.z, hin.z, delta * 60.0)
	# Sturz: die Arme fangen mich kurz vor dem Boden ab
	var fall := velocity.y
	velocity.y = maxf(velocity.y, -30.0)
	if kraft and velocity.y < -6.0:
		velocity.y = maxf(velocity.y, -6.0 - arme.boden_abstand() * 5.5)
	if (getragen > 0.0 or anlauf > 0.3) and neu > 4.0 and am_boden:
		var weiche := _ausweichen(neu)
		# nur die Richtung aendern: sonst wird man an langen Zaeunen immer schneller
		var neu_v := Vector2(velocity.x + weiche.x, velocity.z + weiche.z).limit_length(neu)
		velocity.x = neu_v.x
		velocity.z = neu_v.y
	var haengt := gezogen != Vector3.ZERO
	if haengt:
		velocity.x = gezogen.x
		velocity.z = gezogen.z
		zug_t -= delta
		if zug_t <= 0.0:
			gezogen = Vector3.ZERO
		neu = 0.0
		if is_on_wall():
			velocity.y = 3.5        # ueber Bordstein und Bank hinweg
	var waagrecht := Vector3(velocity.x, 0, velocity.z) * delta
	tempo_vor = neu
	# Niedriges (Baenke, Tonnen, Zaeune) stoert nicht, solange mich die Arme darueber tragen
	# - beim Fallen aber schon: dann lande ich obendrauf
	var frei_oben := haengt or hoch > 0.5 or (kraft and not am_boden and not (velocity.y < 0.0 and _unter_mir()))
	if frei_oben:
		collision_mask &= ~16
		_raus = Vector3.INF
	elif not collision_mask & 16:
		if _steckt(position):
			_heraus(delta)
		else:
			collision_mask |= 16
			_raus = Vector3.INF
	if _ran != Vector3.ZERO:
		var teil := _ran.limit_length(10.0 * delta)
		_ran -= teil
		move_and_collide(teil)
		if _ran.length_squared() < 0.0001:
			_ran = Vector3.ZERO
	var war_oben := not am_boden
	var zuvor := position
	var vor_v := velocity
	move_and_slide()
	if war_oben and is_on_wall() and arme != null:
		arme.geprallt(get_wall_normal(), vor_v)
	# kleine Stufen hochsteigen (Bordsteine): nur wenn ich wirklich dagegenlaufe
	# und dahinter ein Tritt ist - sonst rutsche ich an Hauswaenden hoch
	if am_boden and is_on_wall() and waagrecht.length() > 0.005 and richtung.length() > 0.2 \
			and get_wall_normal().dot(richtung.normalized()) < -0.5:
		var t := global_transform
		var stufe := Vector3(0, 0.42, 0)
		if not test_move(t, stufe):
			t.origin += stufe
			var vor := richtung.normalized() * 0.34
			if not test_move(t, vor):
				t.origin += vor
				var unten := KinematicCollision3D.new()
				if test_move(t, -stufe, unten) and stufe.y + unten.get_travel().y > 0.02:
					position += stufe + vor * 0.5
					velocity.y = 0.0
	_loesen(delta, m > 0.3 or springen, zuvor)
	am_boden = is_on_floor()
	if am_boden and war_oben and fall < -1.5 and arme != null:
		var feder: float = arme.welt.garten.federt(position, fall, springen)
		if feder > 0.0:
			velocity.y = feder
			am_boden = false
			spitze = position.y
	var tief := Plan.boden(position.x, position.z, position.y)
	if position.y <= tief and velocity.y <= 0.0:
		position.y = tief
		velocity.y = 0.0
		am_boden = true
	if am_boden and war_oben and fall < -5.0 and arme != null:
		arme.gelandet(-fall)
	if am_boden:
		if anzug:
			arme.welt.geraet.wucht._opfer = null
		if war_oben and arme != null and spitze - position.y > 6.0:
			arme.aufgeschlagen(spitze - position.y)
		spitze = position.y
	else:
		spitze = maxf(spitze, position.y)
	var v := Vector2(velocity.x, velocity.z).length()
	tempo_jetzt = v
	if haengt:
		velocity.x = 0.0        # sonst renne ich ihn um
		velocity.z = 0.0
	figur.rotation.y = blick
	var platz := _platz_oben() if kraft else 9.0
	var soll_hoch := minf(1.85 if ueber else 1.15, platz) if getragen > 0.0 and v > 3.0 else (0.24 if auf_mensch and am_boden else 0.0)
	hoch = move_toward(hoch, soll_hoch, delta * (9.0 if soll_hoch < hoch and getragen > 0.0 else 5.0))
	figur.position.y = hoch
	_schlag_t -= delta
	var steht := Vector2(velocity.x, velocity.z).length() < 0.4
	if liegt:
		pass
	elif (_schlag_t > 0.0 or _schlag_t > -0.35 and _schlag_nr > 0 and steht and getragen <= 0.0) and am_boden and hoch < 0.3 and figur.jetzt.begins_with("x/schlag"):
		pass                 # der Faustschlag laeuft gerade, danach bleiben die Faeuste kurz oben
	elif not am_boden and kraft and velocity.length() > 9.0:
		figur.zustand("x/fliegt")
	elif not am_boden and (velocity.y > 1.0 or velocity.y < -4.0):
		figur.zustand("springen")
	elif haengt:
		figur.zustand("x/fliegt")
	elif hoch > 0.3:
		figur.zustand("x/getragen", 0.6 + v * 0.07)
	elif riese and arme.welt.geraet.rollt():
		figur.laufe(0.0)              # die Raeder fahren, die Beine federn nur (figuren/riesenkampf.gd)
	else:
		figur.laufe(v / arme.welt.geraet.gross() if arme != null else v)


## Metallanzug: bei vollem Stick in gut einer Sekunde auf volles Tempo, im Kampf schneller (wer im Weg steht, fliegt:
## figuren/wucht.gd). Im Haus und im Bunker bleibt es beim normalen Rennen.
func _nimm_anlauf(delta: float, anzug: bool, m: float, richtung: Vector3) -> void:
	var darf: bool = anzug and m > 0.85 and _schlag_t <= 0.0 and _wende <= 0.0 and not liegt and not arme.welt.haeuser.drin and not arme.welt.bunker.innen
	if anlauf > 0.6 and tempo_jetzt < 4.0:       # gegen eine Wand gerannt
		darf = false
	var vorher := anlauf
	if darf:
		if am_boden:      # in der Luft bleibt er, wie er ist
			anlauf = minf(1.0, anlauf + delta / (0.65 if arme.welt.banden.wuetend else 1.1))
	else:
		anlauf = maxf(0.0, anlauf - delta / 0.25)
	if vorher < 0.35 and anlauf >= 0.35:
		arme.welt.klang.kurz("eisensprung", -9.0, randf_range(0.8, 0.88))


## Ein Schlag trifft mich: ich zucke und rutsche ein Stueck, mehr nicht.
func getroffen(vor: Vector3, s: float) -> void:
	var laengs := vor.dot(Vector3(sin(blick), 0, cos(blick)))
	var quer := vor.dot(Vector3(cos(blick), 0, -sin(blick)))
	_zuck = Vector2(laengs, -quer) * (0.16 + s * 1.6)
	if getragen <= 0.0 and am_boden and not liegt and not _ist_gross:
		_ran = vor * (0.1 + s * 2.5)


## Umgehauen: liegen bleiben, bis kern/leben.gd mich wieder aufstellt.
func falle() -> void:
	liegt = true
	_ran = Vector3.ZERO
	figur.einmal("umfallen", 1.0)


## Ein Auto hat mich erwischt: ein Satz zur Seite, sonst nichts.
func angefahren(stoss: Vector3) -> void:
	velocity.y = 4.5
	am_boden = false
	_ran = (stoss * 0.35).limit_length(3.5)


## Der Metallarm (figuren/schlaeger.gd) wirft mich ein paar Meter zurueck.
func weggehauen(vor: Vector3) -> void:
	if getragen > 0.0 or liegt or _ist_gross:
		return
	if am_boden:
		velocity.y = 2.6
		am_boden = false
	_ran = vor * 2.2


## Faustschlag (Arme eingefahren). Zurueck: welcher (0 = geht gerade nicht)
## art: "" = links, rechts, Haken oder Tritt, wie es der Zufall will (nie zweimal dasselbe); "stampf" = auf einen Liegenden
func faust(richtung: Vector3, naeher := 0.0, art := "") -> int:
	if _schlag_t > 0.12 or not am_boden:
		return 0
	if art != "":
		_schlag_nr = 1
		_schlag_t = 0.58
		blick = atan2(richtung.x, richtung.z)
		_ran = richtung * clampf(naeher, -0.5, 1.3)
		figur.einmal("schlag_" + art, 1.1)
		return 5
	_schlag_nr = (_schlag_nr + randi() % 3) % 4 + 1
	_schlag_t = [0.40, 0.44, 0.56, 0.62][_schlag_nr - 1] / 1.15
	blick = atan2(richtung.x, richtung.z)
	_ran = richtung * clampf(naeher, 0.0, 1.3)
	figur.einmal("schlag_tritt" if _schlag_nr == 4 else "schlag%d" % _schlag_nr, 1.15)
	return _schlag_nr


## Der Schlag sitzt: kurz stecken bleiben. Nur meine Figur, nie das ganze Bild.
func stecke(s: float) -> void:
	s = minf(s, STECKT)
	if s <= 0.0:
		return
	if figur.jetzt.begins_with("x/schlag") and _halt <= 0.0:
		_halt_v = figur.anim.speed_scale
		_halt = s
		_schlag_t += s
		figur.anim.speed_scale = 0.03


## Blut an mir; unter 0 = wieder sauber
func beschmiere(s: float) -> void:
	blut = clampf(blut + s, 0.0, 1.0 if arme.welt.geraet.traegt() else maxf(blut, 0.85)) if s >= 0.0 else 0.0
	if blut != _blut_da:
		_blut_da = blut
		figur.koerper.set_shader_parameter("blut", blut)


## So hoch duerfen mich die Arme heben, ohne dass Kopf und Arme in einer Decke stecken (Bruecken).
func _platz_oben() -> float:
	var raum := get_world_3d().direct_space_state
	var frei := 9.0
	var vor := Vector3(velocity.x, 0, velocity.z)
	var quer := Vector3(-vor.z, 0, vor.x).normalized() * 0.4
	for w: Vector3 in [Vector3.ZERO, vor * 0.12, vor * 0.25, quer, -quer]:
		var von := position + w + Vector3.UP * 0.9
		var h := raum.intersect_ray(PhysicsRayQueryParameters3D.create(von, von + Vector3.UP * 2.6, 1, [get_rid()]))
		if not h.is_empty() and h.normal.y < -0.3:
			frei = minf(frei, h.position.y - position.y)
	decke = position.y + frei if frei < 9.0 else INF
	return clampf(frei - 2.2, 0.0, 9.0)


## Liegt etwas Niedriges unter meinen Fuessen?
func _unter_mir() -> bool:
	var p := position + Vector3.UP * 0.1
	return not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, p - Vector3.UP * 1.1, 16)).is_empty()


## Ich habe mitten in einer Bank oder Kiste angehalten: obendrauf stellen, oder (kein Platz) daneben.
func _heraus(delta: float) -> void:
	if not _raus.is_finite():
		var oben := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(position + Vector3.UP * 1.9, position, 16))
		if not oben.is_empty():
			var auf := Vector3(position.x, oben.position.y + 0.03, position.z)
			if not _steckt(auf, 1 | 8 | 16):
				hoch -= auf.y - position.y        # die Figur selbst springt dabei nicht, sie steigt weich hinauf
				position = auf
				return
		for ring in [0.4, 0.8, 1.2, 1.7, 2.3, 3.0]:
			for i in 12:
				var w := blick + TAU * i / 12.0
				var p := position + Vector3(sin(w), 0, cos(w)) * float(ring)
				if not _steckt(p, 1 | 8 | 16) and get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(position + Vector3.UP * 0.9, p + Vector3.UP * 0.9, 1 | 8)).is_empty():
					_raus = p
					break
			if _raus.is_finite():
				break
	if _raus.is_finite():
		var ziel := Vector3(_raus.x, position.y, _raus.z)
		position = position.move_toward(ziel, delta * 7.0)
		if position.distance_to(ziel) < 0.01:
			_raus = Vector3.INF


## Eingeklemmt (zum Beispiel zwischen Tisch und Laube): wer weg will und nicht kann, kommt daneben auf den Boden.
func _loesen(delta: float, will_weg: bool, zuvor: Vector3) -> void:
	if not will_weg or hoch > 0.5 or position.distance_to(zuvor) > 0.4 * delta or not _steckt(position, 1 | 8 | 16):
		_klemmt = 0.0
		return
	_klemmt += delta
	if _klemmt < 0.25:
		return
	var raum := get_world_3d().direct_space_state
	for ring in [0.5, 0.8, 1.1, 1.5, 2.0, 2.6, 3.4, 4.5]:
		for i in 16:
			# zuerst dorthin, wohin ich schaue
			var w := blick + PI * 0.125 * ceilf(i * 0.5) * (1.0 if i % 2 else -1.0)
			var p := position + Vector3(sin(w), 0, cos(w)) * float(ring)
			var unten := raum.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.8, p - Vector3.UP * 4.0, 1 | 8 | 16))
			if unten.is_empty() or unten.normal.y < 0.7:
				continue
			p.y = unten.position.y + 0.02
			if _steckt(p, 1 | 8 | 16) or not raum.intersect_ray(PhysicsRayQueryParameters3D.create(position + Vector3.UP * 0.9, Vector3(p.x, position.y + 0.9, p.z), 1)).is_empty():
				continue
			hoch = maxf(0.0, hoch + position.y - p.y)      # die Figur sinkt weich, statt zu springen
			position = p
			velocity = Vector3.ZERO
			_klemmt = 0.0
			return


func _steckt(p: Vector3, maske := 16) -> bool:
	var frage := PhysicsShapeQueryParameters3D.new()
	frage.shape = _form.shape
	frage.transform = Transform3D(Basis(), p + _form.position + Vector3.UP * 0.02)
	frage.collision_mask = maske
	return not get_world_3d().direct_space_state.intersect_shape(frage, 1).is_empty()


## Auf den Armen rennend: rechtzeitig seitlich an Masten und Baeumen vorbei.
func _ausweichen(v: float) -> Vector3:
	var vorn := Vector3(sin(blick), 0, cos(blick))
	var quer := Vector3(cos(blick), 0, -sin(blick))
	var raum := get_world_3d().direct_space_state
	var trifft := []
	for s in ([-0.5, 0.0, 0.5] if not _ist_gross else [-0.85, 0.0, 0.85]):
		var von: Vector3 = global_position + Vector3.UP * 0.9 + quer * float(s)
		var h := raum.intersect_ray(PhysicsRayQueryParameters3D.create(von, von + vorn * maxf(2.0, v * 0.38), 8 if getragen > 0.0 else 8 | 16))
		# Autos raeumt der Riese selbst aus dem Weg
		trifft.append(not h.is_empty() and not (_ist_gross and h.collider.is_in_group("auto")))
	if not (trifft[0] or trifft[1] or trifft[2]):
		return Vector3.ZERO
	if trifft[0] != trifft[2]:
		_seite = 1.0 if trifft[0] else -1.0
	# nicht in eine Hauswand hinein
	var p := global_position + Vector3.UP * 0.9
	if not raum.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + quer * _seite * 1.0, 1 | 8)).is_empty():
		_seite = -_seite
	return quer * _seite * v * 0.45
