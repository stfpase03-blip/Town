extends RefCounted
## Zeichnet hinter dem Ladebild alles einmal, was es sonst erst beim Kaempfen gibt: Blut, Koerperteile, Krater,
## Splitter, Feuer, Autoteile, Waffen. Der Grafikchip muss jede Sorte beim ersten Mal uebersetzen, das hielt das
## Spiel mitten im Kampf sekundenlang auf. Es muss dafuer wirklich VOR der Kamera stehen, nicht unter der Strasse.
## Pruefen: tools/vorwaermen.gd (soll: 0 neue Uebersetzungen beim Spielen)

const Fetzen := preload("res://kern/fetzen.gd")
const Zubehoer := preload("res://figuren/zubehoer.gd")
const Auto := preload("res://stadt/auto.gd")
const WagenBild := preload("res://stadt/wagen_bild.gd")

var welt: Node3D
var _schau: Node3D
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
	_schau.position = Vector3(0, 0, -3.0)
	_schau.scale = Vector3.ONE * 0.05
	# Koerperteile (ohne Skelett ein anderes Netz als am Lebenden), auch mit allen Haaren
	var da := {}
	for m in welt.menschen.liste + welt.banden.leute:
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
	for art in ["flasche", "dose", "kippe", "keule", "rohr", "messer"]:
		_zeig(Zubehoer._hole(art, Color.WHITE), null)
	_zeig(Auto.rad(), null)
	# lose Autos mit allen Teilen (das Zeigen in wracks.gd kommt, solange 3D noch aus ist)
	for art in WagenBild._netze:
		var auto: Node3D = WagenBild.new()
		auto.baue(art, Color.GRAY)
		for name in auto.teile:
			auto.teile[name].visible = true
		_schau.add_child(auto)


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


## Jedes verdeckte Bild. Zurueck: fertig? (eine Weile nichts Neues uebersetzt)
func bild() -> bool:
	_bild += 1
	if _bild == 2 or _bild == 24:
		_effekte()
	var z := zahl()
	_ruhig = _ruhig + 1 if z == _zahl else 0
	_zahl = z
	return _bild > 48 and _ruhig > 12 or _bild > 400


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
	_schau.queue_free()
	welt.blut.leere()
	welt.fetzen.leere()
	welt.schaden.leere()
