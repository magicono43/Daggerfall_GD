extends SceneTree
## Deliberate authoring only. Read-only pinned DFU/classic inputs; no pixels copied.
const Formats = preload("res://scripts/data/actor_input_formats.gd")
var source := "C:/Games/Daggerfall/arena2"
var reference := ProjectSettings.globalize_path("res://../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Utility/EnemyBasics.cs")
var entries: Array = []
var headers := {}
var inventory: Array = []
var profile_count := 0
var image_count := 0
var corrections: Array = []
static func matches(pattern: String, text: String) -> Array:
	var regex := RegEx.new(); regex.compile(pattern)
	return regex.search_all(text)
static func field(text: String, name: String, fallback := "") -> String:
	var found := matches("\\b"+name+"\\s*=\\s*([^,\\r\\n]+)",text)
	return found[0].get_string(1).strip_edges() if not found.is_empty() else fallback
func frame_id(archive: int, record: int, frame: int) -> String:
	var prefix: String = {255:"rat",488:"knight",399:"watch"}.get(archive,"mobile-"+str(archive)) if record < 20 else "mobile-"+str(archive)
	return "%s-%d-%d" % [prefix,record,frame]
func read_archive(archive: int) -> Dictionary:
	if headers.has(archive): return headers[archive]
	var file := "TEXTURE.%03d" % archive
	var raw := FileAccess.get_file_as_bytes(source.path_join(file))
	assert(raw.size() >= 26,"Missing classic archive "+file)
	var count := raw.decode_u16(0); var records: Array = []
	assert(count > 0 and count <= 256 and raw.size() >= 26+count*20)
	for record in count:
		var start := raw.decode_s32(28+record*20)
		assert(start >= 0 and start+28 <= raw.size())
		var width := raw.decode_s16(start+4); var height := raw.decode_s16(start+6)
		var frames := raw.decode_u16(start+20); var sx := raw.decode_s16(start+24); var sy := raw.decode_s16(start+26)
		assert(width > 0 and height > 0 and frames > 0 and frames <= 256)
		records.append({"frames":frames,"size":[(width+int(width*sx/256.0))*0.025,(height+int(height*sy/256.0))*0.025]})
	var result := {"file":file,"sha256":Formats.sha256(raw),"records":records}
	headers[archive] = result
	for record in records.size():
		# Preserve the existing public frame identities and definitions.
		if archive in [255,488,399] and record < 20: continue
		for frame in int(records[record].frames):
			entries.append({"id":frame_id(archive,record,frame),"value":{"schema":"enemy-visuals-v1","kind":"image","source":{"kind":"classic","archive":archive,"record":record,"frame":frame},"world_size":records[record].size,"pivot":[0.5,1.0],"provenance":{"source":file,"sha256":result.sha256,"mapping":"Pinned DFU EnemyBasics/DaggerfallMobileUnit; MIT Daggerfall Workshop; visual catalog only"}}})
			image_count += 1
	return result
static func sequence(text: String, name: String) -> Array:
	var found := matches("\\b"+name+"\\s*=\\s*new int\\[\\]\\s*\\{([^}]+)\\}",text)
	var result: Array = []
	if not found.is_empty():
		for value in found[0].get_string(1).split(",",false):
			var token: String = value.strip_edges()
			# The pinned C# initializer subtracts one. Godot int("4 -1")
			# would concatenate digits and silently select nonexistent slot 41.
			if token == "4 -1" and name == "PrimaryAttackAnimFrames3" and field(text,"ID") == "24":
				result.append(3)
			elif token.is_valid_int():
				result.append(int(token))
			else:
				push_error("Unsupported frame expression in "+name+": "+token)
				return []
	return result
func profile(id: String, archive: int, enemy: int, label: String, idle: bool, flying: bool, attack: Array) -> void:
	var data := read_archive(archive); var states := {}; var strike := attack.find(-1)
	assert(strike > 0,"Source primary sequence lacks a qualified visible marker: "+id)
	var frames: Array = attack.filter(func(f: int): return f >= 0)
	for state in ["idle","move","attack","hurt"]:
		var directions: Array = []
		for direction in 8:
			var offset: int = [0,1,2,3,4,3,2,1][direction]
			var base: int = {"idle":15 if idle else 0,"move":0,"attack":5,"hurt":10}[state]
			if label in ["Ghost","Wraith","Slaughterfish"] and state == "idle": base = 0
			var record := base+offset
			if archive == 483 and state == "idle" and direction in [1,7]: record = 11
			assert(record < data.records.size(),id+" record "+str(record))
			var values: Array = frames.duplicate() if state == "attack" else range(int(data.records[record].frames))
			if label == "Slaughterfish" and state in ["idle","move"] and values.size() > 2:
				for frame in range(values.size()-2,0,-1): values.append(frame) # Ping-pong without duplicated endpoints.
			var images: Array = []
			for frame in values:
				var selected: int = frame
				if frame >= data.records[record].frames:
					# Pinned Vampire Ancient diagonal attack has five frames while the
					# shared source sequence names six. Explicit replaceable correction.
					assert(archive == 285 and record == 6 and frame == 5 and data.records[record].frames == 5 and data.sha256 == "8e5012f4a4e0eb132db25443db8e68d0e3f180a4c2e39f1551808aadba0332d9")
					selected = 4
					corrections.append({"profile":id,"archive":archive,"record":record,"frame":frame,"replacement":selected,"source_sha256":data.sha256,"reason":"Hold last available diagonal frame; source sequence and exact intake retained"})
				images.append(frame_id(archive,record,selected))
			var mirror := direction > 4
			if enemy == 0 and state == "idle": mirror = direction in [1,2,3]
			if label in ["Ghost","Wraith"] and state in ["idle","move","attack"]: mirror = direction in [2,5,7]
			directions.append({"images":images,"mirror":mirror,"strike":strike if state == "attack" else 0})
		var move_loop: bool = state == "move" or (state == "idle" and (not idle or label in ["Ghost","Wraith","Slaughterfish"]))
		states[state] = {"directions":directions} if state == "attack" else {"fps":10 if state in ["idle","move"] and flying else 6 if move_loop else 4,"directions":directions}
	if enemy == 29:
		# DFU always faces the player after transformation. The attack
		# sequence below uses the primary damage marker only for AV timing.
		var transformation := []
		var winged := []
		var strike_frames := []
		for record in [23,22]:
			for i in 9: transformation.append(frame_id(archive,record,i))
		for i in 8: winged.append(frame_id(archive,21,i))
		for i in 3: strike_frames.append(frame_id(archive,20,i))
		states.transform = {"directions":[{"images":transformation,"mirror":false,"strike":0}],"fps":6}
		states.winged = {"directions":[{"images":winged,"mirror":false,"strike":0}],"fps":6}
		states["winged-attack"] = {"directions":[{"images":strike_frames,"mirror":false,"strike":2}]}
		states["winged-cast"] = {"directions":[{"images":strike_frames+[frame_id(archive,20,3)],"mirror":false,"strike":2}]}
	entries.append({"id":id,"value":{"schema":"enemy-visuals-v1","kind":"profile","scale":1.0,"sampling":"nearest","states":states,"hurt_blood":true,"death":"omit","provenance":{"source":data.file,"sha256":data.sha256,"classic_id":enemy,"corrections":corrections.filter(func(c: Dictionary): return c.profile == id),"mapping":"Pinned DFU primary sequence, first damage marker only as visual phase boundary; no additional gameplay callbacks"}}})
	profile_count += 1
func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--classic-source="): source = arg.trim_prefix("--classic-source=")
		if arg.begins_with("--reference="): reference = arg.trim_prefix("--reference=")
	var bytes := FileAccess.get_file_as_bytes(reference); assert(not bytes.is_empty())
	var text := bytes.get_string_from_utf8()
	for match_value in matches("new MobileEnemy\\(\\)\\s*\\{([\\s\\S]*?)\\n\\s*\\},",text):
		var block: String = match_value.get_string(1); var enemy := int(field(block,"ID"))
		var prefix := text.substr(0,match_value.get_start()); var comments := prefix.strip_edges().split("\n")
		var label := comments[-1].strip_edges().trim_prefix("//").strip_edges()
		var male := field(block,"MaleTexture"); var female := field(block,"FemaleTexture")
		var profiles := {"male":"none","female":"none"}; var attack := sequence(block,"PrimaryAttackAnimFrames")
		var details := {"classic_id":enemy,"label":label,"profiles":profiles,"sequences":{},"flags":{}}
		for name in ["HasIdle","Behaviour","HasRangedAttack1","HasRangedAttack2","HasSpellAnimation","HasSeducerTransform1","HasSeducerTransform2"]: details.flags[name] = field(block,name,"false")
		for name in ["PrimaryAttackAnimFrames","PrimaryAttackAnimFrames2","PrimaryAttackAnimFrames3","PrimaryAttackAnimFrames4","PrimaryAttackAnimFrames5","RangedAttackAnimFrames","SpellAnimFrames"]:
			var frames := sequence(block,name)
			if not frames.is_empty(): details.sequences[name] = frames
		if not male.is_empty():
			for gender in ["male","female"]:
				var archive := int(male if gender == "male" else female)
				read_archive(archive)
				var name := "classic-%d-%s" % [enemy,gender]
				if gender == "female" and male == female: profiles[gender] = profiles.male; continue
				if enemy == 0: name = "rat"
				elif enemy in [140,143,144,145] and gender == "male": name = "knight"
				elif enemy == 146: name = "watch"
				else: profile(name,archive,enemy,label,field(block,"HasIdle") == "true",field(block,"Behaviour") == "MobileBehaviour.Flying",attack)
				profiles[gender] = name
		entries.append({"id":"classic-"+str(enemy),"value":{"schema":"enemy-visuals-v1","kind":"appearance","classic_id":enemy,"label":label,"profiles":profiles,"provenance":{"source":"DFU EnemyBasics.cs","sha256":Formats.sha256(bytes),"license":"MIT; Daggerfall Workshop","scope":"Visual selector only; no canonical gameplay archetype inferred","omission":"Unused Horse has no mobile textures" if male.is_empty() else ""}}})
		inventory.append(details)
	# An assertion in a nested GDScript function only returns that function.
	# Revalidate the complete product before replacing authored outputs.
	var adapter := preload("res://scripts/data/enemy_visuals.gd").new()
	var records := {}
	for entry in JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/visuals.json")).entries+entries:
		var reason := adapter.validate_record(entry.id,entry.value)
		if not reason.is_empty() or records.has(entry.id): push_error("Invalid authored catalog: "+entry.id+" "+reason); quit(1); return
		records[entry.id] = {"value":entry.value,"identity":{},"winner":{}}
	var issues := adapter.validate_references({"av.enemy-visuals:catalog":{"records":records}})
	if inventory.size() != 62 or headers.size() != 59 or profile_count != 73 or image_count != 3704 or not issues.is_empty(): push_error("Incomplete authored catalog: "+JSON.stringify(issues)); quit(1); return
	var file := FileAccess.open("res://content/npc/classic_visuals.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"domain":"av.enemy-visuals","path":"catalog","operation":"add","entries":entries},"\t")+"\n"); file.close()
	var archives := {}
	for archive in headers: archives[str(archive)] = headers[archive]
	file = FileAccess.open("res://content/npc/classic_visual_inventory.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"schema":"classic-enemy-visual-inventory-v1","source_sha256":Formats.sha256(bytes),"appearances":inventory,"archives":archives,"corrections":corrections,"new_images":image_count,"new_profiles":profile_count,"new_records":entries.size(),"pending":"Seducer transformation and winged states use records 23 to 20. Other auxiliary records and alternate multi-marker sequences remain source inventory. All archive frames are addressable images."},"\t")+"\n"); file.close()
	print(JSON.stringify({"appearances":inventory.size(),"archives":headers.size(),"new_images":image_count,"new_profiles":profile_count,"new_records":entries.size()}))
	quit()
