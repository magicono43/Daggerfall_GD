extends RefCounted
## Validated against final candidate indexes. No actor or inventory access.
static func validate(kind: String, b: Dictionary, indexes: Dictionary) -> String:
	var fields := []
	match kind:
		"person":
			if b.has("name"):
				fields = ["name","art","place","member"]
				if not b.name is String or b.name.strip_edges().is_empty() or not b.get("art") is Array or b.art.size()!=2: return "name and flat"
				for n in b.art:
					if not integer(n,0) or n>999: return "flat index"
			elif b.has("slot"):
				fields = ["slot"]
				if b.has("successor"):
					fields.append_array(["successor","original","service","ending"])
					if not b.successor is String or b.successor=="original" or b.get("original") not in ["away","hidden"] or not b.get("service") is bool or b.get("ending")!="restore": return "successor, original disposition, service and restore"
				if b.size()!=fields.size(): return "one placed slot"
				if not b.slot is String or b.slot.is_empty(): return "slot identity"
				if not indexes.has("slots"): return ""
				if not indexes.slots.has(b.slot): return "placed slot "+str(b.slot)
				var slot: Dictionary = indexes.slots[b.slot]
				if b.has("successor"):
					if not slot.get("successors",{}).has(b.successor): return "undeclared successor "+b.successor
					if b.service and b.successor not in slot.get("service",{}).get("providers",[]): return "unauthorized successor service"
				b.room = slot.room.duplicate()
				b.key = b.slot if slot.get("extra",false) else slot.record
				fields.append_array(["room","key"])
			elif b.has("faction"):
				fields = ["faction"]
				if b.faction is String:
					if not b.faction.contains("#"): return "stable faction"
				elif integer(b.faction,0): b.faction = int(b.faction)
				else: return "faction"
				if not indexes.get("factions",{}).has(str(b.faction)): return "faction mapping "+str(b.faction)
			else: return "person selector"
		"item":
			if not integer(b.get("quantity"),1): return "positive quantity"
			b.quantity = int(b.quantity)
			if b.has("profile"):
				fields = ["profile","quantity","source","ending","use"]
				if b.has("loss"):
					if b.loss not in ["replace","redirect","fail"]: return "explicit loss policy"
					fields.append("loss")
				if b.has("drop"):
					if b.drop!="outdoor": return "outdoor placement"
					fields.append("drop")
				if b.has("foe"):
					if not b.foe is String or b.get("source") not in ["corpse","grant"] or b.has("loss"): return "original corpse or later grant and one foe"
					fields.append("foe")
				elif b.get("source")=="corpse": return "required corpse foe"
				if b.get("source") not in ["grant","marker","existing","corpse"] or b.get("ending") not in ["permanent","reclaim"] or b.get("use") not in ["block","read","intercept"]: return "item source, ending and use"
				if b.source=="marker":
					if b.ending!="reclaim": return "marker items need reclaim for uncollected custody"
					fields.append_array(["place","member"])
				if not b.profile is String or b.profile.is_empty(): return "profile"
				if not indexes.has("profiles"): return "" if fields.size()==b.size() and b.has_all(fields) and b.get("place","") is String and b.get("member","") is String else "item fields"
				var p: Dictionary = indexes.get("profiles",{}).get(b.profile,{}).get("value",{})
				if p.get("kind")!="template" or p.get("type")!="book" or b.quantity!=1 or not p.get("styles",{}).has("neutral"): return "single readable profile "+b.profile
			else:
				fields = ["match","key","quantity","partial"]
				if b.get("match") not in ["exact","category"] or not b.get("key") is String or not b.get("partial") is bool: return "ordinary objective"
				if not indexes["items" if b.match=="exact" else "categories"].has(b.key): return "objective key "+b.key
		"foe":
			fields = ["place","member","archetype","visibility","ending"]
			if b.has("injured"):
				fields.append("injured")
				if not b.injured is String: return "first injury variable"
			if b.has("objective"):
				fields.append("objective")
				if not b.objective is Dictionary: return "foe objective"
				var o: Dictionary = b.objective
				if not o.has_all(["members","target","credit","killed","alternative"]) or o.size()!=5+int(o.has("after")): return "members, target, credit, killed, alternative and optional after"
				if not o.members is Array or not integer(o.target,1) or o.target>o.members.size(): return "feasible positive whole kill target"
				if o.credit not in ["player","any"]: return "player or any death credit"
				o.target = int(o.target)
			if b.get("ending")!="remain": return "explicit remain disposition"
			if b.has("original"):
				if b.original!="retire": return "retire original for this visit"
				fields.append("original")
			if not b.get("archetype") is String or b.archetype.is_empty() or b.get("visibility")!="visible": return "archetype and explicit visibility"
		_: return "unsupported actor source"
	if fields.has("place") and (not b.get("place") is String or not b.get("member") is String): return "place and member"
	if fields.size()!=b.size() or not b.has_all(fields): return "expected fields "+", ".join(fields)
	return ""

static func integer(value: Variant, low: int) -> bool:
	return (value is float or value is int) and value>=low and value<=2147483647 and int(value)==value
