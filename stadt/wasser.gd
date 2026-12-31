extends Node3D
## Der Wasserspiegel (je eine einzige Flaeche fuer Fluss und Meer) und das Platschen.

const Plan := preload("res://stadt/plan.gd")

var welt: Node3D
var _alt_y := 0.0
var _spritzer: Array = []
var _naechster := 0
var _t := 0.0


func _ready() -> void:
	var a := Plan.fluss_x() + Plan.KAI_W - 0.05
	var b := Plan.fluss_x() + Plan.WASSER_O + 0.05
	var m := ShaderMaterial.new()
	m.shader = load("res://shader/wasser.gdshader")
	var bild := NoiseTexture2D.new()
	bild.width = 256
	bild.height = 256
	bild.seamless = true
	bild.as_normal_map = true
	bild.bump_strength = 6.0
	bild.noise = FastNoiseLite.new()
	bild.noise.frequency = 0.02
	bild.noise.fractal_octaves = 3
	m.set_shader_parameter("wellen", bild)
	m.set_shader_parameter("ufer_a", a)
	m.set_shader_parameter("ufer_b", b)
	_flaeche(m, a, b, Plan.KUESTE_Z * 2.0 + 4.0, 0.0)
	# das Meer: blauer, bis zum Horizont
	var meer: ShaderMaterial = m.duplicate()
	var c := Plan.meer_x() - 0.05
	meer.set_shader_parameter("ufer_a", c - 0.0)
	meer.set_shader_parameter("ufer_b", c + 90000.0)
	meer.set_shader_parameter("insel", 1.0)
	meer.set_shader_parameter("fluss", Vector2(a, b))
	meer.set_shader_parameter("tief", Color(0.035, 0.15, 0.22))
	meer.set_shader_parameter("hell", Color(0.12, 0.34, 0.42))
	# rundherum in vier Stuecken (unter der Stadt liegt keines: dort sind Bunker und Flussbett)
	var w := 3200.0
	var kz := Plan.KUESTE_Z + 2.0
	_flaeche(meer, c, c + w, w * 2.0, 0.0)
	_flaeche(meer, Plan.KUESTE_X - 20.0 - w, Plan.KUESTE_X - 20.0, w * 2.0, 0.0)
	for s: float in [-1.0, 1.0]:
		_flaeche(meer, Plan.KUESTE_X - 20.0, c, w - kz, s * (kz + (w - kz) * 0.5))
	# Tropfen: zwei Wolken im Wechsel
	var tropfen := SphereMesh.new()
	tropfen.radius = 0.035
	tropfen.height = 0.07
	tropfen.radial_segments = 8
	tropfen.rings = 4
	var weiss := StandardMaterial3D.new()
	weiss.albedo_color = Color(0.82, 0.92, 0.95)
	weiss.roughness = 0.2
	# dicht vor der Kamera ausblenden, sonst fliegen dort grosse Klumpen
	weiss.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	weiss.distance_fade_min_distance = 1.0
	weiss.distance_fade_max_distance = 3.0
	var kleiner := Curve.new()
	kleiner.add_point(Vector2(0, 1))
	kleiner.add_point(Vector2(1, 0.2))
	tropfen.material = weiss
	for i in 2:
		var p := CPUParticles3D.new()
		p.mesh = tropfen
		p.amount = 44
		p.lifetime = 0.9
		p.one_shot = true
		p.explosiveness = 0.95
		p.emitting = false
		p.direction = Vector3.UP
		p.spread = 38.0
		p.gravity = Vector3(0, -12, 0)
		p.initial_velocity_min = 2.0
		p.initial_velocity_max = 6.0
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.5
		p.scale_amount_curve = kleiner
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		_spritzer.append(p)


func _flaeche(m: Material, a: float, b: float, lang: float, z: float) -> void:
	var form := PlaneMesh.new()
	form.size = Vector2(b - a, lang)
	form.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = form
	mi.position = Vector3((a + b) * 0.5, Plan.WASSER_Y, z)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func im_wasser(p: Vector3) -> bool:
	return p.y < Plan.WASSER_Y and (Plan.draussen(p.x, p.z) > 90.0 or p.x > Plan.meer_x() or p.x > Plan.fluss_x() + Plan.KAI_W and p.x < Plan.fluss_x() + Plan.WASSER_O)


func platsch(ort: Vector3, wucht: float, spiegel := Plan.WASSER_Y) -> void:
	var p: CPUParticles3D = _spritzer[_naechster]
	_naechster = (_naechster + 1) % _spritzer.size()
	p.global_position = Vector3(ort.x, spiegel + 0.05, ort.z)
	p.initial_velocity_max = clampf(2.5 + wucht * 0.35, 2.5, 11.0)
	p.initial_velocity_min = p.initial_velocity_max * 0.35
	p.restart()
	welt.klang.kurz("platsch", clampf(-24.0 + wucht * 0.6, -24.0, -9.0), clampf(1.25 - wucht * 0.02, 0.7, 1.2))


func _physics_process(delta: float) -> void:
	if welt == null or welt.spieler == null:
		return
	_t -= delta
	var sp: CharacterBody3D = welt.spieler
	var p: Vector3 = sp.global_position + Vector3.UP * float(sp.hoch)
	var drin := im_wasser(p)
	if drin and _alt_y >= Plan.WASSER_Y and _t <= 0.0:
		_t = 0.4
		platsch(p, absf(minf(sp.velocity.y, 0.0)) + 3.0)
	elif drin and sp.am_boden and sp.tempo_jetzt > 1.0 and _t <= 0.0:
		_t = 0.55               # leises Waten
		platsch(p, 0.0)
	_alt_y = p.y
