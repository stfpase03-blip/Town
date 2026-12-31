extends Node3D
## Blut: Tropfen in der Luft, Flecken an Boden und Wand (alle zusammen EIN MultiMesh), Lachen unter Liegenden.
## Aufgerufen aus figuren/mensch.gd. Flecken auf der Kleidung: "blut" in shader/figur.gdshader.

const Plan := preload("res://stadt/plan.gd")
const FLECKEN := 130               # mehr gibt es nie, der aelteste verschwindet
const ARTEN := {"tropfen": 0.0, "spritzer": 1.0, "lache": 2.0}

var welt: Node3D
var _mm: MultiMesh
var _mat: ShaderMaterial
var _luft: Array = []
var _naechste := 0
var _fleck := 0
var _zeit := 0.0
var _strahlen := 0                 # je Bild nur wenige


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var netz := PlaneMesh.new()
	netz.size = Vector2.ONE
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shader/blut.gdshader")
	netz.material = _mat
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = netz
	_mm.instance_count = FLECKEN
	_mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-5000, -50, -5000), Vector3(10000, 400, 10000))
	add_child(mi)
	var tropfen := SphereMesh.new()
	tropfen.radius = 0.013
	tropfen.height = 0.05
	tropfen.radial_segments = 5
	tropfen.rings = 2
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.36, 0.008, 0.012)
	mat.roughness = 0.3
	tropfen.material = mat
	for i in 4:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 0.92
		p.amount = 24
		p.lifetime = 0.75
		p.mesh = tropfen
		p.spread = 32.0
		p.gravity = Vector3(0, -15, 0)
		p.particle_flag_align_y = true
		p.scale_amount_min = 0.4
		p.scale_amount_max = 1.3
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.08
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		_luft.append(p)
	# einmal unter der Strasse zeichnen: beim ersten Treffer hakt dann nichts
	var unten: Vector3 = welt.spieler.position - Vector3.UP * 4.0
	_setze(unten, Vector3.UP, 0.1, "tropfen")
	spritze(unten, Vector3.UP, 0.1)


func _process(delta: float) -> void:
	_zeit += delta
	_strahlen = 0
	_mat.set_shader_parameter("jetzt", _zeit)


func leere() -> void:
	_mm.visible_instance_count = 0
	_fleck = 0


## Tropfen in der Luft.
func spritze(ort: Vector3, r: Vector3, s: float) -> void:
	var p: CPUParticles3D = _luft[_naechste]
	_naechste = (_naechste + 1) % _luft.size()
	p.global_position = ort
	p.direction = (r.normalized() + Vector3.UP * 0.45).normalized()
	p.initial_velocity_min = 1.0 + s * 1.5
	p.initial_velocity_max = 2.5 + s * 5.5
	p.restart()


## Jemand wird getroffen. r = Richtung des Schlags, s = Staerke 0..1
func treffer(ort: Vector3, r: Vector3, s: float) -> void:
	if ort.distance_to(welt.kamera.global_position) > 60.0:
		return
	r = Vector3(r.x, 0, r.z).normalized() if absf(r.x) + absf(r.z) > 0.01 else Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	spritze(ort, r, s)
	for i in 1 + int(s * 3.5):
		var w := r.rotated(Vector3.UP, randf_range(-0.5, 0.5)) * randf_range(0.5, 1.0 + s * 2.2)
		_wurf(ort, Vector3(w.x, 0, w.z), randf_range(0.25, 0.4 + s * 0.6))


## Ein Tropfen fliegt von ort um "weit" zur Seite: trifft er eine Wand, klebt er dort, sonst faellt er zu Boden.
func _wurf(ort: Vector3, weit: Vector3, gr: float) -> void:
	if _strahlen > 14:
		return
	_strahlen += 2
	var h: Dictionary = welt.menschen.strahl(ort, ort + weit, 1)
	if h.is_empty():
		h = welt.menschen.strahl(ort + weit, ort + weit - Vector3.UP * 3.0, 1)
	if not h.is_empty():
		fleck(h.position, h.normal, gr, "spritzer")


## Aufprall auf Boden oder Wand.
func aufprall(ort: Vector3, n: Vector3, s: float) -> void:
	if ort.distance_to(welt.kamera.global_position) > 60.0:
		return
	spritze(ort + n * 0.15, n, s * 0.7)
	fleck(ort, n, 0.6 + s * 0.9, "spritzer")


func fleck(ort: Vector3, n: Vector3, gr: float, art: String, wachse := 0.0) -> void:
	if Plan.im_nassen(ort.x, 0.0, ort.z) and ort.y < Plan.WASSER_Y + 0.1:
		return
	# an Kanten (Bordstein, Fensterbank) nichts Grosses in die Luft haengen
	if gr > 0.35:
		var b := _lage(n, 0.0)
		for q: Vector3 in [b.x, -b.x, b.z, -b.z]:
			var a := ort + q * gr * 0.4
			if welt.menschen.strahl(a + n * 0.1, a - n * 0.1, 1).is_empty():
				gr = 0.35
				break
	_setze(ort + n * 0.018, n, gr, art, wachse)


func _lage(n: Vector3, dreh: float) -> Basis:
	var x := n.cross(Vector3.FORWARD if absf(n.z) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, n, x.cross(n)) * Basis(Vector3.UP, dreh)


func _setze(ort: Vector3, n: Vector3, gr: float, art: String, wachse := 0.0) -> void:
	var i := _fleck
	_fleck = (_fleck + 1) % FLECKEN
	_mm.visible_instance_count = maxi(_mm.visible_instance_count, i + 1)
	_mm.set_instance_transform(i, Transform3D(_lage(n, randf() * TAU).scaled_local(Vector3(gr, 1.0, gr)), ort))
	_mm.set_instance_custom_data(i, Color(randf(), _zeit, ARTEN[art], wachse))
