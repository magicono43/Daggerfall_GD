extends RefCounted
## Mutate only the test input. Except for the damage case every edited record
## has a new SHA-256, length and valid archive CRC. Use the normal reader.
const Bundle = preload("res://scripts/save/generation_bundle.gd")
const Native = preload("res://scripts/quest/native.gd")

static func replace(entries: Dictionary,m: Dictionary,id: String,p: Dictionary) -> void:
	var bytes := Bundle.json_bytes(p)
	var declaration: Dictionary = m.records[id]
	declaration.sha256 = Bundle.digest(bytes)
	declaration.bytes = str(bytes.size())
	entries[declaration.path] = bytes

static func change(original: Dictionary,case: String) -> PackedByteArray:
	var files := original.duplicate()
	var m: Dictionary = Bundle.Plain.new().decode(files["manifest.json"]).value
	var q: Dictionary = Bundle.Plain.new().decode(files["base/quest.json"]).value
	var s: Dictionary = q.state
	var definition: Dictionary = s.definitions.values()[0]
	var unit: Dictionary = s.items.escrow.values()[0].record
	var rows: Array = s.rewards.work[0].rows
	match case:
		"strip":
			m.records.erase(Bundle.QUEST)
			files.erase("base/quest.json")
		"optional": m.records[Bundle.QUEST].required = false
		"version": m.records[Bundle.QUEST].schema += "-future"
		"generation": q.identity.generation = "999"
		"clock": q.clock.timestamp = str(int(q.clock.timestamp)+1)
		"missing": s.items.escrow.clear()
		"executable": s.active[0].implementation = "res://foreign.gd"
		"wrong-owner": s.active[0].giver = "enemy-1"
		"missing-command": definition.commands.values()[0].provider = "gone"
		"wrong-hall": s.active[0].guild.establishment += "/other"
		"foreign-graph": s.standing.graph += 1
		"amount": s.rewards.lines["1"][0].award.amount += 1
		"order": rows.reverse()
		"definition": definition.fingerprint += "x"
		"provider": definition.provider.provider += "x"
		"command": definition.commands.values()[0].version = 99
		"bounds": s.serial = {"$int64":"9223372036854775808"}
		"cursor": s.active[0].resume = 999999
		"unit","wide","profile":
			var item: Dictionary = Bundle.Plain.new().decode(files["base/item.json"]).value
			if case=="unit":
				unit.id = item.possessions.filter(func(v):return v.id.category==unit.id.category)[0].id
			elif case=="profile":
				unit.profile = "missing-with-same-title"
			else:
				unit.id.number = "18446744073709551614"
				item.counters[unit.id.category] = unit.id.number
				replace(files,m,"base/item",item)
			rows.back().unit = unit.id
		"orphan-child":
			s.active[0].links["quest-1/fake/1/0"] = {"child":0,"target":s.active[0].definition,"order":1,"result":"unavailable","args":[],"mode":"@quest:link"}
		"recovery": rows.back().state = "uncertain"
		"claim":
			s.rewards.work.clear()
			s.items.escrow.clear()
	if case!="strip": replace(files,m,Bundle.QUEST,q)
	files["manifest.json"] = Bundle.json_bytes(m)
	return Bundle.Zip.encode(files).bytes

static func posted(h,bytes: PackedByteArray,identity: Dictionary,profile: Dictionary,declared: Dictionary,current: Callable) -> void:
	var files: Dictionary = Bundle.Zip.decode(bytes).entries
	var m: Dictionary = Bundle.Plain.new().decode(files["manifest.json"]).value
	var q: Dictionary = Bundle.Plain.new().decode(files["base/quest.json"]).value
	q.state.items.answers.values()[0].result.terms.value += 1
	replace(files,m,Bundle.QUEST,q)
	files["manifest.json"] = Bundle.json_bytes(m)
	var result: Dictionary = h.core.saves.restore._read_payloads(Bundle.Zip.encode(files).bytes,identity,profile,declared,current)
	h.observations.invalid_posting = result.get("reason","accepted")
	h.check("wrong committed value",true,not result.ok and result.kind=="invalid_owner_links" and not result.has("payloads") and current.call())

static func tower(h,bytes: PackedByteArray,identity: Dictionary,profile: Dictionary,declared: Dictionary,current: Callable) -> void:
	var files: Dictionary = Bundle.Zip.decode(bytes).entries
	var reasons := {}
	h.observations.rejected = reasons
	for scenario in ["retired","proof","corpse","marker"]:
		var m: Dictionary = Bundle.Plain.new().decode(files["manifest.json"]).value
		var q: Dictionary = Bundle.Plain.new().decode(files["base/quest.json"]).value
		var v: Dictionary = q.state.active[0]
		match scenario:
			"retired":
				for row in q.state.foes: row.source = ""
			"proof": v.objects.proof = v.objects.parcel
			"corpse": v.defeats.defender.corpse += "-other"
			"marker": v.sites.keep.links.guard.position[0] += 1
		var edited: Dictionary = files.duplicate()
		replace(edited,m,Bundle.QUEST,q)
		edited["manifest.json"] = Bundle.json_bytes(m)
		var candidate: PackedByteArray = Bundle.Zip.encode(edited).bytes
		var result: Dictionary = h.core.saves.restore._read_payloads(candidate,identity,profile,declared,current)
		h.check("reject "+scenario,true,not result.ok and result.kind in ["invalid_owner_links","invalid_quest"] and not result.has("payloads") and current.call())
		reasons[scenario] = result.get("reason","accepted")

static func run(h,bytes: PackedByteArray,identity: Dictionary,profile: Dictionary,declared: Dictionary,current: Callable) -> void:
	var read := Callable(h.core.saves.restore,"_read_payloads")
	var files: Dictionary = Bundle.Zip.decode(bytes).entries
	var reasons := {}
	h.observations.rejected = reasons
	var damaged := bytes.duplicate()
	damaged[damaged.size()/2] ^= 1
	for test in ["damage","strip","optional","version","generation","clock","missing","executable","wrong-owner","missing-command","wrong-hall","foreign-graph","order","definition","command","provider","bounds","cursor","unit","profile","claim","amount","orphan-child","recovery","wide"]:
		var candidate := damaged if test=="damage" else change(files,test)
		var result: Dictionary = read.call(candidate,identity,profile,declared,current)
		if test=="wide":
			h.check("uint64 preserved",true,result.ok and result.payloads[Bundle.QUEST].state.items.escrow.values()[0].record.id.number=="18446744073709551614")
			if not result.ok: reasons[test] = result
		else:
			h.check("reject "+test,true,not result.ok and not result.has("payloads") and current.call())
			reasons[test] = result.get("reason","accepted")
	h.check("retired validation","stale_context",read.call(bytes,identity,profile,declared,func():return false).get("kind"))
	var errors := []
	var wide := [9223372036854775807,-9223372036854775807,9007199254740992]
	h.check("signed continuation",true,Native.unpack(Bundle.Plain.new().decode(Bundle.json_bytes(Native.encode(wide))).value,errors)==wide and errors.is_empty())
