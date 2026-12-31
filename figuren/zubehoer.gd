extends RefCounted
## Kleine Sachen an Menschen: Flasche, Zigarette, Dose in der rechten Hand.
## Keine Kopfbedeckungen (Wunsch des Besitzers).
## Alles in Metern der Figur in Ruhehaltung gezeichnet und dann fest an den Knochen gehaengt.

const Netz := preload("res://bau/netz.gd")
const Material_ := preload("res://bau/material.gd")

static var _netze := {}


## Zubehoer an die Figur haengen. art: "flasche", "dose", "kippe"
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
		"kippe":
			n.rolle(Vector3(0, 0.035, 0.05), 0.0055, 0.0055, 0.075, Color(0.93, 0.92, 0.88), Netz.GLATT, Netz.MATT, 5, Basis(Vector3.RIGHT, 0.9))
			n.rolle(Vector3(0, 0.08, 0.108), 0.0065, 0.0065, 0.012, Color(1.0, 0.4, 0.1), Netz.GLATT, Netz.LEUCHT, 5, Basis(Vector3.RIGHT, 0.9))
	_netze[name] = n.netz(Material_.welt)
	return _netze[name]
