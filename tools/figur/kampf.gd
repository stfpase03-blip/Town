extends SceneTree
## Uebertraegt die Schlaege und Tritte aus seinem Projekt Fighting-Underground (echte Aufnahmen, CMU Motion Capture,
## frei nutzbar) auf meine Figur: -> modelle/figuren/anzug_kampf.res (fuer den Metallanzug, figuren/anzug.gd).
## Quelle der Aufnahmen: mocap.cs.cmu.edu. The database was created with funding from NSF EIA-0196217.
## QUELLE=/pfad/zu/fighting-underground godot --headless -s tools/figur/kampf.gd

const Ich := preload("res://figuren/ich.gd")
const ZIEL := "res://modelle/figuren/anzug_kampf.res"
const WELCHE := ["jab", "cross", "hook", "over", "upper", "low", "bolo", "kick", "push", "high", "side", "lowk", "idle"]
const KIND := {"upperarm": "lowerarm", "lowerarm": "hand", "hand": "", "thigh": "calf", "calf": "foot"}
const FINGER := ["index", "middle", "ring", "pinky", "thumb"]

var sk: Skeleton3D
var rest := {}          # Knochen -> Ruhelage im Skelett
var schritt := 2        # jedes zweite Bild (30 je Sekunde), dazwischen rechnet Godot


func _initialize() -> void:
	var q := OS.get_environment("QUELLE")
	var ben: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(q + "/a/ben.daten.json")).info
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(q + "/a/clips.daten.json"))
	var daten := Marshalls.base64_to_raw(d.daten)
	var f: Node3D = Ich.baue()
	root.add_child(f)
	f._zusatz()
	sk = f.find_children("*", "Skeleton3D", true, false)[0]
	var namen: Array = ben.bones.slice(0, 22).map(func(n): return "Head" if n == "head" else n)
	for i in sk.get_bone_count():
		rest[sk.get_bone_name(i)] = sk.get_bone_global_rest(i)
	var J := {}
	for i in ben.bones.size():
		J[ben.bones[i]] = Vector3(ben.J[i][0], ben.J[i][1], ben.J[i][2])
	# Ausgleich der Ruhelage: seine Arme haengen schraeg, meine sind ausgestreckt
	var gleich := {}
	for s in ["_l", "_r"]:
		for k in KIND:
			var mein: Vector3
			var sein: Vector3
			if k == "hand":
				mein = (rest["middle_01" + s].origin + rest["ring_01" + s].origin) * 0.5 - rest["hand" + s].origin
				sein = (J["middle_01" + s] + J["ring_01" + s]) * 0.5 - J["hand" + s]
			else:
				mein = rest[KIND[k] + s].origin - rest[k + s].origin
				sein = J[KIND[k] + s] - J[k + s]
			gleich[k + s] = Basis(Quaternion(mein.normalized(), sein.normalized()))
	var bein: float = rest.calf_l.origin.distance_to(rest.thigh_l.origin) + rest.foot_l.origin.distance_to(rest.calf_l.origin)
	var huefte: Vector3 = (rest.thigh_l.origin + rest.thigh_r.origin) * 0.5
	var faust: Animation = f.anim.get_animation("x/schlag1")
	var pfad := ""
	for t in faust.get_track_count():
		if str(faust.track_get_path(t)).ends_with(":pelvis"):
			pfad = str(faust.track_get_path(t)).get_slice(":", 0)
	var lib := AnimationLibrary.new()
	var mass := {}
	for c in d.info:
		if not c.name in WELCHE:
			continue
		var a := Animation.new()
		var n := int(c.n)
		a.length = (n - 1) / 60.0
		var spur := {}
		spur._ort = a.add_track(Animation.TYPE_POSITION_3D)
		a.track_set_path(spur._ort, NodePath(pfad + ":pelvis"))
		for k in namen:
			spur[k] = a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(spur[k], NodePath(pfad + ":" + k))
		var bilder := range(0, n, schritt)
		if bilder[-1] != n - 1:
			bilder.append(n - 1)
		var weit := 0.0
		for i: int in bilder:
			var G := []
			for k: int in 22:
				var o := int(c.o) + i * 176 + k * 8
				var w := Quaternion(daten.decode_s16(o), daten.decode_s16(o + 2), daten.decode_s16(o + 4), daten.decode_s16(o + 6)).normalized()
				var e := int(ben.par[k])
				G.append(Basis(w) if e < 0 else G[e] * Basis(w))
			var mein := {}
			for k: int in 22:
				mein[namen[k]] = G[k] * gleich.get(namen[k], Basis()) * rest[namen[k]].basis.orthonormalized()
			# Handgelenke fast gerade (ein Schlag mit krummer Hand sieht schlapp aus), Zehen wie in Ruhe
			for p in [["hand", "lowerarm", 0.75], ["ball", "foot", 1.0]]:
				for s in ["_l", "_r"]:
					var oben: Basis = mein[p[1] + s] * rest[p[1] + s].basis.orthonormalized().inverse() * rest[p[0] + s].basis.orthonormalized()
					mein[p[0] + s] = Basis(Quaternion(mein[p[0] + s].orthonormalized()).slerp(Quaternion(oben.orthonormalized()), p[2]))
			# Becken: so hoch wie bei ihm (in Beinlaengen), dann genau auf den Boden
			var hoch := daten.decode_float(int(c.po) + i * 12 + 4) * bein
			var ort: Vector3 = Vector3(huefte.x, hoch, huefte.z) + G[0] * (rest.pelvis.origin - huefte)
			var tief := 9.0
			for s in ["_l", "_r"]:
				var p := ort
				p = ort + mein.pelvis * rest.pelvis.basis.orthonormalized().inverse() * (rest["thigh" + s].origin - rest.pelvis.origin)
				for g in [["thigh", "calf"], ["calf", "foot"], ["foot", "ball"]]:
					p += mein[g[0] + s] * rest[g[0] + s].basis.orthonormalized().inverse() * (rest[g[1] + s].origin - rest[g[0] + s].origin)
					if g[1] != "calf":
						tief = minf(tief, p.y - rest[g[1] + s].origin.y)
					weit = maxf(weit, p.z)
			ort.y -= tief
			var eltern: Transform3D = sk.get_bone_global_rest(sk.get_bone_parent(sk.find_bone("pelvis")))
			a.position_track_insert_key(spur._ort, i / 60.0, eltern.affine_inverse() * ort)
			for k: String in namen:
				var b := sk.get_bone_parent(sk.find_bone(k))
				var e: Basis = mein.get(sk.get_bone_name(b), eltern.basis.orthonormalized())
				a.rotation_track_insert_key(spur[k], i / 60.0, (e.inverse() * mein[k]).get_rotation_quaternion())
		for t in faust.get_track_count():
			var k := str(faust.track_get_path(t).get_concatenated_subnames())
			if faust.track_get_type(t) == Animation.TYPE_ROTATION_3D and FINGER.any(func(x): return k.begins_with(x)):
				var t2 := a.add_track(Animation.TYPE_ROTATION_3D)
				a.track_set_path(t2, NodePath(pfad + ":" + k))
				a.rotation_track_insert_key(t2, 0.0, faust.rotation_track_interpolate(t, 0.0))
		if c.name == "idle":
			a.loop_mode = Animation.LOOP_LINEAR
		lib.add_animation("anzug_stand" if c.name == "idle" else "schlag_a_" + c.name, a)
		print(c.name, "  %.2f s  trifft bei %s  Fuss vorn %.2f m" % [a.length, c.get("hit"), weit])
	print("Gespeichert: ", ResourceSaver.save(lib, ZIEL, ResourceSaver.FLAG_COMPRESS))
	quit()
