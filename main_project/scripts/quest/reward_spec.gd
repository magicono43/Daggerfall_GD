extends RefCounted
## A branch is a topologically ordered list. Only earlier required entries
## can be prerequisites. A payment selects one of three disjoint paths.
const IDs = preload("res://scripts/mod/package_library.gd")
const LIMIT := 64

static func integer(word: String, low := 1) -> bool:
	return word.length()<=11 and word.is_valid_int() and str(int(word))==word and int(word)>=low and int(word)<=2147483647

static func parse(words: PackedStringArray, previous: Dictionary) -> Dictionary:
	if words.size()<6 or previous.size()>=LIMIT or not IDs.valid_id(words[1]) or not IDs.valid_id(words[2]) or previous.has(words[2]): return {}
	var row := {"id":words[2],"verb":words[3],"target":words[4],"after":[],"when":"","post":false}
	var tail := 6
	match row.verb:
		"gold":
			if row.target!="player" or words.size()<7: return {}
			row.mode = words[5]
			if row.mode not in ["fixed","ranged","generated"]: return {}
			if words[6]=="auto" and row.mode=="generated": row.base = -1
			elif integer(words[6],0 if row.mode=="generated" else 1): row.base = int(words[6])
			else: return {}
			tail = 7
			if row.mode=="ranged":
				if words.size()<8 or not integer(words[7],row.base): return {}
				row.high = int(words[7])
				tail = 8
		"pay":
			if row.target!="issuer" or words.size()<8 or not integer(words[5]) or words[6] not in ["coins","tender"] or not integer(words[7],0): return {}
			row.price = int(words[5])
			row.tender = words[6]
			row.fees = int(words[7])
			if row.price+row.fees>2147483647: return {}
			tail = 8
		"standing":
			if not integer(words[5],-2147483648) or int(words[5])==0: return {}
			row.delta = int(words[5])
			row.policy = "direct"
			if words.size()>6 and words[6] in ["direct","dfu"]:
				row.policy = words[6]
				tail = 7
		"item":
			if row.target!="player" or words.size()<8 or not integer(words[6]) or int(words[6])>1024: return {}
			row.profile = words[5]
			row.quantity = int(words[6])
			row.materials = Array(words[7].split(","))
			if row.materials.size()>32: return {}
			tail = 8
		_: return {}
	for option in words.slice(tail):
		if option=="post" and row.verb=="item" and not row.post: row.post = true
		elif option.begins_with("after=") and row.after.is_empty():
			for id in option.substr(6).split(","):
				if not previous.has(id) or previous[id].post or id in row.after: return {}
				row.after.append(id)
		elif option.begins_with("when=") and row.when=="":
			var pair := option.substr(5).split(":")
			if pair.size()!=2 or previous.get(pair[0],{}).get("verb")!="pay" or pair[1] not in ["paid","unpaid","refused"]: return {}
			row.when = option.substr(5)
		else: return {}
	for id in row.after:
		if previous[id].when!="" and row.when!=previous[id].when: return {}
	if row.verb=="pay" and row.when!="": return {}
	return row

static func valid_profile(row: Dictionary, p: Dictionary) -> bool:
	if p.get("kind")!="template" or p.get("type") not in ["weapon","ammo","book","light"]: return false
	if row.quantity>1 and p.type!="ammo": return false
	if not p.styles.has("weapon" if p.type=="weapon" else "neutral"): return false
	if p.type!="weapon" and (p.type!="ammo" or p.get("materials",[]).is_empty()): return row.materials==["-"]
	var seen := {}
	for id in row.materials:
		if seen.has(id) or id not in p.materials: return false
		seen[id] = true
	return true

static func available(read, row: Dictionary) -> bool:
	var p: Dictionary = read.query("item.construction","profiles",row.profile).get("record",{}).get("value",{})
	if not valid_profile(row,p): return false
	var kind: String = "arrow" if p.type=="ammo" else p.type
	var policy: Dictionary = read.query("item.collections","policies",kind).get("record",{}).get("value",{})
	if policy.get("provider")!="builtin.ordinary-v1": return false
	var override: Dictionary = read.query("item.collections","policies","template-"+row.profile).get("record",{}).get("value",{})
	if not override.is_empty() and override.get("type")!=kind: return false
	return row.quantity==1 or override.get("eligible",policy.eligible)

static func validate(parser) -> void:
	var model: Dictionary = parser._model
	var used := {}
	var possible := {"abandoned":true}
	for task in model.tasks:
		for cmd in task.commands:
			if cmd.id=="@quest:end": possible.success = true
			if cmd.id in ["@quest:fail","@quest:forfeit"]: possible.failure = true
	for task in model.tasks:
		for i in task.commands.size():
			var cmd: Dictionary = task.commands[i]
			if cmd.id!="@quest:reward": continue
			var branch: String = cmd.args[0].value
			parser._span = parser._spans["command:%s:%d"%[task.id,i]]
			var closing: bool = task.mode=="closing"
			var endings: Array = model.get("endings",{}).values().filter(func(e):return e.task==task.id)
			if cmd.optional or used.has(branch) or task.mode not in ["entry","event","deadline","closing","rising"] or (closing and (endings.size()!=1 or task.has("interaction"))):
				parser._error("unsupported",branch,"one unconditional bundle site per branch, with one ending per closing task")
			if closing:
				for status in model.get("endings",{}):
					if model.endings[status].task==task.id and not possible.has(status):
						parser._error("unsupported",branch,"reachable ending")
				if task.commands.any(func(c):return c.role=="condition"):
					parser._error("unsupported",branch,"unconditional closing task")
			if task.commands.slice(0,i).any(func(c):return c.id in ["@quest:end","@quest:fail"]):
				parser._error("unsupported",branch,"use an ending task")
			used[branch] = closing
	for branch in model.rewards:
		var rows: Dictionary = model.rewards[branch]
		for row in rows.values():
			parser._span = parser._spans["reward:"+branch+":"+row.id]
			if not used.has(branch) or (row.post and not used[branch]):
				parser._error("missing",branch,"used bundle and closing-only post claims")
			if row.verb=="pay":
				for path in ["paid","unpaid","refused"]:
					if not rows.values().any(func(other):return other.when==row.id+":"+path):
						parser._error("missing",row.id,"explicit "+path+" alternative")
			if row.target=="issuer" and model.policy.giver!="required": parser._error("missing",row.id,"required issuer")
			if row.verb!="standing" or row.target=="issuer": continue
			if row.target.begins_with("person:"):
				var role: Dictionary = model.resources.get(row.target.substr(7),{})
				if role.get("kind")=="person" and (role.has("bound") or role.get("selector")=="giver"): continue
			elif row.target.contains("#") and parser._indexes.factions.has(row.target): continue
			parser._error("missing",row.target,"issuer, bound person or stable faction")
