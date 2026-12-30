extends Node3D
## Aussehen eines beschaedigten Autos: Dellen an der getroffenen Stelle, gesprungene Scheiben, Haube und Tueren
## springen auf, Stossfaenger und Raeder fallen ab, der Motor raucht. Ursprung wie in auto.gd (Boden, vorn = +z).
## Vorbild: Trailerpark fahrzeuge/schaden.gd.

const Auto := preload("res://stadt/auto.gd")
const RAUCHER := 3                 # so viele rauchen hoechstens gleichzeitig

static var _netze := {}            # Art -> {Teil: ArrayMesh}
static var _rauchen := 0

var art := "limousine"
var farbe := Color.WHITE
var wert := 0.0                    # 0 heil, 1 Schrott
var mat: ShaderMaterial
var teile := {}                    # Name -> MeshInstance3D
var raeder: Array = []
var _delle: Array = []             # Vector4 (Ort, Tiefe)
var _richt: Array = []             # Vector4 (Richtung, Weite)
var _riss := Vector4.ZERO
var _aus := Vector2.ZERO
var _stufe := {"stossv": 0, "stossh": 0, "haube": 0, "tuerl": 0, "tuerr": 0}   # 0 fest, 1 lose, 2 ab
var _rauch: CPUParticles3D


static func netze(a: String) -> Dictionary:
	if not _netze.has(a):
		var aus := {}
		var f: Dictionary = Auto.fein(a)
		for name in f:
			aus[name] = f[name].netz(null)
		_netze[a] = aus
	return _netze[a]


func baue(a: String, f: Color) -> void:
	art = a
	farbe = f
	mat = ShaderMaterial.new()
	mat.shader = preload("res://shader/auto.gdshader")
	mat.set_shader_parameter("lack", Vector3(f.r, f.g, f.b))
	var n := netze(a)
	for name in n:
		var mi := MeshInstance3D.new()
		mi.mesh = n[name]
		mi.material_override = mat
		mi.visible = name in ["rumpf", "stossv", "stossh"]
		mi.visibility_range_end = 160.0
		mi.extra_cull_margin = 0.6
		if name != "rumpf":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		teile[name] = mi


## Lose Autos haben eigene Raeder (im Verkehr zeichnet sie kern/verkehr.gd).
func raeder_an(dreh := 0.0) -> void:
	for j in 4:
		var mi := MeshInstance3D.new()
		mi.mesh = Auto.rad()
		mi.position = Vector3(Auto.SPUR if j % 2 else -Auto.SPUR, Auto.RAD, Auto.RADSTAND if j < 2 else -Auto.RADSTAND)
		mi.rotation.x = dreh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 160.0
		add_child(mi)
		raeder.append(mi)


## Treffer an p (im Auto), eingedrueckt Richtung r, staerke 0..1.
## Zurueck: was gerade kaputtging: "glas" oder ein abgefallenes Teil (MeshInstance3D, nicht mehr mein Kind).
func treffer(p: Vector3, r: Vector3, staerke: float) -> Array:
	var m: Dictionary = Auto.ARTEN[art]
	var hl: float = m.lang
	p = Vector3(clampf(p.x, -0.9, 0.9), clampf(p.y, 0.35, m.hoch), clampf(p.z, -hl, hl))
	r = r.normalized() if r.length() > 0.1 else Vector3(-p.x, 0, -p.z).normalized()
	wert = minf(1.0, wert + staerke * staerke * 0.4 + staerke * 0.05)
	_beule(p, r, staerke)
	var neu: Array = []
	var vorn := p.z > hl - 0.8
	var hinten := p.z < -hl + 0.8
	if vorn and staerke > 0.25 and _aus.x < 0.5:
		_aus.x = 1.0
		neu.append("glas")
	if hinten and staerke > 0.25 and _aus.y < 0.5:
		_aus.y = 1.0
		neu.append("glas")
	if vorn:
		neu += _lose("stossv", staerke, 0.35, 0.6)
		neu += _lose("haube", staerke, 0.4, 0.85)
	if hinten:
		neu += _lose("stossh", staerke, 0.35, 0.6)
	if absf(p.z) < 1.3 and absf(p.x) > 0.55:
		neu += _lose("tuerl" if p.x > 0.0 else "tuerr", staerke, 0.4, 0.75)
	if p.y > 0.95 and staerke > 0.4:
		neu += _lose("haube", staerke, 0.4, 2.0)
	# Scheiben: springen bei Treffern oben oder bei harten Stoessen
	if staerke > (0.22 if p.y > 0.9 else 0.45):
		var alt := _riss.w
		var o := Vector3(clampf(p.x, -0.74, 0.74), maxf(p.y, 1.15), clampf(p.z, -1.0, 1.3 if art == "lieferwagen" else 0.7))
		_riss = Vector4(o.x, o.y, o.z, minf(1.0, alt + staerke * 0.6)) if alt < 0.3 else Vector4(_riss.x, _riss.y, _riss.z, minf(1.0, alt + staerke * 0.4))
		if alt < 0.05 or alt < 0.5 and _riss.w >= 0.5:
			neu.append("glas")
	if staerke > 0.5:
		for i in raeder.size():
			var rad: MeshInstance3D = raeder[i]
			if rad != null and Vector2(rad.position.x - p.x, rad.position.z - p.z).length() < 0.95 and randf() < staerke:
				raeder[i] = null
				neu.append(_ab(rad))
				break
			elif rad != null and rad.position.distance_to(p) < 1.4:
				rad.rotation.z = randf_range(-0.3, 0.3)          # Rad steht schief
	mat.set_shader_parameter("riss", _riss)
	mat.set_shader_parameter("aus", _aus)
	if wert > 0.55 and _rauch == null and _rauchen < RAUCHER:
		_rauche()
	return neu


func _beule(p: Vector3, r: Vector3, staerke: float) -> void:
	var tiefe := 0.03 + staerke * 0.36
	var weite := 0.55 + staerke * 0.95
	var i := -1
	for k in _delle.size():
		var d: Vector4 = _delle[k]
		if Vector3(d.x, d.y, d.z).distance_to(p) < 0.6 and Vector3(_richt[k].x, _richt[k].y, _richt[k].z).dot(r) > 0.3:
			var o := Vector3(d.x, d.y, d.z).lerp(p, 0.3)
			_delle[k] = Vector4(o.x, o.y, o.z, minf(0.5, d.w + tiefe * 0.45))
			_richt[k].w = maxf(_richt[k].w, weite)
			i = k
			break
	if i < 0:
		if _delle.size() < 8:
			_delle.append(Vector4.ZERO)
			_richt.append(Vector4.ZERO)
			i = _delle.size() - 1
		else:
			i = 0
			for k in 8:
				if _delle[k].w < _delle[i].w:
					i = k
			if _delle[i].w >= tiefe:
				return
		_delle[i] = Vector4(p.x, p.y, p.z, tiefe)
		_richt[i] = Vector4(r.x, r.y, r.z, weite)
	var d8: Array = _delle.duplicate()
	var r8: Array = _richt.duplicate()
	while d8.size() < 8:
		d8.append(Vector4.ZERO)
		r8.append(Vector4.ZERO)
	mat.set_shader_parameter("delle", d8)
	mat.set_shader_parameter("richt", r8)


## Teil springt auf oder faellt ab.
func _lose(name: String, staerke: float, auf: float, ab: float) -> Array:
	if not teile.has(name) or _stufe[name] == 2:
		return []
	if _stufe[name] == 1 and staerke > ab:
		_stufe[name] = 2
		var mi: MeshInstance3D = teile[name]
		teile.erase(name)
		return [_ab(mi)]
	if staerke < auf:
		return []
	_stufe[name] = 1
	var mi: MeshInstance3D = teile[name]
	mi.visible = true
	var hl: float = Auto.ARTEN[art].lang
	var dreh := Vector3(0.06, 0.05, 0.2 * (1.0 if randf() < 0.5 else -1.0))
	var angel := Vector3(0, 0.45, hl - 0.1 if name == "stossv" else 0.1 - hl)
	match name:
		"haube":
			var h: Array = Auto.HAUBE.get(art, Auto.HAUBE[""])
			angel = Vector3(0, 0.3 + (h[0][1] - 0.3) * (1.21 if art == "gelaende" else 1.0) + 0.02, h[0][0])
			dreh = Vector3(-randf_range(0.25, 0.75), 0, 0.03)
			teile.loch.visible = true
		"tuerl", "tuerr":
			var t: Array = Auto.TUER.get(art, Auto.TUER[""])
			var s := 1.0 if name == "tuerl" else -1.0
			angel = Vector3(s * t[3], 0.6, t[0])
			dreh = Vector3(0, -s * randf_range(0.35, 1.0), s * 0.04)
	var b := Basis.from_euler(dreh)
	mi.transform = Transform3D(b, angel - b * angel)
	return []


func _ab(mi: MeshInstance3D) -> MeshInstance3D:
	mi.set_meta("lage", mi.global_transform)
	mi.visible = true
	remove_child(mi)
	return mi


func _rauche() -> void:
	_rauchen += 1
	_rauch = preload("res://stadt/truemmer.gd").rauch()
	_rauch.position = Vector3(0, 0.95, Auto.ARTEN[art].lang - 0.7)
	add_child(_rauch)


func _notification(was: int) -> void:
	if was == NOTIFICATION_PREDELETE and _rauch != null:
		_rauchen -= 1
