extends RefCounted
## Kleine Sachen an Menschen: Flasche, Zigarette, Dose in der rechten Hand.
## Keine Kopfbedeckungen (Wunsch des Besitzers).
## Alles in Metern der Figur in Ruhehaltung gezeichnet und dann fest an den Knochen gehaengt.

const Netz := preload("res://bau/netz.gd")
const Material_ := preload("res://bau/material.gd")

static var _netze := {}


## Zubehoer an die Figur haengen. art: "flasche", "dose", "kippe", Waffen: "keule", "rohr", "messer"
static func gib(figur: Node3D, art: String, farbe := Color.WHITE) -> void:
	var sk: Skeleton3D = figur.find_children("*", "Skeleton3D", true, false)[0]
	var b := BoneAttachment3D.new()
	b.name = "Zub_Hand"
	b.bone_name = "hand_r"
	sk.add_child(b)
	var m := MeshInstance3D.new()
	m.mesh = _hole(art, farbe)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 32.0
	var ruhe := sk.get_bone_global_rest(sk.find_bone(b.bone_name))
	# Skelett -> Figur (ohne ihre Groesse): so liegt oben immer oben
	var auf := Basis()
	var k: Node = sk
	while k != figur and k is Node3D:
		auf = (k as Node3D).transform.basis * auf
		k = k.get_parent()
	var mass := 1.0 / auf.get_scale().y
	var hand := ruhe.origin
	var x := (sk.get_bone_global_rest(sk.find_bone("middle_01_r")).origin - hand)
	var daumen := (sk.get_bone_global_rest(sk.find_bone("index_01_r")).origin - sk.get_bone_global_rest(sk.find_bone("pinky_01_r")).origin).normalized()
	var flaeche := x.cross(daumen).normalized()
	var seite: Vector3 = sk.get_bone_global_rest(sk.find_bone("thumb_03_r")).origin - sk.get_bone_global_rest(sk.find_bone("index_01_r")).origin
	flaeche *= signf(flaeche.dot(seite))
	# y = aus der Faust heraus zum Daumen, z = die Finger entlang
	var ziel := Basis(daumen.cross(x.normalized()).normalized(), daumen, x.normalized()).orthonormalized()
	var ort := hand + x * 0.95 + flaeche * 0.035 * mass
	m.transform = ruhe.affine_inverse() * Transform3D(ziel.scaled(Vector3.ONE * mass), ort)
	b.add_child(m)


## Am Kopf oder Hals: "brille" (Sonnenbrille), "kette" (Gold)
static func schmuck(figur: Node3D, art: String) -> void:
	var sk: Skeleton3D = figur.find_children("*", "Skeleton3D", true, false)[0]
	var frau: bool = figur._art == "frau"
	var b := BoneAttachment3D.new()
	b.name = "Zub_Schmuck_" + art
	b.bone_name = "Head" if art == "brille" else "spine_03"
	sk.add_child(b)
	var m := MeshInstance3D.new()
	m.mesh = _hole(art, Color.WHITE)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 26.0
	var ort := (Vector3(0, 1.657, 0.083) if frau else Vector3(0, 1.7, 0.09)) if art == "brille" else (Vector3(0, 1.45, -0.01) if frau else Vector3(0, 1.49, -0.005))
	var gr := 0.9 if art == "brille" else (0.92 if frau else 1.12)
	m.transform = sk.get_bone_global_rest(sk.find_bone(b.bone_name)).affine_inverse() * Transform3D(Basis.from_scale(Vector3.ONE * gr), ort)
	b.add_child(m)


static func _hole(art: String, farbe: Color) -> ArrayMesh:
	var name := art + farbe.to_html()
	if _netze.has(name):
		return _netze[name]
	var n := Netz.new()
	match art:
		"flasche":
			n.rolle(Vector3(0, -0.10, 0), 0.035, 0.035, 0.17, Color(0.16, 0.32, 0.14), Netz.GLATT, Netz.LACK, 7)
			n.rolle(Vector3(0, 0.07, 0), 0.034, 0.013, 0.05, Color(0.16, 0.32, 0.14), Netz.GLATT, Netz.LACK, 7)
			n.rolle(Vector3(0, 0.12, 0), 0.013, 0.013, 0.05, Color(0.16, 0.32, 0.14), Netz.GLATT, Netz.LACK, 6)
			n.rolle(Vector3(0, -0.05, 0), 0.0365, 0.0365, 0.08, Color(0.85, 0.8, 0.65), Netz.GLATT, Netz.MATT, 7, Basis(), false)
		"dose":
			n.rolle(Vector3(0, -0.06, 0), 0.034, 0.034, 0.13, farbe, Netz.GLATT, Netz.METALL, 8)
		"keule":
			var holz := Color(0.62, 0.42, 0.22)
			n.rolle(Vector3(0, -0.13, 0), 0.026, 0.026, 0.025, holz, Netz.GLATT, Netz.LACK, 8)
			n.rolle(Vector3(0, -0.105, 0), 0.016, 0.017, 0.24, Color(0.12, 0.12, 0.13), Netz.GLATT, Netz.MATT, 8)
			n.rolle(Vector3(0, 0.135, 0), 0.017, 0.033, 0.3, holz, Netz.GLATT, Netz.LACK, 9)
			n.rolle(Vector3(0, 0.435, 0), 0.033, 0.034, 0.22, holz, Netz.GLATT, Netz.LACK, 9)
			n.kugel(Vector3(0, 0.655, 0), Vector3(0.034, 0.016, 0.034), holz, Netz.GLATT, Netz.LACK, 9, 5)
		"rohr":
			var rost := Color(0.42, 0.4, 0.39)
			n.rolle(Vector3(0, -0.12, 0), 0.018, 0.018, 0.72, rost, Netz.GLATT, Netz.METALL, 8)
			n.rolle(Vector3(0, 0.56, 0), 0.027, 0.027, 0.07, Color(0.5, 0.28, 0.16), Netz.GLATT, Netz.METALL, 8)
		"stock":
			# ausziehbarer Schlagstock
			n.rolle(Vector3(0, -0.1, 0), 0.02, 0.02, 0.22, Color(0.07, 0.07, 0.08), Netz.GLATT, Netz.MATT, 8)
			n.rolle(Vector3(0, 0.12, 0), 0.015, 0.015, 0.24, Color(0.16, 0.17, 0.19), Netz.GLATT, Netz.METALL, 8)
			n.rolle(Vector3(0, 0.36, 0), 0.011, 0.011, 0.22, Color(0.2, 0.21, 0.23), Netz.GLATT, Netz.METALL, 8)
			n.kugel(Vector3(0, 0.58, 0), Vector3(0.018, 0.018, 0.018), Color(0.2, 0.21, 0.23), Netz.GLATT, Netz.METALL, 6, 4)
		"saebel":
			n.kiste(Vector3(0, -0.02, 0), Vector3(0.024, 0.2, 0.034), Color(0.93, 0.92, 0.88), Netz.GLATT, Netz.LACK, 0.0)
			n.kiste(Vector3(0, 0.088, 0), Vector3(0.05, 0.014, 0.09), Color(0.85, 0.66, 0.24), Netz.GLATT, Netz.METALL, 0.0)
			n.kiste(Vector3(0, 0.32, 0.0), Vector3(0.007, 0.46, 0.042), Color(0.84, 0.86, 0.9), Netz.GLATT, Netz.METALL, 0.0)
			n.kiste(Vector3(0, 0.6, 0.008), Vector3(0.0062, 0.16, 0.036), Color(0.84, 0.86, 0.9), Netz.GLATT, Netz.METALL, 0.0, 0.0, false, Basis(Vector3.RIGHT, 0.12))
			n.kiste(Vector3(0, 0.7, 0.02), Vector3(0.0055, 0.08, 0.02), Color(0.84, 0.86, 0.9), Netz.GLATT, Netz.METALL, 0.0, 0.0, false, Basis(Vector3.RIGHT, 0.25))
		"beil":
			n.rolle(Vector3(0, -0.12, 0), 0.017, 0.015, 0.5, Color(0.5, 0.33, 0.18), Netz.GLATT, Netz.LACK, 7)
			n.kiste(Vector3(0, 0.33, 0.0), Vector3(0.03, 0.075, 0.07), Color(0.2, 0.21, 0.23), Netz.GLATT, Netz.METALL, 0.0)
			n.kiste(Vector3(0, 0.325, 0.07), Vector3(0.018, 0.11, 0.08), Color(0.2, 0.21, 0.23), Netz.GLATT, Netz.METALL, 0.0)
			n.kiste(Vector3(0, 0.32, 0.122), Vector3(0.007, 0.145, 0.035), Color(0.84, 0.86, 0.9), Netz.GLATT, Netz.METALL, 0.0)
		"hammer":
			n.rolle(Vector3(0, -0.16, 0), 0.019, 0.018, 0.86, Color(0.58, 0.4, 0.22), Netz.GLATT, Netz.LACK, 7)
			n.kiste(Vector3(0, 0.74, 0), Vector3(0.1, 0.11, 0.24), Color(0.22, 0.23, 0.25), Netz.BLECH, Netz.METALL, 0.0)
			for s in [-1.0, 1.0]:
				n.kiste(Vector3(0, 0.74, s * 0.125), Vector3(0.085, 0.095, 0.03), Color(0.55, 0.57, 0.62), Netz.GLATT, Netz.METALL, 0.0)
		"ring":
			# Schlagring: y = quer ueber die Finger, z = nach vorn
			for i in 4:
				n.kiste(Vector3(0, -0.036 + i * 0.024, 0.052), Vector3(0.026, 0.021, 0.02), Color(0.72, 0.6, 0.3), Netz.GLATT, Netz.METALL, 0.0)
			n.kiste(Vector3(0, 0, 0.038), Vector3(0.03, 0.1, 0.014), Color(0.72, 0.6, 0.3), Netz.GLATT, Netz.METALL, 0.0)
		"stein":
			n.kiste(Vector3(0, 0.02, 0.02), Vector3(0.1, 0.11, 0.1), Color(0.5, 0.49, 0.47), Netz.GLATT, Netz.MATT, 0.0, 0.2)
		"kettenhand":
			# abgerissen: Winde mit Hand, ein Stueck Kette haengt heraus
			n.rolle(Vector3(0, -0.2, 0), 0.03, 0.045, 0.06, Color(0.35, 0.05, 0.04), Netz.GLATT, Netz.LACK, 6)
			n.rolle(Vector3(0, -0.15, 0), 0.07, 0.085, 0.26, Color(0.3, 0.32, 0.36), Netz.BLECH, Netz.METALL, 8)
			n.kiste(Vector3(0, 0.2, 0), Vector3(0.11, 0.1, 0.05), Color(0.55, 0.57, 0.62), Netz.GLATT, Netz.METALL, 0.0)
			for s: float in [-0.04, 0.0, 0.04]:
				n.kiste(Vector3(s, 0.3, 0.02), Vector3(0.028, 0.13, 0.03), Color(0.3, 0.32, 0.36), Netz.GLATT, Netz.METALL, 0.0)
			for k in 4:
				n.kiste(Vector3(0.1 + k * 0.05, 0.02 - k * 0.03, 0.0), Vector3(0.06, 0.018 if k % 2 else 0.04, 0.04 if k % 2 else 0.018), Color(0.5, 0.52, 0.56), Netz.GLATT, Netz.METALL, 0.0)
		"wurfmesser":
			n.kiste(Vector3(0, -0.06, 0), Vector3(0.01, 0.11, 0.018), Color(0.12, 0.12, 0.13), Netz.GLATT, Netz.METALL, 0.0)
			n.kiste(Vector3(0, 0.06, 0), Vector3(0.008, 0.14, 0.034), Color(0.84, 0.86, 0.9), Netz.GLATT, Netz.METALL, 0.0)
			n.kiste(Vector3(0, 0.15, 0), Vector3(0.006, 0.06, 0.016), Color(0.84, 0.86, 0.9), Netz.GLATT, Netz.METALL, 0.0)
		"klinge":
			n.rolle(Vector3(0, -0.3, 0), 0.03, 0.045, 0.05, Color(0.35, 0.05, 0.04), Netz.GLATT, Netz.LACK, 6)
			n.rolle(Vector3(0, -0.26, 0), 0.064, 0.058, 0.22, Color(0.3, 0.32, 0.36), Netz.BLECH, Netz.METALL, 8)
			n.kiste(Vector3(0, 0.22, 0), Vector3(0.014, 0.54, 0.085), Color(0.84, 0.86, 0.9), Netz.GLATT, Netz.METALL, 0.0)
			n.kiste(Vector3(0, 0.53, 0), Vector3(0.01, 0.1, 0.045), Color(0.84, 0.86, 0.9), Netz.GLATT, Netz.METALL, 0.0)
		"sprungbein":
			n.rolle(Vector3(0, 0.26, 0), 0.045, 0.03, 0.05, Color(0.35, 0.05, 0.04), Netz.GLATT, Netz.LACK, 6)
			n.rolle(Vector3(0, -0.12, 0), 0.062, 0.09, 0.38, Color(0.3, 0.32, 0.36), Netz.BLECH, Netz.METALL, 8)
			n.kiste(Vector3(0, -0.2, 0.01), Vector3(0.07, 0.2, 0.022), Color(0.55, 0.57, 0.62), Netz.GLATT, Netz.METALL, 0.0, 0.0, false, Basis(Vector3.RIGHT, -0.3))
			n.kiste(Vector3(0, -0.3, 0.12), Vector3(0.07, 0.2, 0.022), Color(0.55, 0.57, 0.62), Netz.GLATT, Netz.METALL, 0.0, 0.0, false, Basis(Vector3.RIGHT, -1.3))
		"metallarm":
			# abgerissen (figuren/metall.gd)
			n.rolle(Vector3(0, -0.18, 0), 0.03, 0.045, 0.06, Color(0.35, 0.05, 0.04), Netz.GLATT, Netz.LACK, 6)
			n.rolle(Vector3(0, -0.13, 0), 0.08, 0.115, 0.24, Color(0.3, 0.32, 0.36), Netz.BLECH, Netz.METALL, 8)
			n.rolle(Vector3(0, 0.1, 0), 0.125, 0.125, 0.05, Color(0.55, 0.57, 0.62), Netz.GLATT, Netz.METALL, 8)
			for s: float in [-0.05, 0.0, 0.05]:
				n.kiste(Vector3(s * 1.2, 0.22, 0.07), Vector3(0.045, 0.17, 0.05), Color(0.3, 0.32, 0.36), Netz.BLECH, Netz.METALL, 0.0)
			n.kiste(Vector3(0, 0.22, -0.07), Vector3(0.05, 0.17, 0.05), Color(0.3, 0.32, 0.36), Netz.BLECH, Netz.METALL, 0.0)
		"spinnenbein":
			n.rolle(Vector3(0, -0.6, 0), 0.05, 0.042, 0.55, Color(0.3, 0.32, 0.36), Netz.BLECH, Netz.METALL, 8)
			n.kugel(Vector3(0, -0.04, 0), Vector3(0.066, 0.066, 0.066), Color(0.55, 0.57, 0.62), Netz.GLATT, Netz.METALL, 8, 5)
			n.rolle(Vector3(0, -0.03, 0), 0.045, 0.034, 0.6, Color(0.3, 0.32, 0.36), Netz.BLECH, Netz.METALL, 8, Basis(Vector3.BACK, 0.5))
			n.rolle(Vector3(-0.29, 0.5, 0), 0.034, 0.004, 0.36, Color(0.55, 0.57, 0.62), Netz.GLATT, Netz.METALL, 6, Basis(Vector3.BACK, 0.5))
		"messer":
			n.kiste(Vector3(0, -0.005, 0), Vector3(0.018, 0.12, 0.028), Color(0.09, 0.08, 0.08), Netz.GLATT, Netz.LACK, 0.0)
			n.kiste(Vector3(0, 0.062, 0), Vector3(0.022, 0.012, 0.045), Color(0.6, 0.6, 0.62), Netz.GLATT, Netz.METALL, 0.0)
			n.kiste(Vector3(0, 0.14, 0), Vector3(0.005, 0.15, 0.028), Color(0.82, 0.84, 0.88), Netz.GLATT, Netz.METALL, 0.0)
			n.kiste(Vector3(0, 0.222, 0.004), Vector3(0.0045, 0.02, 0.015), Color(0.82, 0.84, 0.88), Netz.GLATT, Netz.METALL, 0.0)
		"kippe":
			n.rolle(Vector3(0, 0.035, 0.05), 0.0055, 0.0055, 0.075, Color(0.93, 0.92, 0.88), Netz.GLATT, Netz.MATT, 5, Basis(Vector3.RIGHT, 0.9))
			n.rolle(Vector3(0, 0.08, 0.108), 0.0065, 0.0065, 0.012, Color(1.0, 0.4, 0.1), Netz.GLATT, Netz.LEUCHT, 5, Basis(Vector3.RIGHT, 0.9))
		"sekt":
			var glas := Color(0.9, 0.93, 0.95)
			n.rolle(Vector3(0, -0.09, 0), 0.03, 0.028, 0.006, glas, Netz.GLATT, Netz.LACK, 8)
			n.rolle(Vector3(0, -0.09, 0), 0.005, 0.005, 0.12, glas, Netz.GLATT, Netz.LACK, 4)
			n.rolle(Vector3(0, 0.03, 0), 0.012, 0.028, 0.11, Color(0.95, 0.8, 0.42), Netz.GLATT, Netz.LACK, 8)
			n.rolle(Vector3(0, 0.14, 0), 0.028, 0.029, 0.03, glas, Netz.GLATT, Netz.LACK, 8)
		"handy":
			n.kiste(Vector3(0, 0.02, 0), Vector3(0.012, 0.15, 0.075), Color(0.09, 0.09, 0.1), Netz.GLATT, Netz.LACK, 0.0)
		"tasche":
			# haengt an den Fingern: z zeigt nach unten
			var f: Color = Color.html(["#8a1f3a", "#c9a06a", "#17181a", "#e8e0d2"][int(farbe.r * 97.0) % 4])
			n.kiste(Vector3(0, 0, 0.33), Vector3(0.13, 0.33, 0.24), f, Netz.GLATT, Netz.LACK, 0.03)
			n.kiste(Vector3(0, 0, 0.225), Vector3(0.135, 0.335, 0.03), f.darkened(0.2), Netz.GLATT, Netz.LACK, 0.0)
			n.kiste(Vector3(0.07, 0, 0.27), Vector3(0.012, 0.05, 0.04), Color(0.85, 0.66, 0.26), Netz.GLATT, Netz.METALL, 0.0)
			n.schlauch([Vector3(0, -0.1, 0.22), Vector3(0, -0.07, 0.04), Vector3(0, 0, -0.01), Vector3(0, 0.07, 0.04), Vector3(0, 0.1, 0.22)], 0.009, f.darkened(0.25), Netz.LACK, 5)
		"tueten":
			for i in 2:
				var x := -0.05 + i * 0.11
				var f: Color = [Color(0.96, 0.95, 0.92), Color(0.12, 0.12, 0.13)][i]
				n.kiste(Vector3(x, 0.03 * i, 0.36), Vector3(0.09, 0.28, 0.34), f, Netz.GLATT, Netz.MATT, 0.0)
				n.kiste(Vector3(x, 0.03 * i, 0.36), Vector3(0.094, 0.1, 0.06), Color(0.85, 0.66, 0.26), Netz.GLATT, Netz.METALL, 0.0)
				n.schlauch([Vector3(x, -0.06, 0.2), Vector3(0, 0, 0.0), Vector3(x, 0.08, 0.2)], 0.005, f.darkened(0.3), Netz.MATT, 4)
		"brille":
			for s in [-1.0, 1.0]:
				n.kiste(Vector3(s * 0.034, -0.002, 0.012), Vector3(0.052, 0.036, 0.008), Color(0.05, 0.05, 0.06), Netz.GLATT, Netz.LACK, 0.0, s * 0.18)
				n.kiste(Vector3(s * 0.069, 0.008, -0.035), Vector3(0.006, 0.008, 0.09), Color(0.85, 0.66, 0.26), Netz.GLATT, Netz.METALL, 0.0, s * 0.05)
			n.kiste(Vector3(0, 0.008, 0.016), Vector3(0.024, 0.007, 0.007), Color(0.85, 0.66, 0.26), Netz.GLATT, Netz.METALL, 0.0)
		"kette":
			var p := []
			for i in 13:
				var w := TAU * i / 12.0
				p.append(Vector3(sin(w) * 0.088, cos(w) * -0.045, cos(w) * 0.098 + 0.012))
			n.schlauch(p, 0.0085, Color(0.95, 0.74, 0.25), Netz.METALL, 5)
			n.kugel(Vector3(0, -0.062, 0.118), Vector3(0.02, 0.024, 0.012), Color(0.95, 0.74, 0.25), Netz.GLATT, Netz.METALL, 7, 5)
	_netze[name] = n.netz(Material_.welt)
	return _netze[name]
