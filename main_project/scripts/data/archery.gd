extends RefCounted
## Physical arrow policy; no spell receivers or executable content providers.
const DOMAIN := "combat.archery"
const VERSION := "archery-v1"
const E = preload("res://scripts/data/enemy_archetypes.gd")
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"operations":["add","replace","patch"],"required_resources":["profiles"],"capabilities":["data."+VERSION],"reference_domains":[DOMAIN,"item.construction","item.equipment","combat.physical"],"reference_projection":{"item.construction":"values","item.equipment":"values","combat.physical":"values"}}
func bundled_contributions() -> Array:
	return [{"root":"res://content/combat","file":"archery.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/combat/archery.json")}]
func validate_resource_path(path: String) -> String: return "" if path == "profiles" else "Archery uses profiles."
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
func validate_record(_id: String, v: Dictionary) -> String:
	if not E.keys(v,["schema","kind","step_ns","draw_frames","release_frame","frames","hold_ns","volley","partial","speed","lifetime_ns","radius","offset","flight","contact","ammo","bows","visual","provenance"]) or v.schema != VERSION or v.kind != "physical-bow" or not v.provenance is Dictionary or v.provenance.is_empty(): return "Complete versioned physical bow profile required."
	if not E.N.integer(v.step_ns,1000000,1000000000) or not E.N.integer(v.draw_frames,1,128) or not E.N.integer(v.release_frame,v.draw_frames+1,255) or not E.N.integer(v.frames,v.release_frame+1,256) or not E.N.integer(v.hold_ns,1000000,3600000000000): return "Ordered bounded bow markers/hold required."
	if not E.N.integer(v.volley,1,16) or typeof(v.partial) != TYPE_BOOL: return "Bounded conserved volley policy required."
	if not E.number(v.speed,0.01,1000) or not E.N.integer(v.lifetime_ns,1000000,60000000000) or not E.number(v.radius,0.001,0.5) or not E.number(v.offset,0,1): return "Bounded arrow flight geometry required."
	if v.flight != "straight" or v.contact != "first-blocker": return "Only qualified straight terminal physical flight is supported."
	if not E.ids(v.bows) or v.bows.is_empty() or not v.ammo is Dictionary or v.ammo.is_empty() or v.ammo.size() > 256: return "Explicit compatible bows and ammo required."
	for id in v.ammo:
		if not E.IDs.valid_id(id) or not E.N.integer(v.ammo[id],0,1000000): return "Stable ammo identities and bounded ordinary priority required."
	if not E.keys(v.visual,["length","width","color"]) or not E.number(v.visual.length,0.01,4) or not E.number(v.visual.width,0.001,0.2) or not v.visual.color is String or not Color.html_is_valid(v.visual.color): return "Qualified arrow dimensions/color required."
	return ""
func validate_references(resources: Dictionary) -> Array:
	var rows: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{})
	var items: Dictionary = resources.get("item.construction:profiles",{}).get("records",{})
	var weapons: Dictionary = resources.get("combat.physical:profiles",{}).get("records",{})
	var equipment: Dictionary = resources.get("item.equipment:profiles",{}).get("records",{})
	var issues := []
	if not rows.has("stock"): issues.append({"source":DOMAIN,"reason":"Required stock archery profile absent."})
	# Minimal startup compositions intentionally have no ITEM catalog.
	if items.is_empty(): return issues
	for id: String in rows:
		var v: Dictionary = rows[id].value
		for ammo: String in v.ammo:
			if items.get(ammo,{}).get("value",{}).get("type") != "ammo": issues.append({"source":id,"target":ammo,"reason":"Required compatible ITEM ammo template absent."})
		for bow: String in v.bows:
			if items.get(bow,{}).get("value",{}).get("type") != "weapon" or weapons.get(bow,{}).get("value",{}).get("skill") != "archery": issues.append({"source":id,"target":bow,"reason":"Required physical archery weapon absent."})
			if not equipment.values().any(func(r): return r.value.get("kind") == "item" and r.value.get("profile") == bow and r.value.get("hand_role") == "bow"): issues.append({"source":id,"target":bow,"reason":"Required bow equipment/source role absent."})
	return issues
