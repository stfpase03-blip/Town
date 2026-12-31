extends "res://tools/menschen.gd"
## Pruefung Blut: Faust, Greifarm, Wurf an die Wand, Lache, Spur, wieder sauber.
## godot --headless --fixed-fps 60 -s tools/blut.gd   (OUT=ordner mit Bildschirm: Nahaufnahmen)

var nah: Camera3D


func _initialize() -> void:
	spiel = load("res://start.tscn").instantiate()
	root.add_child(spiel)
	schritte = [[_fausthieb, 90], [_arm, 560], [_wand, 300], [_viele, 300]]


func _zu(p: Vector3, von: Vector3) -> void:
	if nah == null:
		nah = Camera3D.new()
		nah.fov = 50
		root.add_child(nah)
	nah.position = p + von
	nah.look_at(p)
	nah.current = true


func _zahl() -> int:
	return spiel.blut._mm.visible_instance_count


func _fausthieb(b: int) -> void:
	if b == 0:
		_hin(Vector3(-52.2, 0.2, 20), PI)
		_arme(false)
		_einer(1.1)
		spiel.blut.leere()
	if b in [30, 48, 66]: _knopf("schlagen")
	if b == 43:
		_zu(wer.position + Vector3.UP * 1.2, Vector3(1.6, 0.3, 1.8))
		_foto("faust")
	if b == 89:
		_pruef("Faust: Flecken", _zahl() >= 2 and wer.blut > 0.3, "%d, verletzt %.2f" % [_zahl(), wer.blut])


func _arm(b: int) -> void:
	if b == 0:
		_hin(Vector3(-54.2, 0.2, 20), PI)
		_arme(true)
		_einer(2.5)
		spiel.blut.leere()
	if b == 40: _knopf("schlagen")
	if b == 150:
		_zu(wer.position + Vector3.UP * 0.2, Vector3(1.8, 1.7, 1.6))
		_foto("liegt")
	if b == 165:
		_zu(wer.position + Vector3.UP * 0.2, Vector3(0.6, 3.2, 1.0))
		_foto("oben")
	if b == 100: merk.vor = _zahl()
	if b == 559:
		_zu(wer.position + Vector3.UP * 0.9, Vector3(1.9, 0.9, 1.6))
		_foto("steht_auf")
		_pruef("Greifarm: stark verletzt, Spur beim Fliehen", wer.blut > 0.4 and _zahl() > merk.vor, "%d -> %d" % [merk.vor, _zahl()])


func _wand(b: int) -> void:
	if b == 0:
		_hin(Vector3(-54.0, 0.2, 30), PI * 0.5)
		_einer(1.5)
		wer._frisch()
		_pruef("wieder sauber", wer.blut == 0.0, wer.blut)
		spiel.blut.leere()
	if b == 5:
		wer.position = Vector3(-55.0, 1.2, 30)
		wer.werfen(Vector3(24, 3, 0))
	if b in [40, 200]:
		_zu(Vector3(-50.5, 1.2, 30), Vector3(-4.5, 1.0, 2.6))
		_foto("wand")
	if b == 200: _pruef("Aufprall an der Wand", _zahl() >= 2 and wer.blut > 0.3, "%d, verletzt %.2f" % [_zahl(), wer.blut])


## Viel auf einmal: nie mehr Flecken als erlaubt, Rechenzeit.
func _viele(b: int) -> void:
	if b == 0:
		spiel.menschen.soll = 40
		merk.max = 0.0
	if b > 60 and b % 10 == 0:
		var t := Time.get_ticks_usec()
		for i in mini(5, spiel.menschen.liste.size()):
			spiel.menschen.liste[(b / 10 + i) % spiel.menschen.liste.size()].schlag(Vector3(8, 4, 2), true, 0.9)
		merk.max = maxf(merk.max, (Time.get_ticks_usec() - t) / 1000.0)
	if b == 299:
		_pruef("nie zu viele Flecken", _zahl() <= spiel.blut.FLECKEN, _zahl())
		_pruef("fuenf Treffer auf einmal", merk.max < 6.0, "%.1f ms" % merk.max)
