extends RefCounted
## Zeichnet hinter dem Ladebild alles einmal, was es sonst erst beim Kaempfen gibt: Blut, Koerperteile, Krater,
## Splitter, Feuer, Autoteile, Waffen. Der Grafikchip muss jede Sorte beim ersten Mal uebersetzen, das hielt das
## Spiel mitten im Kampf sekundenlang auf. Es muss dafuer wirklich VOR der Kamera stehen, nicht unter der Strasse.
## Pruefen: tools/vorwaermen.gd (soll: 0 neue Uebersetzungen beim Spielen)

const Fetzen := preload("res://kern/fetzen.gd")
const Zubehoer := preload("res://figuren/zubehoer.gd")
const Stoffe := preload("res://bau/material.gd")
const Auto := preload("res://stadt/auto.gd")
const WagenBild := preload("res://stadt/wagen_bild.gd")

const UNTEN := 24 + 4 * 7

var welt: Node3D
var _schau: Node3D
var _staender: Node3D
var _licht: Array = []
var _gier := 0.0
var _ruhig := 0
var _zahl := -1
var _bild := 0


## Wie viel hat der Grafikchip schon uebersetzt?
static func zahl() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH) \
		+ RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE) \
		+ RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW) \
		+ RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION)


func beginne(w: Node3D) -> void:
	welt = w
	_schau = Node3D.new()
	welt.kamera.add_child(_schau)
	while welt.banden.baue_naechsten():       # alle Schlaeger jetzt bauen, nicht erst beim Spielen
		pass
	_schau.position = Vector3(0, 0, -3.0)
	_schau.scale = Vector3.ONE * 0.05
	# Koerperteile (ohne Skelett ein anderes Netz als am Lebenden), auch mit allen Haaren
	var da := {}
	for m in welt.menschen.liste + welt.banden._pool + welt.banden._chefs.values():
		var art: String = m.figur._art
		if not da.has(art):
			da[art] = true
			var mat: ShaderMaterial = m.figur.koerper.duplicate()
			mat.set_shader_parameter("blut", 1.0)
			for name in welt.fetzen._netze[art]:
				_zeig(welt.fetzen._netze[art][name], mat)
		for h: MeshInstance3D in m.figur.find_children("*", "MeshInstance3D", true, false):
			if h.mesh and not da.has(h.mesh):
				da[h.mesh] = true
				var c := _zeig(h.mesh, null)
				for i in h.mesh.get_surface_count():
					c.set_surface_override_material(i, h.get_active_material(i))
	_zeig(Fetzen.stumpf(), null)
	for art in ["flasche", "dose", "kippe", "keule", "rohr", "messer", "metallarm", "spinnenbein", "stock", "saebel", "wurfmesser", "klinge", "sprungbein", "beil", "hammer", "ring", "stein", "kettenhand"]:
		_zeig(Zubehoer._hole(art, Color.WHITE), null)
	_zeig(Auto.rad(), null)
	# lose Autos mit allen Teilen (das Zeigen in wracks.gd kommt, solange 3D noch aus ist)
	for art in WagenBild._netze:
		var auto: Node3D = WagenBild.new()
		auto.baue(art, Color.GRAY)
		for name in auto.teile:
			auto.teile[name].visible = true
		_schau.add_child(auto)
		# dasselbe durchsichtig (kern/durchblick.gd)
		if not da.has("durchsichtig"):
			da["durchsichtig"] = true
			auto = WagenBild.new()
			auto.baue(art, Color.GRAY)
			auto.mat.shader = welt.durchblick._auto_shader
			_schau.add_child(auto)
	welt.geraet.probe(true)
	welt.bunker._zeige_teile()                 # der Anzug auf dem Staender
	_staender = welt.bunker._teile.anzug.duplicate()
	_schau.add_child(_staender)
	var stueck: MeshInstance3D = welt.geraet.Riese.stueck(1, welt.geraet._sk)      # eine abgefallene Platte
	_schau.add_child(stueck)
	stueck.position = -stueck.get_aabb().get_center()
	_staender.visible = true
	_staender.position = Vector3.ZERO
	_alle_sorten()
	_gier = welt.kamera.gier


## Von jeder Sorte (Shader, Netzart, Material am Netz oder darueber), die es irgendwo auf der Karte gibt, ein Stueck:
## sonst wird am Strand, im Armenviertel oder beim Umdrehen noch etwas uebersetzt.
func _alle_sorten() -> void:
	var da := {}
	for g: GeometryInstance3D in welt.find_children("*", "GeometryInstance3D", true, false):
		if _schau.is_ancestor_of(g) or not (g is MeshInstance3D or g is MultiMeshInstance3D):
			continue
		var viele := g is MultiMeshInstance3D
		var netz: Mesh = (g.multimesh.mesh if g.multimesh else null) if viele else g.mesh
		if netz == null or not viele and g.skin != null or viele and g.multimesh.visible_instance_count == 0:
			continue
		var key := [viele, g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, _sorte(g.material_override)]
		for i in netz.get_surface_count():
			key.append(_sorte(netz.surface_get_material(i) if viele else g.get_active_material(i)))
			key.append(netz.surface_get_format(i) if netz is ArrayMesh else 0)
		if da.has(key):
			continue
		da[key] = true
		var k: GeometryInstance3D
		if viele:
			k = MultiMeshInstance3D.new()
			k.multimesh = g.multimesh
		else:
			k = MeshInstance3D.new()
			k.mesh = netz
			for i in netz.get_surface_count():
				k.set_surface_override_material(i, g.get_surface_override_material(i))
		k.material_override = g.material_override
		k.cast_shadow = g.cast_shadow
		_schau.add_child(k)
		k.scale = Vector3.ONE * clampf(2.0 / maxf(k.get_aabb().size.length(), 0.1), 0.001, 1.0)
		k.position = -(k.get_aabb().get_center() * k.scale)


static func _sorte(m: Material) -> int:
	if m == null:
		return 0
	return m.shader.get_instance_id() if m is ShaderMaterial and m.shader else m.get_instance_id()


## Lampen wie in den Haeusern (kern/haeuser.gd): je nach Zahl der Lampen an einer Flaeche ist es eine andere Sorte.
func _lampen(zahl_: int) -> void:
	while _licht.size() < zahl_:
		var l := OmniLight3D.new()
		l.omni_range = 40.0
		l.light_energy = 0.3
		l.light_specular = 0.2
		welt.kamera.add_child(l)
		_licht.append(l)
	for i in _licht.size():
		_licht[i].visible = i < zahl_


func _zeig(netz: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = netz
	if mat != null:
		mi.set_surface_override_material(0, mat)      # wie in fetzen.gd; material_override waere eine andere Sorte
	_schau.add_child(mi)
	if mat != null or netz.surface_get_material(0) != null:
		# gespiegelt (linke und rechte Gliedmassen) ist eine eigene Sorte
		var sp: MeshInstance3D = mi.duplicate()
		sp.scale.x = -1.0
		_schau.add_child(sp)
	return mi


func _unten_auch(k: Node) -> bool:
	var m: Material = null
	if k is MeshInstance3D and k.mesh:
		m = k.material_override if k.material_override else k.get_active_material(0)
	elif k is MultiMeshInstance3D:
		m = k.material_override if k.material_override else k.multimesh.mesh.surface_get_material(0)
	return m != null and _sorte(m) == _sorte(Stoffe.welt)


## Jedes verdeckte Bild. Zurueck: fertig? (eine Weile nichts Neues uebersetzt)
func bild() -> bool:
	_bild += 1
	if _bild == 2 or _bild == 24:
		_effekte()
	# einmal rundherum schauen, dann das Gleiche mit 1 bis 6 Lampen
	if _bild >= 24 and _bild < 24 + 4 * 7:
		welt.kamera.gier = _gier + (_bild % 4) * PI * 0.5
		if _bild % 4 == 0:
			_lampen((_bild - 24) / 4)
	elif _bild == UNTEN:
		welt.kamera.gier = _gier
	# dann wie im Bunker: ohne Sonne und Nebel, 0 bis 8 Lampen, die Stadt ist nicht da
	if _bild >= UNTEN and _bild <= UNTEN + 18:
		var ende_ := _bild == UNTEN + 18
		if _bild == UNTEN or ende_:
			welt.himmel.unter_tage(0.0 if ende_ else 1.0)
			welt.stadt.visible = ende_
			welt.rand.visible = ende_
			for k in _schau.get_children():        # nur was es dort unten gibt, sonst dauert das Laden laenger
				k.visible = ende_ or k == _staender or _unten_auch(k)
		_lampen(0 if ende_ else (_bild - UNTEN) / 2)
	var z := zahl()
	_ruhig = _ruhig + 1 if z == _zahl else 0
	_zahl = z
	return _bild > UNTEN + 22 and _ruhig > 12 or _bild > 400


## Kopien von Wolken, Splittern und Flammen; Flecken, Brocken und Krater selbst.
func _effekte() -> void:
	var t: Transform3D = welt.kamera.global_transform
	var ort := t * Vector3(0, 0, -3.5)
	for art in welt.blut.ARTEN:
		welt.blut._setze(ort, t.basis.z, 0.3, art)
	welt.fetzen._neu(ort, Vector3.UP, 0.1)
	welt.schaden._setze(Transform3D(Basis().scaled(Vector3.ONE * 0.1), ort), Color.GRAY)
	welt.schaden._male_probe(ort, t.basis.z)
	for v in [welt.blut._luft[0], welt.fetzen._dunst[0], welt.explosion._ball[0], welt.explosion._funken[0], welt.explosion._rauch[0], welt.explosion._feuer[0],
			welt.explosion._blitz[0], welt.schaden._stein[0], welt.schaden._staub[0], welt.wracks.truemmer._glas[0]]:
		var k: Node3D = v.duplicate()
		_schau.add_child(k)
		k.position = Vector3.ZERO
		k.visible = true
		if k is CPUParticles3D:
			k.restart()


func ende() -> void:
	for l in _licht:
		l.queue_free()
	_schau.queue_free()
	welt.geraet.probe(false)
	welt.blut.leere()
	welt.fetzen.leere()
	welt.schaden.leere()
