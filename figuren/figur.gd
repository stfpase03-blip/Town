extends Node3D
## Eine Figur aus den Grundkoerpern: Frisur, Bart, Kleidung, Statur, Bewegungen.

const HAARFARBEN := ["#2a1c14", "#4a2f1c", "#7a4e28", "#c89048", "#e0c078", "#8a2f1c", "#9a9a9e", "#e8e4dc", "#161214"]
const HEMDEN := ["#c8402f", "#2f6a9a", "#e8b23c", "#4f8a50", "#7a4a8a", "#e8e0d0", "#2a2a30", "#d87a9a", "#3f9a96", "#d8702c", "#8a94a0"]
const HOSEN := ["#2f3f66", "#3a3a40", "#6a5a42", "#4a5a3a", "#1f2430", "#8a7a60", "#5a2f2f"]
const HAUT := ["#ffffff", "#fff0e4", "#f0d0b4", "#c89874", "#9a6a4c", "#ffe6d8"]

static var _rauschen: NoiseTexture2D
static var _szenen := {}     # geladen bleiben, sonst wird die Datei jedes Mal neu gelesen
static var _shader: Shader

var anim: AnimationPlayer
var koerper: ShaderMaterial
var jetzt := ""
var _art := "mann"
var _modell: Node3D
var _baum: AnimationTree
var _weich: SkeletonModifier3D      # figuren/uebergang.gd
var _loko: Dictionary
const ZUSTAND := ["springen", "x/getragen", "x/haengt", "x/fliegt"]
const Posen := preload("res://figuren/posen.gd")
const Fuesse := preload("res://figuren/fuesse.gd")
var fuesse: SkeletonModifier3D


static func zufall(seed_: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var frau := r.randf() < 0.48
	return {"seed": seed_, "frau": frau, "haar": (["Haar_Lang", "Haar_Knoten", "Haar_Scheitel"] if frau else ["Haar_Kurz", "Haar_Scheitel", "Haar_Kurz", ""])[r.randi() % (3 if frau else 4)],
		"haarfarbe": HAARFARBEN[r.randi() % HAARFARBEN.size()], "bart": not frau and r.randf() < 0.3, "hemd": HEMDEN[r.randi() % HEMDEN.size()], "hose": HOSEN[r.randi() % HOSEN.size()],
		"haut": HAUT[r.randi() % HAUT.size()], "kurz": r.randf() < 0.6, "groesse": r.randf_range(0.93, 1.06), "breite": r.randf_range(0.93, 1.12)}


static func baue(s: Dictionary) -> Node3D:
	var f: Node3D = (load("res://figuren/figur.gd") as GDScript).new()
	f._aufbau(s)
	return f


func _aufbau(s: Dictionary) -> void:
	if _rauschen == null:
		_rauschen = NoiseTexture2D.new()
		_rauschen.width = 128
		_rauschen.height = 128
		_rauschen.seamless = true
		var n := FastNoiseLite.new()
		n.frequency = 0.3
		_rauschen.noise = n
	_art = "frau" if s.get("frau", false) else "mann"
	if not _szenen.has(_art):
		_szenen[_art] = load("res://modelle/figuren/%s.glb" % _art)
		_shader = load("res://shader/figur.gdshader")
	var sz: Node3D = _szenen[_art].instantiate()
	_modell = sz
	var g: float = s.get("groesse", 1.0)
	var b: float = s.get("breite", 1.0)
	sz.scale = Vector3(g * b, g, g * b)
	add_child(sz)
	var haar: String = s.get("haar", "Haar_Kurz")
	var haarmat: StandardMaterial3D
	for m in sz.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var n: String = mi.name
		mi.visibility_range_end = 120.0
		if n.to_lower().begins_with("superhero"):
			var alt: BaseMaterial3D = mi.mesh.surface_get_material(0)
			var mat := ShaderMaterial.new()
			mat.shader = _shader
			mat.set_shader_parameter("haut", alt.albedo_texture)
			mat.set_shader_parameter("rauschen", _rauschen)
			mat.set_shader_parameter("hautton", Color.html(s.get("haut", "#ffffff")))
			mat.set_shader_parameter("hemd", Color.html(s.get("hemd", "#2f6a9a")))
			mat.set_shader_parameter("hose", Color.html(s.get("hose", "#2f3f66")))
			mat.set_shader_parameter("schuhe", Color.html(s.get("schuhe", "#3a2a20")))
			mat.set_shader_parameter("kurz", 1.0 if s.get("kurz", true) else 0.0)
			mi.set_surface_override_material(0, mat)
			koerper = mat
		elif n.begins_with("Haar_") or n == "Bart" or n == "Brauen":
			mi.visible = n == "Brauen" or n == haar or (n == "Bart" and s.get("bart", false))
			if mi.visible:
				if haarmat == null:
					haarmat = (mi.mesh.surface_get_material(0) as StandardMaterial3D).duplicate()
					haarmat.albedo_color = Color.html(s.get("haarfarbe", "#4a2f1c"))
				mi.set_surface_override_material(0, haarmat)
		elif n == "Eyebrows":
			mi.visible = false
		if not mi.visible:
			mi.free()            # die anderen Frisuren: haengen sonst unsichtbar an jedem Menschen und rechnen mit
	anim = sz.find_children("*", "AnimationPlayer", true, false)[0]
	for sk in sz.find_children("*", "Skeleton3D", true, false):
		fuesse = Fuesse.new()
		fuesse.figur = self
		sk.add_child(fuesse)
	Posen.ruhig(_art, sz)
	spiele("stehen")
	anim.seek(randf() * 2.0, true)


## kurz < 0: Aermel bleiben, wie sie sind
func kleide(hemd: String, hose: String, kurz := -1.0) -> void:
	if kurz >= 0.0:
		koerper.set_shader_parameter("kurz", kurz)
	koerper.set_shader_parameter("hemd", Color.html(hemd))
	koerper.set_shader_parameter("hose", Color.html(hose))


## Zusatzbewegungen (Schlaege, Treffer, Hinfallen) bei Bedarf dazuladen.
func _zusatz() -> void:
	if _loko.is_empty():
		_loko = Posen.hole(_art, _modell)
		anim.add_animation_library("x", _loko.lib)


## Fuer die eigene Figur: Stehen, Gehen, Joggen und Sprinten stufenlos nach echtem Tempo.
func laufe(v: float) -> void:
	_zusatz()
	if _baum == null:
		var raum := AnimationNodeBlendSpace1D.new()
		raum.min_space = 0.0
		raum.max_space = 12.0
		for i in Posen.LOKO.size():
			var k := AnimationNodeAnimation.new()
			k.animation = "x/g_" + Posen.LOKO[i]
			raum.add_blend_point(k, _loko.v[i], -1, StringName(Posen.LOKO[i]))
		raum.sync = true
		var b := AnimationNodeBlendTree.new()
		b.add_node("raum", raum)
		b.add_node("takt", AnimationNodeTimeScale.new())
		b.connect_node("takt", 0, "raum")
		# Laufen, Springen und die Haltungen an den Greifarmen gehen weich ineinander ueber
		var wahl := AnimationNodeTransition.new()
		wahl.xfade_time = 0.16
		b.add_node("wahl", wahl)
		wahl.add_input("lauf")
		b.connect_node("wahl", 0, "takt")
		for i in ZUSTAND.size():
			var k := AnimationNodeAnimation.new()
			k.animation = ZUSTAND[i]
			b.add_node("z%d" % i, k)
			b.add_node("t%d" % i, AnimationNodeTimeScale.new())
			b.connect_node("t%d" % i, 0, "z%d" % i)
			wahl.add_input("z%d" % i)
			b.connect_node("wahl", i + 1, "t%d" % i)
		b.connect_node("output", 0, "wahl")
		_baum = AnimationTree.new()
		_baum.tree_root = b
		anim.get_parent().add_child(_baum)
		_baum.anim_player = _baum.get_path_to(anim)
		_baum.root_node = _baum.get_path_to(anim.get_node(anim.root_node))
		_baum.active = false
		_weich = preload("res://figuren/uebergang.gd").new()
		_weich.active = false
		fuesse.get_parent().add_child(_weich)
		fuesse.get_parent().move_child(_weich, 0)
	if not _baum.active:
		if jetzt.begins_with("x/schlag"):
			_weich.beginne()
		_baum.active = true
		jetzt = "?"
	if jetzt != "":
		jetzt = ""
		_baum.set("parameters/wahl/transition_request", "lauf")
	var stufen: Array = _loko.v
	v = minf(v, stufen[-1] * 1.15 + maxf(0.0, v - 8.0) * 0.3)      # sehr schnell (Anzug): schnellere, aber auch weitere Schritte
	_baum.set("parameters/raum/blend_position", minf(v, stufen[-1]))
	# Durchlaeufe je Sekunde: Tempo durch Schrittweg, damit die Fuesse nicht rutschen
	var takt: float = 1.0 / _loko.lang[0]
	for i in range(1, stufen.size()):
		if v <= stufen[i] or i == stufen.size() - 1:
			var t := clampf((v - stufen[i - 1]) / (stufen[i] - stufen[i - 1]), 0.0, 1.2)
			var a: float = takt if i == 1 else 1.0 / _loko.lang[i - 1]
			takt = lerpf(a, v / (stufen[i] * _loko.lang[i]) if i == stufen.size() - 1 and v > stufen[i] else 1.0 / _loko.lang[i], t)
			break
	_baum.set("parameters/takt/scale", takt)


## Springen, fliegen, haengen, getragen werden: weich aus dem Laufen heraus. tempo = wie schnell bewegt.
func zustand(name: String, tempo := 1.0) -> void:
	if _baum == null or not _baum.active:
		laufe(0.0)
	var i := ZUSTAND.find(name)
	_baum.set("parameters/t%d/scale" % i, tempo)
	if jetzt != name:
		jetzt = name
		_baum.set("parameters/wahl/transition_request", "z%d" % i)


## Gehen oder Rennen im wahren Tempo (m/s), passend zur Schrittlaenge.
func geh(v: float) -> void:
	_zusatz()
	var i := 1 if v < 2.2 else (2 if v < 4.6 else 3)
	spiele(Posen.LOKO[i], v / _loko.v[i])


## Auf dem Roller sitzen (Punkte relativ zum Fahrzeug).
func reite(huefte: Vector3, fuss: Vector3, hand: Vector3) -> void:
	_zusatz()
	anim.get_animation_library("x").add_animation("reiten", Posen.reiten(_modell, huefte, fuss, hand)) if not anim.has_animation("x/reiten") else null
	spiele("x/reiten")


## Schlag, Treffer, Sturz: einmal abspielen.
func einmal(name: String, tempo := 1.0) -> void:
	_zusatz()
	if _baum:
		_baum.active = false
	jetzt = "x/" + name
	anim.play(jetzt, 0.06)
	anim.speed_scale = tempo
	anim.seek(0.0, true)


## Die Bewegung ein Stueck weiter. Eine einmalige (hinfallen, Schlag) bleibt kurz vor ihrem Ende stehen: laeuft sie
## wirklich aus, rechnet Godot jedes Bild alles neu, das kostet zwanzigmal so viel (viele Liegende = Ruckeln).
func weiter(dt: float) -> void:
	if not anim.is_playing():
		return
	var rest := anim.current_animation_length - anim.current_animation_position
	var weg := dt * anim.speed_scale
	if rest > weg + 0.003 or anim.get_animation(anim.current_animation).loop_mode != Animation.LOOP_NONE:
		anim.advance(dt)
	elif rest > 0.004 and weg > 0.0:
		anim.advance((rest - 0.003) / anim.speed_scale)


func halt(an: bool) -> void:
	anim.speed_scale = 0.0 if an else 1.0


func spiele(name: String, tempo := 1.0) -> void:
	if _baum and _baum.active:
		_baum.active = false
		jetzt = ""
	if name != jetzt:
		jetzt = name
		anim.play(name, 0.2)
	anim.speed_scale = tempo
