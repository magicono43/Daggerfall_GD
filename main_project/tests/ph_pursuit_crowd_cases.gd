extends "res://tests/ph_rat_frame_cases.gd"
## Controlled crowd in the real rat-room geometry. The disposable authored block
## adds two declared marker identities through DATA; no live actor is teleported.
var crowd_count := 4
func tracked_records() -> Array:
	var records := super.tracked_records()
	for index in range(3,crowd_count+1): records.append("pursuit-"+str(index))
	return records
func measured_seconds() -> float: return 20.0
func before_population_prepare(fixture: Dictionary) -> bool:
	crowd_count = int(fixture.get("crowd_count",4))
	if crowd_count not in [4,5]: return false
	if not super.before_population_prepare(fixture): return false
	var checked: Dictionary = host.controller.providers.check_classic(fixture.classic_source)
	if not checked.ok or not host.controller.providers.activate_classic(checked).ok: return false
	var adapter: RefCounted = host.controller.providers.layouts
	var profile: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/layouts/profile.json"))
	var mapping: Dictionary = profile.blocks.filter(func(b: Dictionary): return b.id == "block-1094")[0]
	var raw: Dictionary = host.controller.providers.classic.read_record("BLOCKS.BSA",{"ordinal":int(mapping.ordinal)})
	check("controlled crowd checks original room payload",mapping.sha256,preload("res://scripts/data/actor_input_formats.gd").sha256(raw.bytes))
	var decoded: Dictionary = preload("res://scripts/data/layout_formats.gd").decode(raw.bytes,mapping.name)
	check("controlled crowd decodes original room block",true,decoded.ok)
	if not decoded.ok: return false
	for record: Dictionary in decoded.records:
		record.id = mapping.records[str(record.address)]
		if record.has("action"): record.action.target = mapping.records.get(str(record.action.target_address),"") if record.action.link_required else ""
	write(sandbox.path_join("crowd-original-block.json"),JSON.stringify(decoded))
	var block := {"mode":"authored","format":"RDB","records":decoded.records.duplicate(true),"structure":{}}
	# Decoded RDB uses source root addresses. Authored structure explicitly assigns
	# every stable record to a root; the original spatial root is immaterial to LOC.
	block.structure = {"width":1,"height":1,"model_references":[],"roots":[[]]}
	var by_id := {}
	for record: Dictionary in block.records:
		if record.type == "model": record.description = record.get("model",{}).get("description","")
		if record.has("unused_action"): record.unused = {"source_nonexecuting_action":record.unused_action.duplicate(true)}
		var allowed := ["id","type","transform","marker_purpose","model_id","texture","flags","radius","action","trigger_starting_lock","sound_index","magnitude","description","unused"]
		for field: String in record.keys():
			if field not in allowed: record.erase(field)
		by_id[record.id] = record; block.structure.roots[0].append(record.id)
		if record.type == "model": block.structure.model_references.append({"model_id":record.model_id,"description":record.get("description","")})
		if record.has("action"):
			var fields := ["kind","target","axis","duration","magnitude"] if record.type == "model" else ["kind","target"]
			for field: String in record.action.keys():
				if field not in fields: record.action.erase(field)
	var envelope: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(host.controller.mods.root.path_join("Overrides/rat-kiting-layout.json")))
	var data: Dictionary = envelope.entries[0].value.data
	var block_ref := "packs/pursuit.review#pursuit-room"
	data.placements[0].block = block_ref
	for group: Array in [data.population.sources,data.get("treasure",[]),data.arrivals.landings]:
		for source: Dictionary in group:
			if source.get("placement") != "placement-00001": continue
			source.guard.block = block_ref; source.guard.erase("payload_sha256")
			if source in data.population.sources:
				var r: Dictionary = by_id[source.record]
				source.guard.parameters.action = r.get("action",r.get("unused_action",{})).duplicate(true)
	for index in crowd_count-2:
		var record: Dictionary = by_id["record-00113"].duplicate(true)
		record.id = "pursuit-"+str(index+3)
		record.transform.position = [1280+index*56,-539,320]
		block.records.append(record); block.structure.roots[0].append(record.id)
		var source: Dictionary = data.population.sources.filter(func(s: Dictionary): return s.record == "record-00113")[0].duplicate(true)
		source.record = record.id; source.guard.transform = record.transform.duplicate(true)
		source.selection.id = "dungeon-skeleton" if index == 1 and fixture.get("crowd_skeleton",false) else "dungeon-rat"
		source.provenance = {"source":"Disposable pursuit-density reproduction; copied source marker and original room geometry","qualification":"Authored additional marker, not an original vanilla spawn or player route reproduction"}
		data.population.sources.append(source)
	var reason: String = adapter.validate_record("pursuit-room",adapter.value("block",block))
	check("authored crowd block validates", "",reason)
	if not reason.is_empty(): return false
	var package := manifest("pursuit.review")
	package.capabilities = ["data.layout-inputs-v1"]; package.content = ["block.json"]
	var folder: String = host.controller.mods.root.path_join("Mods/PursuitReview")
	write(folder.path_join("mod.json"),JSON.stringify(package))
	write(folder.path_join("block.json"),JSON.stringify({"domain":"layout.inputs","path":"packs/pursuit.review","operation":"add","entries":[{"id":"pursuit-room","value":adapter.value("block",block)}]}))
	# Rebind source guards to the equivalent authored record interpretation. The
	# resource bytes and actual secret-door mechanics are retained.
	var secrets: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/loc/mechanism_layouts.json")).entries[0].value.secrets
	for secret: Dictionary in secrets:
		for contact: Dictionary in secret.sweep_contacts:
			if not contact.key.begins_with("placement-00001/"): continue
			var record: Dictionary = JSON.parse_string(JSON.stringify(by_id[contact.key.get_slice("/",1)]))
			record.door_metadata = {"classification":"authored-rdb-door-tags-v1","description":record.get("description",""),"candidate":record.model_id != 72100 and record.get("description","") in ["DOR","DDR","NEW","CAV"]}
			contact.record_sha256 = preload("res://scripts/data/variant_resolution.gd").digest(record)
	write(host.controller.mods.root.path_join("Overrides/pursuit-mechanisms.json"),JSON.stringify({"domain":"loc.mechanisms","path":"layouts","operation":"patch","entries":[{"id":"privateers-hold","value":{"secrets":secrets}}]}))
	write(host.controller.mods.root.path_join("Overrides/rat-kiting-layout.json"),JSON.stringify(envelope))
	host.controller.mods.rescan()
	host.controller.mods.edit("pursuit.review","toggle")
	return true
func check_inventory(inventory: Array) -> void:
	check("classic inventory retains unchanged border markers",17,inventory.size())
	check("effective crowd declares additional authored markers",40+crowd_count,core.world.population.state.sources.size())
func population_checks() -> void:
	check("crowd retains full resident population",30+crowd_count,core.enemies._actors.size())
	check("crowd has actual independently constructed bodies",30+crowd_count,core.enemies.placement._bodies.size())
	check("crowd releases construction work",{},core.enemies._operations)
