extends MeshInstance3D
## Das Riesenbild ueber den Garagen am Koloss (glatte Betonwand vor der Platte, 224 m lang, von einer Treppe geteilt).
## Bild: texturen/wandbild.jpg, vier Zeilen zu je 56 m (malen: tools/wandbild/malen.js). Fest ist die Wand in koloss.gd.

const Plan := preload("res://stadt/plan.gd")
const Koloss := preload("res://stadt/koloss.gd")
const Material_ := preload("res://bau/material.gd")
const ZEILE := 56.0


func _init() -> void:
	name = "Wandbild"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3(0, 0, -1))
	# von vorn (Norden) gesehen laeuft es von links nach rechts: Osten zuerst
	var lauf := 0.0
	for s: Vector2 in [Vector2(Plan.KOLOSS_HALB, Plan.FREITREPPE.end.x), Vector2(0.0, -Plan.KOLOSS_HALB)]:
		var u := s.x
		while u > s.y + 0.01:
			var zeile := floorf(lauf / ZEILE + 0.0001)
			var stueck := minf((zeile + 1.0) * ZEILE - lauf, u - s.y)
			var a := lauf / ZEILE - zeile
			var b := a + stueck / ZEILE
			# je Zeile oben und unten ein Bildpunkt Abstand zur Nachbarzeile
			var o := (zeile + 0.002) / 4.0
			var t := (zeile + 0.998) / 4.0
			var ecken := [[u, Plan.PLATTE, a, o], [u - stueck, Plan.PLATTE, b, o], [u - stueck, Koloss.BILD_AB, b, t], [u, Koloss.BILD_AB, a, t]]
			for i: int in [0, 1, 2, 0, 2, 3]:
				st.set_uv(Vector2(ecken[i][2], ecken[i][3]))
				st.add_vertex(Vector3(Plan.KOLOSS.x + float(ecken[i][0]), ecken[i][1], Plan.KOLOSS.y + Plan.PLATTE_V))
			u -= stueck
			lauf += stueck
	mesh = st.commit()
	Material_.laden()
	var m := ShaderMaterial.new()
	m.shader = preload("res://shader/wandbild.gdshader")
	m.set_shader_parameter("bild", preload("res://texturen/wandbild.jpg"))
	m.set_shader_parameter("tex", Material_.welt.get_shader_parameter("tex"))
	material_override = m
