extends RefCounted
## Fertig gerechnete Netze (Ordner gebacken/): Zellen der Stadt und feine Autos. Das iPhone braucht zum
## Rechnen Minuten, zum Lesen Sekunden. Erzeugt von tools/backen.gd - nach JEDER Aenderung in stadt/ oder bau/.

const Netz := preload("res://bau/netz.gd")
const Material_ := preload("res://bau/material.gd")
const ORDNER := "res://gebacken/"
const LISTEN := ["kisten", "duenn", "huelle", "balkone", "daecher", "dinge", "baeume", "ampeln", "flaechen", "tueren"]

static var _gut := -1              # passt gebacken/ zum Quelltext? (-1 = noch nicht geprueft)


## Pruefsumme ueber alles, woraus die Netze entstehen.
static func stempel() -> String:
	var alles := ""
	for o: String in ["res://stadt/", "res://bau/"]:
		var namen := Array(DirAccess.get_files_at(o)).filter(func(d): return d.ends_with(".gd"))
		namen.sort()
		for d: String in namen:
			alles += FileAccess.get_file_as_string(o + d).md5_text()
	return alles.md5_text()


## Beim Entwickeln: veraltete Dateien nicht benutzen. Geprueft wird nur unter Linux, nie auf dem iPhone.
static func gut() -> bool:
	if _gut < 0:
		_gut = 1
		if OS.get_environment("NEU") != "":
			_gut = 0
		elif OS.get_name() == "Linux" and stempel() != FileAccess.get_file_as_string(ORDNER + "stempel.txt"):
			_gut = 0
			push_warning("gebacken/ ist veraltet: tools/backen.gd laufen lassen")
	return _gut == 1


static func _name(z: Vector2i) -> String:
	return "%szelle_%d_%d.bin" % [ORDNER, z.x, z.y]


static func hat(z: Vector2i) -> bool:
	return gut() and FileAccess.file_exists(_name(z))


# ---------------------------------------------------------------- Netze

## Netz -> einfache Daten. Der Schatten nutzt dieselben Ecken, deshalb nur seine Dreiecke.
static func _packe(t: RefCounted) -> Array:
	var m: ArrayMesh = t.netz(null)
	if m.get_surface_count() == 0:
		return []
	var f: Dictionary = (m.get("_surfaces")[0] as Dictionary).duplicate()
	f.erase("material")
	var s := {}
	if m.shadow_mesh != null:
		s = (m.shadow_mesh.get("_surfaces")[0] as Dictionary).duplicate()
		s.erase("material")
		var ecken: PackedByteArray = s.vertex_data
		assert(ecken == (f.vertex_data as PackedByteArray).slice(0, ecken.size()))
		s.vertex_data = ecken.size()
	return [f, s]


static func _entpacke(d: Array, material: Material) -> ArrayMesh:
	var m := ArrayMesh.new()
	if d.is_empty():
		return m
	var f: Dictionary = d[0]
	var s: Dictionary = d[1]
	m.set("_surfaces", [f])
	if material != null:
		m.surface_set_material(0, material)
	if not s.is_empty():
		s.vertex_data = (f.vertex_data as PackedByteArray).slice(0, s.vertex_data)
		var sm := ArrayMesh.new()
		sm.set("_surfaces", [s])
		m.shadow_mesh = sm
	return m


static func _schreibe(datei: String, daten: Variant) -> int:
	var roh := var_to_bytes(daten)
	var f := FileAccess.open(datei, FileAccess.WRITE)
	f.store_32(roh.size())
	f.store_buffer(roh.compress(FileAccess.COMPRESSION_ZSTD))
	return f.get_position()


static func _lies(datei: String) -> Variant:
	var f := FileAccess.open(datei, FileAccess.READ)
	var gross := f.get_32()
	return bytes_to_var(f.get_buffer(f.get_length() - 4).decompress(gross, FileAccess.COMPRESSION_ZSTD))


# ---------------------------------------------------------------- Zellen und Autos

static func schreibe_zelle(z: Vector2i, n: RefCounted) -> int:
	var d := {}
	for wer in [["gross", n], ["klein", n.klein]]:
		var q: RefCounted = wer[1]
		var e := {"teile": (q.teile if not q.teile.is_empty() else [q]).map(_packe)}
		for l in LISTEN:
			e[l] = q.get(l)
		d[wer[0]] = e
	d.mittel = n.mittel.teile.map(_packe)
	return _schreibe(_name(z), d)


## Gibt dasselbe wie das Bauen, nur mit fertigen Netzen in "teile".
static func zelle(z: Vector2i) -> RefCounted:
	var d: Dictionary = _lies(_name(z))
	var n := Netz.new()
	n.klein = Netz.new()
	n.mittel = Netz.new()
	for wer in [["gross", n], ["klein", n.klein]]:
		var e: Dictionary = d[wer[0]]
		for l in LISTEN:
			wer[1].set(l, e[l])
		for t in e.teile:
			wer[1].teile.append(_entpacke(t, Material_.welt))
	for t in d.mittel:
		n.mittel.teile.append(_entpacke(t, Material_.welt))
	return n


static func schreibe_autos(alle: Dictionary) -> int:
	var d := {}
	for a in alle:
		d[a] = {}
		for name in alle[a]:
			d[a][name] = _packe(alle[a][name])
	return _schreibe(ORDNER + "autos.bin", d)


## Bausteine der Innenraeume (stadt/innen.gd): Name -> {netz, kisten, duenn, daecher, gel, lampen, licht, plaetze}
static func _innen_daten(m: Dictionary, netz: Variant) -> Dictionary:
	return {"netz": netz, "kisten": m.n.kisten, "duenn": m.n.duenn, "daecher": m.n.daecher, "gel": m.gel,
		"lampen": m.lampen, "licht": m.get("licht", []), "plaetze": m.n.plaetze}


static func schreibe_innen(alle: Dictionary) -> int:
	var d := {}
	for name in alle:
		d[name] = _innen_daten(alle[name], _packe(alle[name].n))
	return _schreibe(ORDNER + "innen.bin", d)


static func innen() -> Dictionary:
	if gut() and FileAccess.file_exists(ORDNER + "innen.bin"):
		var d: Dictionary = _lies(ORDNER + "innen.bin")
		for name in d:
			d[name].netz = _entpacke(d[name].netz, Material_.welt)
		return d
	var aus := {}
	var alle: Dictionary = load("res://stadt/innen.gd").alle()
	for name in alle:
		aus[name] = _innen_daten(alle[name], alle[name].n.netz(Material_.welt))
	return aus


## Art -> {Teil: ArrayMesh}, leer = nicht vorhanden
static func autos() -> Dictionary:
	if not gut() or not FileAccess.file_exists(ORDNER + "autos.bin"):
		return {}
	var d: Dictionary = _lies(ORDNER + "autos.bin")
	for a in d:
		for name in d[a]:
			d[a][name] = _entpacke(d[a][name], null)
	return d
