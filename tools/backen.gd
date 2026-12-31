extends SceneTree
## Rechnet alle Zellen der Stadt und die feinen Autos fertig aus (Ordner gebacken/).
## Nach jeder Aenderung in stadt/ oder bau/: godot --headless -s tools/backen.gd  (und gebacken/ mit hochladen)

const Plan := preload("res://stadt/plan.gd")
const Stadt := preload("res://stadt/stadt.gd")
const Auto := preload("res://stadt/auto.gd")
const Gebacken := preload("res://stadt/gebacken.gd")


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Gebacken.ORDNER))
	var st := Stadt.new()
	var alle := Plan.alle()
	var summe := 0
	for i in range(0, alle.size(), 4):
		var auf: Array = []
		for z in alle.slice(i, i + 4):
			var n: RefCounted = st._neues_netz()
			auf.append([z, n, WorkerThreadPool.add_task(Stadt._baue.bind(z, n), true)])
		for a in auf:
			WorkerThreadPool.wait_for_task_completion(a[2])
			summe += Gebacken.schreibe_zelle(a[0], a[1])
	Auto.rechne_fein()
	var autos := {}
	for a in Auto.ARTEN:
		autos[a] = Auto.fein(a)
	summe += Gebacken.schreibe_autos(autos)
	summe += Gebacken.schreibe_innen(load("res://stadt/innen.gd").alle())
	var f := FileAccess.open(Gebacken.ORDNER + "stempel.txt", FileAccess.WRITE)
	f.store_string(Gebacken.stempel())
	f.close()
	print("gebacken: ", alle.size(), " Zellen, ", snappedf(summe / 1e6, 0.1), " MB")
	st.free()
	quit()
