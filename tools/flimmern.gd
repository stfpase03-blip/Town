extends SceneTree
## Sucht Flaechen, die genau aufeinander liegen und verschieden aussehen (die flimmern).

func _initialize() -> void:
	var Plan := load("res://stadt/plan.gd")
	var Block := load("res://stadt/block.gd")
	var Netz := load("res://bau/netz.gd")
	var ebenen := {}      # [Achse, Richtung, Hoehe in mm] -> [[Rect2, Farbe, Art], ...]
	for z in Plan.alle():
		var gross = Netz.new()
		gross.klein = Netz.new()
		Block.baue(z, gross)
		for n in [gross, gross.klein] + ([gross.mittel] if gross.mittel else []):
			for i in range(0, n.idx.size() - 5, 6):
				var p: Array = []
				for k in 6:
					p.append(n.v[n.idx[i + k]])
				var nor: Vector3 = n.n[n.idx[i]]
				var achse := nor.abs().max_axis_index()
				if absf(nor[achse]) < 0.999:
					continue
				var u := (achse + 1) % 3
				var w := (achse + 2) % 3
				var r := Rect2(p[0][u], p[0][w], 0, 0)
				var eben := true
				var ecken := [PackedVector2Array(), PackedVector2Array()]      # die zwei Dreiecke
				for k in 6:
					var q: Vector3 = p[k]
					ecken[k / 3].append(Vector2(q[u], q[w]))
					r = r.expand(Vector2(q[u], q[w]))
					eben = eben and absf(q[achse] - p[0][achse]) < 0.0005
				# Unterseiten auf dem Boden sieht niemand
				if eben and not (achse == 1 and nor.y < 0.0 and p[0].y < 0.05):
					var key := [achse, int(signf(nor[achse])), roundi(p[0][achse] * 1000.0)]
					ebenen.get_or_add(key, []).append([r, n.c[n.idx[i]], int(n.uv[n.idx[i]].x) * 100 + int(n.uv[n.idx[i]].y), ecken])
	var treffer := {}
	for key in ebenen:
		var l: Array = ebenen[key]
		l.sort_custom(func(a, b): return a[0].position.x < b[0].position.x)
		for i in l.size():
			var j := i + 1
			while j < l.size() and l[j][0].position.x < l[i][0].end.x:
				var s: Rect2 = l[i][0].intersection(l[j][0])
				var a: Color = l[i][1]
				var b: Color = l[j][1]
				if s.size.x > 0.02 and s.size.y > 0.02 and (l[i][2] != l[j][2] or absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.04) and _deckt(l[i][3], l[j][3]):
					var was := "Achse %d Hoehe %.2f" % [key[0], key[2] / 1000.0] if key[0] == 1 else "Wand (Achse %d)" % key[0]
					treffer[was] = int(treffer.get(was, 0)) + 1
					if OS.get_environment("ZEIG") != "" and treffer[was] <= 3:
						print(was, " ", s, " ", a.to_html(false), "/", b.to_html(false), " art ", l[i][2], "/", l[j][2], "  ", l[i][0], l[j][0])
				j += 1
	var summe := 0
	for k in treffer:
		summe += treffer[k]
	print("Flimmerstellen: ", summe, "  ", treffer)
	quit()


## Ueberdecken sich die Dreiecke wirklich (nicht nur ihre Rechtecke)?
func _deckt(a: Array, b: Array) -> bool:
	for x: PackedVector2Array in a:
		for y: PackedVector2Array in b:
			for f in Geometry2D.intersect_polygons(x, y):
				var g := 0.0
				for k in f.size():
					g += f[k].cross(f[(k + 1) % f.size()]) * 0.5
				if absf(g) > 0.0004:
					return true
	return false
