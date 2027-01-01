extends Node3D
## Sonne, Himmel und Dunst: ein fester Vormittag (Stimmung wie in Trailerpark).

var sonne: DirectionalLight3D
var umwelt: Environment


func _ready() -> void:
	var richtung := Vector3(0.45, 0.75, 0.55).normalized()
	sonne = DirectionalLight3D.new()
	sonne.light_color = Color("#ffedcc")
	sonne.light_energy = 1.35
	sonne.shadow_enabled = true
	# weit genug, damit die Schatten der Hochhaeuser nicht mitten auf der Strasse enden
	sonne.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sonne.directional_shadow_max_distance = 150.0
	sonne.directional_shadow_split_1 = 0.15
	sonne.directional_shadow_blend_splits = true
	sonne.directional_shadow_fade_start = 0.8
	sonne.shadow_blur = 1.4
	sonne.shadow_bias = 0.1
	sonne.shadow_normal_bias = 0.8
	add_child(sonne)
	sonne.look_at_from_position(Vector3.ZERO, -richtung, Vector3.UP)
	var himmel := ShaderMaterial.new()
	himmel.shader = load("res://shader/himmel.gdshader")
	var r := NoiseTexture2D.new()
	r.width = 512
	r.height = 512
	r.seamless = true
	r.noise = FastNoiseLite.new()
	r.noise.frequency = 0.012
	r.noise.fractal_octaves = 5
	himmel.set_shader_parameter("rauschen", r)
	himmel.set_shader_parameter("oben", Color("#2f74c6"))
	himmel.set_shader_parameter("horizont", Color("#c2d9ea"))
	himmel.set_shader_parameter("sonne_farbe", Color("#ffe9c0"))
	himmel.set_shader_parameter("sonne_richtung", richtung)
	himmel.set_shader_parameter("wolken", 0.3)
	var sky := Sky.new()
	sky.sky_material = himmel
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	var u := Environment.new()
	u.background_mode = Environment.BG_SKY
	u.sky = sky
	u.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	u.ambient_light_color = Color("#bcd2f2")
	u.ambient_light_energy = 0.7
	u.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	u.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	u.tonemap_white = 1.6
	u.tonemap_exposure = 1.05
	u.fog_enabled = true
	u.fog_light_color = Color("#b4cce4")
	u.fog_density = 0.0009
	u.fog_sky_affect = 0.0
	u.adjustment_enabled = true
	u.adjustment_saturation = 1.08
	u.adjustment_contrast = 1.03
	var we := WorldEnvironment.new()
	we.environment = u
	add_child(we)
	umwelt = u


## Unter der Erde: 0 = draussen, 1 = kein Tageslicht mehr, nur ein Rest Helligkeit
func unter_tage(k: float) -> void:
	sonne.visible = k < 0.99
	sonne.light_energy = 1.35 * (1.0 - k)
	umwelt.ambient_light_color = Color("#bcd2f2").lerp(Color("#d9d6cc"), k)
	umwelt.ambient_light_energy = lerpf(0.7, 0.42, k)
	umwelt.fog_enabled = k < 0.99        # zugleich mit der Sonne: jede Mischung muesste der Grafikchip neu uebersetzen
