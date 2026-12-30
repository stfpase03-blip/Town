extends SceneTree
## Wie lange braucht eine Zelle, wie viele Dreiecke hat die Stadt?

func _initialize() -> void:
	var Plan := load("res://stadt/plan.gd")
	var Block := load("res://stadt/block.gd")
	var Netz := load("res://bau/netz.gd")
	var gross := 0
	var fein := 0
	for z in Plan.alle():
		var n = Netz.new()
		n.klein = Netz.new()
		var t := Time.get_ticks_msec()
		Block.baue(z, n)
		gross += n.idx.size() / 3
		fein += n.klein.idx.size() / 3
		print(z, ": ", Time.get_ticks_msec() - t, " ms  ", n.idx.size() / 3, " + ", n.klein.idx.size() / 3, "  Baeume ", n.baeume.size() + n.klein.baeume.size())
	print("Dreiecke gross %d, Kleinteile %d" % [gross, fein])
	quit()
