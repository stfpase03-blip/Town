extends RefCounted
## Alles, was die Greifarme packen und werfen koennen. In der Stadt steht es als MultiMesh
## (sehr billig); erst beim Packen wird daraus ein eigener Gegenstand (stadt/wurfding.gd).

const Netz := preload("res://bau/netz.gd")
const Material_ := preload("res://bau/material.gd")

const EISEN := Color(0.11, 0.13, 0.12)
# Groesse, Klang beim Aufprall, Gewicht (schwer fliegt weniger weit)
const ARTEN := {
	"muelleimer": {"gr": Vector3(0.66, 1.1, 0.66), "ton": "blech_mittel", "schwer": 1.0},
	"zeitung": {"gr": Vector3(0.45, 1.02, 0.4), "ton": "blech_mittel", "schwer": 1.05},
	"haustonne": {"gr": Vector3(0.6, 1.05, 0.6), "ton": "blech_mittel", "schwer": 1.0},
	"kiste": {"gr": Vector3(0.7, 0.7, 0.7), "ton": "holz_krach", "schwer": 0.95},
	"fass": {"gr": Vector3(0.6, 0.9, 0.6), "ton": "blech_mittel", "schwer": 1.1},
	"container": {"gr": Vector3(1.16, 1.45, 2.28), "ton": "blech_schwer", "schwer": 1.3},
}

static var _netze := {}


## Form eines Gegenstands, Mitte im Ursprung. Die Farbe kommt je Stueck dazu (weiss = wird gefaerbt).
static func netz(art: String) -> ArrayMesh:
	if _netze.has(art):
		return _netze[art]
	var n := Netz.new()
	var w := Color.WHITE
	match art:
		"muelleimer":
			n.rolle(Vector3(0, -0.55, 0), 0.28, 0.32, 0.95, Color(0.16, 0.3, 0.22), Netz.BLECH, Netz.MATT, 10)
			n.rolle(Vector3(0, 0.4, 0), 0.35, 0.18, 0.15, EISEN, Netz.GLATT, Netz.METALL, 10)
		"zeitung":
			n.kiste(Vector3(0, 0.11, 0), Vector3(0.45, 0.8, 0.4), w, Netz.BLECH, Netz.MATT, 0.0)
			n.kiste(Vector3(0, 0.24, 0.21), Vector3(0.34, 0.34, 0.02), Color(0.75, 0.77, 0.78), Netz.GLATT, Netz.MATT, 0.0)
			n.kiste(Vector3(0, -0.4, 0), Vector3(0.12, 0.22, 0.12), EISEN, Netz.GLATT, Netz.MATT, 0.0)
		"haustonne":
			n.kiste(Vector3(0, -0.03, 0), Vector3(0.56, 0.98, 0.56), w, Netz.BLECH, Netz.MATT, 0.0)
			n.kiste(Vector3(0, 0.49, 0), Vector3(0.6, 0.07, 0.6), Color(0.6, 0.6, 0.6), Netz.BLECH, Netz.MATT, 0.0)
		"kiste":
			n.kiste(Vector3.ZERO, Vector3(0.66, 0.66, 0.66), Color(0.6, 0.45, 0.26), Netz.BRETTER, Netz.MATT, 0.0)
			for s in [-1.0, 1.0]:
				for t in [-1.0, 1.0]:
					n.kiste(Vector3(s * 0.31, 0, t * 0.31), Vector3(0.09, 0.7, 0.09), Color(0.45, 0.32, 0.18), Netz.BRETTER, Netz.MATT, 0.0)
		"fass":
			n.rolle(Vector3(0, -0.45, 0), 0.29, 0.29, 0.9, w, Netz.BLECH, Netz.MATT, 10)
			for y in [-0.45, -0.16, 0.12, 0.39]:
				n.rolle(Vector3(0, y, 0), 0.31, 0.31, 0.06, Color(0.7, 0.7, 0.7), Netz.GLATT, Netz.METALL, 10)
		"container":
			n.kiste(Vector3(0, 0.02, 0), Vector3(1.1, 1.2, 2.2), w, Netz.BLECH, Netz.MATT, 0.0)
			n.kiste(Vector3(-0.03, 0.67, 0), Vector3(1.12, 0.1, 2.24), Color(0.6, 0.6, 0.6), Netz.BLECH, Netz.MATT, 0.0)
			for z in [-0.9, 0.9]:
				n.kiste(Vector3(0, -0.645, z), Vector3(0.9, 0.16, 0.14), EISEN, Netz.GLATT, Netz.MATT, 0.0)
			for z in [-0.55, 0.55]:
				n.kiste(Vector3(-0.57, 0.1, z), Vector3(0.05, 0.9, 0.08), Color(0.7, 0.7, 0.7), Netz.BLECH, Netz.MATT, 0.0)
	_netze[art] = n.netz(Material_.welt)
	return _netze[art]


## Haengt alle Dinge einer Zelle an und gibt die Liste zurueck:
## [{art, ort, lage, farbe, mm, nr, form}], art "" = schon weggenommen.
static func stelle(liste: Array, knoten: Node3D, weit: float) -> Array:
	var aus: Array = []
	var je := {}
	for d in liste:
		je.get_or_add(d[0], []).append(d)
	for art in je:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = netz(art)
		mm.instance_count = je[art].size()
		var gr: Vector3 = ARTEN[art].gr
		var fest := StaticBody3D.new()
		fest.collision_layer = 16 if gr.y <= 1.2 else 8
		fest.collision_mask = 0
		var form := BoxShape3D.new()
		form.size = gr
		for i in je[art].size():
			var d: Array = je[art][i]
			mm.set_instance_transform(i, d[1])
			mm.set_instance_color(i, d[2])
			var f := CollisionShape3D.new()
			f.shape = form
			f.transform = d[1]
			fest.add_child(f)
			aus.append({"art": art, "ort": (d[1] as Transform3D).origin, "lage": d[1], "farbe": d[2], "mm": mm, "nr": i, "form": f})
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = weit
		knoten.add_child(mi)
		knoten.add_child(fest)
	return aus
