extends SceneTree
## Focused read-only weapon format qualification. No session/gameplay claims.
func _initialize() -> void:
	var codec := preload("res://scripts/data/classic_image.gd").new()
	var root := "C:/Games/Daggerfall/arena2"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--classic-source="): root = argument.trim_prefix("--classic-source=")
	var count := 0
	var sources := {}
	var failures: Array = []
	for name in ["WEAPON01.CIF","WEAPON02.CIF","WEAPON04.CIF","WEAPON05.CIF","WEAPON06.CIF","WEAPON07.CIF","WEAPON08.CIF","WEAPON09.CIF","WEAPON10.CIF","WEAPON11.CIF","WEAPO101.CIF","WEAPO102.CIF","WEAPO104.CIF","WEAPO105.CIF","WEAPO106.CIF","WEAPO107.CIF","WEAPO108.CIF"]:
		var bytes := FileAccess.get_file_as_bytes(root.path_join(name))
		var first := codec.decode(bytes,name,0,0)
		if not first.ok: failures.append({"source":name,"result":first}); continue
		sources[name] = {"sha256":preload("res://scripts/data/actor_input_formats.gd").sha256(bytes),"records":first.record_count}
		for record in int(first.record_count):
			var initial := codec.decode(bytes,name,record,0)
			if not initial.ok: failures.append({"source":name,"record":record,"result":initial}); continue
			for frame in int(initial.frame_count):
				var result := codec.decode(bytes,name,record,frame)
				if not result.ok: failures.append({"source":name,"record":record,"frame":frame,"result":result})
				else: count += 1
	sources["ART_PAL.COL"] = {"sha256":preload("res://scripts/data/actor_input_formats.gd").sha256(FileAccess.get_file_as_bytes(root.path_join("ART_PAL.COL")))}
	print(JSON.stringify({"scope":"weapon-cif-decode-only","decoded_frames":count,"failures":failures,"sources":sources}))
	quit(0 if failures.is_empty() else 1)
