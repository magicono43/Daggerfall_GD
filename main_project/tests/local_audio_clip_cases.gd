extends SceneTree
## Focused actual classic metadata conversion and source resolution boundary.
func _initialize() -> void:
	var classic := preload("res://scripts/data/classic_access.gd").new()
	var checked := classic.prepare("C:/Games/Daggerfall/arena2")
	var checks := {}
	checks.readers = checked.ok and classic.activate(checked).ok
	for ordinal in [91,92,106,108,309,330,347]:
		var resolved := preload("res://scripts/av/audio_clip.gd").resolve(ordinal,classic)
		checks[str(ordinal)] = resolved.ok
		if not resolved.ok: print(JSON.stringify({"ordinal":ordinal,"result":resolved}))
		else:
			checks[str(ordinal)+"-metadata"] = resolved.stream.mix_rate == 11025 and not resolved.stream.stereo and resolved.stream.get_length() > 0
			if ordinal in [106,347]:
				var raw := classic.read_record("DAGGER.SND",{"ordinal":ordinal})
				var pcm: PackedByteArray = resolved.stream.data
				var exact: bool = raw.ok and raw.identity == (374 if ordinal == 106 else 91) and raw.bytes.size() == (1287 if ordinal == 106 else 2519) and pcm.size() == raw.bytes.size()*2
				if exact:
					for i in raw.bytes.size():
						if pcm.decode_s16(i*2) != (int(raw.bytes[i])-128)*256: exact = false; break
				checks[str(ordinal)+"-full-pcm"] = exact
	classic.dispose()
	var ok: bool = checks.values().all(func(v): return v)
	print(JSON.stringify({"schema":"local-audio-clip-cases-v1","ok":ok,"checks":checks}))
	quit(0 if ok else 1)
