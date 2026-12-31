extends Node3D
## Brennende Faesser im Armenviertel: Flammen, Rauch, Knistern, dazu ab und zu ein Hund in der Ferne.
## Wo sie stehen, steht in stadt/wege.res (tools/wege.gd); gebaut in stadt/siedlung_kram.gd.

const Plan := preload("res://stadt/plan.gd")
const HOCH := 2.6
const BREIT := 0.42

var welt: Node3D
var _ton: AudioStreamPlayer
var _orte := PackedVector3Array()
var _such := 0.0
var _hund := 8.0


func _ready() -> void:
	_orte = load("res://stadt/wege.res").glut
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for w in [0.0, PI * 0.5]:
		var x := Vector3(cos(w), 0, sin(w)) * BREIT
		var oben := Vector3.UP * HOCH
		for p in [[-x, Vector2(0, 1)], [x, Vector2(1, 1)], [x + oben, Vector2(1, 0)], [-x, Vector2(0, 1)], [x + oben, Vector2(1, 0)], [-x + oben, Vector2(0, 0)]]:
			st.set_uv(p[1])
			st.add_vertex(p[0])
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shader/feuer.gdshader")
	var netz := st.commit()
	netz.surface_set_material(0, mat)
	for o in _orte:
		var m := MeshInstance3D.new()
		m.mesh = netz
		m.position = o - Vector3.UP * 0.14
		m.visibility_range_end = 90.0
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	_ton = AudioStreamPlayer.new()
	var s: AudioStreamOggVorbis = load("res://ton/feuer_1.ogg")
	s.loop = true
	_ton.stream = s
	_ton.volume_db = -60.0
	add_child(_ton)


func _process(delta: float) -> void:
	if welt.spieler == null:
		return
	var p: Vector3 = welt.spieler.global_position
	_such -= delta
	if _such <= 0.0:
		_such = 0.15
		var best := 1e9
		for o in _orte:
			best = minf(best, o.distance_to(p) + (50.0 if welt.bunker.innen else 0.0))
		if best > 16.0:
			if _ton.playing:
				_ton.stop()
		else:
			_ton.volume_db = lerpf(_ton.volume_db, -9.0 - best * 1.5, 0.4)
			if not _ton.playing:
				_ton.volume_db = -40.0
				_ton.play()
	if p.z > Plan.HUEGEL_Z and not welt.bunker.innen:
		_hund -= delta
		if _hund < 0.0:
			_hund = randf_range(14.0, 40.0)
			welt.klang.kurz("bellen", randf_range(-25.0, -18.0), randf_range(0.88, 1.08))
