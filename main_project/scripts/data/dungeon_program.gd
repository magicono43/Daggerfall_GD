extends RefCounted
## Immutable source program for one generated visit. The physical motion plan
## and this dispatch graph share occurrence keys, never object addresses.
const Hash = preload("res://scripts/data/variant_resolution.gd")
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const ANSWERS := {
	4:["bow","bow arrow","crossbow","bows","crossbows"],6:["one","1"],
	23:["benefactor","the benefactor"],24:["shut up","shutup","shaddup"],
	64:["yes","ok","i agree","y","agreed","done","fine","okay","sure","yep"]}
const COMMANDS := [9,11,12,14,16,17,18,20,21,22,23,24,25,26,28,29,30,31,99]
const DOORS := [16,17,18,20]

static func patch_reason(patches: Variant) -> String:
	if not patches is Dictionary or patches.size() > 1024: return "Expected occurrence action overrides."
	for key: String in patches:
		var patch: Variant = patches[key]
		if key.get_slice_count("/") != 2 or not patch is Dictionary or not N.integer(patch.get("kind"),1,99):
			return "Expected placement/record and original action kind."
		if int(patch.kind) > 8 and int(patch.kind) not in COMMANDS: return "Expected a supported source action."
		for field: String in patch:
			var v: Variant = patch[field]
			match field:
				"kind": pass
				"trigger":
					if not N.integer(v,0,10) or int(v) not in [0,1,2,3,5,6,8,9,10]: return "Unknown action trigger."
				"flag":
					if int(patch.kind) not in [12,30,31] or not N.integer(v,0,63): return "Invalid classic story flag."
				"when":
					if not v is Dictionary or v.size() != 2 or not N.integer(v.get("flag"),0,63) or not v.get("set") is bool:
						return "Expected a classic flag and its required boolean value."
				"motion_axis":
					if int(patch.kind) not in [1,8] or not v is Dictionary or v.size() != 2 or not N.integer(v.get("raw"),7,255) or not N.integer(v.get("use"),1,6):
						return "Expected the exceptional raw axis and an explicit replacement."
				"spell":
					if int(patch.kind) != 9 or not N.integer(v,0,255): return "Invalid classic trap spell."
				"damage":
					if int(patch.kind) not in [21,22,23,24,25,28] or not N.integer(v,0,255): return "Invalid trap amount."
				"text":
					if int(patch.kind) not in [11,12,29,30,99] or not v is String or v.strip_edges().is_empty() or v.length() > 2048: return "Invalid action text."
				"answers":
					if int(patch.kind) not in [12,30] or not v is Array or v.is_empty() or v.size() > 64 or v.any(func(a): return not a is String or a.strip_edges().is_empty() or a.length() > 20 or a.contains("\n") or a.contains("\r")): return "Invalid riddle answers."
				_: return "Unsupported dungeon action override."
		if int(patch.kind) == 30 and patch.has("text") != patch.has("answers"):
			return "A gated control requires a question and accepted answers."
	return ""

static func compile_program(provider: RefCounted, owner: RefCounted, placements: Array, blocks: Dictionary, selected: Dictionary, overrides: Dictionary) -> Dictionary:
	var ops := {}
	var pending := {}
	var required := {}
	for p: Dictionary in placements:
		var block: Dictionary = blocks[p.block].definition
		if block.get("mode") == "authored": continue
		var records := {}
		for r: Dictionary in block.records:
			records[r.id] = r
			if r.has("unused_action") or r.get("action",{}).get("kind",0) != 0:
				required[p.id+"/"+r.id] = true
		for r: Dictionary in block.records:
			var action: Dictionary = r.get("action",{})
			var kind := int(action.get("kind",0))
			if kind == 0 or r.type not in ["flat","model"] or r.has("resource"): continue
			var key: String = p.id+"/"+r.id
			if kind not in COMMANDS and (kind < 1 or kind > 8): continue
			var patch: Dictionary = overrides.get(key,{})
			if int(patch.get("kind",kind)) != kind: return invalid(key,"Changed original action kind.")
			var flat: bool = r.type == "flat"
			var door: bool = r.get("door_metadata",{}).get("candidate",false)
			var target: String = action.target
			if not target.is_empty() and not records.has(target): return invalid(key,"Missing original action target.")
			var index := int(r.get("sound_index",0))
			var trigger := int(r.flags if flat else r.trigger_starting_lock)
			var op := {"key":key,"model":r.get("model_id",0),"kind":kind,"index":index,"door":door,"flat":flat,
				"trigger":int(patch.get("trigger",trigger)),"source":Hash.digest(r),"origin":(Frame.placement(p)*Frame.pose(r.transform)).origin,
				"axis":int(r.magnitude if flat else action.axis),"amount":int(action.get("magnitude",r.get("magnitude",0))),
				"link":p.id+"/"+target if not target.is_empty() else "","patch":patch}
			if patch.has("motion_axis") and (not r.has("action_axis_metadata") or op.axis != int(patch.motion_axis.raw)):
				return invalid(key,"Motion correction no longer matches the source axis.")
			if door and patch.has("when"): return invalid(key,"Gate the control, not an ordinary leaf.")
			if kind == 31 or patch.has("flag"):
				op.flag = int(patch.get("flag",op.axis))
				if op.flag < 0 or op.flag >= 64: continue
			if kind == 14:
				if target.is_empty(): continue
				op.destination = Frame.placement(p)*Frame.pose(records[target].transform)
				op.destination_hash = Hash.digest(records[target])
			elif kind == 12 or (kind == 30 and patch.has("answers")):
				if kind == 30 and target.is_empty(): return invalid(key,"Question requires a successor.")
				op.kind = 12
				op.answers = patch.get("answers",ANSWERS.get(index,[]))
				if op.answers.is_empty(): continue
			elif kind == 29:
				# DFU has no Dialogue delegate. Preserve the normal successor
				# and require explicit content for an actual message.
				if not patch.has("text"): op.reference = "dialogue-without-handler"
			elif kind in [16,17] and not door:
				# GetDoor() fails on a TRP. Do not borrow a nearby door.
				op.reference = "missing-lock-component"
			elif kind in DOORS and not door:
				# DFU adds DaggerfallActionDoorSpecial to non-door open/close models.
				if flat or kind not in [18,20]: continue
				op.special = true
			elif kind <= 8:
				if r.has("action_axis_metadata") and not patch.has("motion_axis") and r.action_axis_metadata.dfu_baseline == "zero-motion-vector":
					# DFU still activates the next object and occupies the
					# original duration. This does not qualify an unknown axis.
					op.reference = "zero-motion-vector"
					op.wait = float(action.duration)/20.0
				elif flat:
					if kind not in range(2,8) or op.axis <= 0 or op.axis > 255: continue
				elif not selected.has(key):
					var motion: Dictionary = provider._motion(owner,r,patch.get("motion_axis",{}))
					if not motion.ok: return motion
					if not motion.has("value"): continue
					op.motion = motion.value
			# An exceptional motion axis stays pending. An amount or a
			# variable index on a non-motion opcode is not a rotation axis.
			ops[key] = op
	# Reject the whole incoming path to an unresolved action or a cycle.
	# An inert marker is a valid endpoint, particularly for Teleport.
	for key: String in ops:
		var at := key
		var path := []
		while ops.has(at):
			if at in path or path.size() >= 64:
				pending[key] = true
				break
			path.append(at)
			at = ops[at].link
		if not ops.has(at) and required.has(at): pending[key] = true
	for key: String in pending: ops.erase(key)
	for key: String in overrides:
		if not ops.has(key): return invalid(key,"Missing executable override target.")
	for key: String in ops:
		var op: Dictionary = ops[key]
		if op.flat or op.door or selected.has(key): continue
		var spec := {"key":key,"model":op.model,"action":op.kind,"trigger":op.trigger,"link":"",
			"program_source":op.source,"program_link":op.link,"sweep_contacts":[]}
		if op.has("motion"): spec.motion = op.motion; op.erase("motion")
		if op.patch.has("motion_axis"): spec.motion_axis = op.patch.motion_axis
		selected[key] = spec
	return {"ok":true,"secrets":selected.values(),"program":ops}

static func invalid(key: String, reason: String) -> Dictionary:
	return {"ok":false,"kind":"invalid_dungeon_action","key":key,"reason":reason}
