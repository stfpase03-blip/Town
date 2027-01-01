extends SceneTree
## Packt alle kurzen Toene und Stimmen fertig aus (gebacken/toene.bin). Ein .ogg muss bei jedem Abspielen neu
## geoeffnet werden, das kostet so viel wie alle Menschen zusammen und haelt den Kampf auf.
## Nach jedem neuen oder geaenderten kurzen Ton: godot --headless --audio-driver Dummy -s tools/toene.gd (und hochladen)

const Klang := preload("res://kern/klang.gd")


func _initialize() -> void:
	var aus := {}
	var summe := 0
	for name: String in Klang.namen():
		var ogg: AudioStreamOggVorbis = load("res://ton/%s.ogg" % name)
		var rate := int(AudioServer.get_mix_rate())
		var pb := ogg.instantiate_playback()
		pb.start(0.0)
		var bild: PackedVector2Array = pb.mix_audio(1.0, int(ogg.get_length() * rate))
		var pcm := PackedByteArray()
		pcm.resize(bild.size() * 2)
		for i in bild.size():
			pcm.encode_s16(i * 2, clampi(roundi((bild[i].x + bild[i].y) * 0.5 * 32767.0), -32768, 32767))
		var w := AudioStreamWAV.new()
		w.format = AudioStreamWAV.FORMAT_16_BITS
		w.mix_rate = rate
		w.data = pcm
		var datei := "user://ton.wav"
		w.save_to_wav(datei)
		var q := AudioStreamWAV.load_from_file(datei, {"compress/mode": 2})       # QOA: ein Fuenftel so gross
		assert(q != null and absf(q.get_length() - ogg.get_length()) < 0.05)
		aus[name] = [q.format, q.mix_rate, q.data]
		summe += q.data.size()
	var f := FileAccess.open(Klang.FERTIG, FileAccess.WRITE)
	f.store_var(aus)
	f.close()
	print("Toene: ", aus.size(), ", ", snappedf(summe / 1e6, 0.1), " MB")
	quit()
