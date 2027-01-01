extends "res://tools/menschen.gd"
## Pruefung Bunker: Tor auf, hinein, Tor zu, Fahrt hinunter, herumlaufen, wieder hoch, hinaus.
## godot --headless --fixed-fps 60 -s tools/bunker.gd ; mit Bildern: OUT=ordner (und Bildschirm)
## TEIL=a (Fahrt) b (mit Greifarmen, Kiste und Mensch) c (wild alles druecken, SAAT=zahl)

const P := preload("res://stadt/plan.gd")
const UNTEN := P.BUNKER.y - P.BUNKER_TIEF
var rng := RandomNumberGenerator.new()
var stick := Vector2.ZERO
var sprung := 0.0


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)
	rng.seed = int(OS.get_environment("SAAT"))
	match OS.get_environment("TEIL"):
		"b": schritte = [[_fahrt.bind(true), 2030]]
		"c": schritte = [[_wild, 9000]]
		_: schritte = [[_fahrt.bind(false), 2030]]


func _texte() -> Array:
	return spiel.steuerung.extra.map(func(e): return e[1])


func _lauf(y: float, x := 0.0) -> void:
	spiel.steuerung.stick = Vector2(x, -y)


func _fahrt(b: int, arme: bool) -> void:
	var s = spiel.spieler
	var k = spiel.bunker
	var p: Vector3 = s.position - P.BUNKER
	if b == 0:
		_hin(P.BUNKER + Vector3(0, 0.2, -7.0), 0.0)
		_arme(false)
		merk = {"ruck": 0.0, "ton": {}}
	for a in spiel.klang._spieler + [k._fahrton, k._luft]:
		if a.playing and a.volume_db > -30.0:
			merk.ton[(a.stream.resource_path + a.stream.resource_name).get_file().get_basename().rstrip("0123456789").trim_suffix("_")] = 1
	if b == 20 and arme:
		_arme(true)
		_einer(2.0)
	if b == 70 and arme:
		_knopf("greifen")
	if b == 90:
		_foto("vor")
		_pruef("draussen: Knopf", _texte() == ["Tor auf"], _texte())
		_knopf("tor")
	if b == 160:
		_foto("tor_halb")
	if b == 240:
		_foto("offen")
		_pruef("Tor offen", k.tor == 1.0 and not k.innen)
	if b == 245: _lauf(0.45)
	if b > 245 and b < 640 and p.z > -0.6: _lauf(0.0)
	if b == 600:
		_pruef("ich bin drin", absf(p.x) < 1.5 and absf(p.z) < 1.5 and p.y > -0.1 and p.y < 0.2, p)
		_foto("drin")
		_knopf("tor")
	if b == 720:
		_foto("zu")
	if b > 720 and b < 1400:
		merk.ruck = maxf(merk.ruck, absf(p.y - k.hoehe - 0.05))
	if b == 860:
		_foto("schacht")
		_pruef("nichts Fremdes im Schacht", _fremdes() == [], _fremdes())
	if b == 1600:
		_foto("hoch")
		_pruef("auch beim Hochfahren nicht", k.faehrt and _fremdes() == [], _fremdes())
	if b == 2012:
		_pruef("Stadtrand oben wieder da", k.innen != spiel.rand.visible)
	if b == 1040: _foto("halle_oben")
	if b == 1300:
		_foto("unten")
		_pruef("unten angekommen", not k.faehrt and absf(p.y + P.BUNKER_TIEF) < 0.12 and k.innen, p)
		_pruef("Fahrt ruhig (Abstand zum Boden)", merk.ruck < 0.08, merk.ruck)
		if arme:
			_pruef("Mensch bleibt oben", spiel.arme.traegt == null and wer.position.y > -1.0, wer.position - P.BUNKER)
		_pruef("Knopf unten", _texte() == ["Hoch"], _texte())
		spiel.kamera.gier = PI
	if b == 1310: _lauf(1.0 if arme else 0.95)
	if b == 1400:
		_foto("halle")
		_lauf(0.0)
	if b == 1440:
		_foto("halle2")
		_pruef("in der Halle", p.z < -5.0 and absf(p.y + P.BUNKER_TIEF) < 0.3, p)
		s.position = P.BUNKER + Vector3(0, -P.BUNKER_TIEF + 0.1, 0)
	if b == 1450: _knopf("fahr")
	if b == 2010:
		_foto("wieder_oben")
		_pruef("wieder oben", not k.faehrt and absf(p.y) < 0.12, p)
		_pruef("Toene", ["schloss", "tor_auf", "tor_zu", "aufzug", "aufzug_halt", "bunker"].all(func(t): return merk.ton.has(t)), merk.ton.keys())
		_pruef("Knoepfe oben", _texte() == ["Tor auf", "Runter"], _texte())
		_knopf("tor")


## Sichtbare Netze der Stadt, die den Schacht kreuzen
func _fremdes() -> Array:
	var aus := []
	for m in root.find_children("*", "MeshInstance3D", true, false):
		if not m.is_visible_in_tree() or m.mesh == null or spiel.bunker.is_ancestor_of(m) or spiel.spieler.is_ancestor_of(m) or spiel.arme.is_ancestor_of(m):
			continue
		var i: Transform3D = m.global_transform.affine_inverse()
		if not (m.global_transform * m.mesh.get_aabb()).intersects(AABB(P.BUNKER - Vector3(3, 17, 2.5), Vector3(6, 19, 5))):
			continue
		var t: TriangleMesh = m.mesh.generate_triangle_mesh()
		for x in [-2.9, 0.3, 2.9]:
			var q := P.BUNKER + Vector3(x, 0, 0.2)
			if t and not t.intersect_segment(i * (q + Vector3.UP * 2.0), i * (q - Vector3.UP * 17.0)).is_empty() and not str(m.get_path()) in aus:
				aus.append(str(m.get_path()))
	return aus


func _wild(b: int) -> void:
	var s = spiel.spieler
	var st = spiel.steuerung
	var k = spiel.bunker
	var p: Vector3 = s.position - P.BUNKER
	if b == 0:
		_hin(P.BUNKER + Vector3(0, 0.2, -7.0), 0.0)
		_arme(rng.seed % 2 == 0)
		merk = {"vorher": s.position, "fest": 0, "tiefst": 0.0, "fahrten": 0, "satz": 0, "unter": 0}
	if rng.randf() < 0.02:
		stick = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 1.0)
	st.stick = stick
	if rng.randf() < 0.012: st.wischen += Vector2(rng.randf_range(-500, 500), rng.randf_range(-120, 120))
	if rng.randf() < 0.02: st.gehalten["sprung"] = true
	if rng.randf() < 0.08: st.gehalten.erase("sprung")
	if rng.randf() < 0.006: _knopf("ziehen")
	if rng.randf() < 0.012: _knopf("greifen")
	if rng.randf() < 0.01: _knopf("schlagen")
	if rng.randf() < 0.002: _knopf("arme")
	if rng.randf() < 0.03 and not st.extra.is_empty():
		_knopf(st.extra.pick_random()[0])
	# zu weit weg: zurueck vors Tor oder hinein
	if b % 900 == 60 and not k.innen:
		if spiel.arme.modus != "frei": spiel.arme.loslassen()
		k.tor = 0.0
		k.tor_soll = 0.0
		k._stelle_tor()
		_hin(P.BUNKER + (Vector3(0, 0.2, -0.5) if k.hoehe > -0.1 else Vector3(3.8, 0.2 - P.BUNKER_TIEF, -8.0)), 0.0)
		merk.vorher = s.position
		return
	if s.position.distance_to(merk.vorher) > 3.0:
		merk.satz += 1
		print("    Satz ", merk.vorher - P.BUNKER, " -> ", p, " ", spiel.arme.modus)
	merk.vorher = s.position
	merk.tiefst = minf(merk.tiefst, p.y)
	if k.faehrt and not merk.get("fuhr", false):
		merk.fahrten += 1
	merk.fuhr = k.faehrt
	var f := PhysicsPointQueryParameters3D.new()
	f.position = s.position + Vector3.UP * 0.9
	f.collision_mask = 1
	merk.fest = merk.fest + 1 if not spiel.get_world_3d().direct_space_state.intersect_point(f, 1).is_empty() else 0
	if merk.fest == 20:
		merk.unter += 1
		print("    steckt ", p, " Aufzug ", k.hoehe)
	if p.y < -P.BUNKER_TIEF - 0.5 or p.y < -0.6 and not P.im_schacht(s.position.x, s.position.z) and p.y > k.DECKE + 0.3 or p.y < -0.6 and not P.im_bunker(s.position.x, s.position.z):
		merk.unter += 1
		if merk.unter < 5: print("    falsch ", p)
	if b == 8990:
		_pruef("wild: nie steckengeblieben", merk.unter == 0 and merk.satz == 0, merk)
