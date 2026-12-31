extends SceneTree
## Zerlegt mann.glb und frau.glb in Koerperteile mit Schnittflaechen: modelle/figuren/teile_mann.res, teile_frau.res
## godot --headless -s tools/figur/teile.gd

# Knochen, an dem das Teil haengt (Ursprung) -> Anfang der Namen, die dazugehoeren
const TEILE := {
	"Head": ["Head", "neck"],
	"spine_03": ["spine_02", "spine_03", "clavicle"],
	"pelvis": ["pelvis", "spine_01", "root"],
	"upperarm_l": ["upperarm_l"], "upperarm_r": ["upperarm_r"],
	"lowerarm_l": ["lowerarm_l", "hand_l", "index", "middle", "ring", "pinky", "thumb"], "lowerarm_r": ["lowerarm_r", "hand_r", "index", "middle", "ring", "pinky", "thumb"],
	"thigh_l": ["thigh_l"], "thigh_r": ["thigh_r"],
	"calf_l": ["calf_l", "foot_l", "ball"], "calf_r": ["calf_r", "foot_r", "ball"],
}
const FLEISCH := Color(0.34, 0.03, 0.03)
const DUNKEL := Color(0.17, 0.012, 0.014)
const BEIN := Color(0.80, 0.70, 0.55)


func _initialize() -> void:
	for art in ["mann", "frau"]:
		var sz: Node3D = load("res://modelle/figuren/%s.glb" % art).instantiate()
		root.add_child(sz)
		var sk: Skeleton3D = sz.find_children("*", "Skeleton3D", true, false)[0]
		for m: MeshInstance3D in sz.find_children("*", "MeshInstance3D", true, false):
			if m.name.to_lower().begins_with("superhero"):
				var r: Resource = load("res://figuren/teile.gd").new()
				r.netze = _schneide(m, sk)
				print(art, " ", ResourceSaver.save(r, "res://modelle/figuren/teile_%s.res" % art, ResourceSaver.FLAG_COMPRESS))
		sz.free()
	quit()


func _teil(name: String) -> String:
	for t: String in TEILE:
		for a: String in TEILE[t]:
			if name.begins_with(a) and (not a in ["index", "middle", "ring", "pinky", "thumb", "ball"] or name.ends_with(t.right(2))):
				return t
	return "pelvis"


func _schneide(m: MeshInstance3D, sk: Skeleton3D) -> Dictionary:
	var a := m.mesh.surface_get_arrays(0)
	var ort: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var gew: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var kn: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var je := kn.size() / ort.size()
	var zu := {}
	for i in m.skin.get_bind_count():
		var n := m.skin.get_bind_name(i)
		zu[i] = _teil(n if n != "" else sk.get_bone_name(m.skin.get_bind_bone(i)))
	var von: Array = []
	for i in ort.size():
		var s := {}
		for k in je:
			var t: String = zu[kn[i * je + k]]
			s[t] = s.get(t, 0.0) + gew[i * je + k]
		var best := ""
		for t in s:
			if best == "" or s[t] > s[best]:
				best = t
		von.append(best)
	var drei := {}
	var ind: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in range(0, ind.size(), 3):
		var t: String = von[ind[i]]
		if von[ind[i + 1]] == von[ind[i + 2]]:
			t = von[ind[i + 1]]
		if not drei.has(t):
			drei[t] = []
		drei[t].append([ind[i], ind[i + 1], ind[i + 2]])
	var aus := {}
	for t: String in TEILE:
		aus[t] = _netz(a, ort, drei[t], sk.get_bone_global_rest(sk.find_bone(t)).origin, t, sk)
	return aus


func _netz(a: Array, ort: PackedVector3Array, drei: Array, null_: Vector3, name: String, sk: Skeleton3D) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var neu := {}
	var kanten := {}
	var ecke := func(i: int) -> Vector3i: return Vector3i((ort[i] * 5000.0).round())
	for d in drei:
		for i: int in d:
			if not neu.has(i):
				neu[i] = neu.size()
				st.set_normal(a[Mesh.ARRAY_NORMAL][i])
				st.set_uv(a[Mesh.ARRAY_TEX_UV][i])
				st.set_color(a[Mesh.ARRAY_COLOR][i])
				st.add_vertex(ort[i] - null_)
			st.add_index(neu[i])
		for k in 3:
			var p: Vector3i = ecke.call(d[k])
			var q: Vector3i = ecke.call(d[(k + 1) % 3])
			if kanten.has([q, p]):
				kanten.erase([q, p])
			else:
				kanten[[p, q]] = [ort[d[k]], ort[d[(k + 1) % 3]]]
	var netz := st.commit()
	# Schnittflaechen: offene Raender zu Ringen verbinden, zur Mitte hin fuellen
	var f := SurfaceTool.new()
	f.begin(Mesh.PRIMITIVE_TRIANGLES)
	var weiter := {}
	for k in kanten:
		weiter[k[0]] = [k[1], kanten[k][0]]
	var mitte_teil := Vector3.ZERO
	for i in neu:
		mitte_teil += ort[i]
	mitte_teil /= neu.size()
	var ringe := 0
	while not weiter.is_empty():
		var start: Vector3i = weiter.keys()[0]
		var ring: Array = []
		var k := start
		while weiter.has(k):
			ring.append(weiter[k][1])
			var n: Vector3i = weiter[k][0]
			weiter.erase(k)
			k = n
		if ring.size() < 8:
			continue
		var m := Vector3.ZERO
		for p: Vector3 in ring:
			m += p
		m /= ring.size()
		var gr := 0.0
		for p: Vector3 in ring:
			gr += p.distance_to(m) / ring.size()
		if gr < 0.02:
			continue              # Augen und Mund, keine Schnitte
		ringe += 1
		var nach := (m - mitte_teil).normalized()
		var mitte := m + nach * gr * 0.12 - null_
		for i in ring.size():
			var p: Vector3 = ring[i] - null_
			var q: Vector3 = ring[(i + 1) % ring.size()] - null_
			# zweiter Ring: Fleisch steht wulstig und zerfetzt vor
			var pi := p.lerp(mitte, 0.4) + nach * gr * (0.3 + 0.5 * sin(i * 2.1))
			var qi := q.lerp(mitte, 0.4) + nach * gr * (0.3 + 0.5 * sin((i + 1) % ring.size() * 2.1))
			for e in [[p, DUNKEL], [pi, FLEISCH], [q, DUNKEL], [q, DUNKEL], [pi, FLEISCH], [qi, FLEISCH], [pi, FLEISCH], [mitte, DUNKEL], [qi, FLEISCH]]:
				f.set_color(e[1])
				f.add_vertex(e[0])
		# Knochen schaut heraus
		var dick := clampf(gr * 0.3, 0.013, 0.026)
		var quer := nach.cross(Vector3.RIGHT if absf(nach.x) < 0.7 else Vector3.UP).normalized()
		var hoch := nach.cross(quer)
		var spitz := mitte + nach * gr * 0.9
		for i in 6:
			var u := quer * cos(i * TAU / 6) + hoch * sin(i * TAU / 6)
			var w := quer * cos((i + 1) * TAU / 6) + hoch * sin((i + 1) * TAU / 6)
			var lu := nach * dick * (0.9 if i % 2 else -0.6)
			var lw := nach * dick * (0.9 if (i + 1) % 2 else -0.6)
			for e in [mitte + u * dick, spitz + u * dick + lu, mitte + w * dick, mitte + w * dick, spitz + u * dick + lu, spitz + w * dick + lw, spitz + u * dick + lu, spitz - nach * dick, spitz + w * dick + lw]:
				f.set_color(BEIN)
				f.add_vertex(e)
	f.generate_normals()
	netz = f.commit(netz)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = false
	mat.roughness = 0.35
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	netz.surface_set_material(1, mat)
	print("  %s: %d Ecken, %d Dreiecke, %d Schnitte, %s" % [name, neu.size(), drei.size(), ringe, netz.get_aabb()])
	return netz
