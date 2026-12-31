extends SceneTree
## Sucht in den begehbaren Haeusern (stadt/innen.gd) Flaechen, die genau oder fast (unter 4 mm) aufeinander liegen und
## verschieden aussehen (die flackern). Prueft jede Mischung, die kern/haeuser.gd zusammenstellt.
## godot --headless -s tools/flimmern_innen.gd ; ZEIG=zahl = so viele Beispiele je Mischung

const Innen := preload("res://stadt/innen.gd")


func _initialize() -> void:
	var a := Innen.alle()
	var mischungen := []
	for s in 12:
		mischungen.append([["treppe_%d" % (s % 3), 0.0], ["schmutz_%d" % s, 0.0], ["nummer_%d" % s, 0.0], ["treppe_%d" % (s % 3), 3.0], ["eingang_%d_%d" % [s % 3, s % 4], 0.0]])
	for s in 3:
		mischungen.append([["dach_%d" % s, 0.0], ["schmutz_%d" % (s + 3), 0.0]])
	for i in Innen.RAEUME.size():
		for seite: int in [-1, 1]:
			mischungen.append([["treppe_0", 0.0], ["wohnung_%d" % i, 0.0], ["worte_%d_%d" % [i, seite], 0.0]])
	for l: String in Innen.LAEDEN:
		mischungen.append([["laden_" + l, 0.0]])
	for v: String in preload("res://stadt/villa_innen.gd").HAEUSER:
		mischungen.append([[v, 0.0]])
	for v: String in preload("res://stadt/laden_innen.gd").HAEUSER:
		mischungen.append([[v, 0.0]])
	var summe := 0
	for m: Array in mischungen:
		var namen := []
		var ebenen := {}
		for e: Array in m:
			if not a.has(e[0]):
				continue
			namen.append(e[0])
			var n: RefCounted = a[e[0]].n
			var gespiegelt: bool = String(e[0]).begins_with("wohnung") and String(m[-1][0]).ends_with("-1")
			for t: RefCounted in [n, n.klein, n.mittel]:
				if t != null and t != n or t == n:
					_sammle(t, e[1], gespiegelt, String(e[0]), ebenen)
		var hier := _zaehle(ebenen)
		summe += hier.size()
		if not hier.is_empty():
			print(hier.size(), "  ", namen)
			for k in mini(hier.size(), int(OS.get_environment("ZEIG"))):
				print("      ", hier[k])
	print("Flimmern innen: ", summe)
	quit()


func _sammle(n: RefCounted, hoch: float, spiegel: bool, name: String, ebenen: Dictionary) -> void:
	for i in range(0, n.idx.size(), 3):
		var p: Array = []
		for k in 3:
			var q: Vector3 = n.v[n.idx[i + k]] + Vector3(0, hoch, 0)
			p.append(Vector3(-q.x, q.y, q.z) if spiegel else q)
		var nor: Vector3 = n.n[n.idx[i]]
		if spiegel:
			nor.x = -nor.x
		var achse := nor.abs().max_axis_index()
		if absf(nor[achse]) < 0.999:
			continue
		var u := (achse + 1) % 3
		var w := (achse + 2) % 3
		var ecken := PackedVector2Array()
		var r := Rect2(p[0][u], p[0][w], 0, 0)
		for q: Vector3 in p:
			ecken.append(Vector2(q[u], q[w]))
			r = r.expand(Vector2(q[u], q[w]))
		var f := floori(p[0][achse] / 0.004)
		for b in [f, f + 1]:
			ebenen.get_or_add([achse, int(signf(nor[achse])), b], []).append([r, n.c[n.idx[i]], ecken, p[0][achse], name, int(n.uv[n.idx[i]].x)])


func _zaehle(ebenen: Dictionary) -> Array:
	var aus := []
	var schon := {}
	for key: Array in ebenen:
		var l: Array = ebenen[key]
		if key[0] == 1 and key[1] < 0 and l[0][3] < 0.12:
			continue          # Unterseiten am Boden
		for i in l.size():
			for j in range(i + 1, l.size()):
				var a: Array = l[i]
				var b: Array = l[j]
				var c: Color = a[1]
				var d: Color = b[1]
				if absf(a[3] - b[3]) > 0.004 or not a[0].intersects(b[0]) or (a[5] == b[5] and absf(c.r - d.r) + absf(c.g - d.g) + absf(c.b - d.b) < 0.04):
					continue
				var g := 0.0
				for f in Geometry2D.intersect_polygons(a[2], b[2]):
					for k in f.size():
						g += f[k].cross(f[(k + 1) % f.size()]) * 0.5
				if absf(g) < 0.0008:
					continue
				var text := "Achse %d bei %.3f / %.3f  %s  %s %s  %s %s  Flaeche %.4f" % [key[0] * key[1], a[3], b[3], a[0].intersection(b[0]), a[4], c.to_html(false), b[4], d.to_html(false), absf(g)]
				if not schon.has(text):
					schon[text] = true
					aus.append(text)
	return aus
